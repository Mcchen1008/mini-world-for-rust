//! `Ogre::ScriptVM` — the Lua engine host.
//!
//! The original client embeds a modified Lua 5.1 ("Lua 5.1+rvm"). This port
//! embeds **LuaJIT 2.1** through `mlua`, which has the Lua 5.1 language and
//! standard-library semantics the scripts rely on:
//!
//! * integer-valued numbers concatenate as `7680`, not `7680.0`
//! * `bit` library, `unpack`, `loadstring`, `setfenv`, `newproxy`, `module`
//! * `getglobal` / `setglobal` (Lua 5.0 API kept by the original VM) are
//!   provided by the host
//!
//! Boot sequence driven by the engine:
//!
//! ```text
//! luascript/script.toc      → every listed file is executed (init.lua first)
//! __init__(sec, msec)       → once, after script.toc is loaded
//! ui/mobile/game_start.toc  → UI scripts and layouts
//! __tick__(sec, msec)       → every frame, then UpdateAntiAddiction()
//! __event__(eid, ...)       → game events;  __work__(name, f, ...) → UI handlers
//! __notify__(...)           → threadpool wake-ups
//! ```
//!
//! Safety rule for the whole engine: **never hold the `Engine` borrow while
//! running Lua**, because every native binding needs `&mut Engine`. The
//! `ScriptVm` therefore lives in its own `Rc<RefCell<_>>` next to the engine
//! cell, and [`engine`] refuses to re-enter.

use std::cell::{Cell, RefCell, RefMut};
use std::rc::Rc;

use mlua::{Chunk, Function, LightUserData, Lua, LuaOptions, MultiValue, StdLib, Table, Value};
use parking_lot::Mutex as PMutex;


/// Maximum Lua instructions a single engine → Lua call may execute before it
/// is aborted (prevents an infinite loop in a script from freezing the game).
pub const DEFAULT_INSTRUCTION_BUDGET: u64 = 20_000_000_000;
pub const DEFAULT_MEMORY_MB: usize = 1024;
const HOOK_STEP: u64 = 1_000_000;

#[derive(Clone, Debug, Default)]
pub struct ScriptStats {
    pub packages_loaded: u32,
    pub files_executed: u32,
    pub calls: u64,
    pub errors: u64,
    pub instruction_aborts: u64,
}

/// A call requested by a binding while it held the engine; the frame loop
/// executes it once the borrow is released.
#[derive(Clone, Debug)]
pub struct PendingCall {
    pub name: String,
    pub args: Vec<PendingValue>,
}

/// Values that can cross the borrow boundary.
#[derive(Clone, Debug)]
pub enum PendingValue {
    Nil,
    Bool(bool),
    Int(i64),
    Num(f64),
    Str(String),
    Handle(u64),
}

pub struct ScriptVm {
    pub lua: Lua,
    /// Compiled UI handler bodies, kept alive in the registry.
    pub ui_scripts: Vec<mlua::RegistryKey>,
    stats: ScriptStats,
    budget: Rc<Cell<(u64 /*limit*/, u64 /*used*/)>>,
    aborts: Rc<Cell<u64>>,
    pub loaded_tocs: Vec<String>,
    pub last_error: String,
    errors: Vec<String>,
    /// Every error message with its count (the recent list is capped).
    error_counts: std::collections::HashMap<String, usize>,
    pub pending_calls: Rc<PMutex<Vec<PendingCall>>>,
    /// Compiled UI handlers by (frame, handler name).
    handler_cache: std::collections::HashMap<(u32, String), (u64, Function)>,
    /// Lua files already executed (normalised asset paths). The shipped
    /// scripts repeat the same file across toc lists and UI XMLs, and the
    /// runtime dynamic loader re-parses whole XMLs when a script looks up a
    /// control the base pack does not ship (`GetUIFrame` → `parseUIInXml`);
    /// executing their `<Script>` chunks a second time would rebuild the
    /// MVC classes and reset singletons (`ShopConfig`, `ShopInterface`, …),
    /// so every file runs exactly once.
    executed_scripts: std::collections::HashSet<String>,
}

/// `LuaInterface.loadpackage` path rule: a bare name lives in `luascript/`.
fn load_package_path(name_or_path: &str) -> String {
    if name_or_path.contains('/') || name_or_path.ends_with(".lua") {
        crate::util::text::normalize_path(name_or_path)
    } else {
        format!("luascript/{}.lua", name_or_path)
    }
}

/// Keep scripts from loading native code: `package.loadlib` is replaced by
/// an erroring stub and the C path is emptied.
fn disable_native_loaders(lua: &Lua) -> mlua::Result<()> {
    let package: Table = lua.globals().get("package")?;
    let stub = lua.create_function(|_, (): ()| -> mlua::Result<()> { Err(mlua::Error::SafetyError("package.loadlib is disabled in the MiniWorld engine".into())) })?;
    package.set("loadlib", stub)?;
    package.set("cpath", "")?;
    Ok(())
}

/// Switch the JIT compiler off for the whole state and flush compiled traces.
fn disable_jit(lua: &Lua) -> mlua::Result<()> {
    let jit: Table = lua.globals().get("jit")?;
    let off: Function = jit.get("off")?;
    off.call::<()>(())
}

