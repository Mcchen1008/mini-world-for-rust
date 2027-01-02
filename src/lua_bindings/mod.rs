//! tolua++ binding layer — exposes the engine to Lua exactly with the names
//! the original native binding registered.
//!
//! * [`catalog`] lists every module / class, method, property and constant
//!   recovered from the original binary (310 modules, ~4000 members).
//! * Every class is a Lua table whose `__index` resolves members on demand;
//!   objects are light userdata carrying an engine handle whose class name
//!   drives the same resolution (`CurWorld:getBlockID(x, y, z)`).
//! * Hand-written Rust implementations live in [`game_impls`],
//!   [`system_impls`] and [`ui_impls`]. A member without one is still callable
//!   and returns `nil`, but is counted and logged once by `Engine::stub`, so
//!   the boot log tells exactly which part of the native API is missing.
//! * Singleton objects are published as globals under their script names
//!   (`CurWorld`, `ClientMgr`, `DefMgr`, `UIFrameMgr`, …).

pub mod catalog;
mod game_impls;
mod more_impls;
mod system_impls;
mod ui_impls;
pub mod values;

use std::collections::HashMap;
use std::sync::OnceLock;

use mlua::{IntoLua, LightUserData, MultiValue, Table, Value};

use crate::ogre::engine::{Engine, Object};
use crate::ogre::script_vm::{self, EngineCell, ScriptVm};
use catalog::{MemberKind, ALL_CLIENT, ALL_UI, BindingModule};
use values::{event_to_value, ret, Args, R};
pub use values::handle_value;

/// Globals that are engine singletons: (Lua name, class / module path).
pub const SINGLETONS: &[(&str, &str)] = &[
    ("CurWorld", "World"),
    ("CurMainPlayer", "PlayerControl"),
    ("ClientBackpack", "BackPack"),
    ("ClientMgr", "ClientManager"),
    ("DefMgr", "DefManager"),
    ("CustomModelMgr", "CustomModelMgr"),
    ("GameEventQue", "GameEventQue"),
    ("ClientCurGame", "ClientGame"),
    ("AccountManager", "ClientAccountMgr"),
    ("MainPlayerAttrib", "PlayerAttrib"),
    ("WorldMgr", "WorldManager"),
    ("UIFrameMgr", "FrameManager"),
    ("CSMgr", "ClientCSMgr"),
    ("CSOWorld", "ClientCSOWorld"),
    ("SdkManager", "PlatformSdkManager"),
    ("BuddyManager", "ClientBuddyMgr"),
    ("UIActorBodyManager", "UIActorBodyMgr"),
    ("AchievementMgr", "AchievementManager"),
    ("ModMgr", "ModManager"),
    ("ModEditorMgr", "ModEditorManager"),
    ("RecordPkgMgr", "RecordPkgManager"),
    ("CutSceneMgr", "CutScenesMgr"),
    ("DebugMgr", "DebugDataMgr"),
    ("PermitsMgr", "PermitsManager"),
    ("MapMarkMgr", "MapMarkingMgr"),
    ("GVoiceMgr", "GVoiceManager"),
    ("HomeChestMgr", "HomeChest"),
    ("HttpDownloader", "HttpDownloadMgr"),
    ("HttpFileUpDownMgr", "HttpFileUpDownMgr"),
    ("SnapshotMgr", "SnapshotMgr"),
    // the scripts reach the snapshot manager through the bare global
    // `Snapshot` (`GameSnapshot()` in uicommon.lua)
    ("Snapshot", "SnapshotMgr"),
    ("WorldContainerMgr", "WorldContainerMgr"),
    ("LuaInterface", "LuaInterface"),
];

/// Index over both catalogs.
pub struct Registry {
    modules: HashMap<&'static str, Vec<&'static BindingModule>>,
}

impl Registry {
    pub fn get() -> &'static Registry {
        static REG: OnceLock<Registry> = OnceLock::new();
        REG.get_or_init(|| {
            let mut modules: HashMap<&'static str, Vec<&'static BindingModule>> = HashMap::new();
            for m in ALL_CLIENT.iter().chain(ALL_UI.iter()) {
                modules.entry(m.path).or_default().push(m);
            }
            Registry { modules }
        })
    }

    pub fn module(&self, path: &str) -> Option<&'static BindingModule> {
        self.modules.get(path).and_then(|v| v.first()).copied()
    }

    /// The catalog module whose path equals `name` (returns the static key).
    pub fn class_named(&self, name: &str) -> Option<&'static str> {
        self.modules.keys().find(|k| **k == name).copied()
    }

    /// Find a member starting at `class`, following `base` chains.
    pub fn lookup(&self, class: &str, key: &str) -> Option<(&'static BindingModule, &'static str, MemberKind)> {
        let mut cur = class.to_string();
        for _ in 0..16 {
            let Some(mods) = self.modules.get(cur.as_str()) else { break };
            for m in mods {
                for (name, kind) in m.members() {
                    if name == key {
                        return Some((m, name, kind));
                    }
                }
            }
            let base = mods.iter().filter_map(|m| m.base).find(|b| !b.is_empty()).map(str::to_string);
            match base {
                Some(b) => {
                    // `Ogre::Singleton<Foo>` means "class Foo"
                    cur = b.strip_prefix("Ogre::Singleton<").and_then(|s| s.strip_suffix('>')).unwrap_or(&b).to_string();
                    if cur == class {
                        break;
                    }
                }
                None => break,
            }
        }
        None
    }

    /// Classes that are backed by engine state (cannot be constructed as records).
    pub fn is_engine_class(class: &str) -> bool {
        matches!(
            class,
            "World" | "PlayerControl" | "ClientPlayer" | "BackPack" | "BackPackGrid" | "DefManager" | "ClientManager" | "GameEventQue" | "GameEvent" | "GameEventBody" | "ClientActorMgr" | "ClientActor" | "ActorLiving" | "ClientMob"
                | "ClientGame" | "SurviveGame" | "MainMenuStage" | "SimpleLoadingStage" | "WorldManager" | "PlayerAttrib" | "LivingAttrib" | "ActorAttrib" | "MobAttrib" | "CameraConfig" | "RecordPkgManager" | "CutScenesMgr" | "DebugDataMgr" | "PermitsManager" | "MapMarkingMgr" | "AchievementManager" | "ModManager" | "ScriptIntArray" | "Ogre::Vector3" | "Ogre::ColourValue" | "LuaColorRGBA" | "tagRect_ToLua" | "LuaWebSocket" | "FrameManager" | "ConstAtLua"
        )
    }

    /// `GE*` and `WorldDesc`-style data classes: constructed as Lua records.
    pub fn is_record_class(class: &str) -> bool {
        Self::get().modules.contains_key(class) && !Self::is_engine_class(class)
    }
}

