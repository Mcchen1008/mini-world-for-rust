//! `Ogre::Application` — the engine host: owns the [`Engine`] and the
//! [`ScriptVm`], boots the original script stack in its documented order and
//! runs the frame loop:
//!
//! 1. `assets/luascript/script.toc` (packages, `init.lua` defines `__init__`
//!    and the other engine entry points),
//! 2. `__init__(sec, msec)`,
//! 3. `assets/ui/mobile/game_start.toc` (Lua helpers, fonts, templates and
//!    the first frame XMLs; their `OnLoad` handlers run right after each file),
//! 4. `ClientMgr:gotoGame("MainMenuStage")`.
//!
//! Every native binding that wants Lua runs queues a *pending call*; [`App`]
//! drains that queue whenever the engine is not borrowed, which is the one
//! rule that keeps the `Rc<RefCell<Engine>>` scheme sound.

use std::cell::RefCell;
use std::path::{Path, PathBuf};
use std::rc::Rc;

use crate::game::event::GameEvent;
use crate::game::ui;
use crate::ogre::engine::Engine;
use crate::ogre::input::{InputEvent, KeyCode};
use crate::ogre::script_vm::{EngineCell, PendingCall, PendingValue, ScriptVm};

/// Script entry points of the original client.
pub const SCRIPT_TOC: &str = "luascript/script.toc";
pub const UI_TOC: &str = "ui/mobile/game_start.toc";
/// Lobby and in-game frames (`SelectRoleFrame`, `MiniLobbyFrame`,
/// `CreateWorldFrame`, `PlayMainFrame`, the container windows …). The
/// original host loaded them behind the boot loading screen, before the
/// login reply could arrive.
pub const MAIN_UI_TOC: &str = "ui/mobile/game_main.toc";
/// Shared lobby UI of 0.53.15 (`messagebox`, `emptyframe`, templates,
/// `uicommon`, `minilobby`, `SearchMgr.lua` …), loaded by the original host
/// before `game_main.toc`; its files are repeated in the main list.
pub const ENTER_LOBBY_TOC: &str = "ui/mobile/game_enterLobby.toc";

/// Boot progress for a loading screen ([`crate::platform::desktop`] draws
/// one while the boot runs on the engine thread). The percent is an atomic,
/// so the steps cost no lock; the label changes once per phase.
#[derive(Debug, Default)]
pub struct BootProgress {
    permille: std::sync::atomic::AtomicU32,
    label: parking_lot::Mutex<String>,
}

impl BootProgress {
    pub fn new() -> BootProgress {
        BootProgress::default()
    }

    /// Progress reported so far, 0..=1.
    pub fn progress(&self) -> f32 {
        self.permille.load(std::sync::atomic::Ordering::Relaxed) as f32 / 1000.0
    }

    /// What is being loaded (ASCII, for the status line under the bar).
    pub fn label(&self) -> String {
        self.label.lock().clone()
    }

    /// Report a step: `percent` is clamped and never goes back, so a phase
    /// of unknown length cannot make the bar jump backwards.
    pub fn report(&self, percent: f32, label: impl Into<String>) {
        let permille = (percent.clamp(0.0, 1.0) * 1000.0).round() as u32;
        self.permille.fetch_max(permille, std::sync::atomic::Ordering::Relaxed);
        *self.label.lock() = label.into();
    }
}

/// Maps the entries done so far of one boot phase onto the overall percent
/// ([`App::boot`]).
struct BootPhase<'a> {
    progress: &'a BootProgress,
    from: f32,
    span: f32,
    count: usize,
    label: &'static str,
}

impl BootPhase<'_> {
    fn tick(&self, done: usize) {
        self.progress.report(self.from + self.span * done as f32 / self.count.max(1) as f32, self.label);
    }
}

/// Entries of a `.toc` list (the lines `load_toc` executes).
fn toc_entries(text: &str) -> Vec<&str> {
    text.lines().map(|raw| raw.trim().trim_start_matches('\u{feff}')).filter(|line| !line.is_empty() && !line.starts_with('#')).collect()
}

/// The host application.
pub struct App {
    pub engine: EngineCell,
    pub vm: Rc<RefCell<ScriptVm>>,
    pub headless: bool,
    pub quiet: bool,
    pub frames: u64,
    /// Frames rendered (more than `frames` when the window loop renders
    /// faster than the simulation steps).
    pub renders: u64,
    /// Real time not yet covered by a simulation step (the window loop).
    sim_lag: f64,
    pub max_frames: Option<u64>,
    pub quit: bool,
    pub quit_on_esc: bool,
    pub boot_errors: Vec<String>,
    /// XML documents already turned into frames (the lobby and main lists
    /// share files; a second `LoadUIFromXml` of the same file is a no-op).
    pub loaded_xml: std::collections::HashSet<String>,
    pub toc_entries: usize,
    pub ui_files: Vec<String>,
    pub screenshot_requests: Vec<PathBuf>,
    pub last_png: Option<Vec<u8>>,
    /// Loading screen sink of the host (`None` = nobody watches the boot).
    pub progress: Option<std::sync::Arc<BootProgress>>,
    assets: PathBuf,
    data: PathBuf,
}

/// A queued XML job of the drain loop.
enum Job {
    /// `parseUIInXml`: scripts + `OnLoad` of already created frames.
    Onload((String, ui::UiLoad)),
    /// `parseLuaFileInXml`: `<Script file>` entries only.
    Scripts(String),
}

/// Progress tracing to stderr when `MW_TRACE` is set in the environment.
pub fn trace(msg: &str) {
    if std::env::var_os("MW_TRACE").is_some() {
        eprintln!("[mw] {msg}");
    }
}