impl ScriptVm {
    pub fn new() -> mlua::Result<ScriptVm> {
        // The game's scripts use `debug.getinfo` / `debug.traceback`, so the
        // state needs the debug library, which mlua's safe mode refuses, and
        // the shipped debugger does `require("ffi")` on the original's
        // LuaJIT (built with FFI): the normal-mode boot fails without it.
        // The scripts are the ones shipped with the game (no third-party
        // code); the `package` C loader stays disabled below.
        let libs = StdLib::ALL_SAFE | StdLib::DEBUG | StdLib::JIT | StdLib::FFI;
        let lua = unsafe { Lua::unsafe_new_with(libs, LuaOptions::default()) };
        disable_native_loaders(&lua)?;
        // Count hooks are not called from JIT-compiled traces, so the watchdog
        // needs the interpreter: the JIT compiler is off unless
        // MINIWORLD_LUA_JIT=1 (then no instruction budget is enforced).
        if std::env::var_os("MINIWORLD_LUA_JIT").is_none() {
            let _ = disable_jit(&lua);
        }
        lua.set_memory_limit(DEFAULT_MEMORY_MB * 1024 * 1024)?;
        let _ = lua.gc_inc(120, 200, 1000); // incremental GC tuned for frame pacing
        let budget = Rc::new(Cell::new((DEFAULT_INSTRUCTION_BUDGET, 0u64)));
        let hook_budget = budget.clone();
        let aborts = Rc::new(Cell::new(0u64));
        let hook_aborts = aborts.clone();
        lua.set_hook(mlua::HookTriggers::new().every_nth_instruction(HOOK_STEP as u32), move |lua, debug| {
            let (limit, mut used) = hook_budget.get();
            used += HOOK_STEP;
            hook_budget.set((limit, used));
            if limit > 0 && used > limit {
                hook_aborts.set(hook_aborts.get() + 1);
                let at = format!("{}:{}", debug.source().short_src.unwrap_or_default(), debug.curr_line());
                let msg = format!("script instruction budget exceeded ({} instructions) at {}", limit, at);
                let _ = lua.globals().set("__mw_budget_error", msg.clone());
                return Err(mlua::Error::RuntimeError(msg));
            }
            Ok(mlua::VmState::Continue)
        });
        Ok(ScriptVm {
            lua,
            ui_scripts: Vec::new(),
            stats: ScriptStats::default(),
            budget,
            aborts,
            loaded_tocs: Vec::new(),
            last_error: String::new(),
            errors: Vec::new(),
            error_counts: std::collections::HashMap::new(),
            pending_calls: Rc::new(PMutex::new(Vec::new())),
            handler_cache: std::collections::HashMap::new(),
            executed_scripts: std::collections::HashSet::new(),
        })
    }

