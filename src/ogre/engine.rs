//! `Ogre::Engine` — the engine singleton (`Ogre::Root` + the game layer).
//!
//! One [`Engine`] owns every subsystem: file system, data tables, world,
//! actors, inventory, events, client state, camera, UI, network state
//! managers, audio and input. Lua never touches it directly: the binding
//! layer (see [`crate::lua_bindings`]) borrows it for the duration of one
//! native call through [`crate::ogre::script_vm::engine`], and calls back
//! into Lua only through the *pending call* queue drained by the host between
//! Lua runs (so the engine is never borrowed while Lua executes).

use std::collections::HashMap;
use std::rc::Rc;
use std::path::Path;

use parking_lot::Mutex as PMutex;

use crate::game::account::ClientAccountMgr;
use crate::game::actor::ActorMgr;
use crate::game::camera::{CameraManager, CameraNode};
use crate::game::def::DefManager;
use crate::game::event::{EventValue, GameEventQue};
use crate::game::game::ClientGame;
use crate::game::item::{BackPack, Container};
use crate::game::manager::{AchievementManager, ClientManager, CutScenesMgr, DebugDataMgr, MapMarkingMgr, ModManager};
use crate::game::net::{ClientCsmgr, ClientOwWorld, HttpMgr};
use crate::game::permits::PermitsManager;
use crate::game::player::PlayerControl;
use crate::game::record::RecordPkgManager;
use crate::game::snapshot::SnapshotMgr;
use crate::game::ui::{FrameId, FrameManager, RegionId};
use crate::game::world::{ChunkGenerator, World};
use crate::ogre::input::InputManager;
use crate::ogre::math::{Color, IVec3, Vec3};
use crate::ogre::render::{Canvas, MemoryTarget, RenderTarget};
use crate::ogre::root::{AppConfig, Root};
use crate::ogre::script_vm::{PendingCall, PendingValue};
use crate::ogre::sound::SoundSystem;

