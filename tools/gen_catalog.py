#!/usr/bin/env python3
"""Generate src/lua_bindings/catalog.rs from the tolua trace results.

Inputs (produced by tools/tolua_trace.py from libAppPlayJNI.so):
  tolua_client.json       tolua_ClientToLuaM_open   (game-layer binding)
  tolua_ui.json           tolua_UITolua_open       (UI binding)
  (default location /tmp/, override with argv[3] and argv[4])
Outputs:
  <crate>/src/lua_bindings/catalog.rs
  <crate>/docs/lua_api_catalog.txt  (human readable listing)

Usage: gen_catalog.py <out_rs> <out_txt> [tolua_client.json] [tolua_ui.json]
"""
import collections
import json
import sys

out_rs, out_txt = sys.argv[1], sys.argv[2]
client_json = sys.argv[3] if len(sys.argv) > 3 else "/tmp/tolua_client.json"
ui_json = sys.argv[4] if len(sys.argv) > 4 else "/tmp/tolua_ui.json"
MOD = {"function": "methods", "variable": "vars", "constant": "consts", "array": "arrays"}


def load(path, binding):
    """Normalise traced entries: module paths lose the "(root)." prefix."""
    cl = json.load(open(path))
    mods = collections.OrderedDict()
    root = {"methods": [], "vars": [], "consts": [], "arrays": []}
    root_const_vals = {}
    types = []

    def norm(p):
        return p[len("(root)."):] if p.startswith("(root).") else p

    for x in cl:
        k = x["kind"]
        if k == "usertype":
            types.append(x["name"])
            continue
        if k == "cclass":
            name = x["name"] or x["lname"]
            if not name:
                continue
            key = norm(x["module"]) + "." + name if x["module"] != "(root)" else name
            mods.setdefault(key, {"base": x["base"], "methods": [], "vars": [], "consts": [], "arrays": [], "is_class": True})
            mods[key]["base"] = x["base"]
            mods[key]["is_class"] = True
            continue
        if k not in MOD:
            continue
        if not x.get("name") or x["name"].startswith("."):
            continue
        if x["module"] == "(root)":
            root[MOD[k]].append(x["name"])
            if k == "constant":
                root_const_vals[x["name"]] = x["value"]
            continue
        key = norm(x["module"])
        tgt = mods.setdefault(key, {"base": None, "methods": [], "vars": [], "consts": [], "arrays": [], "is_class": False})
        tgt[MOD[k]].append(x["name"])
    return mods, root, root_const_vals, types


def rs_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def _join(items):
    return ", ".join(rs_str(n) for n in sorted(set(items)))


def emit_binding(w, mods, root, const_vals, binding):
    w.write("// Rebuilt from the binary's tolua++ registration function `%s`\n" % binding)
    w.write("pub static ROOT: BindingModule = BindingModule {\n    path: \"\",\n    base: None,\n")
    w.write("    methods: &[%s],\n" % _join(root["methods"]))
    w.write("    vars: &[%s],\n" % _join(root["vars"]))
    w.write("    consts: &[%s],\n" % ", ".join(
        "(%s, %r)" % (rs_str(n), const_vals.get(n, 0.0)) for n in sorted(set(root["consts"]))))
    w.write("    arrays: &[%s],\n" % _join(root["arrays"]))
    w.write("};\n\n")
    names = []
    for path, m in mods.items():
        names.append(path)
        ident = path.replace("(root).", "").replace(".", "_").replace("::", "_")
        w.write("pub static M_%s: BindingModule = BindingModule {\n" % ident)
        w.write("    path: %s,\n    base: %s,\n" % (rs_str(path), (rs_str(m["base"]) if m["base"] else "None")))
        w.write("    methods: &[%s],\n" % _join(m["methods"]))
        w.write("    vars: &[%s],\n" % _join(m["vars"]))
        w.write("    consts: &[%s],\n" % _join(m["consts"]))
        w.write("    arrays: &[%s],\n" % _join(m["arrays"]))
        w.write("};\n\n")
    w.write("pub static MODULES: &[&BindingModule] = &[&ROOT, %s];\n\n" % ", ".join(
        "&M_" + n.replace("(root).", "").replace(".", "_").replace("::", "_") for n in names if n != "(root)"))
    return names