/// Simulation step of the desktop frame loop ([`App::on_frame_timed`]). The
/// engine's logic counts steps rather than seconds — actors walk a fixed
/// distance per step, skill cooldowns and the autosave counter tick per step,
/// scripts see `getCurTick` grow by one — so it always advances in steps of
/// this length: 30 per second, the frame rate every host ran at while the
/// window was capped to 30 fps (`iworld.cfg` `Settinig maxfps="30"`), however
/// fast frames are rendered.
pub const SIM_STEP: f64 = 1.0 / 30.0;
/// Longest frame the simulation catches up with (a stalled window, a frame
/// held in the debugger); steps beyond it are dropped, not replayed.
pub const MAX_FRAME_SECS: f64 = 0.25;

/// Add the real time of a frame (`dt` seconds) to the pending `lag` and
/// return how many fixed [`SIM_STEP`]s are due; `lag` keeps the remainder.
pub fn fixed_steps(lag: &mut f64, dt: f64) -> usize {
    *lag = (*lag + dt.max(0.0)).min(MAX_FRAME_SECS);
    let mut steps = 0;
    while *lag >= SIM_STEP {
        *lag -= SIM_STEP;
        steps += 1;
    }
    steps
}

/// `MW_PROFILE`: time of the loop's stages, one line per stage per frame.
fn lap(what: &str, t0: &mut std::time::Instant, prof: bool) {
    if prof {
        eprintln!("[mw]   {:<10} {} us", what, t0.elapsed().as_micros());
    }
    *t0 = std::time::Instant::now();
}

impl App {
    pub fn new(assets: &Path, data: &Path, headless: bool, quiet: bool) -> Result<App, String> {
        trace("engine: create");
        let engine: EngineCell = Rc::new(RefCell::new(Engine::new(assets, data, headless, quiet)));
        trace("engine: ready");
        let vm = ScriptVm::new().map_err(|e| format!("lua init: {}", e))?;
        trace("lua: vm ready");
        let queue = vm.queue_handle();
        engine.borrow_mut().pending = queue;
        let vm = Rc::new(RefCell::new(vm));
        trace("lua: bindings");
        let mut app = App {
            engine: engine.clone(),
            vm,
            headless,
            quiet,
            frames: 0,
            renders: 0,
            sim_lag: 0.0,
            max_frames: None,
            quit: false,
            quit_on_esc: false,
            boot_errors: Vec::new(),
            loaded_xml: std::collections::HashSet::new(),
            toc_entries: 0,
            ui_files: Vec::new(),
            screenshot_requests: Vec::new(),
            last_png: None,
            progress: None,
            assets: assets.to_path_buf(),
            data: data.to_path_buf(),
        };
        app.install_bindings()?;
        trace("lua: bindings installed");
        Ok(app)
    }

    /// Report the boot steps to a loading screen (the desktop host).
    pub fn track_boot(&mut self, progress: std::sync::Arc<BootProgress>) {
        self.progress = Some(progress);
    }

    /// Install the tolua++ catalog and the engine-routed stdlib.
    fn install_bindings(&mut self) -> Result<(), String> {
        let mut vm = self.vm.borrow_mut();
        crate::lua_bindings::install(&mut vm, self.engine.clone()).map_err(|e| format!("bindings: {}", e))?;
        vm.install_host_stdlib(&["luascript", "ui/mobile", "."]).map_err(|e| format!("stdlib: {}", e))?;
        let assets = self.assets.to_string_lossy().into_owned();
        let data = self.data.to_string_lossy().into_owned();
        // `gPackages` caches loaded packages (the native loader of the original
        // engine created it before any script ran)
        vm.exec("gPackages = gPackages or {}", "packages").ok();
        // the original host exposed the (empty) command-line `arg` table
        vm.exec("arg = arg or {}", "args").ok();
        vm.exec(&format!("__mw_paths = {{ assets = '{}', data = '{}' }}", assets.replace('\\', "/"), data.replace('\\', "/")), "paths").ok();
        Ok(())
    }