// ---- installation ---------------------------------------------------------

/// Register the whole native API on the VM and publish the singleton globals.
pub fn install(vm: &mut ScriptVm, engine_cell: EngineCell) -> R<()> {
    let lua = &vm.lua;
    lua.set_app_data(engine_cell);
    // class → metatable of its module table, for Lua-defined additions
    let modules: Table = lua.create_table()?;
    lua.set_named_registry_value("__mw_modules", &modules)?;
    let mut seen: Vec<&str> = Vec::new();
    for m in ALL_CLIENT.iter().chain(ALL_UI.iter()) {
        if m.path.is_empty() || m.path == "(root)" || seen.contains(&m.path) {
            continue;
        }
        seen.push(m.path);
        let t = ensure_table(lua, m.path)?;
        if t.metatable().is_some() {
            continue;
        }
        let mt = lua.create_table()?;
        modules.raw_set(m.path, &mt)?;
        mt.raw_set("__path", m.path)?;
        mt.raw_set("__index", lua.create_function(|lua, (t, k): (Table, Value)| {
            let Some(k) = key_name(&k) else { return Ok(Value::Nil) };
            let class: String = table_class(&t).unwrap_or_default();
            resolve(lua, &class, &k, None, None).map_err(as_lua_error)
        })?)?;
        mt.raw_set("__call", lua.create_function(|lua, (t, args): (Table, MultiValue)| {
            let class: String = table_class(&t).unwrap_or_default();
            dispatch(lua, &class, "new", None, Args::new(args)).map_err(as_lua_error)
        })?)?;
        mt.raw_set("__tostring", lua.create_function(|_, t: Table| -> R<String> { Ok(format!("class {}", table_class(&t).unwrap_or_default())) })?)?;
        t.set_metatable(Some(mt));
    }
    // method closures depend on (class path, member) only, so the handle
    // `__index` hands out shared functions instead of building one per
    // `obj:method()` call
    let method_cache = lua.create_table()?;
    let method_cache_key = lua.create_registry_value(method_cache)?;
    install_handle_metatable(lua, method_cache_key)?;
    install_root(lua)?;
    install_extras(lua, &*vm)?;
    Ok(())
}

/// `class.path` of a module table (stored in its metatable), or `__class` of a record.
fn table_class(t: &Table) -> Option<String> {
    let mt = t.metatable()?;
    if let Ok(Some(p)) = mt.raw_get::<Option<String>>("__path") {
        return Some(p);
    }
    mt.raw_get::<Option<String>>("__class").ok().flatten()
}

/// Is the table a class table (as opposed to an instance record)?
fn is_module_table(t: &Table) -> bool {
    t.metatable().and_then(|mt| mt.raw_get::<Option<String>>("__path").ok().flatten()).is_some()
}

/// Create a `WorldDesc`-style record: a table with its class in the metatable.
pub fn new_record(lua: &mlua::Lua, class: &str) -> R<Table> {
    let t = lua.create_table()?;
    let mt = lua.create_table()?;
    mt.raw_set("__class", class)?;
    mt.raw_set("__index", lua.create_function(|lua, (t, k): (Table, Value)| {
        let Some(k) = key_name(&k) else { return Ok(Value::Nil) };
        if let Ok(v) = t.raw_get::<Value>(k.as_str()) {
            if !matches!(v, Value::Nil) {
                return Ok(v);
            }
        }
        let class: String = table_class(&t).unwrap_or_default();
        resolve(lua, &class, &k, Some(Value::Table(t)), None).map_err(as_lua_error)
    })?)?;
    mt.raw_set("__newindex", lua.create_function(|_, (t, k, v): (Table, Value, Value)| {
        let Some(k) = key_name(&k) else { return t.raw_set(k, v) };
        t.raw_set(k, v)
    })?)?;
    mt.raw_set("__tostring", lua.create_function(|_, t: Table| -> R<String> { Ok(format!("{}: {:p}", table_class(&t).unwrap_or_default(), t.to_pointer() as *const u8)) })?)?;
    t.set_metatable(Some(mt));
    Ok(t)
}