/// A Lua-exposed engine object. Handles are opaque numbers for scripts; the
/// class name stored with each object drives method resolution.
#[derive(Clone, Debug, PartialEq)]
pub enum Object {
    World,
    Player,
    BackPack,
    Actor(u32),
    Container(IVec3),
    Frame(FrameId),
    Region(RegionId),
    /// `Ogre::Vector3` / `tagRect_ToLua` style value objects.
    Vec3(Vec3),
    Colour(Color),
    /// A row of a `csvdef` table (`ItemDef`, `BlockDef`, …).
    DefRow { table: &'static str, id: i32 },
    /// Reference into the current `GameEvent` body (path of keys).
    EventRef(Vec<String>),
    /// `ScriptIntArray`.
    IntArray(Vec<i32>),
    CameraConfig,
    CameraNode(usize),
    /// `tagRect_ToLua` value.
    Rect { left: f32, top: f32, right: f32, bottom: f32 },
    /// A backpack grid by index.
    Grid(i32),
    ConstAtLua,
    /// Singleton of a class without dedicated state (stubs only).
    Class(&'static str),
}

/// Handle table: (class, object, generation). Handle = index | generation << 32.
#[derive(Default)]
pub struct HandleStore {
    rows: Vec<(&'static str, Option<Object>, u32)>,
    free: Vec<u32>,
}

impl HandleStore {
    pub fn alloc(&mut self, class: &'static str, obj: Object) -> u64 {
        let gen;
        let idx = match self.free.pop() {
            Some(i) => {
                gen = self.rows[i as usize].2.wrapping_add(1);
                self.rows[i as usize] = (class, Some(obj), gen);
                i
            }
            None => {
                gen = 1;
                self.rows.push((class, Some(obj), gen));
                (self.rows.len() - 1) as u32
            }
        };
        idx as u64 | (gen as u64) << 32
    }
    pub fn get(&self, h: u64) -> Option<&Object> {
        self.row(h).and_then(|r| r.1.as_ref())
    }
    pub fn get_mut(&mut self, h: u64) -> Option<&mut Object> {
        let idx = (h & 0xFFFF_FFFF) as usize;
        let gen = (h >> 32) as u32;
        let rows = &mut self.rows;
        let r = rows.get_mut(idx)?;
        (r.2 == gen && gen != 0).then(|| r.1.as_mut()).flatten()
    }
    pub fn class(&self, h: u64) -> Option<&'static str> {
        self.row(h).map(|r| r.0)
    }
    fn row(&self, h: u64) -> Option<&(&'static str, Option<Object>, u32)> {
        let idx = (h & 0xFFFF_FFFF) as usize;
        let gen = (h >> 32) as u32;
        self.rows.get(idx).filter(|r| r.2 == gen && gen != 0)
    }
    pub fn release(&mut self, h: u64) -> bool {
        let idx = (h & 0xFFFF_FFFF) as usize;
        let gen = (h >> 32) as u32;
        if let Some(r) = self.rows.get_mut(idx) {
            if r.2 == gen && r.1.is_some() {
                r.1 = None;
                self.free.push(idx as u32);
                return true;
            }
        }
        false
    }
    pub fn len(&self) -> usize {
        self.rows.iter().filter(|r| r.1.is_some()).count()
    }
    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }
}

/// Statistics of native API usage (how much of the catalog is exercised).
#[derive(Clone, Debug, Default)]
pub struct EngineStats {
    pub stub_calls: u64,
    pub stub_members: usize,
    pub impl_calls: u64,
    pub events_posted: u64,
    pub ui_handlers: u64,
    pub frames: u64,
}

/// `Ogre::Engine`.
pub struct Engine {
    pub root: Root,
    pub fs: crate::ogre::filesystem::FileSystem,
    pub defs: DefManager,
    pub world: World,
    pub actors: ActorMgr,
    pub player: PlayerControl,
    pub backpack: BackPack,
    pub events: GameEventQue,
    pub game: ClientGame,
    pub manager: ClientManager,
    pub camera: CameraManager,
    pub ui: FrameManager,
    pub cs: ClientCsmgr,
    pub ow_world: ClientOwWorld,
    pub http: HttpMgr,
    pub account: ClientAccountMgr,
    pub permits: PermitsManager,
    pub record: RecordPkgManager,
    pub snapshot: SnapshotMgr,
    pub achievements: AchievementManager,
    pub mapmarks: MapMarkingMgr,
    pub debug: DebugDataMgr,
    pub mods: ModManager,
    pub cutscenes: CutScenesMgr,
    pub sound: SoundSystem,
    pub input: InputManager,
    pub objects: HandleStore,
    pub pending: Rc<PMutex<Vec<PendingCall>>>,
    /// Native calls per (module, member); only counted when `MW_PROFILE` is set.
    pub impl_counts: std::collections::HashMap<(String, String), u64>,
    pub stub_counts: HashMap<(String, String), u32>,
    pub stats: EngineStats,
    /// (seconds, milliseconds) since start — passed to `__init__`/`__tick__`.
    pub time: (i64, i64),
    pub time_secs: f64,
    pub headless: bool,
    pub paused: bool,
    pub running: bool,
    /// Ticks since the last world autosave.
    pub save_tick: u64,
    /// Strings exposed through `LuaInterface`.
    pub stdio_root: String,
    pub url: String,
    pub device_id: String,
    pub clt_type: String,
    pub version: String,
    /// `ClientMgr:setAccount`/`AccountManager` cache for `getAccountName`.
    pub account_name: String,
    pub account_passwd: String,
    pub role_info: String,
    pub user_data_str: String,
    pub tip_cache: Vec<String>,
    pub target: MemoryTarget,
    /// `get_lua_const` table name cache.
    pub const_language: String,
    /// `DefManager:setCurAccordEnchants` state.
    pub accord_enchants: Vec<(i32, i32)>,
    /// `WorldManager` script variables (16 slots).
    pub script_vars: [f64; 16],
    /// `WorldManager` totem points and blueprints.
    pub totem_points: Vec<(f32, f32)>,
    pub blueprints: Vec<(String, Vec<IVec3>)>,
    /// Globals bindings asked to set; applied by the dispatcher right after
    /// the call (the engine is never borrowed while Lua runs).
    pub lua_globals: Vec<(String, EventValue)>,
    pub seed_rand: crate::util::rng::RandomGenerator,
    // well-known handles
    pub h_world: u64,
    pub h_player: u64,
    pub h_backpack: u64,
    pub h_player_attrib: u64,
    pub h_camera_config: u64,
}

impl Engine {
    /// Create the engine: data tables, an empty main-menu world, the UI and
    /// all managers. Lua bindings are installed separately (`App::boot`).
    pub fn new(assets: &Path, data: &Path, headless: bool, quiet: bool) -> Engine {
        let root = Root::new(assets, data, headless, quiet);
        let mut fs = crate::ogre::filesystem::FileSystem::new(assets.to_path_buf(), data.to_path_buf());
        for pkg in &root.config.packages {
            let p = assets.join(pkg);
            if p.exists() {
                let _ = fs.add_package_file(&p);
            }
        }
        let mut defs = DefManager::new();
        let loaded = defs.load_all(&mut fs);
        root.logger.info("DefManager", format!("{} tables loaded, {} missing", loaded, defs.missing_tables().len()));
        let terrgen = fs.read_bytes("terrgen.xml").unwrap_or_default();
        let generator = ChunkGenerator::for_map_id(&defs, crate::game::map_id::GROUND, 1, &terrgen);
        let world = World::new(crate::game::world::WorldDesc::default(), generator);
        let mut manager = ClientManager::with_platform(crate::game::manager::PLATFORM_LINUXPC, !headless);
        manager.settings = root.config.settings.clone();
        // the original client runs in normal mode in every host; `MINIWORLD_CLIENT_MODE=api`
    // selects the embedding mode, in which the script services skip their UI
    manager.mode = if std::env::var("MINIWORLD_CLIENT_MODE").as_deref() == Ok("api") { crate::game::manager::MODE_API } else { crate::game::manager::MODE_NORMAL };
        manager.data_dir = data.to_string_lossy().into_owned();
        let cfg: &AppConfig = &root.config;
        let ui = FrameManager::new(cfg.width, cfg.height);
        let mut sound = SoundSystem::new(None, 44100, 2);
        sound.add_decoder(Box::new(crate::ogre::sound::OggVorbisDecoder));
        if !cfg.silent && !headless {
            let wav = data.join("miniworld-audio.wav");
            sound.set_backend(Some(Box::new(crate::ogre::sound::WaveFileBackend::new(wav))));
        }
        let _ = sound.init();
        let mut objects = HandleStore::default();
        let h_world = objects.alloc("World", Object::World);
        let h_player = objects.alloc("PlayerControl", Object::Player);
        let h_backpack = objects.alloc("BackPack", Object::BackPack);
        let h_player_attrib = objects.alloc("PlayerAttrib", Object::Class("PlayerAttrib"));
        let h_camera_config = objects.alloc("CameraConfig", Object::CameraConfig);
        Engine {
            headless,
            paused: false,
            running: true,
            fs,
            defs,
            world,
            actors: ActorMgr::new(),
            player: PlayerControl::new(0, "player"),
            backpack: BackPack::new(),
            events: GameEventQue::new(),
            game: ClientGame::new(),
            manager,
            camera: CameraManager::new(),
            ui,
            cs: ClientCsmgr::new(),
            ow_world: ClientOwWorld::new(),
            http: HttpMgr::new(),
            account: ClientAccountMgr::new(),
            permits: PermitsManager::new(),
            record: RecordPkgManager::new(),
            snapshot: SnapshotMgr::new(),
            achievements: AchievementManager::new(),
            mapmarks: MapMarkingMgr::new(),
            debug: DebugDataMgr::new(),
            mods: ModManager::new(),
            cutscenes: CutScenesMgr::new(),
            sound,
            input: InputManager::new(),
            objects,
            pending: Rc::new(PMutex::new(Vec::new())),
            stub_counts: HashMap::new(),
            impl_counts: HashMap::new(),
            stats: EngineStats::default(),
            time: (0, 0),
            time_secs: 0.0,
            save_tick: 0,
            stdio_root: data.to_string_lossy().into_owned(),
            url: String::new(),
            device_id: format!("mw-{:08x}", std::process::id() as u32),
            clt_type: "1".into(),
            version: crate::CLIENT_VERSION.to_string(),
            account_name: String::new(),
            account_passwd: String::new(),
            role_info: String::new(),
            user_data_str: String::new(),
            tip_cache: Vec::new(),
            target: MemoryTarget::default(),
            const_language: "ZhCn".into(),
            accord_enchants: Vec::new(),
            script_vars: [0.0; 16],
            totem_points: Vec::new(),
            blueprints: Vec::new(),
            lua_globals: Vec::new(),
            seed_rand: crate::util::rng::RandomGenerator::from_seed(1),
            h_world,
            h_player,
            h_backpack,
            h_player_attrib,
            h_camera_config,
            root,
        }
    }