    pub fn stats(&self) -> &ScriptStats {
        &self.stats
    }
    pub fn instruction_aborts(&self) -> u64 {
        self.stats.instruction_aborts
    }
    pub fn recent_errors(&self, n: usize) -> Vec<String> {
        self.errors.iter().rev().take(n).cloned().collect()
    }
    /// Distinct error messages with their counts, most frequent first
    /// (the traceback lines that follow a message are not part of the key).
    pub fn error_histogram(&self, n: usize) -> Vec<(usize, String)> {
        let mut v: Vec<(usize, String)> = self.error_counts.iter().map(|(k, c)| (*c, k.clone())).collect();
        v.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.cmp(&b.1)));
        v.truncate(n);
        v
    }
    pub fn set_instruction_budget(&mut self, budget: u64) {
        self.budget.set((budget, 0));
    }
    pub fn memory_kb(&self) -> i64 {
        self.lua.used_memory() as i64 / 1024
    }

    pub(crate) fn record_error(&mut self, msg: String) {
        self.stats.errors += 1;
        self.last_error = msg.clone();
        *self.error_counts.entry(msg.lines().next().unwrap_or("").trim().to_string()).or_insert(0) += 1;
        if self.errors.len() < 200 {
            self.errors.push(msg);
        }
    }

    pub fn push_error(&mut self, msg: String) {
        self.record_error(msg);
    }

    // ---- globals ----------------------------------------------------------
    pub fn get_global<V: mlua::FromLua>(&self, name: &str) -> Option<V> {
        self.lua.globals().get::<Value>(name).ok().and_then(|v| V::from_lua(v, &self.lua).ok())
    }
    pub fn has_global(&self, name: &str) -> bool {
        !matches!(self.lua.globals().get::<Value>(name), Ok(Value::Nil) | Err(_))
    }
    pub fn set_global(&self, name: &str, value: impl mlua::IntoLua) -> mlua::Result<()> {
        self.lua.globals().set(name, value)
    }
    pub fn global_table(&self, name: &str) -> Option<Table> {
        self.lua.globals().get::<Table>(name).ok()
    }

    /// Push an engine handle (see `lua_bindings::handle`) to Lua.
    pub fn handle_value(&self, handle: u64) -> mlua::Result<Value> {
        Ok(Value::LightUserData(mlua::LightUserData(std::ptr::without_provenance_mut::<std::ffi::c_void>(handle as usize))))
    }

    pub fn set_global_handle(&self, name: &str, handle: u64) -> mlua::Result<()> {
        self.lua.globals().set(name, self.handle_value(handle)?)
    }

    /// Set the "event environment" used by UI handlers: `this` (the frame),
    /// `arg1..arg4` and `event`.
    pub fn set_event_globals(&self, this: Option<u64>, args: &[Value]) -> mlua::Result<()> {
        let g = self.lua.globals();
        g.set("this", match this {
            Some(h) => self.handle_value(h)?,
            None => Value::Nil,
        })?;
        for i in 0..4 {
            g.set(format!("arg{}", i + 1), args.get(i).cloned().unwrap_or(Value::Nil))?;
        }
        g.set("event", args.first().cloned().unwrap_or(Value::Nil))
    }

    pub fn take_handle(v: &Value) -> Option<u64> {
        match v {
            Value::LightUserData(LightUserData(p)) => Some(*p as usize as u64),
            _ => None,
        }
    }

    // ---- calling ----------------------------------------------------------
    fn call_core(&mut self, f: Function, args: MultiValue, name: &str) -> mlua::Result<MultiValue> {
        self.stats.calls += 1;
        let prev = self.budget.get();
        self.budget.set((prev.0, 0));
        let res = f.call::<MultiValue>(args);
        self.budget.set(prev);
        match res {
            Ok(v) => Ok(v),
            Err(e) => {
                self.stats.instruction_aborts = self.aborts.get();
                let msg = format!("{}: {}", name, Self::format_error(&self.lua, e));
                self.record_error(msg.clone());
                Err(mlua::Error::RuntimeError(msg))
            }
        }
    }

    /// One-line message plus a Lua traceback for runtime errors.
    fn format_error(_lua: &Lua, e: mlua::Error) -> String {
        match e {
            // keep the top of the traceback so the failing line is visible
            mlua::Error::RuntimeError(msg) => {
                let lines: Vec<&str> = msg.lines().take(6).collect();
                lines.join("\n    ")
            }
            mlua::Error::SyntaxError { message, .. } => format!("syntax error: {}", message.trim_end_matches('\n')),
            mlua::Error::MemoryError(m) => format!("memory error: {}", m),
            other => format!("{:?}", other),
        }
    }

    fn traceback(&self) -> String {
        self.lua.load("return debug.traceback('', 2)").eval::<String>().unwrap_or_default()
    }

    /// Call a global function; Err if it is missing or raises.
    pub fn call_global(&mut self, name: &str, args: MultiValue) -> mlua::Result<MultiValue> {
        let f: Function = self.lua.globals().get(name).map_err(|_| mlua::Error::RuntimeError(format!("global '{}' is not set", name)))?;
        self.call_core(f, args, name)
    }

    /// Call a global function if it exists and is callable.
    pub fn call_global_if_present(&mut self, name: &str, args: MultiValue) -> Option<MultiValue> {
        match self.lua.globals().get::<Value>(name) {
            Ok(Value::Function(f)) => self.call_core(f, args, name).ok(),
            _ => None,
        }
    }

    pub fn call_function(&mut self, f: Function, name: &str, args: MultiValue) -> mlua::Result<MultiValue> {
        self.call_core(f, args, name)
    }

    /// Run a Lua chunk; Err on syntax/runtime error.
    pub fn exec(&mut self, code: &str, name: &str) -> mlua::Result<MultiValue> {
        let f = self.lua.load(code).set_name(name).into_function().map_err(|e| {
            let msg = format!("{}: {}", name, Self::format_error(&self.lua, e));
            self.record_error(msg.clone());
            mlua::Error::RuntimeError(msg)
        })?;
        self.call_core(f, MultiValue::new(), name)
    }

    pub fn eval<T: mlua::FromLua>(&mut self, code: &str) -> mlua::Result<T> {
        let mut v = self.exec(code, "=(eval)")?;
        let first = v.pop_front().unwrap_or(Value::Nil);
        T::from_lua(first, &self.lua)
    }

    pub fn with_traceback(&mut self, msg: &str) -> String {
        let tb = self.traceback();
        if tb.is_empty() {
            msg.to_string()
        } else {
            format!("{}\n{}", msg, tb)
        }
    }

    // ---- loading ----------------------------------------------------------
    /// `LuaInterface:loadpackage(name_or_path)`: executes `luascript/<name>.lua`
    /// (or the given relative path), stores the returned value in
    /// `gPackages[<basename>]` and returns it.
    /// Read `name_or_path` through `read`, run it and keep the result in
    /// `gPackages`. `read` must not borrow the engine while the chunk runs
    /// (the chunk itself may load more files through the engine).
    pub fn load_package(&mut self, read: impl FnOnce(&str) -> Option<Vec<u8>>, name_or_path: &str) -> mlua::Result<bool> {
        let path = load_package_path(name_or_path);
        // every Lua file executes exactly once (see `executed_scripts`)
        if self.executed_scripts.contains(&path) {
            return Ok(false);
        }
        let Some(bytes) = read(&path) else {
            let msg = format!("loadpackage: file not found: {}", path);
            self.record_error(msg.clone());
            return Err(mlua::Error::RuntimeError(msg));
        };
        let base = crate::util::text::file_stem(&path).to_string();
        self.executed_scripts.insert(path.clone());
        let chunk: Chunk = self.lua.load(&bytes);
        let f = chunk.set_name(path.as_str()).into_function().map_err(|e| {
            let msg = format!("{}: {}", path, Self::format_error(&self.lua, e));
            self.record_error(msg.clone());
            mlua::Error::RuntimeError(msg)
        })?;
        self.stats.packages_loaded += 1;
        let ret = self.call_core(f, MultiValue::new(), &path)?;
        let ret = ret.into_iter().next().unwrap_or(Value::Nil);
        if self.has_global("gPackages") {
            let pk: Table = self.lua.globals().get("gPackages")?;
            pk.raw_set(base.as_str(), ret.clone())?;
            let loaded: Table = self.lua.globals().get::<Table>("package")?.get("loaded")?;
            let _ = loaded.raw_set(base.as_str(), ret.clone());
        }
        self.stats.files_executed += 1;
        Ok(!matches!(ret, Value::Nil))
    }

    /// Execute every entry of a `.toc` file; `xml` handles `.xml` entries.
    /// Entries are asset-root relative paths, `#` starts a comment. `read`
    /// must not borrow the engine while a chunk runs (chunks may load more
    /// files through the engine).
    pub fn load_toc<F, R>(&mut self, mut read: R, toc: &str, mut xml: F) -> mlua::Result<usize>
    where
        F: FnMut(&str) -> mlua::Result<()>,
        R: FnMut(&str) -> Option<Vec<u8>>,
    {
        let Some(bytes) = read(toc) else {
            let msg = format!("toc not found: {}", toc);
            self.record_error(msg.clone());
            return Err(mlua::Error::RuntimeError(msg));
        };
        self.loaded_tocs.push(toc.to_string());
        let text = crate::util::text::decode_text(&bytes);
        let mut count = 0;
        for raw in text.lines() {
            let line = raw.trim().trim_start_matches('\u{feff}');
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            let path = line.to_string();
            let res = match crate::util::text::extension(&path).to_ascii_lowercase().as_str() {
                "lua" => self.load_package(|p| read(p), &path).map(|_| ()),
                "xml" => xml(&path),
                other => {
                    let msg = format!("toc: unsupported entry type '{}' ({})", other, path);
                    self.record_error(msg.clone());
                    Err(mlua::Error::RuntimeError(msg))
                }
            };
            match res {
                Ok(()) => count += 1,
                Err(e) => return Err(e),
            }
        }
        Ok(count)
    }

    /// Compile an inline UI handler body (`LoadingFrame_OnLoad();`).
    pub fn compile_ui_script(&mut self, code: &str) -> mlua::Result<usize> {
        let f = self.lua.load(code).set_name("ui-handler").into_function()?;
        let key = self.lua.create_registry_value(f)?;
        self.ui_scripts.push(key);
        Ok(self.ui_scripts.len() - 1)
    }

    pub fn ui_script(&self, idx: usize) -> Option<Function> {
        self.ui_scripts.get(idx).and_then(|k| self.lua.registry_value::<Function>(k).ok())
    }

    pub fn ui_scripts_len(&self) -> usize {
        self.ui_scripts.len()
    }

    // ---- pending calls ----------------------------------------------------
    pub fn queue_call(&self, name: &str, args: Vec<PendingValue>) {
        self.pending_calls.lock().push(PendingCall { name: name.to_string(), args });
    }
    /// A second handle on the queue for the engine side.
    pub fn queue_handle(&self) -> Rc<PMutex<Vec<PendingCall>>> {
        Rc::clone(&self.pending_calls)
    }
    pub fn pending_len(&self) -> usize {
        self.pending_calls.lock().len()
    }
    /// Execute queued calls (engine must not be borrowed).
    pub fn run_pending(&mut self) {
        let calls: Vec<PendingCall> = std::mem::take(&mut *self.pending_calls.lock());
        for c in calls {
            let mut args = Vec::with_capacity(c.args.len());
            for a in &c.args {
                match a {
                    PendingValue::Handle(h) => args.push(self.handle_value(*h).unwrap_or(Value::Nil)),
                    other => args.push(pending_to_value(&self.lua, other)),
                }
            }
            match c.name.as_str() {
                // a posted game event: `__event__(eid, name, ...)`
                "__event__" => {
                    let eid = args.first().cloned().unwrap_or(Value::Nil);
                    let name = args.get(1).cloned().unwrap_or(Value::Nil);
                    // the Lua hook reads the body through `GameEventQue:getCurEvent()`
                    if let Value::Integer(id) = eid {
                        if let Ok(mut e) = engine(&self.lua) {
                            e.events.set_cur_by_id(id as i32);
                        }
                    }
                    let _ = self.call_global_if_present("__event__", MultiValue::from_vec(vec![eid, name]));
                }
                "__setglobal__" => {
                    let name = args.first().cloned().unwrap_or(Value::Nil);
                    let value = args.get(1).cloned().unwrap_or(Value::Nil);
                    if let Value::String(n) = name {
                        if let Ok(key) = n.to_str().map(|b| b.to_string()) {
                            let _ = self.lua.globals().set(key, value);
                        }
                    }
                }
                other => {
                    let _ = self.call_global_if_present(other, MultiValue::from_vec(args));
                }
            }
        }
    }

    // ---- engine → Lua entry points (never call with the engine borrowed) ---
    pub fn call_init(&mut self, sec: i64, msec: i64) -> mlua::Result<()> {
        match self.call_global_if_present("__init__", int_args(&[sec, msec])) {
            Some(_) => Ok(()),
            None => Ok(()),
        }
    }

    pub fn call_tick(&mut self, sec: i64, msec: i64) {
        let _ = self.call_global_if_present("__tick__", int_args(&[sec, msec]));
        let _ = self.call_global_if_present("UpdateAntiAddiction", MultiValue::new());
    }

    pub fn call_event(&mut self, eid: i64, event_name: &str, args: Vec<Value>) {
        let Ok(name) = self.lua.create_string(event_name) else { return };
        let mut v = vec![Value::Integer(eid), Value::String(name)];
        v.extend(args);
        let _ = self.call_global_if_present("__event__", MultiValue::from_vec(v));
    }

    pub fn call_work(&mut self, name: &str, f: Option<Function>) {
        let fv = match f {
            Some(f) => Value::Function(f),
            None => Value::Nil,
        };
        let Ok(lname) = self.lua.create_string(name) else { return };
        let _ = self.call_global_if_present("__work__", MultiValue::from_vec(vec![Value::String(lname), fv]));
    }

    pub fn call_notify(&mut self, args: Vec<Value>) {
        let _ = self.call_global_if_present("__notify__", MultiValue::from_vec(args));
    }

    pub fn call_named(&mut self, name: &str, args: Vec<Value>) -> Option<MultiValue> {
        self.call_global_if_present(name, MultiValue::from_vec(args))
    }

    /// Run a UI handler body for `frame` with the event globals set
    /// (`this` = frame handle, `arg1..arg4`). Bodies are compiled once per
    /// (frame, handler) and recompiled when the code changes.
    pub fn call_handler(&mut self, frame: u32, handler: &str, code: &str, this: Option<u64>, args: Vec<Value>) -> mlua::Result<MultiValue> {
        let hash = crate::util::text::fnv1a(code);
        let key = (frame, handler.to_string());
        let needs = match self.handler_cache.get(&key) {
            Some((h, _)) => *h != hash,
            None => true,
        };
        if needs {
            let f: Function = match self.lua.load(code).set_name(format!("{}:{}", self.frame_name_hint(frame), handler)).into_function() {
                Ok(f) => f,
                Err(e) => {
                    let msg = format!("ui handler {}: {}", handler, Self::format_error(&self.lua, e));
                    self.record_error(msg.clone());
                    return Err(mlua::Error::RuntimeError(msg));
                }
            };
            self.handler_cache.insert(key.clone(), (hash, f));
        }
        let f = self.handler_cache.get(&key).map(|(_, f)| f.clone()).ok_or_else(|| mlua::Error::RuntimeError("handler missing".into()))?;
        self.set_event_globals(this, &args)?;
        self.call_function(f, handler, MultiValue::new())
    }

    fn frame_name_hint(&self, frame: u32) -> String {
        format!("ui#{}", frame)
    }

    /// Drop cached handlers of a frame (frame destroyed or code replaced).
    pub fn clear_handlers(&mut self, frame: u32) {
        self.handler_cache.retain(|(id, _), _| *id != frame);
    }

    // ---- host stdlib ------------------------------------------------------
    /// Engine-routed `io` / `os`, `require` searchers and Lua 5.0 globals.
    /// Must be called once the engine cell is installed (io goes through the
    /// engine's file system so writes land in the data directory).
    pub fn install_host_stdlib(&mut self, package_roots: &[&str]) -> mlua::Result<()> {
        let package: Table = self.lua.globals().get("package")?;
        package.set("path", package_roots.iter().map(|r| format!("./{}/?.lua", r)).collect::<Vec<_>>().join(";"))?;
        let roots: std::sync::Arc<Vec<String>> = std::sync::Arc::new(package_roots.iter().map(|s| s.to_string()).collect());
        let searcher = self.lua.create_function(move |lua, name: Value| {
            let name = lua_tostring(&name);
            for r in roots.iter() {
                let path = format!("{}/{}.lua", r, name);
                let bytes = crate::ogre::script_vm::engine(lua)?.read_asset(&path);
                if let Some(b) = bytes {
                    return Ok(Some(lua.load(&b).set_name(path).into_function()?));
                }
            }
            Ok(None)
        })?;
        let loaders: Table = package.get("loaders")?;
        let _ = loaders.raw_insert(2, searcher);

        // `LuaInterface.loadpackage(name)` — run `luascript/<name>.lua` (or a
        // path), keep the returned table in `gPackages` and return it
        // called as `LuaInterface:loadpackage(name)` (self = the singleton
        // handle) or as a plain function
        let loadpackage = self.lua.create_function(|lua, mut args: MultiValue| -> mlua::Result<Value> {
            if matches!(args.front(), Some(Value::LightUserData(_))) {
                args.pop_front();
            }
            let name = match args.pop_front() {
                Some(Value::String(s)) => s.to_string_lossy(),
                Some(v) => crate::ogre::script_vm::lua_tostring(&v),
                None => String::new(),
            };
            let path = load_package_path(&name);
            let bytes = crate::ogre::script_vm::engine(lua)?.fs.read_bytes(&path);
            let Some(bytes) = bytes else {
                let eng = crate::ogre::script_vm::engine(lua)?;
                eng.log().warn("lua", format!("loadpackage: file not found: {} (root {:?}, cwd {:?})", path, eng.fs.source_dir(), std::env::current_dir().ok()));
                return Ok(Value::Nil);
            };
            let f: Function = lua.load(&bytes).set_name(path.as_str()).into_function()?;
            let ret = f.call::<MultiValue>(()).map_err(|e| match e {
                // keep errors raised by the chunk as plain Lua strings
                mlua::Error::RuntimeError(m) => mlua::Error::RuntimeError(m),
                other => mlua::Error::RuntimeError(other.to_string()),
            })?;
            let first = ret.into_iter().next().unwrap_or(Value::Nil);
            let base = crate::util::text::file_stem(&path).to_string();
            let globals = lua.globals();
            if let Ok(Some(pk)) = globals.get::<Option<Table>>("gPackages") {
                pk.raw_set(base.as_str(), first.clone())?;
            }
            if let Ok(loaded) = globals.get::<Table>("package").and_then(|p| p.get::<Table>("loaded")) {
                let _ = loaded.raw_set(base.as_str(), first.clone());
            }
            Ok(first)
        })?;
        crate::lua_bindings::set_module_override(&self.lua, "LuaInterface", "loadpackage", loadpackage)?;

        // diagnostics: report error objects swallowed by `pcall`
        // (traceback of every failed `pcall`, where the error was raised)
        if std::env::var_os("MW_PCALL_DEBUG").is_some() {
            self.lua
                .load(
                    "local __old_pcall, __unpack = pcall, unpack or table.unpack\n\
                     pcall = function(f, ...)\n\
                     local args, n = {...}, select('#', ...)\n\
                     local tb\n\
                     local r = { xpcall(function() return f(__unpack(args, 1, n)) end, function(e) tb = debug.traceback(); return e end) }\n\
                     if not r[1] then print('[mw] pcall failed: ' .. tostring(r[2]) .. ' at\\n' .. (tb or '?')) end\n\
                     return __unpack(r, 1, #r)\n\
                     end",
                )
                .exec()?;
        }

        // `print` goes through the engine log, like the original wrote it to
        // logcat: a C stdout redirected to a file is block-buffered, so a
        // process that does not exit cleanly would lose the lines
        self.lua.globals().set(
            "print",
            // any values, like the C `print` (converted with `tostring`)
            self.lua.create_function(|lua, values: mlua::MultiValue| {
                let line = values.iter().map(crate::ogre::script_vm::lua_tostring).collect::<Vec<String>>().join("\t");
                let eng = crate::ogre::script_vm::engine(lua)?;
                eng.log().info("Lua", &line);
                Ok(())
            })?,
        )?;

        // `io.open` — files are read fully on open and written back on close.
        let io = self.lua.create_table()?;
        io.set("open", self.lua.create_function(|lua, (path, mode): (Value, Option<String>)| {
            let path = crate::ogre::script_vm::lua_tostring(&path);
            let mode = mode.unwrap_or_else(|| "r".into());
            let write = mode.contains('w') || mode.contains('a') || mode.contains('+');
            let append = mode.contains('a');
            let mut eng = crate::ogre::script_vm::engine(lua)?;
            let exists = eng.fs.exists(&path);
            if !write && !exists {
                return Ok(Value::Nil);
            }
            let content: Vec<u8> = if write && !append { Vec::new() } else { eng.fs.read_bytes(&path).unwrap_or_default() };
            let cell: Rc<RefCell<(Vec<u8>, usize, bool)>> = Rc::new(RefCell::new((content, 0, write)));
            let file = lua.create_table()?;
            let c = cell.clone();
            file.set("read", lua.create_function_mut(move |lua, (_, form): (Table, Option<Value>)| -> mlua::Result<Value> {
                let mut b = c.borrow_mut();
                let out = match &form {
                    Some(Value::String(s)) if *s == "*a" || *s == "*all" => {
                        let bytes = b.0.clone();
                        b.1 = bytes.len();
                        Some(crate::util::text::decode_lossy(&bytes))
                    }
                    Some(Value::String(s)) if *s == "*n" || *s == "*number" => {
                        let rest = crate::util::text::decode_lossy(&b.0[b.1..]);
                        let tok: String = rest.trim_start().chars().take_while(|c| !c.is_whitespace()).collect();
                        b.1 += rest.len() - rest.trim_start().len() + tok.len();
                        return Ok(tok.trim().parse::<f64>().map(Value::Number).unwrap_or(Value::Nil));
                    }
                    Some(Value::String(s)) if *s == "*l" || *s == "*line" || *s == "*L" => read_line(&mut b),
                    Some(ref n) => {
                        let cnt = match n {
                            Value::Integer(i) => Some(*i as usize),
                            Value::Number(n) => Some(*n as usize),
                            _ => None,
                        };
                        match cnt {
                            Some(n) => {
                                let end = (b.1 + n).min(b.0.len());
                                let s = crate::util::text::decode_lossy(&b.0[b.1..end]);
                                b.1 = end;
                                Some(s)
                            }
                            None => read_line(&mut b),
                        }
                    }
                    None => read_line(&mut b),
                };
                Ok(match out {
                    Some(s) if s.is_empty() && b.1 >= b.0.len() && !matches!(form, Some(Value::String(_))) => Value::Nil,
                    Some(s) => Value::String(lua.create_string(s)?),
                    None => Value::Nil,
                })
            })?)?;
            let c = cell.clone();
            file.set("write", lua.create_function_mut(move |_, (_, vals): (Table, MultiValue)| -> mlua::Result<()> {
                let mut b = c.borrow_mut();
                if !b.2 {
                    return Err(mlua::Error::RuntimeError("attempt to write to a read-only file".into()));
                }
                for v in vals {
                    match v {
                        Value::String(s) => b.0.extend_from_slice(&s.as_bytes()),
                        Value::Integer(i) => b.0.extend_from_slice(i.to_string().as_bytes()),
                        Value::Number(n) => b.0.extend_from_slice(crate::util::number_to_string(n).as_bytes()),
                        other => b.0.extend_from_slice(other.to_string()?.as_bytes()),
                    }
                }
                Ok(())
            })?)?;
            let c = cell.clone();
            file.set(
                "lines",
                lua.create_function(move |_lua, (): ()| -> mlua::Result<MultiValue> {
                    // generic-for protocol: returns (iterator, state, control)
                    let c2 = c.clone();
                    let iter = _lua.create_function_mut(move |lua, _: MultiValue| -> mlua::Result<MultiValue> {
                        let mut b = c2.borrow_mut();
                        match read_line(&mut b) {
                            Some(line) => Ok(MultiValue::from_vec(vec![Value::String(lua.create_string(line)?)])),
                            None => Ok(MultiValue::new()),
                        }
                    })?;
                    Ok(MultiValue::from_vec(vec![Value::Function(iter), Value::Integer(0)]))
                })?,
            )?;
            let c = cell.clone();
            file.set(
                "seek",
                lua.create_function(move |_, (_, pos): (Table, Value)| -> mlua::Result<Value> {
                    let mut b = c.borrow_mut();
                    b.1 = match pos {
                        Value::String(s) if s == "end" => b.0.len(),
                        Value::Integer(i) => i.max(0) as usize,
                        Value::Number(n) => n.max(0.0) as usize,
                        _ => 0,
                    };
                    Ok(Value::Integer(b.1 as i64))
                })?,
            )?;
            // `close` / `flush` write the buffered content back to the
            // engine's file system (opening for write truncates, like C stdio)
            let c = cell.clone();
            let close_path = path.clone();
            file.set(
                "close",
                lua.create_function_mut(move |lua, (): ()| -> mlua::Result<bool> {
                    let mut b = c.borrow_mut();
                    let write = b.2;
                    let data = std::mem::take(&mut b.0);
                    if write {
                        let eng = crate::ogre::script_vm::engine(lua)?;
                        eng.fs.write_bytes(&close_path, &data).map_err(|e| mlua::Error::RuntimeError(e.to_string()))?;
                    }
                    // a second `close` must not write the emptied buffer back
                    b.2 = false;
                    Ok(true)
                })?,
            )?;
            let c = cell.clone();
            let flush_path = path.clone();
            file.set(
                "flush",
                lua.create_function_mut(move |lua, (): ()| -> mlua::Result<bool> {
                    let b = c.borrow();
                    if b.2 {
                        let eng = crate::ogre::script_vm::engine(lua)?;
                        eng.fs.write_bytes(&flush_path, &b.0).map_err(|e| mlua::Error::RuntimeError(e.to_string()))?;
                    }
                    Ok(true)
                })?,
            )?;
            file.set("__path", path)?;
            Ok(Value::Table(file))
        })?)?;
        io.set("lines", self.lua.create_function(|_, _name: String| Ok(Value::Nil))?)?;
        io.set(
            "write",
            self.lua.create_function(|lua, vals: MultiValue| {
                let line = vals.iter().map(crate::ogre::script_vm::lua_tostring).collect::<Vec<_>>().join("");
                if let Ok(print) = lua.globals().get::<Function>("print") {
                    let _ = print.call::<()>(line.as_str());
                }
                Ok(())
            })?,
        )?;
        io.set("read", self.lua.create_function(|_, _f: Option<Value>| Ok(Value::Nil))?)?;
        self.lua.globals().set("io", io)?;

        let os = self.lua.create_table()?;
        let std_os: Table = self.lua.globals().get("os")?;
        for k in ["time", "date", "clock", "difftime", "getenv"] {
            let v: Value = std_os.raw_get(k)?;
            os.raw_set(k, v)?;
        }
        os.set(
            "remove",
            self.lua.create_function(|lua, path: String| {
                crate::ogre::script_vm::engine(lua)?.fs.remove(&path).map_err(|e| mlua::Error::RuntimeError(e.to_string()))
            })?,
        )?;
        os.set(
            "rename",
            self.lua.create_function(|lua, (a, b): (Value, Value)| {
                let (a, b) = (lua_tostring(&a), lua_tostring(&b));
                crate::ogre::script_vm::engine(lua)?.fs.rename(&a, &b).map_err(|e| mlua::Error::RuntimeError(e.to_string()))
            })?,
        )?;
        // `os.execute` — the scripts only use it to create their storage
        // directories (`mkdir -p "<dir>"`, `if not exist "<dir>" mkdir
        // "<dir>"`); the command is never handed to a shell, the quoted
        // directory is created through the engine's file system instead.
        // Anything else reports failure (exit status 1).
        os.set(
            "execute",
            self.lua.create_function(|lua, cmd: String| {
                let eng = crate::ogre::script_vm::engine(lua)?;
                let made = cmd.to_ascii_lowercase().contains("mkdir")
                    && cmd.split('"').nth(1).filter(|d| !d.is_empty()).is_some_and(|d| eng.fs.mkdirs(d).is_ok());
                Ok(Value::Integer(if made { 0 } else { 1 }))
            })?,
        )?;
        self.lua.globals().set("os", os)?;

        // Lua 5.0 globals kept by the original VM + small helpers scripts assume.
        self.lua.load(
            r#"
            if getglobal == nil then function getglobal(n) return _G[n] end end
            if setglobal == nil then function setglobal(n, v) _G[n] = v return v end end
            if not math.toboolean then math.toboolean = function(v) return v ~= 0 and v ~= false and v ~= nil end end
            -- Lua 5.1's `math.mod` (0.53.15's backpack grid uses it)
            if not math.mod then math.mod = function(a, b) return a - math.floor(a / b) * b end end
            if not table.tostring then table.tostring = tostring end
            if not table.getn then table.getn = function(t) return #t end end
            if not table.empty then table.empty = function(t) return next(t) == nil end end
            if not table.size then table.size = function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end end
            if not string.split then
                string.split = function(s, sep)
                    local out, start = {}, 1
                    while true do
                        local p = string.find(s, sep, start, true)
                        if not p then out[#out + 1] = string.sub(s, start) break end
                        out[#out + 1] = string.sub(s, start, p - 1)
                        start = p + #sep
                    end
                    return out
                end
            end
            "#,
        )
        .set_name("=(mw-host-stdlib)")
        .exec()?;
        Ok(())
    }

    pub fn stats_line(&self) -> String {
        format!(
            "lua: calls={} errors={} pkgs={} mem={}KB",
            self.stats.calls,
            self.stats.errors,
            self.stats.packages_loaded,
            self.memory_kb()
        )
    }
}