fn ensure_table(lua: &mlua::Lua, path: &str) -> R<Table> {
    let mut cur = lua.globals();
    for part in path.split('.').filter(|p| !p.is_empty()) {
        let existing: Value = cur.raw_get(part)?;
        let next = match existing {
            Value::Table(t) => t,
            _ => {
                let t = lua.create_table()?;
                cur.raw_set(part, &t)?;
                t
            }
        };
        cur = next;
    }
    Ok(cur)
}

/// All engine handles are light userdata sharing one metatable; the handle's
/// class decides which members exist.
fn install_handle_metatable(lua: &mlua::Lua, method_cache: mlua::RegistryKey) -> R<()> {
    let mt = lua.create_table()?;
    mt.raw_set("__index", lua.create_function(move |lua, (ud, k): (LightUserData, Value)| {
        let Some(k) = key_name(&k) else { return Ok(Value::Nil) };
        let class = handle_class(lua, ud)?;
        let cache = lua.registry_value::<Table>(&method_cache).ok();
        resolve(lua, &class, &k, Some(Value::LightUserData(ud)), cache.as_ref()).map_err(|e| {
            if std::env::var_os("MW_ERRTRACE").is_some() {
                eprintln!("[__index] {class}.{k}: {e:?}");
            }
            as_lua_error(e)
        })
    })?)?;
    mt.raw_set("__newindex", lua.create_function(|lua, (ud, k, v): (LightUserData, Value, Value)| {
        let Some(k) = key_name(&k) else { return Ok(()) };
        let class = handle_class(lua, ud)?;
        var_set(lua, &class, &k, Some(Value::LightUserData(ud)), v).map_err(as_lua_error)
    })?)?;
    mt.raw_set("__tostring", lua.create_function(|lua, ud: LightUserData| -> R<String> {
        let class = handle_class(lua, ud)?;
        let h = ScriptVm::take_handle(&Value::LightUserData(ud)).unwrap_or(0);
        Ok(format!("{}: {:x}", class, h))
    })?)?;
    mt.raw_set("__eq", lua.create_function(|_, (a, b): (LightUserData, LightUserData)| Ok(a.0 == b.0))?)?;
    lua.set_type_metatable::<LightUserData>(Some(mt));
    Ok(())
}

fn handle_class(lua: &mlua::Lua, ud: LightUserData) -> R<String> {
    let h = ScriptVm::take_handle(&Value::LightUserData(ud)).unwrap_or(0);
    let cell = script_vm::engine_cell(lua)?;
    let class = cell.borrow().class_of(h).map(str::to_string);
    drop(cell);
    Ok(class.unwrap_or_default())
}

/// Root functions and constants of both catalogs.
fn install_root(lua: &mlua::Lua) -> R<()> {
    let g = lua.globals();
    for (name, value) in catalog::client::ROOT.consts.iter().chain(catalog::ui::ROOT.consts.iter()) {
        g.set(*name, number(*value))?;
    }
    let mut names: Vec<(&'static str, &'static BindingModule)> = Vec::new();
    for m in ALL_CLIENT.iter().chain(ALL_UI.iter()).filter(|m| m.path.is_empty()) {
        for (name, kind) in m.members() {
            if kind == MemberKind::Method {
                names.push((name, m));
            }
        }
    }
    for (name, m) in names {
        g.set(name, method_closure(lua, m, name)?)?;
    }
    Ok(())
}

fn number(v: f64) -> Value {
    if v.fract() == 0.0 && v.abs() < 9.0e15 {
        Value::Integer(v as i64)
    } else {
        Value::Number(v)
    }
}

/// Singleton globals and the Lua-only helpers of the original host.
fn install_extras(lua: &mlua::Lua, vm: &ScriptVm) -> R<()> {
    let cell = script_vm::engine_cell(lua)?;
    let handles: Vec<(String, u64)> = {
        let mut e = cell.borrow_mut();
        SINGLETONS
            .iter()
            .map(|(name, class)| {
                let h = match *class {
                    "World" => e.h_world,
                    "PlayerControl" => e.h_player,
                    "BackPack" => e.h_backpack,
                    other => e.alloc(other, Object::Class(other)),
                };
                (name.to_string(), h)
            })
            .collect()
    };
    for (name, h) in handles {
        vm.set_global_handle(&name, h)?;
    }
    // `xxtea` — the original kept its key inside the binary; that key is not
    // part of this rewrite, so only explicit-key calls can be served.
    let xxtea = lua.create_table()?;
    let enc = lua.create_function(|lua, args: MultiValue| -> R<Value> {
        let a = Args::new(args);
        let (data, key) = (a.str(0), a.str(1));
        if key.is_empty() {
            note_stub(lua, "xxtea", "encrypt");
            return Ok(Value::Nil);
        }
        Ok(Value::String(lua.create_string(crate::util::xxtea::encrypt(data.as_bytes(), key.as_bytes()))?))
    })?;
    let dec = lua.create_function(|lua, args: MultiValue| -> R<Value> {
        let a = Args::new(args);
        let (data, key) = (a.str(0), a.str(1));
        if key.is_empty() {
            note_stub(lua, "xxtea", "decrypt");
            return Ok(Value::Nil);
        }
        match crate::util::xxtea::decrypt(data.as_bytes(), key.as_bytes()) {
            Some(p) => Ok(Value::String(lua.create_string(p)?)),
            None => Ok(Value::Nil),
        }
    })?;
    xxtea.raw_set("encrypt", enc)?;
    xxtea.raw_set("decrypt", dec)?;
    for name in ["encrypt_zip", "decrypt_unzip"] {
        xxtea.raw_set(name, lua.create_function(move |lua, _args: MultiValue| -> R<Value> {
            note_stub(lua, "xxtea", name);
            Ok(Value::Nil)
        })?)?;
    }
    lua.globals().set("xxtea", xxtea)?;
    Ok(())
}