    pub fn log(&self) -> &crate::ogre::log::Logger {
        &self.root.logger
    }

    /// Asset read (source dirs first, then the data dir).
    pub fn read_asset(&mut self, path: &str) -> Option<Vec<u8>> {
        self.fs.read_bytes(path)
    }

    /// Queue a Lua call to run once the engine is no longer borrowed.
    pub fn queue_call(&self, name: &str, args: Vec<PendingValue>) {
        self.pending.lock().push(PendingCall { name: name.to_string(), args });
    }
    pub fn queue_len(&self) -> usize {
        self.pending.lock().len()
    }
    /// Set a Lua global as soon as the current binding returns.
    pub fn set_lua_global(&mut self, name: &str, value: impl Into<EventValue>) {
        self.lua_globals.push((name.to_string(), value.into()));
    }
    /// Queue a global for the next drain (works while `&self` only).
    pub fn set_global(&self, name: &str, value: PendingValue) {
        self.queue_call("__setglobal__", vec![PendingValue::Str(name.to_string()), value]);
    }

    /// `GameEventQue::postXxx`: queue the event, notify `__event__` and
    /// registered UI frames when the host drains the queue.
    pub fn post_event(&mut self, id: i32, body: Vec<(String, EventValue)>) {
        self.stats.events_posted += 1;
        let ev = self.events.post(id, body, self.time_secs);
        self.queue_call("__event__", vec![PendingValue::Int(ev.id as i64), PendingValue::Str(ev.name.clone())]);
    }