    /// Boot the script stack (see the module docs). Returns the number of
    /// `.toc` entries executed; errors are collected, never fatal.
    pub fn boot(&mut self) -> Result<usize, String> {
        let info = {
            let e = self.engine.borrow();
            (e.root.config.width, e.root.config.height)
        };
        self.engine.borrow_mut().ui.set_screen(info.0, info.1);
        // Loading screen: one unit per toc entry (an XML counts three times in
        // the two-pass lists: its script list, its scripts and its frames),
        // plus fixed units for the steps whose length is not known up front.
        const INIT: usize = 4;
        const LAYOUT: usize = 15;
        let progress = self.progress.clone();
        let progress = progress.as_deref();
        let (lua_s, xml_s) = self.toc_counts(SCRIPT_TOC);
        let (lua_1, xml_1) = self.toc_counts(UI_TOC);
        let (lua_e, xml_e) = self.toc_counts(ENTER_LOBBY_TOC);
        let (lua_m, xml_m) = self.toc_counts(MAIN_UI_TOC);
        let units = [lua_s + xml_s, lua_1 + 2 * xml_1, lua_e + xml_e + 2 * (lua_m + xml_m)];
        let total = units.iter().sum::<usize>() + INIT + 1 + 1 + LAYOUT;
        let at = |done: usize| done as f32 / total.max(1) as f32;
        let mut done = 0usize;
        let step = |done: usize, units: usize, label: &'static str, progress: Option<&BootProgress>| progress.map(|p| p.report(at(done + units), label));
        trace(&format!("boot: {SCRIPT_TOC}"));
        let scripts = progress.map(|p| BootPhase { progress: p, from: at(done), span: at(done + units[0]) - at(done), count: units[0], label: "Loading scripts" });
        let n = self.load_toc(SCRIPT_TOC, false, scripts.as_ref())?;
        self.toc_entries += n;
        done += units[0];
        trace("boot: __init__");
        step(done, INIT, "Initializing", progress);
        {
            let (sec, msec) = self.engine.borrow().time;
            let mut vm = self.vm.borrow_mut();
            if let Err(e) = vm.call_init(sec, msec) {
                vm.record_error(format!("__init__: {}", e));
            }
        }
        self.drain();
        done += INIT;
        // The 0.53.15 scripts resolve missing frames (`GetUIFrame`) to the
        // shared `EmptyFrame` placeholder; it is listed in `game_main.toc`
        // but the login screen's `OnLoad` already needs it, so it comes first.
        trace("boot: ui/mobile/emptyframe.xml");
        if let Err(e) = self.load_ui_xml("ui/mobile/emptyframe.xml") {
            self.boot_errors.push(e);
        }
        done += 1;
        trace(&format!("boot: {UI_TOC}"));
        // scripts before frames here as well: `LoginFrame_OnLoad` ends with
        // `GetInst("UIManager"):InitXmlPathList()`, and `GetInst` is defined
        // by `UIManager.lua`, which the list places after `login.xml`
        let start = progress.map(|p| BootPhase { progress: p, from: at(done), span: at(done + units[1]) - at(done), count: units[1], label: "Loading interface" });
        let n = self.load_tocs_two_pass(&[UI_TOC], start.as_ref())?;
        self.toc_entries += n;
        done += units[1];
        trace("boot: tocs done");
        self.drain();
        step(done, 1, "Main menu", progress);
        {
            let mut e = self.engine.borrow_mut();
            if e.game.stage == crate::game::game::Stage::None {
                let now = e.time_secs;
                e.game.goto_stage("MainMenuStage", now);
            }
            // The original loading stage reported itself through
            // `GE_LOAD_PROGRESS`; the login screen starts its post-boot checks
            // (hot-update state, `isLoadFinish`) on the "loading started"
            // event, i.e. a negative progress. The native loader is not part
            // of this port, so the host posts that event once here.
            if let Some(id) = crate::game::event::event_id("GE_LOAD_PROGRESS") {
                use crate::game::event::EventValue;
                let body = vec![("loadprogress".to_string(), EventValue::Table(vec![("progress".to_string(), EventValue::Int(-1))]))];
                e.post_event(id, body);
            }
        }
        self.drain();
        done += 1;
        trace(&format!("boot: {ENTER_LOBBY_TOC} + {MAIN_UI_TOC}"));
        let lobby = progress.map(|p| BootPhase { progress: p, from: at(done), span: at(done + units[2]) - at(done), count: units[2], label: "Loading lobby interface" });
        let n = self.load_tocs_two_pass(&[ENTER_LOBBY_TOC, MAIN_UI_TOC], lobby.as_ref())?;
        self.toc_entries += n;
        done += units[2];
        self.drain();
        step(done, LAYOUT, "Laying out interface", progress);
        // one layout per toc instead of one per XML file
        self.engine.borrow_mut().ui.layout();
        if let Some(p) = progress {
            p.report(1.0, "Ready");
        }
        Ok(self.toc_entries)
    }

    /// `(lua entries, xml entries)` of a `.toc` list, for the loading screen
    /// plan of [`App::boot`]; entries of other types are not counted (the
    /// loaders skip them too).
    fn toc_counts(&self, toc: &str) -> (usize, usize) {
        let text = self.engine.borrow_mut().fs.read_text(toc).unwrap_or_default();
        let mut lua = 0;
        let mut xml = 0;
        for entry in toc_entries(&text) {
            match crate::util::text::extension(entry).to_ascii_lowercase().as_str() {
                "lua" => lua += 1,
                "xml" => xml += 1,
                _ => {}
            }
        }
        (lua, xml)
    }

    /// Execute `.toc` lists in two passes: every `.lua` entry and the
    /// `<Script file>` of every `.xml` first, then the XML documents with
    /// their frames and `OnLoad`. The 0.53.15 main list references handlers
    /// defined later in the list (`playmain.xml` → `VehicleTipsFrame_OnLoad`
    /// in `vehicleassembly.lua`, `SearchMgr.lua`), which only works in this
    /// order — the dynamic loader of the original prepares scripts the same
    /// way (`parseLuaFileInXml` before `parseUIInXml`). `phase` gets a tick
    /// per script list / XML handled (loading screen).
    fn load_tocs_two_pass(&mut self, tocs: &[&str], phase: Option<&BootPhase>) -> Result<usize, String> {
        let mut scripts = Vec::new();
        let mut xmls = Vec::new();
        for toc in tocs {
            let text = self.engine.borrow_mut().fs.read_text(toc);
            let Some(text) = text else { return Err(format!("toc not found: {}", toc)) };
            for line in toc_entries(&text) {
                match crate::util::text::extension(line).to_ascii_lowercase().as_str() {
                    "lua" => scripts.push(line.to_string()),
                    "xml" => xmls.push(line.to_string()),
                    other => trace(&format!("toc entry {line} skipped (type '{other}')")),
                }
            }
        }
        let tick = |done: &mut usize, phase: Option<&BootPhase>| {
            *done += 1;
            if let Some(p) = phase {
                p.tick(*done);
            }
        };
        let mut done = 0usize;
        let mut count = 0;
        for path in scripts {
            trace(&format!("toc script: {}", path));
            match self.load_lua(&path) {
                Ok(_) => count += 1,
                Err(e) => self.boot_errors.push(format!("{}: {}", path, e)),
            }
            self.drain();
            tick(&mut done, phase);
        }
        for path in &xmls {
            match self.xml_scripts_of(path) {
                Ok(list) => scripts = list,
                Err(e) => {
                    trace(&format!("toc entry {} skipped ({})", path, e));
                    scripts = Vec::new();
                }
            }
            for script in scripts.drain(..) {
                if let Err(e) = self.load_lua(&script) {
                    self.boot_errors.push(format!("{}: {}", script, e));
                }
            }
            tick(&mut done, phase);
        }
        for path in xmls {
            trace(&format!("toc: {}", path));
            match self.load_ui_xml(&path) {
                Ok(()) => count += 1,
                Err(e) if e.starts_with("ui xml not found:") || e.contains("no root element") => {
                    trace(&format!("toc entry {} skipped ({})", path, e))
                }
                Err(e) => self.boot_errors.push(e),
            }
            self.drain();
            tick(&mut done, phase);
        }
        Ok(count)
    }