fn note_stub(lua: &mlua::Lua, module: &str, member: &str) {
    if let Ok(mut e) = script_vm::engine(lua) {
        e.stub(module, member, 0);
    }
}

// ---- member resolution -----------------------------------------------------

/// Resolve a member of `class` for `this` (object handle / record table / None).
pub fn resolve(lua: &mlua::Lua, class: &str, key: &str, this: Option<Value>, method_cache: Option<&Table>) -> R<Value> {
    if key.starts_with("__") {
        return Ok(Value::Nil);
    }
    // hot path: a method cached for (class, key) is one table read
    if let Some(f) = cached_method(lua, class, key, method_cache)? {
        return Ok(f);
    }
    if let Some(v) = module_override(lua, class, key) {
        return Ok(v);
    }
    let reg = Registry::get();
    let found = reg.lookup(class, key).or_else(|| {
        // every UI object also has the UITolua root functions (`SetText`, …)
        reg.lookup("(root)", key).filter(|_| !class.is_empty())
    });
    match found {
        Some((m, name, MemberKind::Method)) => {
            let f = method_closure(lua, m, name)?;
            if let Some(cache) = method_cache {
                cache_method(lua, class, key, cache, f.clone())?;
            }
            Ok(f)
        }
        Some((m, name, MemberKind::Const)) => {
            let v = m.consts.iter().chain(catalog::client::ROOT.consts.iter()).chain(catalog::ui::ROOT.consts.iter()).find(|(n, _)| *n == name).map(|(_, v)| *v).unwrap_or(0.0);
            Ok(number(v))
        }
        Some((_, name, MemberKind::Var)) => var_get(lua, class, name, this),
        // `tolua_array` members (`GameRuleDef.OptionID`) are indexed as
        // tables (0-based, like tolua). On a def row the original builds them
        // from numbered csv columns (`AchievementDef.FrontID[0..3]` ←
        // 前置ID1..4); without such columns the table is empty.
        Some((_, _, MemberKind::Array)) => {
            let t = lua.create_table()?;
            if let Some(arr) = def_row_array_of(lua, this.as_ref(), key) {
                for (i, v) in arr.into_iter().enumerate() {
                    t.raw_set(i as i64, v)?;
                }
            }
            Ok(Value::Table(t))
        }
        None => {
            // csv columns the catalog trace did not record (`BookSeriesDef.RewardNum`,
            // `TaskDef.RewardID`): a def row answers with the column of its table
            if let Some((table, id)) = def_row_of(lua, this.as_ref(), key) {
                let mut e = script_vm::engine(lua)?;
                return def_var(lua, &mut e, table, id, key);
            }
            // numbered columns `Key1..KeyN` are exposed as one array in the
            // original (`AchievementDef.FrontID[0]` is built from 前置ID1..4)
            if let Some(arr) = def_row_array_of(lua, this.as_ref(), key) {
                let t = lua.create_table()?;
                for (i, v) in arr.into_iter().enumerate() {
                    t.raw_set(i as i64 + 1, v)?;
                }
                return Ok(Value::Table(t));
            }
            Ok(Value::Nil)
        }
    }
}

/// Values of the numbered columns `Key1..KeyN` of a `*Def` row (at least one
/// must exist), exposed as an array member.
fn def_row_array_of(lua: &mlua::Lua, this: Option<&Value>, key: &str) -> Option<Vec<Value>> {
    let h = this.and_then(ScriptVm::take_handle)?;
    let cell = script_vm::engine_cell(lua).ok()?;
    let e = cell.borrow();
    let Some(Object::DefRow { table, id }) = e.object(h) else { return None };
    let t = e.defs.table(*table)?;
    let mut out = Vec::new();
    for n in 1.. {
        let col = format!("{key}{n}");
        if t.column(&col).is_none() {
            break;
        }
        let raw = t.get(*id, &col).trim().to_string();
        // empty cells mean 0 for the numeric arrays the scripts index
        // (`FrontID[0] > 0` must not compare nil)
        out.push(if raw.is_empty() {
            Value::Integer(0)
        } else {
            match raw.parse::<i64>() {
                Ok(v) => Value::Integer(v),
                Err(_) => match raw.parse::<f64>() {
                    Ok(v) => Value::Number(v),
                    Err(_) => Value::String(lua.create_string(&raw).ok()?),
                },
            }
        });
        if n > 64 {
            break;
        }
    }
    (out.len() > 0).then_some(out)
}

/// The csv table and row of a `*Def` object handle, when the table carries a
/// column named `like` — used for members the catalog trace missed.
fn def_row_of(lua: &mlua::Lua, this: Option<&Value>, key: &str) -> Option<(&'static str, i32)> {
    let h = this.and_then(ScriptVm::take_handle)?;
    let cell = script_vm::engine_cell(lua).ok()?;
    let e = cell.borrow();
    match e.object(h) {
        Some(Object::DefRow { table, id }) if e.defs.table(*table).is_some_and(|t| t.column(key).is_some()) => Some((*table, *id)),
        _ => None,
    }
}