    /// Record that a catalog member without an implementation was called.
    pub fn stub(&mut self, module: &str, member: &str, argc: usize) {
        self.stats.stub_calls += 1;
        let key = (module.to_string(), member.to_string());
        let count = self.stub_counts.entry(key).or_insert(0);
        *count += 1;
        if *count == 1 {
            self.stats.stub_members += 1;
            self.root.logger.debug("stub", format!("{}.{} ({} args) — not implemented in this build", module, member, argc));
        }
    }

    pub fn object(&self, h: u64) -> Option<&Object> {
        self.objects.get(h)
    }
    /// Frame kinds that are tolua classes of their own (anything else is a
    /// plain `Frame`).
    pub const UI_FRAME_KINDS: &[&str] = &["Frame", "Button", "CheckButton", "EditBox", "ScrollFrame", "SlidingFrame", "Slider", "ProgressBar", "Model", "SimpleHTML", "StatusBar", "Cooldown", "GameTooltip", "MessageFrame", "ScrollingMessageFrame", "ColorSelect", "DressUpModel"];

    /// tolua class of a handle: UI frames / regions are classified by their
    /// encoded handle and kind, everything else by its object row.
    pub fn class_of(&self, h: u64) -> Option<&'static str> {
        use crate::game::ui::handles;
        if let Some(f) = handles::frame_of(h) {
            let frame = self.ui.frame(f)?;
            let kind = frame.kind.as_str();
            return Some(Self::UI_FRAME_KINDS.iter().find(|k| **k == kind).copied().unwrap_or("Frame"));
        }
        if let Some(r) = handles::region_of(h) {
            return match self.ui.region(r).map(|r| &r.kind) {
                Some(crate::game::ui::RegionKind::FontString(_)) => Some("FontString"),
                Some(crate::game::ui::RegionKind::Texture(_)) => Some("Texture"),
                None => None,
            };
        }
        self.objects.class(h)
    }
    pub fn alloc(&mut self, class: &'static str, obj: Object) -> u64 {
        self.objects.alloc(class, obj)
    }
    pub fn actor_handle(&mut self, id: u32) -> u64 {
        self.alloc("ClientActor", Object::Actor(id))
    }
    pub fn frame_handle(id: FrameId) -> u64 {
        crate::game::ui::handles::frame(id)
    }
    pub fn region_handle(id: RegionId) -> u64 {
        crate::game::ui::handles::region(id)
    }

    /// Spawn the main player at the world spawn and register the actor.
    pub fn spawn_main_player(&mut self) -> u32 {
        if self.actors.main_player().is_some() {
            return self.actors.main_player;
        }
        let spawn = self.world.chunk_proper_spawn_pos(0, 0, &self.defs);
        let pos = crate::ogre::math::block_center(spawn) + Vec3::new(0.0, 50.0, 0.0);
        let id = self.actors.spawn_player(self.player.uin, &self.player.nick, pos, true, &self.defs);
        self.camera.target = pos + Vec3::new(0.0, 70.0, 0.0);
        self.camera.update();
        id
    }