    /// `<Script file>` entries of an XML document (see `load_xml_scripts`).
    fn xml_scripts_of(&mut self, path: &str) -> Result<Vec<String>, String> {
        let mut e = self.engine.borrow_mut();
        let mut fs = std::mem::take(&mut e.fs);
        let r = ui::FrameManager::xml_scripts(&mut fs, path);
        e.fs = fs;
        r
    }

    /// Execute a `.toc` list. `ui` = `.xml` entries create frames. The
    /// chunks read through the engine's file system themselves, so it stays
    /// installed while Lua runs. `phase` gets a tick per entry (loading screen).
    fn load_toc(&mut self, toc: &str, ui: bool, phase: Option<&BootPhase>) -> Result<usize, String> {
        let text = self.engine.borrow_mut().fs.read_text(toc);
        let Some(text) = text else { return Err(format!("toc not found: {}", toc)) };
        let mut count = 0;
        let mut done = 0usize;
        // entries are asset-root relative, `#` starts a comment
        for line in toc_entries(&text) {
            let path = line.to_string();
            trace(&format!("toc: {}", path));
            let t_entry = std::time::Instant::now();
            match crate::util::text::extension(&path).to_ascii_lowercase().as_str() {
                "lua" => {
                    let res = self.load_lua(&path);
                    match res {
                        Ok(_) => count += 1,
                        Err(e) => self.boot_errors.push(format!("{}: {}", path, e)),
                    }
                }
                "xml" if ui => match self.load_ui_xml(&path) {
                    Ok(()) => count += 1,
                    // the shipped lists name files that are not in the pack
                    // (`AREngine.xml`) and empty placeholders
                    // (`realnameauth.xml`); the original client skips both
                    Err(e) if e.starts_with("ui xml not found:") || e.contains("no root element") => {
                        trace(&format!("toc entry {} skipped ({})", path, e))
                    }
                    Err(e) => self.boot_errors.push(e),
                },
                // The shipped `game_main.toc` lists `ui/mobile/furnaceOxy.xm`
                // (a truncated `.xml`); the original client boots with that
                // list, so entries of an unknown type are skipped rather than
                // failing the boot.
                other => trace(&format!("toc entry {} skipped (type '{}')", path, other)),
            }
            self.drain();
            done += 1;
            if let Some(p) = phase {
                p.tick(done);
            }
            let ems = t_entry.elapsed().as_millis();
            if ems > 25 {
                trace(&format!("toc entry {} took {} ms", path, ems));
            }
        }
        Ok(count)
    }

    /// Run one Lua file of the assets (`load_toc` entry or `<Script file>`).
    fn load_lua(&self, path: &str) -> mlua::Result<bool> {
        trace(&format!("lua: {}", path));
        let mut vm = self.vm.borrow_mut();
        vm.load_package(|p| self.engine.borrow_mut().fs.read_bytes(p), path)
    }

    /// Create the frames of a UI XML and run its scripts / `OnLoad` handlers.
    fn load_ui_xml(&mut self, path: &str) -> Result<(), String> {
        if !self.loaded_xml.insert(path.to_string()) {
            return Ok(());
        }
        let load = self.parse_ui_xml(path)?;
        self.finish_ui_xml(path, load, true);
        self.drain();
        Ok(())
    }

    /// Parse + instantiate the frames of a `<Ui>` document (no Lua).
    fn parse_ui_xml(&mut self, path: &str) -> Result<ui::UiLoad, String> {
        let mut e = self.engine.borrow_mut();
        let mut fs = std::mem::take(&mut e.fs);
        let r = e.ui.load_xml(&mut fs, path);
        e.fs = fs;
        r
    }

    /// `<Script file>` entries, then the frames' `OnLoad` handlers.
    /// `boot` puts script failures into the boot report instead of the Lua
    /// error statistics.
    fn finish_ui_xml(&mut self, path: &str, load: ui::UiLoad, boot: bool) {
        self.ui_files.push(path.to_string());
        for script in &load.scripts {
            if let Err(e) = self.load_lua(script) {
                if boot {
                    self.boot_errors.push(format!("{}: {}", script, e));
                } else {
                    self.vm.borrow_mut().record_error(format!("{}: {}", script, e));
                }
            }
        }
        let calls = self.engine.borrow().ui.load_calls(&load.frames);
        let mut vm = self.vm.borrow_mut();
        ui::run_calls(&mut vm, calls);
        trace(&format!("ui file {} frames: onload {} ({} scripts)", path, load.frames.len(), load.scripts.len()));
    }

    /// `<Script file>` entries only (`ClientMgr:parseLuaFileInXml`).
    fn load_xml_scripts(&mut self, path: &str) -> Result<(), String> {
        let scripts = {
            let mut e = self.engine.borrow_mut();
            let mut fs = std::mem::take(&mut e.fs);
            let r = ui::FrameManager::xml_scripts(&mut fs, path);
            e.fs = fs;
            r
        }?;
        for script in scripts {
            if let Err(e) = self.load_lua(&script) {
                self.vm.borrow_mut().record_error(format!("{}: {}", script, e));
            }
        }
        Ok(())
    }