/// Index key as a member name (numbers are stringified, anything else is
/// not a member).
fn key_name(k: &Value) -> Option<String> {
    match k {
        Value::String(s) => Some(s.to_string_lossy()),
        Value::Integer(_) | Value::Number(_) => Some(crate::ogre::script_vm::lua_tostring(k)),
        _ => None,
    }
}

/// Errors raised by bindings must be strings: scripts concatenate error
/// messages (`' init failed : ' .. msg`).
pub fn as_lua_error(e: mlua::Error) -> mlua::Error {
    match e {
        mlua::Error::RuntimeError(_) | mlua::Error::SyntaxError { .. } | mlua::Error::MemoryError(_) | mlua::Error::SafetyError(_) => e,
        mlua::Error::FromLuaConversionError { message: Some(m), .. } => mlua::Error::RuntimeError(format!("bad argument: {}", m)),
        other => mlua::Error::RuntimeError(other.to_string()),
    }
}

/// Classes whose module metatable carries Lua-defined members. The set is
/// consulted before any registry lookup: `obj:method()` resolves the member
/// through `__index` on every call, and a registry round trip per call was
/// the largest single cost of the script layer.
fn override_classes() -> &'static parking_lot::Mutex<std::collections::HashSet<String>> {
    static SET: std::sync::LazyLock<parking_lot::Mutex<std::collections::HashSet<String>>> = std::sync::LazyLock::new(|| parking_lot::Mutex::new(std::collections::HashSet::new()));
    &SET
}

/// Define a Lua-side member of a class (set on the metatable of its module
/// table, e.g. `LuaInterface.loadpackage`); it takes precedence over native
/// bindings.
pub fn set_module_override(lua: &mlua::Lua, class: &str, key: &str, value: impl IntoLua) -> R<()> {
    let modules: Table = lua.named_registry_value("__mw_modules")?;
    let mt: Table = modules.raw_get(class)?;
    mt.raw_set(key, value)?;
    override_classes().lock().insert(class.to_string());
    Ok(())
}

/// Lua-defined member of a class; see [`set_module_override`].
pub fn module_override(lua: &mlua::Lua, class: &str, key: &str) -> Option<Value> {
    if !override_classes().lock().contains(class) {
        return None;
    }
    let modules: Table = lua.named_registry_value("__mw_modules").ok()?;
    let mt: Table = modules.raw_get(class).ok()?;
    match mt.raw_get::<Value>(key) {
        Ok(v) if !matches!(v, Value::Nil) => Some(v),
        _ => None,
    }
}

/// (class, member) → slot in the shared method cache table.
fn method_slots() -> &'static parking_lot::Mutex<(std::collections::HashMap<String, u64>, u64)> {
    static SLOTS: std::sync::LazyLock<parking_lot::Mutex<(std::collections::HashMap<String, u64>, u64)>> = std::sync::LazyLock::new(|| parking_lot::Mutex::new((std::collections::HashMap::new(), 1)));
    &SLOTS
}

fn method_slot_key(class: &str, key: &str) -> String {
    format!("{class}\0{key}")
}

/// The shared closure of a native method, if it was cached before.
fn cached_method(_lua: &mlua::Lua, class: &str, key: &str, cache: Option<&Table>) -> R<Option<Value>> {
    let Some(cache) = cache else { return Ok(None) };
    let slot = method_slots().lock().0.get(&method_slot_key(class, key)).copied();
    match slot {
        Some(slot) => match cache.raw_get::<Value>(slot)? {
            Value::Function(f) => Ok(Some(Value::Function(f))),
            _ => Ok(None),
        },
        None => Ok(None),
    }
}

fn cache_method(_lua: &mlua::Lua, class: &str, key: &str, cache: &Table, f: Value) -> R<()> {
    let slot = {
        let mut slots = method_slots().lock();
        let next = slots.1;
        slots.1 += 1;
        *slots.0.entry(method_slot_key(class, key)).or_insert(next)
    };
    cache.raw_set(slot, f)
}

/// Closure for `Module.member` / `obj:member` (self is stripped when present).
fn method_closure(lua: &mlua::Lua, m: &'static BindingModule, name: &'static str) -> R<Value> {
    let path: &'static str = m.path;
    Ok(Value::Function(lua.create_function(move |lua, args: MultiValue| -> R<MultiValue> {
        let mut v: Vec<Value> = args.into_iter().collect();
        let mut this: Option<Value> = None;
        if let Some(first) = v.first().cloned() {
            match first {
                Value::LightUserData(_) => {
                    this = Some(first);
                    v.remove(0);
                }
                Value::Table(ref t) => {
                    v.remove(0);
                    // colon call on a class table passes the class, not an object
                    if !is_module_table(t) {
                        this = Some(first);
                    }
                }
                _ => {}
            }
        }
        dispatch(lua, path, name, this, Args::new(MultiValue::from_vec(v))).map_err(|e| {
            if std::env::var_os("MW_ERRTRACE").is_some() {
                eprintln!("[call] {path}.{name}: {e:?}");
            }
            as_lua_error(e)
        })
    })?))
}