    /// `gotoGame`: switch the stage and queue the Lua stage callbacks the
    /// original engine called from C++ — `<old>_Quit()` before the switch and
    /// `<new>_Enter()` right after it (`replaytheater.lua`: "都是在c++中调用").
    /// They are what shows the in-game HUD (`SurviveGame_Enter` →
    /// `PlayMainFrame`), the lobby after leaving a world, and hides the lobby
    /// float buttons in-game. The callbacks run from the pending-call queue
    /// once the current native call has returned.
    pub fn switch_stage(&mut self, name: &str) -> bool {
        use crate::game::game::Stage;
        let old = self.game.type_name().to_string();
        let had_stage = self.game.stage != Stage::None;
        let ok = self.game.goto_stage(name, self.time_secs);
        let new = self.game.type_name().to_string();
        if had_stage && old != new {
            self.queue_call(&format!("{}_Quit", old), Vec::new());
        }
        if ok {
            self.queue_call(&format!("{}_Enter", new), Vec::new());
        }
        // `ClientCurGame` is the stage object: its class follows the stage so
        // that stage-specific members resolve (`SurviveGame:getNumPlayerBriefInfo`,
        // `MainMenuStage:…` are registered below `ClientGame` in the catalog)
        let class: &'static str = match self.game.stage {
            Stage::Survive => "SurviveGame",
            Stage::MainMenu => "MainMenuStage",
            Stage::SimpleLoading => "SimpleLoadingStage",
            Stage::None => "ClientGame",
        };
        let h = self.alloc(class, Object::Class(class));
        self.set_lua_global("ClientCurGame", crate::game::event::EventValue::Handle(h));
        ok
    }

    /// Enter (or create and enter) a world: the original did this natively —
    /// load the map, report loading progress, switch to the `SurviveGame`
    /// stage, drop the player at the spawn and notify the scripts. Chunks
    /// already saved under `worlds/w<owid>` replace the generated ones.
    pub fn enter_world(&mut self, desc: &crate::game::world::WorldDesc) {
        let terrgen = self.fs.read_bytes("terrgen.xml").unwrap_or_default();
        let seed = if desc.seed != 0 { desc.seed } else { 1 };
        let generator = crate::game::world::ChunkGenerator::for_map_id(&self.defs, desc.map_id, seed, &terrgen);
        self.world = crate::game::world::World::new(desc.clone(), generator);
        self.actors = crate::game::actor::ActorMgr::new();
        self.account.cur_world = Some(desc.clone());
        self.save_tick = 0;
        self.spawn_main_player();
        // `SurviveGame_Enter` is queued here and runs after the events below
        // have been delivered (the host drains events before pending calls)
        self.switch_stage("SurviveGame");
        // world saves live in the original's directory layout; existing
        // regions around the spawn replace generated chunks
        let save_dir = format!("worlds/w{}", desc.owid);
        let (px, pz) = (self.actors.main_player, 0i32);
        let _ = px;
        for cx in -2..=2 {
            for cz in -2..=2 {
                self.world.load_region_file(&mut self.fs, &save_dir, cx, cz);
            }
        }
        use crate::game::event::EventValue as V;
        // hide the loading screen (progress -2 = "done, hide")
        if let Some(id) = crate::game::event::event_id("GE_LOAD_PROGRESS") {
            self.post_event(id, vec![("loadprogress".to_string(), V::Table(vec![("progress".to_string(), V::Int(-2))]))]);
        }
        if let Some(id) = crate::game::event::event_id("GIE_ENTER_WORLD") {
            self.post_event(id, vec![("enterworld".to_string(), V::Table(vec![("mapid".to_string(), V::Int(desc.map_id as i64))]))]);
        }
        if let Some(id) = crate::game::event::event_id("GE_MAP_LOADED_RESULT") {
            self.post_event(id, vec![("maploadedresult".to_string(), V::Table(vec![("result".to_string(), V::Int(1)), ("fromowid".to_string(), V::Int(0))]))]);
        }
        if let Some(id) = crate::game::event::event_id("GE_WORLD_CHANGE") {
            self.post_event(id, vec![("worldchange".to_string(), V::Table(vec![("owid".to_string(), V::Int(desc.owid))]))]);
        }
        // the native code hands the freshly built backpack to the scripts on
        // entry (`grid_index` < 0 = every grid); this is what refreshes the
        // shortcut bar (`ShortCutFrame_UpdateAllGrids`)
        if let Some(id) = crate::game::event::event_id("GE_BACKPACK_CHANGE") {
            self.post_event(id, vec![("backpack".to_string(), V::Table(vec![("grid_index".to_string(), V::Int(-1))]))]);
        }
        // demo interactive props straight ahead of the spawn view (yaw 0
        // looks along +z): a crafting table and two chests, so there is
        // always something clickable to open a GUI
        let spawn = self.world.chunk_proper_spawn_pos(0, 0, &self.defs);
        for (dx, dz, id) in [(0i32, 3i32, 800i32), (0, 3, 800), (0, 4, 801), (1, 4, 801)] {
            let (x, z) = (spawn.x + dx, spawn.z + dz);
            let surface = self.world.surface_y(x, z, &self.defs);
            let pos = crate::ogre::math::IVec3::new(x, surface + 1, z);
            self.world.set_block_all(x, surface + 1, z, id, 0, &self.defs);
            if id == 801 {
                self.world.open_container(pos, "WorldStorageBox", crate::game::item::CONTAINER_SIZE);
            }
        }
    }

    /// Actor position helper used by the bindings.
    pub fn actor_pos(&self, id: u32) -> Option<Vec3> {
        self.actors.get(id).map(|a| a.pos)
    }

    /// Open (or create) a container at a block.
    pub fn container(&mut self, pos: IVec3) -> Option<&mut Container> {
        if self.world.get_block_id(pos.x, pos.y, pos.z, &self.defs) <= 0 {
            return None;
        }
        Some(self.world.open_container(pos, "WorldContainer", crate::game::item::CONTAINER_SIZE))
    }

    /// Open (or create) the container at a block and hand out its Lua handle:
    /// the original published the opened container as the `OpenContainer`
    /// global for the `GE_OPEN_CONTAINER` handlers.
    pub fn open_container_handle(&mut self, pos: IVec3) -> Option<u64> {
        self.container(pos)?;
        // the opened container is the client-side object (`needSetPassword`,
        // `getText`, … live on `ClientWorldContainer` in the catalog)
        Some(self.alloc("ClientWorldContainer", Object::Container(pos)))
    }

    // ---- frame loop --------------------------------------------------------
    /// Advance time and the simulation by `dt` seconds (hosts call this per
    /// frame, before Lua and rendering).
    pub fn tick(&mut self, dt: f64) {
        let dt = dt * self.debug.speed as f64;
        if self.paused || self.debug.pause {
            return;
        }
        self.time_secs += dt;
        self.time = (self.time_secs as i64, ((self.time_secs * 1000.0) as i64) % 1000);
        self.manager.frame_count += 1;
        self.manager.cur_tick += 1;
        self.manager.partial_tick = ((self.time_secs * 20.0) % 1.0) as f32;
        self.sound.pump();
        self.cutscenes.tick((dt * 1000.0) as i64);
        self.player.tick_cooldowns(1);
        if self.game.stage == crate::game::game::Stage::Survive {
            self.world.tick(&self.defs);
            self.control_main_player(dt);
            self.save_tick += 1;
            if self.save_tick >= 600 {
                self.save_tick = 0;
                self.save_world();
            }
        }
        let expired = self.actors.tick(&mut self.world, &self.defs, &mut self.seed_rand);
        for (actor, buffs) in expired {
            let ids: String = buffs.iter().map(|b| b.to_string()).collect::<Vec<_>>().join(",");
            let body = vec![("buffchange".to_string(), EventValue::Table(vec![("actorid".into(), EventValue::Int(actor as i64)), ("buffids".into(), EventValue::Str(ids))]))];
            self.post_event(51, body);
        }
        if let Some(p) = self.actors.main_player() {
            self.player.on_ground = p.is_on_ground();
            self.player.attrib = p.attrib.clone();
            self.camera.target = p.pos + Vec3::new(0.0, 70.0, 0.0);
        }
        self.camera.update();
    }

    /// Keyboard-driven main player: WASD walks relative to the camera, the
    /// arrow keys turn (mouse look is handled by the desktop host), Space
    /// jumps. `dt` in seconds.
    fn control_main_player(&mut self, dt: f64) {
        use crate::ogre::input::KeyCode;
        let dt = dt as f32;
        // camera look with the arrow keys
        if self.input.is_key_down(KeyCode::Left) {
            self.camera.add_yaw(-120.0 * dt);
        }
        if self.input.is_key_down(KeyCode::Right) {
            self.camera.add_yaw(120.0 * dt);
        }
        if self.input.is_key_down(KeyCode::Up) {
            self.camera.add_pitch(-70.0 * dt);
        }
        if self.input.is_key_down(KeyCode::Down) {
            self.camera.add_pitch(70.0 * dt);
        }
        let strafe = (self.input.is_key_down(KeyCode::Char('d')) as i32 - self.input.is_key_down(KeyCode::Char('a')) as i32) as f32;
        let forward = (self.input.is_key_down(KeyCode::Char('w')) as i32 - self.input.is_key_down(KeyCode::Char('s')) as i32) as f32;
        let jump = self.input.is_key_down(KeyCode::Space);
        let Some(p) = self.actors.main_player_mut() else { return };
        p.yaw = self.camera.yaw;
        p.pitch = self.camera.pitch;
        if forward == 0.0 && strafe == 0.0 && !jump {
            return;
        }
        let mut fwd = Vec3::new(self.camera.dir.x, 0.0, self.camera.dir.z);
        let fl = (fwd.x * fwd.x + fwd.z * fwd.z).sqrt();
        if fl > 1e-4 {
            fwd.x /= fl;
            fwd.z /= fl;
        } else {
            fwd = Vec3::new(0.0, 0.0, 1.0);
        }
        let right = Vec3::new(fwd.z, 0.0, -fwd.x);
        let speed = 4.3 * crate::game::world::physics::BLOCK_SIZE * (1.0 + 0.3 * self.input.is_key_down(KeyCode::Shift) as i32 as f32);
        let mut delta = (fwd * forward + right * strafe) * speed * dt;
        // gravity + jump
        self.player.fall_speed -= 22.0 * crate::game::world::physics::BLOCK_SIZE * dt;
        if jump && p.is_on_ground() {
            self.player.fall_speed = 8.4 * crate::game::world::physics::BLOCK_SIZE;
        }
        delta.y = self.player.fall_speed * dt;
        let r = p.move_in_world(&mut self.world, &self.defs, delta);
        if r.on_ground {
            self.player.fall_speed = 0.0;
        }
        p.set_flag(crate::game::actor::flag::RUN, forward != 0.0 || strafe != 0.0);
    }

    /// Render the world (in-game) and the UI layer into the engine target.
    pub fn render(&mut self) {
        let t_r = std::time::Instant::now();
        let (w, h) = self.screen_size();
        let mut canvas = Canvas::new(w, h);
        if self.game.stage == crate::game::game::Stage::Survive {
            canvas.begin_depth(w, h);
            let player = self.actors.main_player().map(|a| (a.pos, a.yaw));
            crate::ogre::render::world::draw(&mut self.world, &self.camera, &self.defs, &mut canvas, player);
            canvas.end_depth();
        } else {
            canvas.clear(Color::BLACK);
        }
        self.ui.set_screen(w, h);
        let t_layout = t_r.elapsed();
        self.ui.draw(&mut canvas, &mut self.root.textures, &mut self.fs, &self.defs);
        if std::env::var_os("MW_PROFILE").is_some() {
            eprintln!("[mw]   r-layout {} us", t_layout.as_micros());
        }
        self.stats.frames += 1;
        self.stats.ui_handlers = self.ui.scripts_count() as u64;
        self.target.present(canvas.rgba8(), canvas.width, canvas.height);
    }

    /// PNG of the last rendered frame (screenshots are taken on request,
    /// encoding every frame would dominate the frame time).
    pub fn png(&self) -> Option<Vec<u8>> {
        if self.target.width == 0 || self.target.height == 0 || self.target.frame.len() < (self.target.width * self.target.height * 4) as usize {
            return None;
        }
        crate::ogre::resource::Image::from_rgba(self.target.width, self.target.height, self.target.frame.clone()).to_png().ok()
    }

    pub fn screen_size(&self) -> (u32, u32) {
        (self.root.config.width, self.root.config.height)
    }

    pub fn stop(&mut self) {
        self.running = false;
    }
    pub fn pause(&mut self, on: bool) {
        self.paused = on;
        self.root.timer.set_paused(on);
        self.sound.set_paused(on);
    }
    pub fn resume(&mut self) {
        self.pause(false);
    }
    pub fn reset_render(&mut self, w: u32, h: u32) {
        self.root.config.width = w.max(1);
        self.root.config.height = h.max(1);
        self.ui.set_screen(w.max(1), h.max(1));
    }

    /// Persist modified chunks of the current world (original directory
    /// layout `worlds/w<owid>/m0/x{cx}z{cz}.r`).
    pub fn save_world(&mut self) {
        if self.game.stage != crate::game::game::Stage::Survive {
            return;
        }
        let owid = self.world.desc.owid;
        let dir = format!("worlds/w{}", owid);
        let dirty = self.world.dirty_count();
        if dirty == 0 {
            return;
        }
        let mut saved = 0;
        let coords: Vec<(i32, i32)> = self.world.dirty_chunk_list();
        for (cx, cz) in coords {
            if self.world.save_region_file(&mut self.fs, &dir, cx, cz) {
                saved += 1;
            }
        }
        if saved > 0 {
            self.root.logger.info("World", format!("autosaved {} chunks to {}", saved, dir));
        }
    }

    /// Tear down in the original's order (script → sound → resources → log).
    pub fn term(&mut self) {
        self.save_world();
        self.running = false;
        self.sound.term();
        self.root.shutdown();
        self.root.logger.info("Engine", "terminated");
    }

    pub fn stats_line(&self) -> String {
        format!(
            "frames={} events={} impl_calls={} stub_calls={} stub_members={}",
            self.manager.frame_count,
            self.stats.events_posted,
            self.stats.impl_calls,
            self.stats.stub_calls,
            self.stats.stub_members
        )
    }
}

