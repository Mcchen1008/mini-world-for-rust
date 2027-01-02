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
use crate::game::camera::{CameraBasis, CameraManager, CameraNode};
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
use crate::ogre::math::{Color, IVec3, Vec2, Vec3};
use crate::ogre::render::{Canvas, DisplayList, MemoryTarget, RenderTarget};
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
    /// A `LuaWebSocket` by index into `ClientCSMgr::ws`.
    WebSocket(usize),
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

/// Chunk preparation around a centre: the entry loading screen drains the
/// queue and reports progress; afterwards the queue is refilled around the
/// player as it moves, so the renderer never generates a chunk mid-frame.
#[derive(Clone, Debug, Default)]
pub struct TerrainLoader {
    /// `(cx, cz)` still to prepare, nearest first.
    pub queue: std::collections::VecDeque<(i32, i32)>,
    pub total: usize,
    pub done: usize,
    /// Radius (in chunks) kept prepared around the centre.
    pub radius: i32,
    /// Chunks farther than this are dropped from memory when clean.
    pub unload_radius: i32,
    /// `true` from entering a world until the queue first empties; progress
    /// goes to the scripts as `GE_LOAD_PROGRESS`, then `-2` hides the screen.
    pub loading_screen: bool,
    /// Last progress value reported (events are only posted on change).
    pub reported: i32,
    /// Centre chunk of the last refill.
    pub centre: (i32, i32),
}

impl TerrainLoader {
    /// Chunks within `radius` of `(cx, cz)`, nearest first (ring order).
    pub fn ring(cx: i32, cz: i32, radius: i32) -> Vec<(i32, i32)> {
        let mut v: Vec<(i32, i32, i32)> = Vec::new();
        for dx in -radius..=radius {
            for dz in -radius..=radius {
                v.push((dx * dx + dz * dz, cx + dx, cz + dz));
            }
        }
        v.sort();
        v.into_iter().map(|(_, x, z)| (x, z)).collect()
    }

    /// Start the entry loading screen around the spawn chunk.
    pub fn begin(&mut self, cx: i32, cz: i32, radius: i32) {
        self.radius = radius;
        self.unload_radius = radius + 3;
        self.centre = (cx, cz);
        self.queue.clear();
        self.queue.extend(Self::ring(cx, cz, radius));
        self.total = self.queue.len();
        self.done = 0;
        self.loading_screen = true;
        self.reported = -1;
    }

    /// Queue the chunks within `radius` of `(cx, cz)` that are not queued yet.
    pub fn refill(&mut self, cx: i32, cz: i32, missing: impl Fn(i32, i32) -> bool) {
        self.centre = (cx, cz);
        let queued: std::collections::HashSet<(i32, i32)> = self.queue.iter().copied().collect();
        let fresh: Vec<(i32, i32)> = Self::ring(cx, cz, self.radius).into_iter().filter(|c| !queued.contains(c) && missing(c.0, c.1)).collect();
        self.queue.extend(fresh);
    }

    /// Next chunk to prepare, if any.
    pub fn next(&mut self) -> Option<(i32, i32)> {
        self.queue.pop_front()
    }
}

/// Statistics of native API usage (how much of the catalog is exercised).
/// A screen-space particle of `addBackgroundEffect` (UI coordinates).
struct ScreenFx {
    x: f32,
    y: f32,
    vel_x: f32,
    vel_y: f32,
    life: f32,
    size: f32,
    color: [f32; 3],
    phase: f32,
}

#[derive(Clone, Debug, Default)]
pub struct EngineStats {
    pub stub_calls: u64,
    pub stub_members: usize,
    pub impl_calls: u64,
    pub events_posted: u64,
    pub ui_handlers: u64,
    pub frames: u64,
}

/// Chunks prepared around the spawn while the loading screen is up.
const TERRAIN_LOAD_RADIUS: i32 = 3;
/// Chunks generated per tick (each is ~1 ms; the budget keeps frames smooth).
const TERRAIN_CHUNKS_PER_TICK: usize = 6;