fn profile_histogram() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("MW_PROFILE").is_some())
}

/// Execute one native call: constructors, hand-written impls, then the stub.
pub fn dispatch(lua: &mlua::Lua, module: &str, member: &str, this: Option<Value>, args: Args) -> R<MultiValue> {
    let mut e = script_vm::engine(lua).map_err(|err| mlua::Error::RuntimeError(format!("engine borrow: {}", err)))?;
    e.stats.impl_calls += 1;
    // per-member histogram for `MW_PROFILE` (a hot loop inside a script's
    // OnUpdate shows up here as one member with a huge count)
    if profile_histogram() {
        *e.impl_counts.entry((module.to_string(), member.to_string())).or_insert(0) += 1;
    }
    let outcome = call_native(lua, &mut e, module, member, this.as_ref(), &args);
    let globals = std::mem::take(&mut e.lua_globals);
    if let Err(err) = &outcome {
        e.log().error("native", format!("{}.{}: {}", module, member, err));
    }
    drop(e);
    for (name, v) in globals {
        if let Ok(val) = event_to_value(lua, &v) {
            let _ = lua.globals().set(name.as_str(), val);
        }
    }
    match outcome {
        Ok(Some(values)) => Ok(ret(values)),
        Ok(None) => Ok(ret(vec![])),
        Err(err) => Err(err),
    }
}

fn call_native(lua: &mlua::Lua, e: &mut Engine, module: &str, member: &str, this: Option<&Value>, args: &Args) -> std::result::Result<Option<Vec<Value>>, mlua::Error> {
    if member == "new" || member == "new_local" {
        if let Some(obj) = construct_object(e, module, args) {
            let class: &'static str = Registry::get().class_named(module).unwrap_or_else(|| Box::leak(module.to_string().into_boxed_str()));
            let h = e.alloc(class, obj);
            return Ok(Some(vec![values::handle_value(lua, h)?]));
        }
        if !Registry::is_record_class(module) {
            e.stub(module, member, args.len());
            return Ok(None);
        }
        return Ok(Some(vec![Value::Table(new_record(lua, module)?)]));
    }
    let mut outcome = game_impls::call(lua, e, module, member, this, args);
    if outcome.is_ok_and_none() {
        outcome = system_impls::call(lua, e, module, member, this, args);
    }
    if outcome.is_ok_and_none() {
        outcome = ui_impls::call(lua, e, module, member, this, args);
    }
    if outcome.is_ok_and_none() {
        outcome = more_impls::call(lua, e, module, member, this, args);
    }
    if outcome.is_ok_and_none() {
        e.stub(module, member, args.len());
    }
    outcome
}

trait OkAndNone {
    fn is_ok_and_none(&self) -> bool;
}
impl<T> OkAndNone for std::result::Result<Option<T>, mlua::Error> {
    fn is_ok_and_none(&self) -> bool {
        matches!(self, Ok(None))
    }
}

/// Value-object constructors (`Ogre::Vector3.new`, `ScriptIntArray.new`, …).
fn construct_object(e: &mut Engine, class: &str, args: &Args) -> Option<Object> {
    match class {
        "Ogre::Vector3" => Some(Object::Vec3(crate::ogre::math::Vec3::new(args.f32(0), args.f32(1), args.f32(2)))),
        "Ogre::ColourValue" | "LuaColorRGBA" => Some(Object::Colour(values::colour_arg(args, 0))),
        "ScriptIntArray" => Some(Object::IntArray(Vec::new())),
        "tagRect_ToLua" => Some(Object::Rect { left: 0.0, top: 0.0, right: 0.0, bottom: 0.0 }),
        "CameraNodeLua" => {
            let idx = e.record.camera_nodes.len();
            e.record.camera_nodes.push(crate::game::camera::CameraNode::default());
            Some(Object::CameraNode(idx))
        }
        "BackPackGrid" => Some(Object::Class("BackPackGrid")),
        "WorldContainer" | "BaseContainer" | "PackContainer" | "ClientWorldContainer" => {
            let x = e.world.chunk_proper_spawn_pos(0, 0, &e.defs);
            Some(Object::Container(x))
        }
        "ClientActor" | "ActorLiving" | "ClientMob" => {
            let def = args.i32(0);
            let pos = crate::ogre::math::block_center(e.world.chunk_proper_spawn_pos(0, 0, &e.defs));
            let id = e.actors.spawn_monster(def, &format!("actor {}", def), pos, &e.defs);
            Some(Object::Actor(id))
        }
        _ => None,
    }
}

// ---- properties -----------------------------------------------------------

/// Property read (`obj.Name`): def rows, engine objects, records.
pub fn var_get(lua: &mlua::Lua, class: &str, member: &str, this: Option<Value>) -> R<Value> {
    let mut e = script_vm::engine(lua)?;
    let this_ref = this.as_ref();
    if let Some(h) = this_ref.and_then(ScriptVm::take_handle) {
        if let Some(Object::DefRow { table, id }) = e.object(h).cloned() {
            return def_var(lua, &mut e, table, id, member);
        }
    }
    let mut outcome = game_impls::var_get(lua, &mut e, class, member, this_ref);
    if outcome.is_ok_and_none() {
        outcome = system_impls::var_get(lua, &mut e, class, member, this_ref);
    }
    if outcome.is_ok_and_none() {
        outcome = ui_impls::var_get(lua, &mut e, class, member, this_ref);
    }
    if outcome.is_ok_and_none() {
        outcome = more_impls::var_get(lua, &mut e, class, member, this_ref);
    }
    match outcome {
        Ok(Some(v)) => Ok(v),
        Ok(None) => {
            e.stub(class, member, 0);
            Ok(Value::Nil)
        }
        Err(err) => Err(err),
    }
}