fn read_line(b: &mut (Vec<u8>, usize, bool)) -> Option<String> {
    if b.1 >= b.0.len() {
        return None;
    }
    let rest = &b.0[b.1..];
    let end = rest.iter().position(|x| *x == b'\n').map(|i| i + 1).unwrap_or(rest.len());
    let mut line = crate::util::text::decode_lossy(&rest[..end]);
    b.1 += end;
    while line.ends_with('\n') || line.ends_with('\r') {
        line.pop();
    }
    Some(line)
}

fn int_args(v: &[i64]) -> MultiValue {
    MultiValue::from_vec(v.iter().map(|i| Value::Integer(*i)).collect())
}

fn pending_to_value(lua: &mlua::Lua, p: &PendingValue) -> Value {
    match p {
        PendingValue::Nil => Value::Nil,
        PendingValue::Bool(b) => Value::Boolean(*b),
        PendingValue::Int(i) => Value::Integer(*i),
        PendingValue::Num(n) => Value::Number(*n),
        PendingValue::Str(s) => lua.create_string(s.as_str()).map(Value::String).unwrap_or(Value::Nil),
        PendingValue::Handle(_) => Value::Nil, // handles are re-pushed by the engine
    }
}

/// `tostring` for a Lua value with Lua 5.1 number formatting.
pub fn lua_tostring(v: &Value) -> String {
    match v {
        Value::String(s) => s.to_string_lossy(),
        Value::Integer(i) => i.to_string(),
        Value::Number(n) => crate::util::number_to_string(*n),
        Value::Nil => "nil".into(),
        Value::Boolean(b) => b.to_string(),
        _ => format!("{:?}", v),
    }
}