/// Public re-export of the camera node type for `RecordPkgManager` consumers.
pub type RecordNode = CameraNode;

#[cfg(test)]
mod tests {
    use super::*;

    fn engine(tag: &str) -> (Engine, std::path::PathBuf) {
        let assets = Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let data = std::env::temp_dir().join(format!("mw-eng-{}-{}", tag, std::process::id()));
        let _ = std::fs::remove_dir_all(&data);
        (Engine::new(&assets, &data, true, true), data)
    }

    #[test]
    fn handle_store() {
        let mut s = HandleStore::default();
        let a = s.alloc("World", Object::World);
        let b = s.alloc("BackPack", Object::BackPack);
        assert_ne!(a, b);
        assert_eq!(s.class(a), Some("World"));
        assert_eq!(s.get(a), Some(&Object::World));
        assert_eq!(s.get(b), Some(&Object::BackPack));
        assert!(s.release(b));
        assert!(s.get(b).is_none());
        assert!(!s.release(b), "double release");
        let c = s.alloc("BackPack", Object::BackPack);
        assert_eq!(c & 0xFFFF_FFFF, b & 0xFFFF_FFFF, "slot reused");
        assert_ne!(c, b, "generation differs");
        assert!(s.get(b).is_none(), "stale handle is invalid");
        assert_eq!(s.len(), 2);
        assert!(HandleStore::default().is_empty());
        assert!(s.class(9_999_999).is_none());
    }