/// Property write (`obj.Name = v`).
pub fn var_set(lua: &mlua::Lua, class: &str, member: &str, this: Option<Value>, value: Value) -> R<()> {
    let mut e = script_vm::engine(lua)?;
    let this_ref = this.as_ref();
    if let Some(h) = this_ref.and_then(ScriptVm::take_handle) {
        if let Some(Object::DefRow { .. }) = e.object(h) {
            // csvdef rows are read-only
            e.stub(class, member, 1);
            return Ok(());
        }
    }
    let mut outcome = game_impls::var_set(lua, &mut e, class, member, this_ref, &value);
    if !outcome {
        outcome = system_impls::var_set(lua, &mut e, class, member, this_ref, &value);
    }
    if !outcome {
        outcome = ui_impls::var_set(lua, &mut e, class, member, this_ref, &value);
    }
    if !outcome {
        e.stub(class, member, 1);
    }
    Ok(())
}

/// A column of a `csvdef` row (numbers as numbers, booleans as booleans).
pub fn def_var(lua: &mlua::Lua, e: &mut Engine, table: &'static str, id: i32, column: &str) -> R<Value> {
    let Some(t) = e.defs.table(table) else { return Ok(Value::Nil) };
    // numeric flags the 0.5x scripts read but the shipped (pre-hot-update)
    // csv does not carry yet: the native struct member is 0
    const LATE_NUMERIC_COLUMNS: &[(&str, &str)] = &[
        ("roleskindef", "ChangeType"),
        // item rows: members the original computed natively (flags, copies)
        ("itemdef", "CoolDown"),
        ("itemdef", "CopyID"),
        ("itemdef", "Crc"),
        ("itemdef", "ForeignId2Key"),
        ("itemdef", "IsDefFood"),
        ("itemdef", "IsDefGun"),
        ("itemdef", "IsDefProjectile"),
        ("itemdef", "IsDefTool"),
        ("itemdef", "SkillID"),
    ];
    if t.column(column).is_none() && LATE_NUMERIC_COLUMNS.contains(&(table, column)) {
        return Ok(Value::Integer(0));
    }
    let raw = t.get(id, column).trim().to_string();
    let value = if raw.is_empty() {
        // an empty cell of a numeric column is 0 (the native rows were
        // plain C members); an empty text cell stays nil
        if t.column_is_numeric(column) {
            Value::Integer(0)
        } else {
            Value::Nil
        }
    } else if let Ok(n) = raw.parse::<i64>() {
        Value::Integer(n)
    } else if let Ok(f) = raw.parse::<f64>() {
        Value::Number(f)
    } else if raw.eq_ignore_ascii_case("true") {
        Value::Boolean(true)
    } else if raw.eq_ignore_ascii_case("false") {
        Value::Boolean(false)
    } else {
        Value::String(lua.create_string(raw.as_bytes())?)
    };
    Ok(value)
}