/// The engine cell type shared between the host and every binding.
pub type EngineCell = Rc<RefCell<crate::ogre::engine::Engine>>;

pub fn engine_cell(lua: &Lua) -> mlua::Result<mlua::AppDataRef<'_, EngineCell>> {
    lua.app_data_ref::<EngineCell>().ok_or_else(|| mlua::Error::RuntimeError("engine cell not installed".into()))
}

/// Borrow the engine from a Lua binding. Fails instead of dead-locking if the
/// engine is already borrowed (a violation of the module's safety rule).
pub fn engine(lua: &Lua) -> mlua::Result<EngineGuard> {
    let cell: EngineCell = Rc::clone(&*engine_cell(lua)?);
    let cell2 = Rc::clone(&cell);
    let borrow = cell2.try_borrow_mut().map_err(|_| {
        mlua::Error::RuntimeError("reentrant engine access from Lua: the engine is borrowed while Lua runs".into())
    })?;
    // The guard keeps the `Rc<RefCell<Engine>>` alive, so the borrow is
    // sound for the guard's lifetime (the RefCell cannot be freed under it).
    let borrow = unsafe { std::mem::transmute::<RefMut<'_, crate::ogre::engine::Engine>, RefMut<'static, crate::ogre::engine::Engine>>(borrow) };
    Ok(EngineGuard { _cell: cell, borrow })
}