    /// Run every queued Lua call (events, globals, UI notifications) until
    /// the queue is empty. Never called while the engine is borrowed.
    /// Run the Lua data source of a `ListViewFrame`: the cell count after
    /// `initData`, then one `tableCellAtIndex` call per requested index (the
    /// callback builds the cell through `dequeueCell` + `CreateFrameByTemplate`
    /// and fills its content). Needs the engine released, hence the drain.
    fn load_list_cells(&mut self) {
        fn ints(r: Option<mlua::MultiValue>) -> Vec<f64> {
            r.map(|r| {
                r.into_iter()
                    .filter_map(|v| match v {
                        mlua::Value::Integer(i) => Some(i as f64),
                        mlua::Value::Number(n) => Some(n),
                        _ => None,
                    })
                    .collect()
            })
            .unwrap_or_default()
        }
        loop {
            let requests = self.engine.borrow_mut().ui.list_requests();
            if requests.is_empty() {
                return;
            }
            for (frame, reload, indexes) in requests {
                let name = self.engine.borrow().ui.frame(frame).map(|f| f.name.clone()).unwrap_or_default();
                if name.is_empty() {
                    continue;
                }
                let this = self.vm.borrow().handle_value(crate::game::ui::handles::frame(frame)).ok();
                let this_v = this.clone().unwrap_or(mlua::Value::Nil);
                if reload {
                    let count = {
                        let mut vm = self.vm.borrow_mut();
                        ints(vm.call_global_if_present(&format!("{name}_numberOfCellsInTableView"), mlua::MultiValue::from_vec(vec![this_v])))
                            .first()
                            .copied()
                            .unwrap_or(0.0)
                            .max(0.0) as usize
                    };
                    self.engine.borrow_mut().ui.list_reloaded(frame, count);
                    continue;
                }
                for idx in indexes {
                    let size = {
                        let mut vm = self.vm.borrow_mut();
                        let n = ints(vm.call_global_if_present(&format!("{name}_tableCellSizeForIndex"), mlua::MultiValue::from_vec(vec![this_v.clone(), mlua::Value::Integer(idx as i64)])));
                        (n.len() >= 4).then(|| (n[0] as f32, n[1] as f32, n[2] as f32, n[3] as f32))
                    };
                    let cell = {
                        let mut vm = self.vm.borrow_mut();
                        vm.call_global_if_present(&format!("{name}_tableCellAtIndex"), mlua::MultiValue::from_vec(vec![this_v.clone(), mlua::Value::Integer(idx as i64)]))
                            .and_then(|r| r.into_iter().next())
                            .and_then(|v| crate::ogre::script_vm::ScriptVm::take_handle(&v))
                            .and_then(|h| crate::game::ui::handles::frame_of(h))
                    };
                    self.engine.borrow_mut().ui.list_cell_loaded(frame, idx, cell, size);
                    if let Some(cell) = cell {
                        let mut e = self.engine.borrow_mut();
                        e.ui.show(cell, true);
                        e.queue_show_hide(cell);
                    }
                }
            }
        }
    }

    pub fn drain(&mut self) {
        for _ in 0..500 {
            self.load_list_cells();
            let ui_calls: Vec<ui::UiCall> = std::mem::take(&mut self.engine.borrow_mut().pending_ui_calls);
            if !ui_calls.is_empty() {
                let mut vm = self.vm.borrow_mut();
                ui::run_calls(&mut vm, ui_calls);
            }
            // XML documents requested by the scripts (`parseUIInXml` /
            // `parseLuaFileInXml`) before the events they may raise
            loop {
                let more = {
                    let mut e = self.engine.borrow_mut();
                    // `parseLuaFileInXml` keeps the push order (FIFO): the
                    // original drains its load queue front-first, and the
                    // last writer of a doubly-defined handler must be the
                    // toc's later file (`roleattr.lua` over
                    // `backpack.lua`), not the reverse
                    let job = if let Some(job) = e.pending_onload.pop_front() { Some(Job::Onload(job)) } else { e.pending_xml.pop_front().map(Job::Scripts) };
                    job
                };
                let Some(job) = more else { break };
                match job {
                    Job::Onload((path, load)) => self.finish_ui_xml(&path, load, false),
                    Job::Scripts(path) => {
                        if let Err(e) = self.load_xml_scripts(&path) {
                            // the shipped path lists name files that are not in
                            // the pack and empty placeholders: not script errors
                            if e.starts_with("ui xml not found:") || e.contains("no root element") {
                                trace(&format!("parseLuaFileInXml {path} skipped ({e})"));
                            } else {
                                self.vm.borrow_mut().record_error(format!("parseLuaFileInXml {path}: {e}"));
                            }
                        }
                    }
                }
            }
            let events: Vec<GameEvent> = self.engine.borrow_mut().events.drain_all();
            // one event at a time: the handlers read the body through
            // `GameEventQue:getCurEvent()`, which must be the event being
            // delivered (several are posted back-to-back when entering a world)
            for ev in &events {
                let calls = {
                    let mut e = self.engine.borrow_mut();
                    e.events.set_cur_by_id(ev.id);
                    let receivers = e.ui.frames.iter().filter(|f| f.registered.iter().any(|n| n.eq_ignore_ascii_case(&ev.name))).count();
                    trace(&format!("event {} ({} receivers)", ev.name, receivers));
                    e.ui.event_calls(ev)
                };
                if !calls.is_empty() {
                    let mut vm = self.vm.borrow_mut();
                    ui::run_calls(&mut vm, calls);
                }
            }
            let pending: Vec<PendingCall> = {
                let e = self.engine.borrow();
                let q = e.pending.clone();
                let mut guard = q.lock();
                std::mem::take(&mut *guard)
            };
            if pending.is_empty() {
                break;
            }
            let mut again: Vec<PendingCall> = Vec::new();
            let mut ui_calls: Vec<ui::UiCall> = Vec::new();
            for c in pending {
                match c.name.as_str() {
                    "__ui_showhide__" => {
                        let id = c.args.first().and_then(|a| match a {
                            PendingValue::Int(i) => Some(*i as u32),
                            _ => None,
                        });
                        if let Some(id) = id {
                            ui_calls.extend(self.engine.borrow().ui.show_hide_calls(id));
                        }
                    }
                    "__slider__" => {
                        let (id, v) = (c.args.first(), c.args.get(1));
                        if let (Some(PendingValue::Int(id)), Some(PendingValue::Num(v))) = (id, v) {
                            let id = *id as u32;
                            if let Some(code) = self.engine.borrow().ui.frame(id).and_then(|f| f.handler("OnValueChanged").map(str::to_string)) {
                                ui_calls.push(ui::UiCall { frame: id, handler: "OnValueChanged".into(), code, args: vec![ui::UiArg::Num(*v)] });
                            }
                        }
                    }
                    other => again.push(PendingCall { name: other.to_string(), args: c.args }),
                }
            }
            if !ui_calls.is_empty() {
                let mut vm = self.vm.borrow_mut();
                ui::run_calls(&mut vm, ui_calls);
            }
            {
                let e = self.engine.borrow();
                let q = e.pending.clone();
                q.lock().extend(again);
            }
            let mut vm = self.vm.borrow_mut();
            vm.run_pending();
            drop(vm);
        }
    }

