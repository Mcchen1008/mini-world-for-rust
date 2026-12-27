#!/usr/bin/env python3
"""Static survey of the Lua API surface used by game scripts.

Walks a directory of .lua files (untrusted data, only read), collects:
  * global calls            Foo(...)
  * member calls            Foo.bar(...) / Foo:bar(...)
  * names defined in Lua    (function Foo, function Foo.bar, Foo = function,
                             local Foo, function params -> locals)
and prints member calls grouped by table name, with per-name counts, which
gives the engine-side (native) Lua API surface.
"""
import collections
import os
import re
import sys

root = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else None

IDENT = r"[A-Za-z_][A-Za-z0-9_]*"
re_comment_str = re.compile(r"--\[\[.*?\]\]|--[^\n]*|\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*'", re.S)


def strip(code: str) -> str:
    # drop comments and string/long-string literals (best effort)
    code = re.sub(r"--\[\[.*?\]\]", " ", code, flags=re.S)
    code = re.sub(r"\[(=*)\[.*?\]\1\]", " ", code, flags=re.S)
    return re_comment_str.sub(' "" ', code)


re_call = re.compile(r"(?<![.\w:])\b(%s)\s*\(" % IDENT)              # global call
re_mcall = re.compile(r"\b(%s)\s*[.:]\s*(%s)\s*\(" % (IDENT, IDENT))  # member call
re_gfunc = re.compile(r"\bfunction\s+(%s(?:[.:]\s*%s)*)" % (IDENT, IDENT))
re_assign = re.compile(r"(?<![.\w])(%s)\s*(?:,\s*%s\s*)*=" % (IDENT, IDENT))  # may be global assign
re_local = re.compile(r"\blocal\s+(%s(?:\s*,\s*%s)*)" % (IDENT, IDENT))
re_localfunc = re.compile(r"\blocal\s+function\s+(%s)" % IDENT)
re_param = re.compile(r"\bfunction\b[^({]*\(([^)]*)\)")
re_args = re.compile(r"\b(%s)\s*\(([^)]*)\)" % IDENT)
re_for = re.compile(r"\bfor\s+((?:%s\s*,\s*)*%s)\s*=" % (IDENT, IDENT))

files = []
for dp, dn, fn in os.walk(root):
    for f in fn:
        if f.lower().endswith(".lua"):
            files.append(os.path.join(dp, f))
files.sort()

global_calls = collections.Counter()
member_calls = collections.defaultdict(collections.Counter)   # tbl -> method -> n
member_files = collections.defaultdict(lambda: collections.defaultdict(set))
lua_defined_tables = collections.Counter()
lua_defined_funcs = collections.Counter()
global_calls_files = collections.defaultdict(set)
all_globals = collections.Counter()
KEYWORDS = {
    "if", "elseif", "while", "for", "and", "or", "not", "function", "then", "return",
    "local", "end", "repeat", "until", "do", "else", "in", "break", "nil", "true", "false",
    "self", "type", "tostring", "tonumber", "pairs", "ipairs", "select", "unpack",
    "setmetatable", "getmetatable", "rawget", "rawset", "rawequal", "rawlen", "next",
    "error", "assert", "pcall", "xpcall", "require", "dofile", "loadfile", "load",
    "loadstring", "print", "collectgarbage", "module", "setfenv", "getfenv", "newproxy",
    " coroutine", "table", "math", "string", "os", "io", "debug", "bit", "jit",
}

total_lines = 0
for path in files:
    try:
        raw = open(path, "r", encoding="utf-8", errors="replace").read()
    except Exception:
        continue
    total_lines += raw.count("\n")
    code = strip(raw)
    rel = os.path.relpath(path, root)
    locals_ = set()
    # params & locals of this file (file-level approximation)
    for m in re_local.finditer(code):
        for n in m.group(1).split(","):
            locals_.add(n.strip())
    for m in re_localfunc.finditer(code):
        locals_.add(m.group(1))
    for m in re_for.finditer(code):
        for n in m.group(1).split(","):
            locals_.add(n.strip())
    for m in re_args.finditer(code):
        for n in m.group(2).split(","):
            n = n.strip()
            if re.fullmatch(IDENT, n):
                locals_.add(n)
    for m in re_gfunc.finditer(code):
        name = m.group(1).replace(" ", "").replace(":", ".")
        lua_defined_funcs[name] += 1
        if "." in name:
            lua_defined_tables[".".join(name.split(".")[:-1])] += 1
    for m in re_call.finditer(code):
        n = m.group(1)
        if n in KEYWORDS:
            continue
        if n in locals_:
            continue
        global_calls[n] += 1
        global_calls_files[n].add(rel)
    for m in re_mcall.finditer(code):
        t, f = m.group(1), m.group(2)
        if t in KEYWORDS or t in ("self",):
            continue
        member_calls[t][f] += 1
        member_files[t][f].add(rel)

lines = []
lines.append("files=%d total_lines=%d" % (len(files), total_lines))
lines.append("\n==== member-call tables (count of distinct methods, total calls) ====")
rank = sorted(member_calls.items(), key=lambda kv: -sum(kv[1].values()))
for t, c in rank:
    lines.append("\n---- %s : %d methods, %d calls, lua-defined-funcs-under-it=%d" % (
        t, len(c), sum(c.values()), lua_defined_tables.get(t, 0)))
    ms = sorted(c.items(), key=lambda kv: -kv[1])
    lines.append("   " + ", ".join("%s(%d)" % (k, v) for k, v in ms))
lines.append("\n==== global function calls not locally bound (top-level API) ====")
for n, v in sorted(global_calls.items(), key=lambda kv: -kv[1]):
    if v >= 2:
        lines.append("%6d %-50s defined_in_lua=%s files=%d" % (
            v, n, "yes" if n in lua_defined_funcs else "no", len(global_calls_files[n])))
text = "\n".join(lines)
if out:
    open(out, "w").write(text)
    print("written", out, len(text))
else:
    print(text)