/// Borrowed engine returned by [`engine`]: `DerefMut` to `Engine`, releases
/// the borrow on drop.
pub struct EngineGuard {
    _cell: Rc<RefCell<crate::ogre::engine::Engine>>,
    borrow: RefMut<'static, crate::ogre::engine::Engine>,
}

impl std::ops::Deref for EngineGuard {
    type Target = crate::ogre::engine::Engine;
    fn deref(&self) -> &Self::Target {
        &self.borrow
    }
}
impl std::ops::DerefMut for EngineGuard {
    fn deref_mut(&mut self) -> &mut Self::Target {
        &mut self.borrow
    }
}
impl std::fmt::Debug for EngineGuard {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("EngineGuard").finish()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ogre::filesystem::FileSystem;

    fn vm() -> ScriptVm {
        ScriptVm::new().unwrap()
    }

    #[test]
    fn luajit_semantics() {
        let mut vm = vm();
        let s: String = vm.eval(r#"return 'ver=' .. 7680 .. ' half=' .. (10/2)"#).unwrap();
        assert_eq!(s, "ver=7680 half=5");
        let band: i32 = vm.eval("return bit.band(6, 3)").unwrap();
        assert_eq!(band, 2);
        let libs: String = vm.eval("return type(unpack) .. type(loadstring) .. type(newproxy) .. type(jit.on)").unwrap();
        assert_eq!(libs, "functionfunctionfunctionfunction");
    }

    #[test]
    fn calls_and_errors() {
        let mut vm = vm();
        vm.exec("function add(a, b) return a + b end", "t").unwrap();
        let r: i64 = vm.call_global("add", int_args(&[2, 3])).unwrap().into_iter().next().unwrap_or(Value::Nil).as_integer().unwrap_or(0).into();
        assert_eq!(r, 5);
        assert!(vm.call_global_if_present("nope", MultiValue::new()).is_none());
        assert!(vm.call_global("add", int_args(&[1])).is_err());
        assert_eq!(vm.stats().errors, 1);
        assert!(vm.last_error.contains("add"));
        assert!(vm.exec("x =", "syntax").is_err());
        assert!(vm.last_error.contains("syntax"));
    }

    #[test]
    fn budget_abort() {
        let mut vm = vm();
        vm.set_instruction_budget(5_000_000);
        let r = vm.exec("local i = 0 while true do i = i + 1 end return i", "loop");
        assert!(r.is_err());
        assert!(vm.last_error.contains("instruction budget"));
        assert_eq!(vm.stats().instruction_aborts, 1);
        vm.set_instruction_budget(DEFAULT_INSTRUCTION_BUDGET);
        let ok: i64 = vm.eval("local s = 0 for i = 1, 1000 do s = s + i end return s").unwrap();
        assert_eq!(ok, 500500);
    }

    #[test]
    fn load_package_and_toc() {
        let base = std::env::temp_dir().join(format!("mw-vm-{}", std::process::id()));
        std::fs::create_dir_all(base.join("luascript")).unwrap();
        std::fs::create_dir_all(base.join("ui")).unwrap();
        std::fs::write(base.join("luascript/a.lua"), "return { v = 7 }").unwrap();
        std::fs::write(base.join("luascript/bad.lua"), "x = = 1").unwrap();
        std::fs::write(base.join("ui/x.lua"), "y = 1").unwrap();
        std::fs::write(base.join("game.toc"), "## comment\nluascript/a.lua\nui/x.lua\n").unwrap();
        let mut fs = FileSystem::new(base.clone(), base.join("data"));
        let mut vm = vm();
        vm.exec("gPackages = {}", "g").unwrap();
        assert!(vm.load_package(|p| fs.read_bytes(p), "a").unwrap());
        // the same file under a different spelling runs only once
        assert!(!vm.load_package(|p| fs.read_bytes(p), "luascript/a.lua").unwrap());
        let v: i32 = vm.eval("return gPackages.a.v").unwrap();
        assert_eq!(v, 7);
        assert!(vm.load_package(|p| fs.read_bytes(p), "missing").is_err());
        assert!(vm.load_package(|p| fs.read_bytes(p), "bad").is_err());
        let n = vm.load_toc(|p| fs.read_bytes(p), "game.toc", |_| Ok(())).unwrap();
        assert_eq!(n, 2);
        let y: i32 = vm.eval("return y").unwrap();
        assert_eq!(y, 1);
        // executed: a.lua (first call) and ui/x.lua (toc entry)
        assert_eq!(vm.stats().packages_loaded, 2);
        std::fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn pending_calls() {
        let mut vm = vm();
        vm.exec("got = nil", "p").unwrap();
        vm.queue_call("setit", vec![PendingValue::Int(3)]);
        vm.run_pending();
        let g: i32 = vm.eval("return got == nil and 0 or got").unwrap();
        assert_eq!(g, 0, "function missing, call ignored");
        vm.exec("function setit(a) got = a end", "p2").unwrap();
        vm.queue_call("setit", vec![PendingValue::Int(3)]);
        assert_eq!(vm.pending_len(), 1);
        vm.run_pending();
        assert_eq!(vm.pending_len(), 0);
        let g: i32 = vm.eval("return got").unwrap();
        assert_eq!(g, 3);
    }

    #[test]
    fn event_globals_and_handles() {
        let vm = vm();
        vm.set_event_globals(Some(0xDEAD_BEEF), &[Value::String(vm.lua.create_string("ev").unwrap())]).unwrap();
        let this: Option<u64> = vm.get_global("this").and_then(|v: Value| ScriptVm::take_handle(&v));
        assert_eq!(this, Some(0xDEAD_BEEF));
        let arg: String = vm.get_global("arg1").unwrap();
        assert_eq!(arg, "ev");
        let nil: Option<String> = vm.get_global("arg4");
        assert!(nil.is_none());
        assert!(vm.has_global("this"));
    }
}