def emit_txt(w, mods, root, const_vals, binding):
    w.write("==== %s ====\n" % binding)
    w.write("root functions: %s\n" % ", ".join(sorted(set(root["methods"]))))
    w.write("root vars: %s\n" % ", ".join(sorted(set(root["vars"]))))
    w.write("root consts (%d): %s\n" % (len(const_vals), ", ".join("%s=%g" % (n, const_vals[n]) for n in sorted(const_vals))))
    for path, m in mods.items():
        if not (m["methods"] or m["vars"] or m["consts"] or m["arrays"]):
            continue
        w.write("\n-- %s%s\n" % (path, (" : %s" % m["base"]) if m["base"] else ""))
        w.write("   methods: %s\n" % ", ".join(sorted(set(m["methods"]))))
        if m["vars"]:
            w.write("   vars: %s\n" % ", ".join(sorted(set(m["vars"]))))
        if m["consts"]:
            w.write("   consts: %s\n" % ", ".join(sorted(set(m["consts"]))))
        if m["arrays"]:
            w.write("   arrays: %s\n" % ", ".join(sorted(set(m["arrays"]))))


c_mods, c_root, c_consts, c_types = load(client_json, "tolua_ClientToLuaM_open")
u_mods, u_root, u_consts, u_types = load(ui_json, "tolua_UITolua_open")

with open(out_rs, "w") as w:
    w.write("""//! Generated catalog of the original engine's native Lua API.
//!
//! Rebuilt by symbolic execution of the tolua++ registration functions that
//! live inside the original `libAppPlayJNI.so` (tolua_ClientToLuaM_open and
//! tolua_UITolua_open). Each `BindingModule` mirrors one tolua module /
//! class: its methods (`tolua_function`), properties (`tolua_variable`),
//! constants (`tolua_constant`, with recovered double values) and arrays.
//!
//! DO NOT EDIT BY HAND - regenerate with `tools/gen_catalog.py`.
//!
//! All names registered here exist in Lua exactly as in the original engine;
//! members without a hand-written Rust implementation fall back to a logging
//! stub (see `lua_bindings::stub`), so scripts always see the complete API.

/// One tolua module / class as registered by the original binding code.
pub struct BindingModule {
    /// Lua path, e.g. "World", "WorldContainer", "(root).Foo" for a nested module.
    pub path: &'static str,
    /// Base class name (tolua_cclass base argument).
    pub base: Option<&'static str>,
    /// tolua_function names.
    pub methods: &'static [&'static str],
    /// tolua_variable names (properties with get/set accessors).
    pub vars: &'static [&'static str],
    /// tolua_constant names.
    pub consts: &'static [&'static str],
    /// tolua_array names.
    pub arrays: &'static [&'static str],
}

impl BindingModule {
    pub fn members(&self) -> impl Iterator<Item = (&'static str, MemberKind)> + '_ {
        self.methods.iter().map(|m| (*m, MemberKind::Method))
            .chain(self.vars.iter().map(|v| (*v, MemberKind::Var)))
            .chain(self.consts.iter().map(|c| (*c, MemberKind::Const)))
            .chain(self.arrays.iter().map(|a| (*a, MemberKind::Array)))
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum MemberKind { Method, Var, Const, Array }

pub mod client {
    use super::*;
""")
    names = emit_binding(w, c_mods, c_root, c_consts, "tolua_ClientToLuaM_open")
    w.write("""    /// Names registered with tolua_usertype.
    pub static USERTYPES: &[&str] = &[%s];
}
""" % ", ".join(rs_str(t) for t in sorted(set(c_types))))

    w.write("\npub mod ui {\n    use super::*;\n")
    emit_binding(w, u_mods, u_root, u_consts, "tolua_UITolua_open")
    w.write("""    /// Names registered with tolua_usertype.
    pub static USERTYPES: &[&str] = &[%s];
}
""" % ", ".join(rs_str(t) for t in sorted(set(u_types))))

    w.write("""
/// All modules of the game-layer binding (ClientToLuaM), including the root module.
pub static ALL_CLIENT: &[&BindingModule] = client::MODULES;
/// All modules of the UI binding (UITolua), including the root module.
pub static ALL_UI: &[&BindingModule] = ui::MODULES;
""")

with open(out_txt, "w") as w:
    w.write("Native Lua API catalog rebuilt from libAppPlayJNI.so (AppPlay 0.30.0 tolua++ bindings)\n\n")
    emit_txt(w, c_mods, c_root, c_consts, "tolua_ClientToLuaM_open (game layer)")
    w.write("\n\n")
    emit_txt(w, u_mods, u_root, u_consts, "tolua_UITolua_open (UI layer)")

n_c = sum(len(m["methods"]) + len(m["vars"]) for m in c_mods.values())
n_u = sum(len(m["methods"]) + len(m["vars"]) for m in u_mods.values())
print("client modules %d members %d consts %d | ui modules %d members %d" % (
    len(c_mods), n_c, len(c_consts), len(u_mods), n_u))