#[cfg(test)]
mod probe {
    //! Coverage probe of the binding layer: calls every catalog member once
    //! on a throwaway engine and lists the ones that fall through to
    //! `Engine::stub`. `cargo test --release --lib probe -- --ignored --nocapture`
    use super::*;
    use crate::ogre::engine::{Engine, Object};
    use crate::ogre::script_vm::{EngineCell, ScriptVm};
    #[test]
    #[ignore]
    fn list_unimplemented_members() {
        use crate::game::ui::RegionKind;
        let assets = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let data = std::env::temp_dir().join(format!("mw-probe-{}", std::process::id()));
        let cell: EngineCell = std::rc::Rc::new(std::cell::RefCell::new(Engine::new(&assets, &data, true, true)));
        let mut vm = ScriptVm::new().unwrap();
        install(&mut vm, cell.clone()).unwrap();
        let lua = &vm.lua;
        let mut e = cell.borrow_mut();
        let reg = Registry::get();
        let mut classes: Vec<&'static str> = reg.modules.keys().copied().collect();
        classes.sort();
        let empty = Args::new(MultiValue::new());
        let mut missing: Vec<String> = Vec::new();
        let mut total = 0usize;
        for class in classes {
            if class == "(root)" {
                continue;
            }
            // frame kinds are probed on a frame of that kind, the other
            // frame-derived classes on a plain frame, regions on a region
            // handle, data classes (`WorldDesc`, `BuddyInfo`, …) on a record
            // table — the dispatcher needs the matching handle type
            let this: Value = match class {
                "World" => handle_value(lua, e.h_world).unwrap(),
                "PlayerControl" => handle_value(lua, e.h_player).unwrap(),
                "BackPack" => handle_value(lua, e.h_backpack).unwrap(),
                "Ogre::Vector3" => handle_value(lua, e.alloc(class, Object::Vec3(crate::ogre::math::Vec3::new(0.0, 0.0, 0.0)))).unwrap(),
                "Ogre::ColourValue" | "LuaColorRGBA" => handle_value(lua, e.alloc(class, Object::Colour(crate::ogre::math::Color::WHITE))).unwrap(),
                "ScriptIntArray" => handle_value(lua, e.alloc(class, Object::IntArray(Vec::new()))).unwrap(),
                "FontString" | "Texture" => {
                    let owner = e.ui.create_frame("Frame", "ProbeOwner", None, 10.0, 10.0, 0.0, 0.0);
                    let kind = if class == "Texture" { RegionKind::Texture(Default::default()) } else { RegionKind::FontString(Default::default()) };
                    let r = e.ui.create_region(owner, "probe", kind);
                    handle_value(lua, Engine::region_handle(r)).unwrap()
                }
                "HollowShade" | "DrawLineFrame" | "DoubleSlider" | "SlidingScaleFrame" | "RichText" | "CustomView" | "ModelView" | "FontInstance" | "ModelAngle" => {
                    let f = e.ui.create_frame("Frame", "Probe", None, 10.0, 10.0, 0.0, 0.0);
                    handle_value(lua, Engine::frame_handle(f)).unwrap()
                }
                _ if Engine::UI_FRAME_KINDS.contains(&class) => {
                    let f = e.ui.create_frame(class, "Probe", None, 10.0, 10.0, 0.0, 0.0);
                    handle_value(lua, Engine::frame_handle(f)).unwrap()
                }
                "LayoutFrame" | "UIObject" | "ListBox" | "IconBar" | "LineFrame" | "LineShape" => {
                    let f = e.ui.create_frame("Frame", "Probe", None, 10.0, 10.0, 0.0, 0.0);
                    handle_value(lua, Engine::frame_handle(f)).unwrap()
                }
                // actor classes are probed on a real spawned actor
                _ if matches!(class, "ClientMob" | "ActorLiving" | "ClientActor" | "ActorAttrib" | "LivingAttrib" | "MobAttrib" | "PlayerAttrib" | "ActorHorse" | "ActorGiant" | "ActorHalfGiant" | "ActorBoss" | "ActorBuff" | "ActorContainerMob" | "ActorLocoMotion" | "ActorTrader" | "ActorVision" | "ClientPlayer" | "ActorBall" | "ActorBoat" | "ActorRocket" | "ActorTrainCar" | "ActorRiverLantern") => {
                    let eng = &mut *e;
                    let pos = crate::ogre::math::block_center(eng.world.chunk_proper_spawn_pos(0, 0, &eng.defs));
                    let id = eng.actors.spawn_monster(1000, "probe", pos, &eng.defs);
                    handle_value(lua, eng.alloc(class, Object::Actor(id))).unwrap()
                }
                _ if Registry::is_record_class(class) => Value::Table(new_record(lua, class).unwrap()),
                "BackPackGrid" => handle_value(lua, e.alloc(class, Object::Grid(0))).unwrap(),
                "WorldStorageBox" | "WorldContainer" | "ClientWorldContainer" | "BaseContainer" | "PackContainer" | "WorldStorageBoxPassword" => handle_value(lua, e.alloc(class, Object::Container(crate::ogre::math::IVec3::new(0, 0, 0)))).unwrap(),
                "LuaWebSocket" => handle_value(lua, e.alloc(class, Object::WebSocket(0))).unwrap(),
                _ => handle_value(lua, e.alloc(class, Object::Class(class))).unwrap(),
            };
            for m in reg.modules[class].iter() {
                for (name, kind) in m.members() {
                    if name == "new" || name == "new_local" {
                        continue;
                    }
                    total += 1;
                    let before = e.stub_counts.len();
                    let owner = reg.lookup(class, name).map(|(m, _, _)| m.path).unwrap_or(class);
                    let key = (owner.to_string(), name.to_string());
                    let had = e.stub_counts.get(&key).copied();
                    let r = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| match kind {
                        MemberKind::Method => call_native(lua, &mut *e, owner, name, Some(&this), &empty).map(|_| ()),
                        MemberKind::Var => var_get(lua, owner, name, Some(this.clone())).map(|_| ()),
                        _ => Ok(()),
                    }));
                    let hit = match kind {
                        MemberKind::Method | MemberKind::Var => e.stub_counts.get(&key).copied().unwrap_or(0) > had.unwrap_or(0) || (e.stub_counts.len() > before && e.stub_counts.contains_key(&key) && had.is_none()),
                        _ => false,
                    };
                    if hit || r.is_err() {
                        let why = if hit { "" } else { " (error)" };
                        missing.push(format!("{}.{}{}", class, name, why));
                    }
                }
            }
        }
        // root functions
        for m in ALL_CLIENT.iter().chain(ALL_UI.iter()).filter(|m| m.path.is_empty()) {
            for (name, kind) in m.members() {
                if kind == MemberKind::Method {
                    total += 1;
                    let key = ("".to_string(), name.to_string());
                    let had = e.stub_counts.get(&key).copied();
                    let r = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| call_native(lua, &mut *e, "", name, None, &empty).map(|_| ())));
                    let hit = e.stub_counts.get(&key).copied().unwrap_or(0) > had.unwrap_or(0);
                    if hit || r.is_err() {
                        missing.push(format!("(root).{}{}", name, if hit { "" } else { " (error)" }));
                    }
                }
            }
        }
        println!("PROBE total={} missing={}", total, missing.len());
        for m in &missing {
            println!("PROBE-MISSING {}", m);
        }
        let _ = std::fs::remove_dir_all(&data);
    }
}