/// `Ogre::Engine`.
pub struct Engine {
    pub root: Root,
    pub fs: crate::ogre::filesystem::FileSystem,
    pub defs: DefManager,
    pub world: World,
    pub actors: ActorMgr,
    pub player: PlayerControl,
    pub backpack: BackPack,
    /// the container the player opened last (`OpenContainer`; the container
    /// grid indices of `ClientBackpack` refer to it)
    pub open_container: Option<IVec3>,
    pub events: GameEventQue,
    pub game: ClientGame,
    pub manager: ClientManager,
    pub camera: CameraManager,
    pub ui: FrameManager,
    pub cs: ClientCsmgr,
    pub ow_world: ClientOwWorld,
    pub http: HttpMgr,
    /// Chunk preparation around the player (entry loading screen + streaming).
    pub terrain: TerrainLoader,
    /// Network workers (HTTP, web sockets, UDP).
    pub net: crate::ogre::net::NetService,
    /// Datagrams received on the UDP links since the last drain.
    pub udp_inbox: Vec<(i32, std::net::SocketAddr, Vec<u8>)>,
    /// Local address of every bound UDP link.
    pub udp_locals: HashMap<i32, std::net::SocketAddr>,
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
    /// XML documents whose `<Script file>` entries Lua asked to load
    /// (`ClientMgr:parseLuaFileInXml`); run by [`crate::ogre::app::App::drain`].
    pub pending_xml: std::collections::VecDeque<String>,
    /// UI handlers to run on the next drain (script-triggered button clicks)
    pub pending_ui_calls: Vec<crate::game::ui::UiCall>,
    /// Frames created by `ClientMgr:parseUIInXml`: the XML is parsed and the
    /// frames exist before the call returns (the scripts look them up right
    /// away), while their `<Script>` files and `OnLoad` handlers need the VM,
    /// which is busy inside the binding — they run at the next drain.
    pub pending_onload: std::collections::VecDeque<(String, crate::game::ui::UiLoad)>,
    /// Native calls per (module, member); only counted when `MW_PROFILE` is set.
    pub impl_counts: std::collections::HashMap<(String, String), u64>,
    pub stub_counts: HashMap<(String, String), u32>,
    pub stats: EngineStats,
    /// (seconds, milliseconds) since start — passed to `__init__`/`__tick__`.
    pub time: (i64, i64),
    pub time_secs: f64,
    /// World pass state (block / skin texture caches, walk animation clock).
    pub world_renderer: crate::ogre::render::world::WorldRenderer,
    /// Screen-space particles of the UI effects.
    screen_fx: Vec<ScreenFx>,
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
    /// GPU rendering: frames are recorded as display lists for the window
    /// thread (`display`) instead of rasterised into `target`.
    pub gpu: bool,
    /// The recorded frame of the last `render()` (GPU mode); the host takes it.
    pub display: Option<Box<DisplayList>>,
    /// Pixels of the presented frame in GPU mode (read back by the host).
    frame_reader: Option<Box<dyn Fn() -> Option<Vec<u8>>>>,
    /// GPU handles of the textures, shared by the recorded frames.
    gpu_textures: std::rc::Rc<std::cell::RefCell<crate::ogre::render::TextureRegistry>>,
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
    /// Action keys held at the previous tick (edge detection).
    pub action_keys: std::collections::HashSet<crate::ogre::input::KeyCode>,
    pub h_player: u64,
    pub h_backpack: u64,
    pub h_player_attrib: u64,
    /// `ClientMgr:WriteMemFile` / `ReadMemFile` store.
    pub mem_files: HashMap<String, Vec<u8>>,
    /// Client flags without a dedicated manager (see [`MiscState`]).
    pub misc: MiscState,
    /// Name of the effect last requested with `playEffect` (per target).
    pub effects: Vec<(u64, String)>,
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
        let mut manager = ClientManager::with_platform(crate::game::manager::host_platform(), !headless);
        // MINIWORLD_NETWORK=1: report a live network to the scripts. Off by
        // default — with no server to answer, the scripts' requests would wait
        // for callbacks that never come instead of taking their offline branches.
        if std::env::var_os("MINIWORLD_NETWORK").is_some() {
            manager.net_state = crate::game::manager::NetState::Wifi;
        }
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
            // the device picked by MINIWORLD_AUDIO (ALSA / PulseAudio / WAV);
            // a device that fails to open falls back to the WAV recording
            if let Some(mut backend) = crate::ogre::sound::backend_from_env(data) {
                if backend.start(sound.sample_rate, sound.out_channels) {
                    backend.stop();
                    sound.set_backend(Some(backend));
                } else {
                    eprintln!("audio: falling back to the WAV file");
                    sound.set_backend(Some(Box::new(crate::ogre::sound::WaveFileBackend::new(data.join("miniworld-audio.wav")))));
                }
            }
        }
        let mut objects = HandleStore::default();
        let h_world = objects.alloc("World", Object::World);
        let action_keys = std::collections::HashSet::new();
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
            open_container: None,
            events: GameEventQue::new(),
            game: ClientGame::new(),
            manager,
            camera: CameraManager::new(),
            ui,
            cs: ClientCsmgr::new(),
            ow_world: ClientOwWorld::new(),
            http: HttpMgr::new(),
            terrain: TerrainLoader::default(),
            net: crate::ogre::net::NetService::new(),
            udp_inbox: Vec::new(),
            udp_locals: HashMap::new(),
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
            pending_xml: std::collections::VecDeque::new(),
            pending_ui_calls: Vec::new(),
            pending_onload: std::collections::VecDeque::new(),
            stub_counts: HashMap::new(),
            impl_counts: HashMap::new(),
            stats: EngineStats::default(),
            time: (0, 0),
            time_secs: 0.0,
            world_renderer: crate::ogre::render::world::WorldRenderer::new(),
            screen_fx: Vec::new(),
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
            gpu: false,
            display: None,
            frame_reader: None,
            gpu_textures: std::rc::Rc::new(std::cell::RefCell::new(crate::ogre::render::TextureRegistry::new())),
            const_language: "ZhCn".into(),
            accord_enchants: Vec::new(),
            script_vars: [0.0; 16],
            totem_points: Vec::new(),
            blueprints: Vec::new(),
            lua_globals: Vec::new(),
            seed_rand: crate::util::rng::RandomGenerator::from_seed(1),
            h_world,
            action_keys,
            h_player,
            h_backpack,
            h_player_attrib,
            h_camera_config,
            mem_files: HashMap::new(),
            misc: MiscState::default(),
            effects: Vec::new(),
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

    /// Prepare a few queued chunks per tick, report loading progress while
    /// the loading screen is up, and keep the ring around the player filled
    /// (dropping clean chunks that were left far behind).
    pub fn pump_terrain(&mut self) {
        if self.game.stage != crate::game::game::Stage::Survive {
            return;
        }
        // the player's chunk moves the ring with it
        if self.manager.cur_tick % 10 == 1 {
            if let Some(p) = self.actors.main_player() {
                let (cx, cz) = ((p.pos.x / 100.0).floor() as i32 / 16, (p.pos.z / 100.0).floor() as i32 / 16);
                if (cx, cz) != self.terrain.centre || self.terrain.queue.is_empty() {
                    self.terrain.refill(cx, cz, |x, z| self.world.chunk(x, z).is_none());
                }
                // far behind and saved: release the memory
                let unload = self.terrain.unload_radius;
                let far: Vec<(i32, i32)> = self.world.chunks.keys().copied().filter(|(x, z)| (x - cx).abs().max((z - cz).abs()) > unload).collect();
                for (x, z) in far {
                    self.world.unload_chunk(x, z);
                }
            }
        }
        for _ in 0..TERRAIN_CHUNKS_PER_TICK {
            let Some((cx, cz)) = self.terrain.next() else { break };
            self.world.ensure_chunk(cx, cz, &self.defs);
            self.terrain.done += 1;
        }
        if self.terrain.loading_screen && self.terrain.total > 0 {
            let progress = ((self.terrain.done.min(self.terrain.total) * 100) / self.terrain.total) as i32;
            if self.terrain.queue.is_empty() {
                self.terrain.loading_screen = false;
                self.terrain.reported = -2;
                if let Some(id) = crate::game::event::event_id("GE_LOAD_PROGRESS") {
                    self.post_event(id, vec![("loadprogress".to_string(), crate::game::event::EventValue::Table(vec![("progress".to_string(), crate::game::event::EventValue::Int(-2))]))]);
                }
            } else if progress != self.terrain.reported {
                self.terrain.reported = progress;
                if let Some(id) = crate::game::event::event_id("GE_LOAD_PROGRESS") {
                    self.post_event(id, vec![("loadprogress".to_string(), crate::game::event::EventValue::Table(vec![("progress".to_string(), crate::game::event::EventValue::Int(progress as i64))]))]);
                }
            }
        }
    }

    // ---- network --------------------------------------------------------------
    /// `HttpDownloader:downloadHttpFile(url, file)`: starts the transfer on
    /// the network workers; progress and completion arrive through
    /// [`Self::poll_network`].
    pub fn http_download(&mut self, url: &str, file: &str) -> i32 {
        let id = self.http.next_id;
        self.http.next_id += 1;
        self.http.transfers.push(crate::game::net::Transfer { id, url: url.to_string(), file: file.to_string(), received: 0, total: 0, done: false, failed: false, content: Vec::new() });
        self.http.file_name = file.to_string();
        self.net.request_http(id, "GET", url, Vec::new(), Vec::new());
        id
    }

    /// `HttpDownloader:httpPost(url, body)`: a POST with a form body.
    pub fn http_post(&mut self, url: &str, body: &str) -> i32 {
        let id = self.http.next_id;
        self.http.next_id += 1;
        self.http.transfers.push(crate::game::net::Transfer { id, url: url.to_string(), file: String::new(), received: 0, total: 0, done: false, failed: false, content: Vec::new() });
        self.net.request_http(id, "POST", url, vec![("Content-Type".to_string(), "application/x-www-form-urlencoded".to_string())], body.as_bytes().to_vec());
        id
    }

    /// `LuaWebSocket:open` on socket `idx` of `ClientCSMgr::ws`.
    pub fn ws_open(&mut self, idx: usize) -> bool {
        let Some(ws) = self.cs.ws.get_mut(idx) else { return false };
        if ws.state == crate::game::net::WS_CONNECTING || ws.state == crate::game::net::WS_OPEN {
            return true;
        }
        ws.state = crate::game::net::WS_CONNECTING;
        ws.last_error.clear();
        self.net.ws_open(idx as i32, &ws.url)
    }

    pub fn ws_send(&mut self, idx: usize, text: &str) -> bool {
        let Some(ws) = self.cs.ws.get_mut(idx) else { return false };
        if ws.state != crate::game::net::WS_OPEN {
            return false;
        }
        ws.sent.push(text.to_string());
        self.net.ws_send(idx as i32, text)
    }

    pub fn ws_close(&mut self, idx: usize) {
        if let Some(ws) = self.cs.ws.get_mut(idx) {
            ws.state = crate::game::net::WS_CLOSED;
        }
        self.net.ws_close(idx as i32);
    }

    /// Move worker events into the managers and post the script events and
    /// callbacks; called once per frame before the script tick.
    pub fn poll_network(&mut self) {
        use crate::game::event::EventValue as V;
        use crate::game::net::{WS_CLOSED, WS_FAILED, WS_OPEN};
        use crate::ogre::net::NetEvent;
        for ev in self.net.drain() {
            match ev {
                NetEvent::HttpProgress { id, received, total } => {
                    let mut progress = None;
                    if let Some(t) = self.http.transfers.iter_mut().find(|t| t.id == id) {
                        t.received = received;
                        t.total = total;
                        progress = Some(t.progress());
                    }
                    if let Some(p) = progress {
                        self.post_http_progress(id, p);
                    }
                }
                NetEvent::HttpDone { id, status, body, .. } => {
                    let mut outcome = None;
                    if let Some(t) = self.http.transfers.iter_mut().find(|t| t.id == id) {
                        t.received = body.len() as u64;
                        t.total = body.len() as u64;
                        t.done = true;
                        t.failed = status >= 400;
                        t.content = body.clone();
                        if !t.file.is_empty() {
                            if let Err(e) = self.fs.write_bytes(&t.file, &body) {
                                self.root.logger.warn("Net", format!("http {id}: cannot write {}: {e}", t.file));
                            }
                        }
                        outcome = Some((t.progress(), t.failed));
                    }
                    if let Some((p, failed)) = outcome {
                        if !failed {
                            self.post_http_progress(id, p);
                        }
                    }
                }
                NetEvent::HttpError { id, message } => {
                    if let Some(t) = self.http.transfers.iter_mut().find(|t| t.id == id) {
                        t.failed = true;
                        t.done = true;
                    }
                    self.root.logger.warn("Net", format!("http {id}: {message}"));
                }
                NetEvent::WsOpen { id } => {
                    let idx = usize::try_from(id).unwrap_or(usize::MAX);
                    if let Some(ws) = self.cs.ws.get_mut(idx) {
                        ws.state = WS_OPEN;
                    }
                    self.ws_state_callback(idx, WS_OPEN);
                    if let Some(eid) = crate::game::event::event_id("GE_TCPSOCKET_CONNECTED") {
                        self.post_event(eid, vec![("tcpsocket".to_string(), V::Table(vec![("socket_id".to_string(), V::Int(id as i64))]))]);
                    }
                }
                NetEvent::WsMessage { id, text, binary } => {
                    let idx = usize::try_from(id).unwrap_or(usize::MAX);
                    let mut callback = None;
                    if let Some(ws) = self.cs.ws.get_mut(idx) {
                        ws.received.push(text.clone());
                        if !ws.callback.is_empty() {
                            callback = Some((ws.handle, ws.callback.clone()));
                        }
                    }
                    if let Some((h, name)) = callback {
                        self.queue_call(&name, vec![crate::ogre::script_vm::PendingValue::Handle(h), crate::ogre::script_vm::PendingValue::Str(text.clone()), crate::ogre::script_vm::PendingValue::Int(binary as i64)]);
                    }
                    if let Some(eid) = crate::game::event::event_id("GE_TCPSOCKET_RECVMSG") {
                        self.post_event(eid, vec![("tcpsocket".to_string(), V::Table(vec![("socket_id".to_string(), V::Int(id as i64)), ("msg".to_string(), V::Str(text))]))]);
                    }
                }
                NetEvent::WsClosed { id, code } => {
                    let idx = usize::try_from(id).unwrap_or(usize::MAX);
                    // 1006 follows every `WsError`: the socket stays "failed"
                    let state = if code == 1006 { WS_FAILED } else { WS_CLOSED };
                    if let Some(ws) = self.cs.ws.get_mut(idx) {
                        ws.state = state;
                    }
                    // the failure was already reported by `WsError`
                    if code != 1006 {
                        self.ws_state_callback(idx, state);
                    }
                }
                NetEvent::WsError { id, message } => {
                    let idx = usize::try_from(id).unwrap_or(usize::MAX);
                    if let Some(ws) = self.cs.ws.get_mut(idx) {
                        ws.state = WS_FAILED;
                        ws.last_error = message.clone();
                    }
                    self.root.logger.warn("Net", format!("websocket {id}: {message}"));
                    self.ws_state_callback(idx, WS_FAILED);
                }
                NetEvent::UdpBound { id, local } => {
                    self.udp_locals.insert(id, local);
                }
                NetEvent::UdpReceived { id, from, data } => self.udp_inbox.push((id, from, data)),
                NetEvent::UdpError { id, message } => self.root.logger.warn("Net", format!("udp {id}: {message}")),
            }
        }
    }

    fn post_http_progress(&mut self, id: i32, progress: i32) {
        use crate::game::event::EventValue as V;
        if let Some(eid) = crate::game::event::event_id("GE_HTTP_DOWNLOAD_PROGRESS") {
            self.post_event(eid, vec![("httpprogress".to_string(), V::Table(vec![("progress".to_string(), V::Int(progress as i64)), ("task_id".to_string(), V::Int(id as i64)), ("user_data".to_string(), V::Int(0))]))]);
        }
    }

    /// `OnWebSocketStateChangeCallback(socket, state)` when the script registered one.
    fn ws_state_callback(&mut self, idx: usize, state: i32) {
        let callback = self.cs.ws.get(idx).filter(|ws| !ws.state_callback.is_empty()).map(|ws| (ws.handle, ws.state_callback.clone()));
        if let Some((h, name)) = callback {
            self.queue_call(&name, vec![crate::ogre::script_vm::PendingValue::Handle(h), crate::ogre::script_vm::PendingValue::Int(state as i64)]);
        }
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
    pub fn post_event(&mut self, id: i32, mut body: Vec<(String, EventValue)>) {
        // the native always carries `backpack.grid_index` (-1 = every grid);
        // script-side posts of the event may omit it
        if id == 1 {
            for (name, value) in &mut body {
                if name == "backpack" {
                    if let EventValue::Table(pairs) = value {
                        if !pairs.iter().any(|(k, _)| k == "grid_index") {
                            pairs.push(("grid_index".into(), EventValue::Int(-1)));
                        }
                    }
                }
            }
        }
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
    pub const UI_FRAME_KINDS: &[&str] = &["Frame", "Button", "CheckButton", "EditBox", "MultiEditBox", "SafeEditBox", "SafeMultiEditBox", "ScrollFrame", "ListViewFrame", "SlidingFrame", "Slider", "ProgressBar", "Model", "SimpleHTML", "StatusBar", "Cooldown", "GameTooltip", "MessageFrame", "ScrollingMessageFrame", "ColorSelect", "DressUpModel"];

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
        let (sx, sz) = self.world.generator.find_land_column(0, 0, 24).unwrap_or((0, 0));
        let spawn = self.world.chunk_proper_spawn_pos(sx, sz, &self.defs);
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
    /// already saved (`w<owid>/m<map>/x{rx}z{rz}.r`) replace the generated ones.
    pub fn enter_world(&mut self, desc: &crate::game::world::WorldDesc) {
        let terrgen = self.fs.read_bytes("terrgen.xml").unwrap_or_default();
        // the 地形码 picks both `WorldCreateData` seeds (0/0 → the default seed)
        let (seed, seed2) = if desc.seed != 0 || desc.seed2 != 0 { (desc.seed, desc.seed2) } else { (1, 0) };
        let generator = crate::game::world::ChunkGenerator::for_map_id2(&self.defs, desc.map_id, seed, seed2, &terrgen);
        self.world = crate::game::world::World::new(desc.clone(), generator);
        self.actors = crate::game::actor::ActorMgr::new();
        self.account.cur_world = Some(desc.clone());
        self.save_tick = 0;
        self.spawn_main_player();
        // `SurviveGame_Enter` is queued here and runs after the events below
        // have been delivered (the host drains events before pending calls)
        self.switch_stage("SurviveGame");
        // saved chunks around the spawn replace the generated ones (the
        // original's region files under the writable root, `w<owid>/m<map>/`)
        self.world.desc.create_time = crate::game::world::savefmt::load_create_time(&mut self.fs, desc.owid);
        let spawn = self.world.chunk_proper_spawn_pos(0, 0, &self.defs);
        let spawn_chunk = (spawn.x.div_euclid(16), spawn.z.div_euclid(16));
        for (cx, cz) in TerrainLoader::ring(spawn_chunk.0, spawn_chunk.1, 2) {
            self.world.load_chunk_any(&mut self.fs, cx, cz);
        }
        // the loading screen now follows the real work: the chunks around the
        // spawn are prepared a few per tick (`pump_terrain`), progress 0..100
        // goes to the scripts, and -2 ("done, hide") is posted when the queue
        // empties
        self.terrain.begin(spawn_chunk.0, spawn_chunk.1, TERRAIN_LOAD_RADIUS);
        use crate::game::event::EventValue as V;
        if let Some(id) = crate::game::event::event_id("GE_LOAD_PROGRESS") {
            self.post_event(id, vec![("loadprogress".to_string(), V::Table(vec![("progress".to_string(), V::Int(0))]))]);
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
        // (0.53.15's loading flow requests the world entry several times —
        // create, then enter, then "game resumed" — so the props must not
        // stack up on every entry)
        // `surface_y` is the first air block above the ground: the props go
        // there (not one higher) and the "already placed" probe looks at the
        // block right below it, otherwise every entry stacked a new set
        let probe = self.world.surface_y(spawn.x, spawn.z + 3, &self.defs) - 1;
        let already_placed = self.world.get_block_id(spawn.x, probe, spawn.z + 3, &self.defs) == 800;
        for (dx, dz, id) in [(0i32, 3i32, 800i32), (0, 4, 801), (1, 4, 801)] {
            if already_placed {
                break;
            }
            let (x, z) = (spawn.x + dx, spawn.z + dz);
            let surface = self.world.surface_y(x, z, &self.defs);
            let pos = crate::ogre::math::IVec3::new(x, surface, z);
            self.world.set_block_all(x, surface, z, id, 0, &self.defs);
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
        let id = self.world.get_block_id(pos.x, pos.y, pos.z, &self.defs);
        if id <= 0 {
            return None;
        }
        // the circuit blocks keep their own container kinds (`hasContainer`):
        // emitters hold 10 item grids, sensors their setting
        let (kind, size) = match id {
            717 | 720 => ("WorldEmitter", 10),
            1168..=1171 => ("WorldSensor", 1),
            _ => ("WorldContainer", crate::game::item::CONTAINER_SIZE),
        };
        let c = self.world.open_container(pos, kind, size);
        if kind == "WorldSensor" {
            // the slider defaults of the sensor GUIs
            let default = match id {
                1168 => 8,
                1169 => 8,
                1170 => 15,
                _ => 50,
            };
            c.attrib.entry("sensor".to_string()).or_insert(default);
            c.attrib.entry("sensor_rever".to_string()).or_insert(0);
        }
        Some(c)
    }

    /// Open (or create) the container at a block and hand out its Lua handle:
    /// the original published the opened container as the `OpenContainer`
    /// global for the `GE_OPEN_CONTAINER` handlers.
    pub fn open_container_handle(&mut self, pos: IVec3) -> Option<u64> {
        self.container(pos)?;
        self.open_container = Some(pos);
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
        self.poll_network();
        self.pump_terrain();
        self.sound.pump();
        self.cutscenes.tick((dt * 1000.0) as i64);
        self.player.tick_cooldowns(1);
        if self.game.stage == crate::game::game::Stage::Survive {
            // the cells the actors stand in (pressure plates, sensors, springs)
            let mut cells: Vec<IVec3> = self.actors.actors.values().flat_map(|a| [a.block_pos(), crate::ogre::math::coord_div_block(a.pos + Vec3::new(0.0, a.half.y * 2.0 - 1.0, 0.0))]).collect();
            cells.sort_unstable();
            cells.dedup();
            let occupied = |p: IVec3| cells.binary_search(&p).is_ok();
            // light sensors: sample the light of every sensor with a pending tick
            let lights: HashMap<IVec3, i32> = self.world.circuit.light_sensors().map(|p| {
                let (sky, torch) = self.world_renderer.block_light(&self.world, &self.defs, p.x, p.y, p.z);
                (p, (sky.max(torch) as i32).max(0))
            }).collect();
            let light = |p: IVec3| lights.get(&p).copied().unwrap_or(0);
            self.world.tick_with(&self.defs, &occupied, &light);
            self.handle_circuit_events();
            self.control_main_player(dt);
            self.save_tick += 1;
            if self.save_tick >= 600 {
                self.save_tick = 0;
                self.save_world();
            }
        }
        let events = self.actors.tick(&mut self.world, &self.defs, &mut self.seed_rand);
        self.handle_actor_events(events);
        if let Some(p) = self.actors.main_player() {
            self.player.on_ground = p.is_on_ground();
            self.player.attrib = p.attrib.clone();
            self.camera.target = p.pos + Vec3::new(0.0, 70.0, 0.0);
        }
        // the held item and the mount follow the script-driven player state
        let (held, riding) = (self.player.cur_item, self.player.riding);
        let mount = riding.filter(|m| self.actors.get(*m).is_some_and(|m| m.is_alive()));
        let mount_pose = mount.and_then(|m| self.actors.get(m)).map(|m| (m.pos, m.half, m.yaw));
        if let Some(p) = self.actors.main_player_mut() {
            p.held_item = Some(held);
            p.attrib.exp = self.player.attrib.exp;
            if let Some((mpos, mhalf, myaw)) = mount_pose {
                p.pos = Vec3::new(mpos.x, mpos.y + mhalf.y * 2.0, mpos.z);
                p.yaw = myaw;
                p.set_flag(crate::game::actor::flag::ONGROUND, true);
                self.camera.target = p.pos + Vec3::new(0.0, 70.0, 0.0);
            }
        }
        self.camera.update();
    }

    /// Report what the circuit blocks did (`circuit::CircuitEvent`):
    /// sounds, item shots, explosions, popped attachments, spring pushes.
    fn handle_circuit_events(&mut self) {
        use crate::game::world::circuit::CircuitEvent as C;
        let events = std::mem::take(&mut self.world.circuit.events);
        for ev in events {
            match ev {
                C::Sound(bank, pos) => {
                    let c = crate::ogre::math::block_center(pos);
                    self.play_bank(bank, c);
                }
                C::Explode(pos, radius) => {
                    let c = crate::ogre::math::block_center(pos);
                    let crate::ogre::engine::Engine { actors, world, defs, .. } = &mut *self;
                    let _ = crate::game::actor::combat::explode(actors, world, defs, c, radius, 60, None, true);
                    self.effect("world", &[c.x, c.y, c.z], Some("explode"));
                    self.play_bank("misc.explode1", c);
                    self.root.logger.info("Circuit", format!("explosion at {:?} (radius {radius})", pos));
                }
                C::Launch { pos, dir, item, num, thrower } => {
                    let c = crate::ogre::math::block_center(pos) + Vec3::new(dir.x as f32 * 60.0, dir.y as f32 * 60.0 + 20.0, dir.z as f32 * 60.0);
                    let d = Vec3::new(dir.x as f32, dir.y as f32, dir.z as f32);
                    if thrower {
                        let id = self.actors.drop_item(item, num, c, &self.defs);
                        if let Some(a) = self.actors.get_mut(id) {
                            a.velocity = d * 12.0 + Vec3::new(0.0, 3.0, 0.0);
                        }
                        self.play_bank("misc.switch1", c);
                    } else if let Some(projectile) = self.projectile_for_item(item) {
                        crate::game::actor::projectile::launch(&mut self.actors, &self.defs, 0, c, d, projectile);
                        self.play_bank("misc.switch1", c);
                    } else {
                        let id = self.actors.drop_item(item, num, c, &self.defs);
                        if let Some(a) = self.actors.get_mut(id) {
                            a.velocity = d * 20.0;
                        }
                        self.play_bank("misc.switch1", c);
                    }
                }
                C::Drop(pos, id) => {
                    self.block_broken(pos.x, pos.y, pos.z, id);
                }
                C::Push(pos) => {
                    let c = crate::ogre::math::block_center(pos);
                    for a in self.actors.actors.values_mut() {
                        if a.block_pos() == pos + IVec3::new(0, 1, 0) || (a.pos.y / 100.0) as i32 == pos.y + 1 && crate::ogre::math::coord_div_block(a.pos).x == pos.x && crate::ogre::math::coord_div_block(a.pos).z == pos.z {
                            a.velocity.y = 14.0;
                            a.set_flag(crate::game::actor::flag::ONGROUND, false);
                        }
                    }
                    self.play_bank("misc.switch1", c);
                }
            }
        }
    }

    /// Report what the actors did: sounds, particles, pickups, script hooks.
    fn handle_actor_events(&mut self, events: Vec<crate::game::actor::ActorEvent>) {
        use crate::game::actor::ActorEvent as E;
        use crate::ogre::script_vm::PendingValue;
        for ev in events {
            match ev {
                E::Hurt { victim, sound, .. } => {
                    let (pos, bank) = self.actors.get(victim).map(|a| (a.pos, a.ai.profile.hurt_sound.clone())).unwrap_or_default();
                    if !bank.is_empty() {
                        self.play_bank(&bank, pos);
                    } else if !sound.is_empty() {
                        self.play_bank(&sound, pos);
                    }
                    if victim == self.actors.main_player {
                        self.player.attrib = self.actors.get(victim).map(|a| a.attrib.clone()).unwrap_or_default();
                    }
                }
                E::Death { def_id, pos, exp, killer, sound, .. } => {
                    if !sound.is_empty() {
                        self.play_bank(&sound, pos);
                    }
                    if exp > 0 && killer.is_some() && killer == Some(self.actors.main_player) {
                        let e = self.player.add_exp(exp);
                        if let Some(p) = self.actors.main_player_mut() {
                            p.attrib.exp = e;
                        }
                    }
                    self.effect("world", &[pos.x, pos.y, pos.z], Some("mob.die"));
                    let _ = def_id;
                }
                E::Exploded { pos, radius } => {
                    self.effect("world", &[pos.x, pos.y, pos.z], Some("explode"));
                    self.play_bank("misc.explode1", pos);
                    let _ = radius;
                }
                E::Projectile(p) => {
                    if !p.sound.is_empty() {
                        self.play_bank(&p.sound, p.pos);
                    }
                    if p.exploded {
                        self.effect("world", &[p.pos.x, p.pos.y, p.pos.z], Some("explode"));
                    }
                }
                E::Spawned(ids) => {
                    if let Some(first) = self.actors.get(ids[0]) {
                        self.root.logger.info("ActorMgr", format!("spawned {} x {} ({}) near {:?}", ids.len(), first.def_id, first.ai.profile.name, first.pos));
                    }
                    for id in ids {
                        let Some(def_id) = self.actors.get(id).map(|a| a.def_id) else { continue };
                        // the scripts register the behaviour of the mob
                        let h = self.alloc("ClientMob", Object::Actor(id));
                        self.queue_call(&format!("F{def_id}_SetAi"), vec![PendingValue::Handle(h)]);
                    }
                }
                E::Mated { parent, .. } => {
                    let pos = self.actors.get(parent).map(|a| a.pos).unwrap_or_default();
                    self.effect("world", &[pos.x, pos.y + 100.0, pos.z], Some("heart"));
                }
                E::Egg { pos, .. } => self.effect("world", &[pos.x, pos.y + 50.0, pos.z], Some("smoke")),
                E::PickedUp { player, item, num } => {
                    if player == self.actors.main_player {
                        let stack = self.defs.item(item).map(|d| d.stack_max).filter(|n| *n > 0).unwrap_or(64);
                        if self.backpack.add_item(item, num, stack) {
                            if let Some(eid) = crate::game::event::event_id("GE_BACKPACK_CHANGE") {
                                self.post_event(eid, vec![("backpackchange".to_string(), EventValue::Table(vec![("grid_index".to_string(), EventValue::Int(-1))]))]);
                            }
                        }
                    }
                }
                E::BuffExpired { actor, ids } => {
                    let ids: String = ids.iter().map(|b| b.to_string()).collect::<Vec<_>>().join(",");
                    let body = vec![("buffchange".to_string(), EventValue::Table(vec![("actorid".into(), EventValue::Int(actor as i64)), ("buffids".into(), EventValue::Str(ids))]))];
                    self.post_event(51, body);
                }
            }
        }
    }

    /// Play a sound bank name of the data tables (`ent.3101.hit` →
    /// `sounds/ent/3101/hit.ogg`, or the numbered variants) at `pos`.
    pub fn play_bank(&mut self, bank: &str, pos: Vec3) {
        let (dir, name) = match bank.rsplit_once('.') {
            Some((d, n)) => (d.replace('.', "/"), n.to_string()),
            None => (String::from("misc"), bank.to_string()),
        };
        for candidate in [format!("{name}.ogg"), format!("{name}1.ogg"), format!("{name}2.ogg"), format!("{name}3.ogg")] {
            let path = format!("sounds/{dir}/{candidate}");
            if self.sound.ensure_loaded(&mut self.fs, &path) {
                let _ = self.sound.play_3d(&path, pos, false, 1.0);
                return;
            }
        }
    }

    // ---- interaction with actors ---------------------------------------------

    /// The living actor under the ray from `eye` along `dir`, within
    /// `max_dist` units and not behind a block.
    pub fn aim_actor(&mut self, eye: Vec3, dir: Vec3, max_dist: f32) -> Option<u32> {
        let block_hit = crate::game::world::physics::raycast_blocks(&mut self.world, &self.defs, eye, dir, max_dist, false).map(|h| h.distance).unwrap_or(max_dist);
        let dir = dir.normalize();
        let mut best: Option<(f32, u32)> = None;
        for a in self.actors.actors.values() {
            if !a.is_alive() || a.is_player() {
                continue;
            }
            // ray vs. axis-aligned box (an actor's position is its feet)
            let lo = a.pos - Vec3::new(a.half.x, 0.0, a.half.z);
            let hi = a.pos + Vec3::new(a.half.x, a.half.y * 2.0, a.half.z);
            let mut tmin = 0.0f32;
            let mut tmax = block_hit;
            for (o, d, l, h) in [(eye.x, dir.x, lo.x, hi.x), (eye.y, dir.y, lo.y, hi.y), (eye.z, dir.z, lo.z, hi.z)] {
                if d.abs() < 1e-6 {
                    if o < l || o > h {
                        tmin = f32::MAX;
                        break;
                    }
                    continue;
                }
                let (t1, t2) = ((l - o) / d, (h - o) / d);
                tmin = tmin.max(t1.min(t2));
                tmax = tmax.min(t1.max(t2));
            }
            if tmin <= tmax && tmin < best.map(|b| b.0).unwrap_or(f32::MAX) {
                best = Some((tmin, a.id));
            }
        }
        best.map(|b| b.1)
    }

    /// Melee damage of the main player's held item (`tooldef.Attack`, the
    /// bare hand is 5).
    pub fn held_attack(&self) -> i32 {
        let item = self.player.cur_item;
        if item > 0 && self.defs.table("tooldef").is_some_and(|t| t.exists(item)) {
            self.defs.prop_i32("tooldef", item, "Attack").max(1)
        } else {
            self.defs.prop_i32("tooldef", 11000, "Attack").max(1)
        }
    }

    /// The main player hits `victim` with the held item (a bow or gun fires
    /// its projectile instead when `ranged` is asked for).
    pub fn attack_actor(&mut self, victim: u32) -> Option<crate::game::actor::combat::HurtEvent> {
        let item = self.player.cur_item;
        if self.projectile_for_item(item).is_some() {
            self.use_held_item()?;
        }
        let attacker = self.actors.main_player;
        let damage = self.held_attack();
        let e = crate::game::actor::combat::hurt(&mut self.actors, &self.defs, victim, damage, Some(attacker), false);
        if let Some(a) = self.actors.get_mut(attacker) {
            a.play_anim("attack");
        }
        Some(e)
    }

    /// The projectile an item fires: a gun's bullet, a throwable item, or
    /// an arrow for bows (`tooldef.AttackType` 1).
    pub fn projectile_for_item(&self, item: i32) -> Option<i32> {
        if item <= 0 {
            return None;
        }
        if self.defs.table("gundef").is_some_and(|t| t.exists(item)) {
            let bullet = self.defs.prop_i32("gundef", item, "BulletID");
            if bullet > 0 {
                return Some(bullet);
            }
        }
        if self.defs.table("projectiledef").is_some_and(|t| t.exists(item)) {
            return Some(item);
        }
        if self.defs.table("tooldef").is_some_and(|t| t.exists(item)) && self.defs.prop_i32("tooldef", item, "AttackType") == 1 {
            return Some(12051);
        }
        None
    }

    /// Fire the held item (bow / gun / throwable) along the look direction.
    pub fn use_held_item(&mut self) -> Option<u32> {
        let projectile = self.projectile_for_item(self.player.cur_item)?;
        let (origin, dir) = (self.camera.eye, self.camera.dir);
        let owner = self.actors.main_player;
        crate::game::actor::projectile::launch(&mut self.actors, &self.defs, owner, origin + dir * 80.0, dir, projectile)
    }

    /// Use the held item the way the original does: projectile items
    /// (bows, guns, throwables) fly straight from the engine; other items go
    /// to the script's `<Key>_Auto` handler (mob eggs, tools …) when the
    /// scripts define one.
    pub fn use_item(&mut self) -> bool {
        use crate::ogre::script_vm::PendingValue;
        let item = self.player.cur_item;
        let (eye, dir) = (self.camera.eye, self.camera.dir);
        if self.use_held_item().is_some() {
            return true;
        }
        if item > 0 {
            let key = self.defs.item(item).map(|d| d.key.clone()).unwrap_or_default();
            if !key.is_empty() {
                let (pos, d) = ([eye.x, eye.y, eye.z], [dir.x, dir.y, dir.z]);
                let args = vec![
                    PendingValue::Handle(self.h_world),
                    PendingValue::Handle(self.h_backpack),
                    PendingValue::Num(pos[0] as f64),
                    PendingValue::Num(pos[1] as f64),
                    PendingValue::Num(pos[2] as f64),
                    PendingValue::Num(d[0] as f64),
                    PendingValue::Num(d[1] as f64),
                    PendingValue::Num(d[2] as f64),
                    PendingValue::Int(0),
                    PendingValue::Int(0),
                    PendingValue::Int(0),
                ];
                self.queue_call(&format!("{key}_Auto"), args);
                return true;
            }
        }
        false
    }

    /// Interact with the mob under the crosshair (feed / tame / ride).
    pub fn interact_aimed(&mut self) -> bool {
        let (eye, dir) = (self.camera.eye, self.camera.dir);
        match self.aim_actor(eye, dir, 5.0 * crate::game::world::physics::BLOCK_SIZE) {
            Some(id) => self.interact_actor(id),
            None => false,
        }
    }

    /// Right click on a mob: the scripts handle feeding, taming and trading
    /// in `F<def>_Interact(mob, player)`; riding is the engine's part.
    pub fn interact_actor(&mut self, id: u32) -> bool {
        let (def_id, rideable) = self.actors.get(id).map(|a| (a.def_id, a.ai.profile.rideable)).unwrap_or((0, false));
        let mob = self.alloc("ClientMob", Object::Actor(id));
        let player = self.actor_handle(self.actors.main_player);
        self.queue_call(&format!("F{def_id}_Interact"), vec![crate::ogre::script_vm::PendingValue::Handle(mob), crate::ogre::script_vm::PendingValue::Handle(player)]);
        if rideable && self.player.riding.is_none() {
            self.player.riding = Some(id);
            self.player.set_mount(1);
            if let Some(eid) = crate::game::event::event_id("GE_RIDING_CHANGE") {
                self.post_event(eid, vec![("ridingchange".to_string(), EventValue::Table(vec![("objid".to_string(), EventValue::Int(id as i64)), ("isriding".to_string(), EventValue::Bool(true))]))]);
            }
            return true;
        }
        false
    }

    /// Leave the mount.
    pub fn dismount(&mut self) {
        self.player.riding = None;
        self.player.set_mount(0);
        if let Some(eid) = crate::game::event::event_id("GE_RIDING_CHANGE") {
            self.post_event(eid, vec![("ridingchange".to_string(), EventValue::Table(vec![("objid".to_string(), EventValue::Int(0)), ("isriding".to_string(), EventValue::Bool(false))]))]);
        }
    }

    /// Keyboard-driven main player: WASD walks relative to the camera, the
    /// arrow keys turn (mouse look is handled by the desktop host), Space
    /// jumps. `dt` in seconds.
    fn control_main_player(&mut self, dt: f64) {
        use crate::ogre::input::KeyCode;
        let dt = dt as f32;
        // mouse look: the desktop host locks the cursor in a world and reports
        // its relative motion (degrees per pixel)
        const LOOK_SENS: f32 = 0.15;
        let (dx, dy) = self.input.take_mouse_look();
        if dx != 0.0 || dy != 0.0 {
            self.camera.add_yaw(dx * LOOK_SENS);
            self.camera.add_pitch(dy * LOOK_SENS);
        }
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
        // one-shot action keys (edge triggered): F use item, E interact
        // with the aimed mob, R leave the mount
        for (key, action) in [(KeyCode::Char('f'), 0), (KeyCode::Char('e'), 1), (KeyCode::Char('r'), 2)] {
            let down = self.input.is_key_down(key);
            let was = self.action_keys.insert(key);
            if down && was {
                match action {
                    0 => {
                        self.use_item();
                    }
                    1 => {
                        self.interact_aimed();
                    }
                    _ => self.dismount(),
                }
            } else if !down {
                self.action_keys.remove(&key);
            }
        }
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
        let mut canvas = if self.gpu { Canvas::new_recording_with(w, h, self.gpu_textures.clone()) } else { Canvas::new(w, h) };
        if self.game.stage == crate::game::game::Stage::Survive {
            canvas.begin_depth(w, h);
            // every actor is drawn with its model: players use the skin
            // model, mobs the `entity/<def id>/body.omod` mesh
            let main = self.actors.main_player;
            let pitch = self.camera.pitch;
            let fall = self.player.fall_speed;
            let actors: Vec<crate::ogre::render::actor::ActorDraw> = self
                .actors
                .actors
                .values()
                .filter(|a| a.is_alive())
                .map(|a| {
                    let is_player = a.is_player() || a.id == main;
                    // one-shot sequences of `animmap.csv` keyed by the
                    // action name the behaviour asked for
                    let anim = match a.anim.as_str() {
                        "attack" => Some(100_105),
                        "behurt" => Some(100_107),
                        "die" => Some(100_106),
                        "sitdown" => Some(100_103),
                        "idleaction" => Some(100_130),
                        "idleaction2" => Some(100_163),
                        _ => None,
                    };
                    let moved = (a.pos.x - a.last_pos.x).abs() + (a.pos.z - a.last_pos.z).abs() > 1.0;
                    crate::ogre::render::actor::ActorDraw {
                        id: a.id,
                        anim,
                        pos: a.pos,
                        yaw: a.yaw,
                        pitch: if a.id == main { pitch } else { a.pitch },
                        height: (a.half.y * 2.0).max(10.0),
                        moving: moved && !a.has_flag(crate::game::actor::flag::RUN),
                        running: moved && a.has_flag(crate::game::actor::flag::RUN),
                        // `is_on_ground` is only maintained by the movement step, so
                        // before the first step (spawn) the fall speed decides
                        airborne: if a.id == main { !a.is_on_ground() && fall != 0.0 } else { !a.is_on_ground() },
                        model: if is_player { "player".to_string() } else { a.model() },
                        // the simulation steps 30 times a second
                        state_time: (a.play_ticks as f32) / 30.0,
                        tint: [1.0, 1.0, 1.0],
                    }
                })
                .collect();
            self.world_renderer.draw(&self.world, &self.camera, &self.defs, &mut canvas, &mut self.fs, &mut self.root.textures, self.time_secs, &actors);
            canvas.end_depth();
        } else {
            canvas.clear(Color::BLACK);
        }
        self.ui.set_screen(w, h);
        let t_layout = t_r.elapsed();
        self.ui.draw(&mut canvas, &mut self.root.textures, &mut self.fs, &self.defs);
        self.draw_model_views(&mut canvas);
        self.draw_screen_fx(&mut canvas, w, h);
        if std::env::var_os("MW_PROFILE").is_some() {
            eprintln!("[mw]   r-layout {} us", t_layout.as_micros());
        }
        self.stats.frames += 1;
        self.stats.ui_handlers = self.ui.scripts_count() as u64;
        if canvas.is_recording() {
            self.display = Some(Box::new(canvas.finish()));
        } else {
            self.target.present(canvas.rgba8(), canvas.width, canvas.height);
        }
    }

    /// A world is being played (`SurviveGame`): the desktop host locks the
    /// mouse for looking around.
    pub fn in_world(&self) -> bool {
        self.game.stage == crate::game::game::Stage::Survive
    }

    /// Switch between the software renderer and GPU recording (the host
    /// decides once it knows whether a graphics adapter works).
    pub fn set_gpu_rendering(&mut self, on: bool) {
        self.gpu = on;
        self.display = None;
    }

    /// Take the recorded frame of the last `render()` (GPU mode).
    pub fn take_display(&mut self) -> Option<Box<DisplayList>> {
        self.display.take()
    }

    /// `<ModelView>` frames with an attached actor: the player model drawn
    /// with its own camera inside the frame rectangle.
    fn draw_model_views(&mut self, canvas: &mut Canvas) {
        let (sx, sy) = (self.ui.screen_scale_x(), self.ui.screen_scale_y());
        let mut views: Vec<(crate::ogre::render::IntRect, crate::game::ui::ModelViewParams)> = Vec::new();
        let order = self.ui.draw_order.clone();
        for id in order {
            let Some(f) = self.ui.frames.get(id as usize) else { continue };
            if f.parent.is_none() || !self.ui.is_shown_chain(id) || f.model.attached.is_empty() {
                continue;
            }
            let rect = crate::ogre::render::IntRect::new((f.rect.x as f32 * sx).round() as i32, (f.rect.y as f32 * sy).round() as i32, (f.rect.w as f32 * sx).round() as i32, (f.rect.h as f32 * sy).round() as i32);
            if rect.w > 4 && rect.h > 4 {
                views.push((rect, f.model.clone()));
            }
        }
        if views.is_empty() {
            return;
        }
        let (w, h) = (canvas.width, canvas.height);
        for (rect, params) in views {
            let look_at = Vec3::new(params.look_at.0, params.look_at.1, params.look_at.2);
            // no `setActorScale` call yet: the model is drawn at its own size
            let scale = if params.scale.0 <= 0.0 && params.scale.1 <= 0.0 { 1.0 } else { params.scale.1.max(params.scale.0).max(0.05) };
            // the camera orbits the look-at point unless the script placed it
            let mut eye = Vec3::new(params.camera_pos.0, params.camera_pos.1, params.camera_pos.2);
            if (eye - look_at).length() < 1.0 {
                let a = params.rotate_angle.to_radians();
                eye = look_at + Vec3::new(a.sin() * 420.0, 40.0, a.cos() * 420.0);
            }
            let basis = CameraBasis::looking(eye, look_at, if params.width_fov > 1.0 { params.width_fov } else { 60.0 });
            canvas.push_clip(rect);
            canvas.begin_depth(w, h);
            let height = 180.0 * scale;
            let actor = crate::ogre::render::actor::ActorDraw {
                id: u32::MAX,
                anim: params.anim.trim().parse::<i32>().ok(),
                pos: look_at,
                // yaw 0 faces +z, i.e. the default camera placed at +z of the model
                yaw: params.rotate_angle,
                pitch: 0.0,
                height,
                moving: false,
                running: false,
                airborne: false,
                model: "player".to_string(),
                state_time: (self.time_secs.rem_euclid(60.0)) as f32,
                tint: [1.0, 1.0, 1.0],
            };
            let light = crate::ogre::render::actor::ActorLight { ambient: [0.95, 0.95, 0.97], torch: [0.0; 3], sun: Vec3::new(0.4, 0.8, 0.45).normalize(), fog_color: [0.0; 3], fog_start: 1e9 };
            let mut faces: Vec<crate::ogre::render::world::Face> = Vec::new();
            if let Some(dm) = self.world_renderer.models.load(&mut self.fs, &mut self.root.textures, "player") {
                crate::ogre::render::actor::push_actor(&mut faces, &dm, &actor, &basis, w, h, &light, None, 60_000);
            }
            faces.sort_by(|a, b| {
                let avg = |f: &crate::ogre::render::world::Face| f.z.iter().sum::<f32>() / if f.tri { 3.0 } else { 4.0 };
                avg(b).partial_cmp(&avg(a)).unwrap_or(std::cmp::Ordering::Equal)
            });
            // the faces were projected for the whole canvas (view centred on the
            // canvas centre, fov relative to its height): move that view into
            // the control's rectangle
            let k = (rect.h as f32 / h as f32).max(0.05);
            let (ccx, ccy) = (w as f32 / 2.0, h as f32 / 2.0);
            let (rcx, rcy) = (rect.x as f32 + rect.w as f32 / 2.0, rect.y as f32 + rect.h as f32 / 2.0);
            for f in faces {
                let mut quad = f.quad;
                for q in quad.iter_mut() {
                    *q = Vec2::new(rcx + (q.x - ccx) * k, rcy + (q.y - ccy) * k);
                }
                if let Some(ft) = &f.tex {
                    canvas.textured_poly_g(quad, f.z, ft.uv, &ft.tex, f.shade, f.add, 1.0, true, f.tri);
                }
            }
            canvas.end_depth();
            canvas.pop_clip();
        }
    }

    /// Screen-space particles of `addBackgroundEffect` (ribbons, confetti).
    fn draw_screen_fx(&mut self, canvas: &mut Canvas, w: u32, h: u32) {
        let (sx, sy) = (self.ui.screen_scale_x(), self.ui.screen_scale_y());
        let dt = 1.0 / 30.0;
        self.screen_fx.retain_mut(|p| {
            p.life -= dt;
            if p.life <= 0.0 {
                return false;
            }
            p.vel_y += 900.0 * dt;
            p.x += p.vel_x * dt;
            p.y += p.vel_y * dt;
            p.phase += dt * 4.0;
            true
        });
        for p in &self.screen_fx {
            let x = (p.x + p.phase.sin() * 18.0) * sx;
            let y = p.y * sy;
            if x < -40.0 || y < -40.0 || x > w as f32 + 40.0 || y > h as f32 + 40.0 {
                continue;
            }
            let (a, size) = (p.life.min(1.0), p.size * sx);
            let rect = crate::ogre::render::IntRect::new((x - size / 2.0) as i32, (y - size / 4.0) as i32, size as i32, (size / 2.0).max(2.0) as i32);
            canvas.fill_rect_alpha(rect, Color::new(p.color[0], p.color[1], p.color[2], 1.0), a);
        }
    }

    /// Scripted effects: the particle / weather entry point of the bindings.
    /// `nums` are the numeric arguments in order, `name` the effect resource.
    /// Fragment burst for a block that was just removed (dig / `destroyBlock`).
    pub fn block_broken(&mut self, x: i32, y: i32, z: i32, id: i32) {
        self.world_renderer.block_break_effect(x, y, z, id, &self.defs, &mut self.fs, &mut self.root.textures);
    }

    pub fn effect(&mut self, kind: &str, nums: &[f32], name: Option<&str>) {
        let name = name.unwrap_or("");
        let lower = name.to_ascii_lowercase();
        let player_pos = self.actors.main_player().map(|a| a.pos).unwrap_or(Vec3::new(0.0, 0.0, 0.0));
        match kind {
            "world" => {
                // `playEffect(x, y, z, "name.ent")` uses engine units
                let pos = if nums.len() >= 3 && (nums[0].abs() + nums[1].abs() + nums[2].abs()) > 1.0 { Vec3::new(nums[0], nums[1], nums[2]) } else { player_pos };
                self.world_renderer.effects.play(&lower, pos, 24);
            }
            "actor" => {
                let pos = if nums.len() >= 3 { Vec3::new(nums[0], nums[1], nums[2]) } else { player_pos + Vec3::new(0.0, 90.0, 0.0) };
                self.world_renderer.effects.play(&lower, pos, 20);
            }
            "break" | "hit" => {
                if nums.len() >= 3 {
                    let (x, y, z, id) = (nums[0] as i32, nums[1] as i32, nums[2] as i32, nums.get(3).copied().unwrap_or(0.0) as i32);
                    if kind == "break" {
                        self.world_renderer.block_break_effect(x, y, z, id, &self.defs, &mut self.fs, &mut self.root.textures);
                    } else {
                        self.world_renderer.block_hit_effect(x, y, z, id, crate::ogre::math::IVec3::new(0, 1, 0), &self.defs, &mut self.fs, &mut self.root.textures);
                    }
                }
            }
            "weather" => {
                self.world_renderer.effects.weather = match lower.as_str() {
                    "rain" => crate::ogre::render::particles::Weather::Rain,
                    "snow" => crate::ogre::render::particles::Weather::Snow,
                    _ => crate::ogre::render::particles::Weather::None,
                };
            }
            "fog" => {
                self.world_renderer.fog_boost = if lower == "none" { 0.0 } else { 0.45 };
            }
            "screen" => {
                // `addBackgroundEffect("particles/x.ent", 0, 80, 150)`: UI coordinates
                let (x0, y0) = if nums.len() >= 2 { (nums[0], nums[1]) } else { (0.0, 0.0) };
                let base: [f32; 3] = if lower.contains("love") {
                    [1.0, 0.35, 0.55]
                } else if lower.contains("ribbon") || lower.contains("unlock") {
                    [1.0, 0.85, 0.3]
                } else if lower.contains("fog") {
                    [0.8, 0.8, 0.85]
                } else {
                    [0.6, 0.9, 1.0]
                };
                let mut seed = (x0 as u32).wrapping_mul(7919) ^ (y0 as u32).wrapping_mul(104_729) ^ self.screen_fx.len() as u32;
                let mut rnd = move || {
                    seed ^= seed << 13;
                    seed ^= seed >> 17;
                    seed ^= seed << 5;
                    (seed & 0xffff) as f32 / 65535.0
                };
                let design_w = self.ui.design_w as f32;
                for i in 0..40 {
                    let hue = i as f32 / 40.0;
                    let color = if lower.contains("ribbon") || lower.contains("unlock") { [0.5 + 0.5 * (hue * 6.0).sin(), 0.5 + 0.5 * (hue * 6.0 + 2.0).sin(), 0.5 + 0.5 * (hue * 6.0 + 4.0).sin()] } else { base };
                    self.screen_fx.push(ScreenFx { x: x0 + (rnd() - 0.5) * design_w * 0.6, y: y0 - rnd() * 120.0, vel_x: (rnd() - 0.5) * 80.0, vel_y: 120.0 + rnd() * 240.0, life: 2.5 + rnd() * 2.0, size: 10.0 + rnd() * 14.0, color, phase: rnd() * 6.0 });
                }
            }
            _ => {}
        }
    }

    /// PNG of the last rendered frame (screenshots are taken on request,
    /// encoding every frame would dominate the frame time).
    /// In GPU mode the pixels live on the window thread: `read` returns the
    /// last presented frame as RGBA8 rows (or `None`).
    pub fn set_frame_reader(&mut self, read: impl Fn() -> Option<Vec<u8>> + 'static) {
        self.frame_reader = Some(Box::new(read));
    }

    pub fn png(&self) -> Option<Vec<u8>> {
        if let Some(read) = &self.frame_reader {
            let rgba = read()?;
            let (w, h) = self.screen_size();
            if rgba.len() < (w * h * 4) as usize {
                return None;
            }
            return crate::ogre::resource::Image::from_rgba(w, h, rgba).to_png().ok();
        }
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

    /// Persist modified chunks of the current world in the original's format
    /// and directory layout (`w<owid>/m<map>/x{rx}z{rz}.r`, region files of
    /// 32 × 32 chunks under the writable root).
    pub fn save_world(&mut self) {
        if self.game.stage != crate::game::game::Stage::Survive {
            return;
        }
        let dirty = self.world.dirty_count();
        if dirty == 0 {
            return;
        }
        let mut saved = 0;
        let coords: Vec<(i32, i32)> = self.world.dirty_chunk_list();
        for (cx, cz) in coords {
            if self.world.save_chunk_to_region(&mut self.fs, cx, cz) {
                saved += 1;
            }
        }
        if saved > 0 {
            self.root.logger.info("World", format!("autosaved {} chunks to w{}/m{}", saved, self.world.desc.owid, self.world.desc.map_id));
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
            "frames={} events={} impl_calls={} stub_calls={} stub_members={} actors={}",
            self.manager.frame_count,
            self.stats.events_posted,
            self.stats.impl_calls,
            self.stats.stub_calls,
            self.stats.stub_members,
            self.actors.num_actors()
        )
    }
}

/// Client-side flags the scripts set through `ClientMgr` / `ClientCurGame`
/// that have no dedicated manager.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct MiscState {
    pub in_setting: bool,
    pub in_modify_key: bool,
    pub operate_ui_shown: bool,
    pub click_effect_enabled: bool,
    pub minimap_render_mode: i32,
    pub ar_mode: bool,
    pub share_enabled: bool,
    pub starting_room: bool,
    pub is_sdk_to_start_game: bool,
    pub game_hotkey: i32,
    pub clipboard: String,
    pub nick_modify_cost: i32,
    pub already_buy: std::collections::HashMap<String, i32>,
    pub select_role_index: i32,
    pub click_pos: (f32, f32),
    pub download_stop: bool,
    pub pay_extend: String,
    pub statistics: Vec<String>,
    /// `LuaInterface.io_open` handles: (text, read position).
    pub io_files: HashMap<i64, (String, usize)>,
    pub io_next: i64,
}

/// Public re-export of the camera node type for `RecordPkgManager` consumers.
pub type RecordNode = CameraNode;

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::event::GameEvent;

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
        assert_eq!(e.manager.platform, crate::game::manager::host_platform());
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

    /// Nested body field: `httpprogress.progress`.
    fn body_field<'a>(ev: &'a GameEvent, outer: &str, inner: &str) -> Option<&'a EventValue> {
        let table = |v: &'a EventValue| match v {
            EventValue::Table(pairs) => Some(pairs),
            _ => None,
        };
        table(ev.field(outer)?)?.iter().find(|(k, _)| k == inner).map(|(_, v)| v)
    }

    #[test]
    fn http_download_through_the_transport() {
        let (mut e, _data) = engine("http");
        let server = crate::ogre::http_test_support::serve(|req| {
            assert!(req.starts_with("GET /hello HTTP/1.1"), "{req}");
            "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhello".into()
        });
        let id = e.http_download(&format!("http://127.0.0.1:{}/hello", server.port()), "");
        assert_eq!(e.http.progress_of(id), 0);
        let deadline = std::time::Instant::now() + std::time::Duration::from_secs(5);
        let mut saw_100 = false;
        while std::time::Instant::now() < deadline {
            e.poll_network();
            let mut http_events = Vec::new();
            let mut rest = std::collections::VecDeque::new();
            for ev in e.events.drain_all() {
                if ev.name == "GE_HTTP_DOWNLOAD_PROGRESS" { http_events.push(ev) } else { rest.push_back(ev) }
            }
            e.events.queue = rest;
            for ev in &http_events {
                let progress = body_field(ev, "httpprogress", "progress").map(|v| v.as_i64());
                let task = body_field(ev, "httpprogress", "task_id").map(|v| v.as_i64());
                assert_eq!(task, Some(id as i64));
                if progress == Some(100) {
                    saw_100 = true;
                }
            }
            if saw_100 && e.http.content_str(id) == "hello" {
                break;
            }
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
        server.join();
        assert_eq!(e.http.content_str(id), "hello");
        assert_eq!(e.http.progress_of(id), 100);
        assert!(saw_100, "completion event");

        // an unreachable host fails the task; no completion is ever reported
        // a port that was bound a moment ago and is free again: nothing listens on it
        let dead = { let probe = std::net::TcpListener::bind("127.0.0.1:0").unwrap(); probe.local_addr().unwrap().port() };
        let id2 = e.http_download(&format!("http://127.0.0.1:{dead}/"), "");
        let deadline = std::time::Instant::now() + std::time::Duration::from_secs(8);
        while std::time::Instant::now() < deadline && e.http.progress_of(id2) != -1 {
            e.poll_network();
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
        let reported: Vec<i64> = e
            .events
            .drain_all()
            .into_iter()
            .filter(|ev: &GameEvent| ev.name == "GE_HTTP_DOWNLOAD_PROGRESS")
            .filter_map(|ev: GameEvent| body_field(&ev, "httpprogress", "task_id").map(|v| v.as_i64()))
            .collect();
        assert_eq!(e.http.progress_of(id2), -1, "failed task");
        assert!(!reported.contains(&(id2 as i64)), "no event for a failed task: {reported:?}");
    }

    fn load_progress_events(e: &mut Engine) -> Vec<i64> {
        e.events.drain_all().into_iter().filter(|ev| ev.name == "GE_LOAD_PROGRESS").filter_map(|ev| body_field(&ev, "loadprogress", "progress").map(|v| v.as_i64())).collect()
    }

    #[test]
    fn terrain_loader_reports_progress_then_hides() {
        let (mut e, _data) = engine("terrain");
        e.enter_world(&crate::game::world::WorldDesc::default());
        assert_eq!(e.game.stage, crate::game::game::Stage::Survive);
        assert!(e.terrain.loading_screen);
        assert_eq!(e.terrain.total, 49, "7x7 chunks around the spawn");
        assert_eq!(load_progress_events(&mut e), vec![0], "the screen starts at 0");
        let mut seen = Vec::new();
        for _ in 0..20 {
            e.pump_terrain();
            seen.extend(load_progress_events(&mut e));
        }
        assert!(!e.terrain.loading_screen, "queue drained");
        assert!(e.terrain.queue.is_empty());
        assert_eq!(seen.last(), Some(&-2), "hide event last: {seen:?}");
        assert!(seen.iter().filter(|p| **p >= 0 && **p < 100).all(|_| seen.iter().filter(|q| **q >= 0 && **q < 100).collect::<Vec<_>>().windows(2).all(|w| w[0] <= w[1])), "monotonic: {seen:?}");
        assert!(e.world.chunk(3, 3).is_some() && e.world.chunk(-3, -3).is_some(), "whole ring prepared");
        assert!(e.world.chunk(4, 0).is_none(), "outside the ring stays unloaded");
    }

    #[test]
    fn terrain_streaming_follows_the_player_and_frees_far_chunks() {
        let (mut e, _data) = engine("stream");
        e.enter_world(&crate::game::world::WorldDesc::default());
        for _ in 0..20 {
            e.pump_terrain();
        }
        assert!(e.terrain.loading_screen == false);
        let spawn_chunk = e.terrain.centre;
        // one saved-area chunk is edited: it must survive unloading
        e.world.set_block_all(0, 100, 0, 104, 0, &e.defs);
        // move the player 20 chunks away (+x)
        let target = (spawn_chunk.0 + 20, spawn_chunk.1);
        if let Some(p) = e.actors.main_player_mut() {
            p.pos.x = (target.0 * 16 * 100 + 800) as f32;
        }
        e.manager.cur_tick = 1; // the refill branch runs on tick % 10 == 1
        e.pump_terrain();
        assert!(e.terrain.queue.len() > 30, "new ring queued: {}", e.terrain.queue.len());
        for _ in 0..40 {
            e.manager.cur_tick += 1;
            e.pump_terrain();
        }
        assert!(e.terrain.queue.is_empty());
        assert!(e.world.chunk(target.0, target.1).is_some(), "arrived ring prepared");
        // next refill tick drops the clean chunks left behind, keeps the dirty one
        e.manager.cur_tick = 11;
        e.pump_terrain();
        assert!(e.world.chunk(spawn_chunk.0 - 3, spawn_chunk.1).is_none(), "far clean chunk unloaded");
        assert!(e.world.chunk(0, 0).is_some(), "dirty chunk kept: {:?}", e.world.dirty_chunk_list());
        let _ = e.world.is_dirty(0, 0);
    }
}