    /// One frame of the headless host: timer, one simulation step of `dt`
    /// seconds, input, Lua drains, rendering.
    pub fn on_frame(&mut self, dt: f64) {
        if self.quit {
            return;
        }
        self.engine.borrow_mut().root.frame_begin();
        self.simulate(dt);
        self.render();
    }

    /// One frame of the desktop window loop. The engine's logic counts steps,
    /// not seconds (actors walk a fixed distance per step, skill cooldowns and
    /// the autosave counter tick per step, scripts see `getCurTick` grow by
    /// one), so the real time of the frame — `dt` seconds since the previous
    /// frame began — is turned into that many fixed [`SIM_STEP`]s however fast
    /// frames come, and one frame is rendered. `before_step` runs before every
    /// step (the host's scripted input, keyed to the step number). Returns the
    /// number of steps run.
    pub fn on_frame_timed(&mut self, dt: f64, mut before_step: impl FnMut(&mut App)) -> usize {
        if self.quit {
            return 0;
        }
        self.engine.borrow_mut().root.frame_begin();
        let steps = fixed_steps(&mut self.sim_lag, dt);
        for _ in 0..steps {
            if self.quit {
                break;
            }
            before_step(self);
            self.simulate(SIM_STEP);
        }
        self.render();
        steps
    }

    /// One simulation step of `dt` seconds: logic, `__tick__`, input, UI
    /// updates and the Lua they queue.
    fn simulate(&mut self, dt: f64) {
        trace(&format!("frame {} begin", self.frames + 1));
        let prof = std::env::var_os("MW_PROFILE").is_some();
        let mut t0 = std::time::Instant::now();
        self.engine.borrow_mut().tick(dt);
        lap("tick", &mut t0, prof);
        {
            let (sec, msec) = self.engine.borrow().time;
            let mut vm = self.vm.borrow_mut();
            vm.call_tick(sec, msec);
        }
        lap("__tick__", &mut t0, prof);
        self.drain();
        lap("drain1", &mut t0, prof);
        self.handle_input();
        let ui_calls = {
            let mut e = self.engine.borrow_mut();
            e.ui.update_calls(dt as f32)
        };
        {
            let mut vm = self.vm.borrow_mut();
            ui::run_calls(&mut vm, ui_calls);
        }
        lap("ui_update", &mut t0, prof);
        self.drain();
        lap("drain2", &mut t0, prof);
        self.frames += 1;
        if let Some(max) = self.max_frames {
            if self.frames >= max {
                self.quit = true;
            }
        }
    }

    /// Render the frame and write the screenshots requested for it.
    fn render(&mut self) {
        let prof = std::env::var_os("MW_PROFILE").is_some();
        let mut t0 = std::time::Instant::now();
        self.engine.borrow_mut().render();
        lap("render", &mut t0, prof);
        self.renders += 1;
        let requests = std::mem::take(&mut self.screenshot_requests);
        for path in requests {
            let save = if path.is_absolute() { path } else { self.engine.borrow().fs.data_dir().join(&path) };
            let _ = std::fs::create_dir_all(save.parent().unwrap_or(&save));
            if let Some(bytes) = self.png() {
                let _ = std::fs::write(&save, bytes);
            }
        }
    }

    /// Run a Lua snippet on the live script stack (`--lua`); the returned
    /// values are formatted as text.
    pub fn eval_lua(&mut self, code: &str) -> Result<Vec<String>, String> {
        let values = {
            let mut vm = self.vm.borrow_mut();
            vm.exec(code, "=(--lua)").map_err(|e| match e {
                mlua::Error::RuntimeError(m) => m,
                other => other.to_string(),
            })?
        };
        self.drain();
        Ok(values.iter().map(crate::ogre::script_vm::lua_tostring).collect())
    }

    /// PNG of the current frame (kept for the headless host / screenshots).
    pub fn png(&mut self) -> Option<Vec<u8>> {
        let png = self.engine.borrow().png();
        self.last_png = png.clone();
        png
    }

    /// Turn host input into UI handler calls.
    fn handle_input(&mut self) {
        let events: Vec<InputEvent> = self.engine.borrow_mut().input.take_events();
        for ev in events {
            match ev {
                InputEvent::TouchPressed { x, y, .. } => self.tap(x, y),
                InputEvent::Char(c) => self.typed(&c.to_string()),
                InputEvent::InsertText(text) => self.typed(&text),
                InputEvent::DeleteBackward => self.ui_calls(|ui| ui.backspace_calls()),
                InputEvent::KeyPressed { key, .. } => match key {
                    KeyCode::Backspace => self.ui_calls(|ui| ui.backspace_calls()),
                    KeyCode::Enter | KeyCode::DPadCenter => self.ui_calls(|ui| ui.enter_calls()),
                    KeyCode::Escape if self.quit_on_esc => self.quit = true,
                    KeyCode::Function(12) => self.screenshot_requests.push(PathBuf::from("data/screenshot.png")),
                    _ => {}
                },
                InputEvent::BackPressed => {
                    self.engine.borrow_mut().post_event(39, vec![]);
                }
                _ => {}
            }
        }
    }