    #[test]
    fn engine_boot_state() {
        let (mut e, data) = engine("boot");
        assert!(e.running && !e.paused);
        assert_eq!(e.defs.num("blockdef") > 0 || !e.defs.missing_tables().is_empty(), true);
        assert_eq!(e.screen_size(), (1280, 720));
        assert_eq!(e.objects.class(e.h_world), Some("World"));
        assert_eq!(e.objects.class(e.h_player), Some("PlayerControl"));
        assert_eq!(e.objects.class(e.h_backpack), Some("BackPack"));
        assert_eq!(e.manager.platform, crate::game::manager::PLATFORM_LINUXPC);
        assert_eq!(e.manager.settings.maxfps, 30);
        e.post_event(19, vec![("loadprogress".into(), EventValue::Table(vec![("progress".into(), EventValue::Int(40))]))]);
        assert_eq!(e.queue_len(), 1);
        assert_eq!(e.events.pending(), 1);
        assert_eq!(e.events.get_cur_event().unwrap().get(&["loadprogress", "progress"]), Some(&EventValue::Int(40)));
        let calls = e.pending.lock().clone();
        assert_eq!(calls[0].name, "__event__");
        e.set_global("x", PendingValue::Int(1));
        assert_eq!(e.queue_len(), 2);
        e.stub("Foo", "bar", 0);
        e.stub("Foo", "bar", 0);
        e.stub("Foo", "baz", 2);
        assert_eq!(e.stats.stub_calls, 3);
        assert_eq!(e.stats.stub_members, 2);
        assert_eq!(e.stub_counts[&("Foo".to_string(), "bar".to_string())], 2);
        let id = e.spawn_main_player();
        assert_eq!(e.actors.main_player, id);
        assert_eq!(e.spawn_main_player(), id, "spawned once");
        assert!(e.actor_pos(id).is_some());
        let h = e.actor_handle(id);
        assert_eq!(e.class_of(h), Some("ClientActor"));
        let pos = e.actors.get(id).unwrap().block_pos();
        assert!(e.container(pos).is_none(), "air is not a container");
        e.tick(0.05);
        assert!((e.time_secs - 0.05).abs() < 1e-9);
        assert_eq!(e.time.1, 50);
        e.reset_render(640, 360);
        assert_eq!(e.screen_size(), (640, 360));
        e.pause(true);
        assert!(e.paused);
        let t = e.time_secs;
        e.tick(1.0);
        assert_eq!(e.time_secs, t, "paused: no time passes");
        e.resume();
        assert!(!e.paused);
        e.term();
        assert!(!e.running);
        let _ = std::fs::remove_dir_all(&data);
    }

    #[test]
    fn render_produces_png() {
        let (mut e, data) = engine("render");
        e.ui.create_frame("Frame", "Bg", None, 640.0, 360.0, 0.0, 0.0);
        e.ui.frames_mut().last_mut().unwrap().backdrop = Some(crate::game::ui::Backdrop { color: Some(Color::BLUE), ..Default::default() });
        e.render();
        let png = e.png();
        assert!(png.is_some(), "PNG rendered");
        let img = crate::ogre::resource::decode_png(&png.unwrap()).unwrap();
        assert_eq!((img.width, img.height), (1280, 720));
        assert_eq!(img.pixel(10, 10), [0, 0, 255, 255], "backdrop drawn");
        assert!(e.ui.frame_count() >= 2);
        e.term();
        let _ = std::fs::remove_dir_all(&data);
    }
}