    fn ui_calls(&mut self, f: impl FnOnce(&mut ui::FrameManager) -> Vec<ui::UiCall>) {
        let calls = {
            let mut e = self.engine.borrow_mut();
            f(&mut e.ui)
        };
        let mut vm = self.vm.borrow_mut();
        ui::run_calls(&mut vm, calls);
    }

    /// A tap / click at window pixel coordinates: hit test and handlers run
    /// right away. Input events themselves are injected by the hosts (and
    /// arrive here through `handle_input`); this must not feed one back into
    /// the input queue, or every frame would repeat the click. Returns
    /// whether a UI frame consumed the click (false = hit the world).
    pub fn click(&mut self, x: f32, y: f32) -> bool {
        let (calls, hit_name) = {
            let mut e = self.engine.borrow_mut();
            let (sx, sy) = (e.ui.screen_scale_x().max(1e-6), e.ui.screen_scale_y().max(1e-6));
            let (hit, calls) = e.ui.click_calls((x / sx).round() as i32, (y / sy).round() as i32);
            let name = hit.and_then(|id| e.ui.frame(id).map(|f| format!("{} ({})", f.name, f.kind)));
            (calls, name)
        };
        match &hit_name {
            Some(n) => trace(&format!("click ({x},{y}) -> {n}")),
            None => trace(&format!("click ({x},{y}) -> world")),
        }
        // the original UI framework played a click sound on every button hit
        if hit_name.as_ref().map(|n| n.contains("(Button)")).unwrap_or(false) {
            let crate::ogre::engine::Engine { sound, fs, .. } = &mut *self.engine.borrow_mut();
            let _ = sound.play_2d_loaded(fs, "sounds/ui/button/button_click.ogg", false, 0.8);
        }
        self.drain();
        let mut vm = self.vm.borrow_mut();
        ui::run_calls(&mut vm, calls);
        drop(vm);
        hit_name.is_some()
    }

    /// Scripted key press / release (movement testing; the same
    /// `InputManager` state real keyboard events produce).
    pub fn set_key(&mut self, key: &str, down: bool) {
        let code = crate::ogre::input::KeyCode::from_name(key);
        if down {
            self.engine.borrow_mut().input.on_key_down(code, crate::ogre::input::Modifiers::default());
        } else {
            self.engine.borrow_mut().input.on_key_up(code, crate::ogre::input::Modifiers::default());
        }
    }

    /// A tap from any source: UI first, then the world when in a game.
    pub fn tap(&mut self, x: f32, y: f32) {
        let consumed = self.click(x, y);
        if !consumed && self.engine.borrow().game.stage == crate::game::game::Stage::Survive && !self.quit {
            self.game_click(x, y);
        }
    }

    /// A click that no UI frame consumed while in a world: aim through the
    /// clicked pixel and interact with the block under it (open containers,
    /// or dig in creative mode).
    fn game_click(&mut self, x: f32, y: f32) {
        use crate::game::event::EventValue as V;
        trace(&format!("game_click at ({x},{y})"));
        let interact = {
            let mut e = self.engine.borrow_mut();
            let (w, h) = e.screen_size();
            let cam = e.camera.clone();
            let tan_half = (cam.config.fov.max(10.0).min(150.0) * 0.5).to_radians().tan();
            let aspect = w as f32 / h.max(1) as f32;
            let up = crate::ogre::math::Vec3::new(0.0, 1.0, 0.0);
            let f = cam.dir;
            let right = up.cross(f).normalize();
            let cam_up = f.cross(right);
            let ndc_x = (x / w as f32) * 2.0 - 1.0;
            let ndc_y = (1.0 - y / h as f32) * 2.0 - 1.0;
            let dir = (f + right * (ndc_x * tan_half * aspect) + cam_up * (ndc_y * tan_half)).normalize();
            trace(&format!("game_click eye {:?} dir {:?}", cam.eye, cam.dir));
            // a mob under the crosshair gets hit instead of the block
            if let Some(mob) = e.aim_actor(cam.eye, dir, 5.0 * crate::game::world::physics::BLOCK_SIZE) {
                e.attack_actor(mob);
                return;
            }
            let hit = {
                let e2 = &mut *e;
                let (world, defs) = (&mut e2.world, &e2.defs);
                crate::game::world::physics::raycast_click(world, defs, cam.eye, dir, 16.0 * crate::game::world::physics::BLOCK_SIZE)
            };
            hit.map(|h| (h.id, h.block))
        };
        trace(&format!("game_click ray hit: {:?}", interact));
        let Some((id, block)) = interact else { return };
        trace(&format!("game click block {} at {:?}", id, block));
        // container blocks open their GUI (`GE_OPEN_CONTAINER`): chests,
        // furnaces, the craft table, the emitter and the sensors (a click
        // with the wrench switches a value sensor's type instead, as the
        // original's `BlockSensorValue::onTrigger` does)
        const STORAGE_START: i64 = 3000;
        const FURNACE_START: i64 = 9000;
        const CRAFT_START: i64 = 4000;
        const EMITTER_START: i64 = 20000;
        const SENSOR_START: i64 = 22000;
        const SENSOR_VALUE_START: i64 = 36000;
        let (base, opened) = match id {
            801 | 730 | 734 | 845 | 846 | 1055 | 1056 => (STORAGE_START, true),
            802 | 9000 => (FURNACE_START, true),
            800 => (CRAFT_START, true),
            717 | 720 => (EMITTER_START, true),
            1168 => (SENSOR_START, true),
            1169..=1171 => (SENSOR_VALUE_START, true),
            _ => (0, false),
        };
        let wrench = matches!(id, 1169..=1171) && self.engine.borrow().player.cur_item == 11070;
        // circuit blocks react to a click (`BlockMaterial::onTrigger`):
        // levers toggle, buttons press, doors open …
        let triggered = (!opened || wrench) && {
            let e = &mut *self.engine.borrow_mut();
            e.world.trigger_block(&e.defs, block)
        };
        if triggered {
            return;
        }
        if opened {
            let handle = self.engine.borrow_mut().open_container_handle(block);
            if let Some(h) = handle {
                if let Ok(vm) = self.vm.try_borrow_mut() {
                    let _ = vm.set_global_handle("OpenContainer", h);
                }
            }
            if let Some(eid) = crate::game::event::event_id("GE_OPEN_CONTAINER") {
                self.engine.borrow_mut().post_event(eid, vec![("opencontainer".to_string(), V::Table(vec![("baseindex".to_string(), V::Int(base)), ("blockid".to_string(), V::Int(id as i64))]))]);
            }
        } else if self.engine.borrow().world.game_mode().is_creative() {
            // dig: destroy + the block family's dig sound (grass / stone / wood …)
            let (destroyed, sfx, n) = {
                let crate::ogre::engine::Engine { world, defs, seed_rand, .. } = &mut *self.engine.borrow_mut();
                let destroyed = world.destroy_block(block.x, block.y, block.z, defs);
                let n = 1 + seed_rand.below(5) as i64;
                (destroyed, Self::dig_sound(id), n)
            };
            if destroyed {
                self.engine.borrow_mut().block_broken(block.x, block.y, block.z, id);
                if let Some(sfx) = sfx {
                    let name = format!("sounds/blocks/{}{}.ogg", sfx, n);
                    let crate::ogre::engine::Engine { sound, fs, .. } = &mut *self.engine.borrow_mut();
                    let _ = sound.play_2d_loaded(fs, &name, false, 1.0);
                }
            }
        }
    }

    /// Dig-sound family of a block id (`sounds/blocks/<family>N.ogg`).
    fn dig_sound(id: i32) -> Option<&'static str> {
        let family = match id {
            100 | 101 | 102 | 103 | 224 | 226 | 227 | 229 | 230 | 234 | 236 | 239..=242 | 255 | 212..=221 => "grass",
            1 | 104 | 105 | 112 | 116 | 505 | 536 | 633..=648 | 9000..=9999 => "stone",
            200..=203 | 251..=254 | 534 | 535 | 538 | 548 | 549 | 569 | 812 | 814 | 817 | 820 => "wood",
            106 | 124 | 125 | 667 => "sand",
            122 | 123 => "snow",
            107 => "gravel",
            600 | 828 => "cloth",
            813 => "ladder",
            _ => return None,
        };
        Some(family)
    }

    fn typed(&mut self, text: &str) {
        self.ui_calls(|ui| ui.typed_calls(text));
    }

    /// Does the focused edit box want the soft keyboard / IME?
    pub fn ime_wanted(&self) -> bool {
        self.engine.borrow().input.ime_wanted()
    }

    pub fn screen_size(&self) -> (u32, u32) {
        self.engine.borrow().screen_size()
    }

    pub fn request_screenshot(&mut self, path: impl Into<PathBuf>) {
        self.screenshot_requests.push(path.into());
    }

    /// Resize the render target (window resize / `--size`).
    pub fn set_screen(&mut self, w: u32, h: u32) {
        self.engine.borrow_mut().reset_render(w, h);
    }

    /// One-line status for the window title.
    pub fn summary_short(&self) -> String {
        let e = self.engine.borrow();
        format!("{} fps · {} · frame {}", e.root.timer.fps() as u32, e.game.type_name(), self.frames)
    }

    pub fn summary(&self) -> String {
        let e = self.engine.borrow();
        let vm = self.vm.borrow();
        format!(
            "frames={} stage={} lua={} ui_frames={} ui_visible={} {} {}",
            self.frames,
            e.game.type_name(),
            vm.stats_line(),
            e.ui.frame_count(),
            e.ui.stats.visible,
            e.stats_line(),
            format!("boot_errors={}", self.boot_errors.len())
        )
    }

    pub fn shutdown(&mut self) {
        self.drain();
        let mut vm = self.vm.borrow_mut();
        let _ = vm.call_named("Exit", vec![]);
        drop(vm);
        self.drain();
        self.engine.borrow_mut().term();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fixed_steps_follow_real_time() {
        // 30 steps per second whatever the frame rate
        let mut lag = 0.0;
        assert_eq!(fixed_steps(&mut lag, 0.0), 0, "no time, no step");
        assert_eq!(fixed_steps(&mut lag, -1.0), 0, "a negative delta is ignored");
        assert_eq!(fixed_steps(&mut lag, 0.05), 1, "1.5 steps: one, half kept");
        assert!(lag > 0.016 && lag < 0.017, "lag {lag}");
        assert_eq!(fixed_steps(&mut lag, 0.02), 1, "the kept half completes a step");
        assert!(lag < SIM_STEP, "lag {lag}");
        assert_eq!(fixed_steps(&mut lag, 0.2), 6);
        assert_eq!(fixed_steps(&mut lag, 10.0), 7, "a long stall catches up at most 0.25 s");
        assert!(lag < SIM_STEP, "lag {lag}");
        // two seconds at each of these frame rates: 60 steps, give or take rounding
        for fps in [200.0, 100.0, 45.0, 30.0, 7.0] {
            let mut lag = 0.0;
            let frames = (fps * 2.0) as usize;
            let steps: usize = (0..frames).map(|_| fixed_steps(&mut lag, 1.0 / fps)).sum();
            assert!((59..=60).contains(&steps), "{fps} fps: {steps} steps in two seconds");
        }
    }
}

