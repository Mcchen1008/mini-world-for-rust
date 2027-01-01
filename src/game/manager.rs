//! `ClientManager` — Lua `ClientMgr`: client mode, platform, settings,
//! version parameters, game variables and SDK/network state.

use std::collections::HashMap;

use crate::game::event::EventValue;

/// Client modes (`ClientMgr:mode()`): 0 api mode, 1 normal client.
pub const MODE_API: i32 = 0;
pub const MODE_NORMAL: i32 = 1;

/// `PLATFORM_*` constants.
pub const PLATFORM_WIN32: i32 = 1;
pub const PLATFORM_ANDROID: i32 = 2;
pub const PLATFORM_APPLE: i32 = 3;
pub const PLATFORM_LINUXPC: i32 = 4;

/// The original PC host the engine is currently running on. Scripts read this
/// through `ClientMgr:getPlatform()` / `getPlatformStr()`.
pub fn host_platform() -> i32 {
    if cfg!(target_os = "windows") {
        PLATFORM_WIN32
    } else if cfg!(target_os = "macos") {
        PLATFORM_APPLE
    } else {
        PLATFORM_LINUXPC
    }
}

/// `GameData/Settinig` section of `iworld.cfg` (shared with `ClientMgr` setters).
#[derive(Clone, Debug, PartialEq)]
#[allow(non_snake_case)]
pub struct Settings {
    pub maxfps: i32,
    pub configure: i32,
    pub view: i32,
    pub peacemodel: i32,
    pub volume: i32,
    pub musicopen: i32,
    pub soundopen: i32,
    pub sensitivity: i32,
    pub reversalY: i32,
    pub lefthanded: i32,
    pub sight: i32,
    pub autojump: i32,
    pub brightness: i32,
    pub view_distance: i32,
    pub vibrate: i32,
}

impl Default for Settings {
    fn default() -> Self {
        Settings { maxfps: 30, configure: 3, view: 1, peacemodel: 0, volume: 50, musicopen: 1, soundopen: 1, sensitivity: 50, reversalY: 0, lefthanded: 0, sight: 0, autojump: 1, brightness: 33, view_distance: 2, vibrate: 1 }
    }
}

/// Network state (`getNetworkState`): 0 none, 1 wifi, 2 mobile, 3 unknown, -1 offline.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum NetState {
    Offline = -1,
    None = 0,
    Wifi = 1,
    Mobile = 2,
    Unknown = 3,
}

/// The big `ClientManager` singleton.
#[derive(Clone, Debug)]
pub struct ClientManager {
    pub mode: i32,
    pub platform: i32,
    pub is_pc: bool,
    pub is_mobile: bool,
    pub is_app_front: bool,
    pub fullscreen: bool,
    pub pause: bool,
    pub settings: Settings,
    /// Values set by `setGameVar` / read by `getGameVar` (`gVars`).
    pub game_vars: HashMap<String, EventValue>,
    /// `setGameData` / `getGameData` blob.
    /// `ClientMgr:setGameData(key, int)` / `getGameData(key)` (settings the
    /// host reads back: view distance, language, brightness …).
    pub game_data: HashMap<String, i64>,
    pub game_data_path: String,
    pub data_dir: String,
    pub notice_code: i32,
    pub captain_notice_code: i32,
    pub adult: bool,
    pub frame_count: u64,
    pub fps: f32,
    pub partial_tick: f32,
    pub cur_tick: i64,
    pub cur_map_id: i32,
    pub net_state: NetState,
    pub net_ipv6: bool,
    pub download_stop: bool,
    pub blocked_log_level: i32,
    pub click_effect: bool,
    pub is_debug: bool,
    pub version_params: HashMap<String, EventValue>,
    pub version_params_loaded: bool,
    pub sdk: SdkState,
    pub hash_param: String,
    pub enter_param: String,
    pub one_key_bind_code: i32,
    pub start_time: f64,
    /// `gFunc_setGzipFlag`
    pub gzip_flag: bool,
    /// Channel / API id of the SDK login (0 = none).
    pub api_id: i64,
    pub fcm_rate: i32,
    pub notice_type: i32,
}

impl Default for ClientManager {
    fn default() -> Self {
        ClientManager {
            mode: MODE_NORMAL,
            platform: host_platform(),
            is_pc: true,
            is_mobile: false,
            is_app_front: true,
            fullscreen: false,
            pause: false,
            settings: Settings::default(),
            game_vars: HashMap::new(),
            game_data: HashMap::new(),
            game_data_path: String::new(),
            data_dir: "data".into(),
            notice_code: 0,
            captain_notice_code: 0,
            adult: true,
            frame_count: 0,
            fps: 0.0,
            partial_tick: 0.0,
            cur_tick: 0,
            cur_map_id: 0,
            // the host layer reports the device's connectivity; `Engine::new`
            // raises it when MINIWORLD_NETWORK asks for a live network
            net_state: NetState::None,
            net_ipv6: false,
            download_stop: false,
            blocked_log_level: 0,
            click_effect: true,
            is_debug: false,
            version_params: HashMap::new(),
            version_params_loaded: false,
            sdk: SdkState::default(),
            hash_param: String::new(),
            enter_param: String::new(),
            one_key_bind_code: 0,
            start_time: 0.0,
            gzip_flag: false,
            api_id: 0,
            fcm_rate: 0,
            notice_type: 0,
        }
    }
}

/// Third-party SDK state (login / pay / share) — no SDK is linked, the
/// state machine and results are kept so scripts follow their normal flow.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct SdkState {
    pub logged_in: bool,
    pub account: String,
    pub uin: i64,
    pub token: String,
    pub pay_result: i32,
    pub share_enabled: bool,
    pub float_menu: bool,
    pub ad_ready: bool,
    pub role_info: String,
}

impl ClientManager {
    pub fn new() -> ClientManager {
        ClientManager::default()
    }

    pub fn with_platform(platform: i32, is_pc: bool) -> ClientManager {
        let mut m = ClientManager::default();
        m.platform = platform;
        m.is_pc = is_pc;
        m.is_mobile = !is_pc;
        m
    }

    pub fn platform_name(&self) -> &'static str {
        match self.platform {
            PLATFORM_WIN32 => "Win32",
            PLATFORM_ANDROID => "Android",
            PLATFORM_APPLE => "Apple",
            PLATFORM_LINUXPC => "LinuxPC",
            _ => "Unknown",
        }
    }

    pub fn set_game_data(&mut self, key: &str, v: i64) {
        self.game_data.insert(key.to_string(), v);
    }
    /// Integer game data value (0 when unset).
    pub fn game_data(&self, key: &str) -> i64 {
        self.game_data.get(key).copied().unwrap_or(0)
    }

    pub fn set_game_var(&mut self, key: &str, v: EventValue) {
        self.game_vars.insert(key.to_string(), v);
    }
    pub fn game_var(&self, key: &str) -> Option<&EventValue> {
        self.game_vars.get(key)
    }
    pub fn game_var_str(&self, key: &str) -> Option<String> {
        self.game_vars.get(key).map(EventValue::as_str)
    }
    pub fn game_var_int(&self, key: &str) -> Option<i64> {
        self.game_vars.get(key).map(EventValue::as_i64)
    }

    pub fn version_param(&self, key: &str) -> EventValue {
        self.version_params.get(key).cloned().unwrap_or(EventValue::Str(String::new()))
    }
    pub fn set_version_param(&mut self, key: &str, v: EventValue) {
        self.version_params.insert(key.to_string(), v);
    }

    /// Time since startup in seconds.
    pub fn time_since_startup(&self, now: f64) -> f64 {
        (now - self.start_time).max(0.0)
    }
}

/// `AchievementManager` — finished achievements, reward state, statistics.
#[derive(Clone, Debug, Default)]
pub struct AchievementManager {
    pub states: HashMap<i32, i32>,
    pub array_num: HashMap<i32, i32>,
    pub rewards: HashMap<i32, i32>,
    pub track_id: i32,
    pub statistics: HashMap<String, i64>,
}

impl AchievementManager {
    pub fn new() -> Self {
        AchievementManager::default()
    }
    pub fn state(&self, id: i32) -> i32 {
        self.states.get(&id).copied().unwrap_or(0)
    }
    pub fn set_state(&mut self, id: i32, s: i32) {
        self.states.insert(id, s);
    }
    pub fn array_num(&self, id: i32) -> i32 {
        self.array_num.get(&id).copied().unwrap_or(0)
    }
    pub fn set_array_num(&mut self, id: i32, n: i32) {
        self.array_num.insert(id, n);
    }
    pub fn reward_state(&self, id: i32) -> i32 {
        self.rewards.get(&id).copied().unwrap_or(0)
    }
    pub fn set_reward_state(&mut self, id: i32, s: i32) {
        self.rewards.insert(id, s);
    }
    pub fn statistic(&self, key: &str) -> i64 {
        self.statistics.get(key).copied().unwrap_or(0)
    }
    pub fn add_statistic(&mut self, key: &str, n: i64) -> i64 {
        let e = self.statistics.entry(key.to_string()).or_insert(0);
        *e += n;
        *e
    }
    pub fn clear(&mut self) {
        self.states.clear();
        self.array_num.clear();
        self.rewards.clear();
        self.statistics.clear();
        self.track_id = 0;
    }
}

/// A map mark shape (`MMARK_LINE`, `MMARK_RECTANGLE`, `MMARK_CIRCLE`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct MapShape {
    pub kind: i32,
    pub points: Vec<(f32, f32)>,
    pub radius: f32,
    pub color: u32,
    pub shown: bool,
    /// Deleted marks keep their slot (ids stay stable) but are gone.
    pub deleted: bool,
}

/// `MapMarkingMgr` — minimap marks.
#[derive(Clone, Debug, Default)]
pub struct MapMarkingMgr {
    pub shapes: Vec<MapShape>,
    pub next_id: i32,
}

impl MapMarkingMgr {
    pub fn new() -> Self {
        MapMarkingMgr { shapes: Vec::new(), next_id: 1 }
    }
    pub fn new_shape(&mut self, kind: i32) -> i32 {
        let id = self.next_id;
        self.next_id += 1;
        self.shapes.push(MapShape { kind, ..Default::default() });
        id
    }
    pub fn shape_mut(&mut self, id: i32) -> Option<&mut MapShape> {
        self.shapes.get_mut(id as usize - 1).filter(|s| !s.deleted)
    }
    pub fn delete_shape(&mut self, id: i32) -> bool {
        match self.shapes.get_mut(id as usize - 1) {
            Some(s) if !s.deleted => {
                s.deleted = true;
                s.shown = false;
                true
            }
            _ => false,
        }
    }
    pub fn set_line(&mut self, id: i32, x0: f32, y0: f32, x1: f32, y1: f32) -> bool {
        let Some(s) = self.shape_mut(id) else { return false };
        s.points = vec![(x0, y0), (x1, y1)];
        true
    }
    pub fn set_rectangle(&mut self, id: i32, x: f32, y: f32, w: f32, h: f32) -> bool {
        let Some(s) = self.shape_mut(id) else { return false };
        s.points = vec![(x, y), (x + w, y), (x + w, y + h), (x, y + h)];
        true
    }
    pub fn set_circle(&mut self, id: i32, x: f32, y: f32, r: f32) -> bool {
        let Some(s) = self.shape_mut(id) else { return false };
        s.points = vec![(x, y)];
        s.radius = r;
        true
    }
    pub fn set_color(&mut self, id: i32, color: u32) -> bool {
        let Some(s) = self.shape_mut(id) else { return false };
        s.color = color;
        true
    }
    pub fn show_shape(&mut self, id: i32, shown: bool) -> bool {
        let Some(s) = self.shape_mut(id) else { return false };
        s.shown = shown;
        true
    }
    pub fn visible(&self) -> impl Iterator<Item = &MapShape> {
        self.shapes.iter().filter(|s| s.shown)
    }
    pub fn clear(&mut self) {
        self.shapes.clear();
        self.next_id = 1;
    }
}

/// `DebugDataMgr` — debug panel toggles (F3-style render info, time scale).
#[derive(Clone, Debug)]
pub struct DebugDataMgr {
    pub show_render_info: bool,
    pub render_info_fps: i32,
    pub pause: bool,
    pub speed: f32,
    pub camera_type: i32,
    pub menu_open: bool,
    pub debug_draw: bool,
}

impl Default for DebugDataMgr {
    fn default() -> Self {
        DebugDataMgr { show_render_info: false, render_info_fps: 60, pause: false, speed: 1.0, camera_type: 0, menu_open: false, debug_draw: false }
    }
}

impl DebugDataMgr {
    pub fn new() -> Self {
        Self::default()
    }
    pub fn speed_up(&mut self) -> f32 {
        self.speed = (self.speed * 2.0).min(8.0);
        self.speed
    }
    pub fn speed_down(&mut self) -> f32 {
        self.speed = (self.speed / 2.0).max(0.125);
        self.speed
    }
    pub fn toggle_render_info(&mut self) -> bool {
        self.show_render_info = !self.show_render_info;
        self.show_render_info
    }
    pub fn toggle_menu(&mut self) -> bool {
        self.menu_open = !self.menu_open;
        self.menu_open
    }
    pub fn step(&mut self) {
        self.pause = false;
    }
    pub fn pause(&mut self) {
        self.pause = !self.pause;
    }
}

/// One loaded modification (`GameModDesc`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct GameMod {
    pub uuid: String,
    pub name: String,
    pub author: String,
    pub version: i32,
    pub path: String,
    pub enabled: bool,
    pub material: bool,
}

/// `ModManager` — enabled mods and their id remapping.
#[derive(Clone, Debug, Default)]
pub struct ModManager {
    pub mods: Vec<GameMod>,
    /// foreign id → inner id, per def kind.
    pub id_maps: HashMap<(String, i32), i32>,
    pub next_id: i32,
}

impl ModManager {
    pub const NEWID_BASE: i32 = 100_000; // USER_MOD_NEWID_BASE

    pub fn new() -> Self {
        ModManager { mods: Vec::new(), id_maps: HashMap::new(), next_id: Self::NEWID_BASE + 1 }
    }
    pub fn count(&self) -> usize {
        self.mods.len()
    }
    pub fn find(&self, uuid: &str) -> Option<&GameMod> {
        self.mods.iter().find(|m| m.uuid == uuid)
    }
    pub fn find_mut(&mut self, uuid: &str) -> Option<&mut GameMod> {
        self.mods.iter_mut().find(|m| m.uuid == uuid)
    }
    pub fn insert(&mut self, m: GameMod) -> usize {
        match self.mods.iter_mut().find(|x| x.uuid == m.uuid) {
            Some(x) => {
                *x = m;
            }
            None => self.mods.push(m),
        }
        self.mods.len() - 1
    }
    pub fn remove(&mut self, uuid: &str) -> bool {
        let n = self.mods.len();
        self.mods.retain(|m| m.uuid != uuid);
        n != self.mods.len()
    }
    pub fn set_enabled(&mut self, uuid: &str, on: bool) -> bool {
        self.find_mut(uuid).map(|m| {
            m.enabled = on;
            true
        }).unwrap_or(false)
    }
    pub fn enabled(&self) -> impl Iterator<Item = &GameMod> {
        self.mods.iter().filter(|m| m.enabled)
    }
    /// `foreignBlockId2InnerId` etc: the first use of a foreign id allocates
    /// a fresh inner id starting at `USER_MOD_NEWID_BASE`.
    pub fn foreign_to_inner(&mut self, kind: &str, foreign: i32) -> i32 {
        if foreign < Self::NEWID_BASE {
            return foreign;
        }
        let key = (kind.to_string(), foreign);
        if let Some(i) = self.id_maps.get(&key) {
            return *i;
        }
        let inner = self.next_id;
        self.next_id += 1;
        self.id_maps.insert(key, inner);
        inner
    }
    pub fn inner_to_foreign(&self, kind: &str, inner: i32) -> Option<i32> {
        self.id_maps.iter().find(|((k, _), i)| k == kind && **i == inner).map(|((_, f), _)| *f)
    }
    pub fn clear(&mut self) {
        self.mods.clear();
        self.id_maps.clear();
        self.next_id = Self::NEWID_BASE + 1;
    }
}

/// `CutScenesMgr` — timed cut-scene playback and input lock.
#[derive(Clone, Debug, Default)]
pub struct CutScenesMgr {
    pub input_enabled: bool,
    pub timer: i64,
    pub timer_running: bool,
    pub camera: Option<crate::ogre::math::Vec3>,
    pub camera_target: Option<crate::ogre::math::Vec3>,
}

impl CutScenesMgr {
    pub fn new() -> Self {
        CutScenesMgr { input_enabled: true, timer: 0, timer_running: false, camera: None, camera_target: None }
    }
    pub fn enable_input(&mut self) {
        self.input_enabled = true;
    }
    pub fn disable_input(&mut self) {
        self.input_enabled = false;
    }
    pub fn start_timer(&mut self, ms: i64) {
        self.timer = ms.max(0);
        self.timer_running = true;
    }
    pub fn stop_timer(&mut self) {
        self.timer_running = false;
    }
    pub fn get_timer(&self) -> i64 {
        self.timer
    }
    pub fn tick(&mut self, ms: i64) -> bool {
        if !self.timer_running {
            return false;
        }
        self.timer = (self.timer - ms).max(0);
        // false once the timer has run out
        self.timer_running = self.timer > 0;
        self.timer_running
    }
    pub fn set_camera(&mut self, pos: crate::ogre::math::Vec3, target: crate::ogre::math::Vec3) {
        self.camera = Some(pos);
        self.camera_target = Some(target);
    }
    pub fn reset(&mut self) {
        *self = CutScenesMgr::new();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_match_cfg() {
        let m = ClientManager::new();
        assert_eq!(m.mode, MODE_NORMAL);
        assert_eq!(m.settings.maxfps, 30);
        assert_eq!(m.settings.view_distance, 2);
        assert_eq!(m.settings.sensitivity, 50);
        assert!(m.is_pc && !m.is_mobile);
        assert_eq!(m.platform, host_platform());
        assert_eq!(
            m.platform_name(),
            if cfg!(target_os = "windows") { "Win32" } else if cfg!(target_os = "macos") { "Apple" } else { "LinuxPC" }
        );
        assert!(!m.fullscreen && !m.pause);
    }

    #[test]
    fn vars_and_params() {
        let mut m = ClientManager::with_platform(PLATFORM_ANDROID, false);
        assert!(m.is_mobile && !m.is_pc);
        m.set_game_var("x", EventValue::Int(5));
        m.set_game_var("s", EventValue::Str("a".into()));
        assert_eq!(m.game_var_int("x"), Some(5));
        assert_eq!(m.game_var_str("s").as_deref(), Some("a"));
        assert!(m.game_var("nope").is_none());
        m.set_version_param("ver", EventValue::Str("0.30.0".into()));
        assert_eq!(m.version_param("ver").as_str(), "0.30.0");
        assert_eq!(m.version_param("none").as_str(), "");
        m.sdk.logged_in = true;
        m.sdk.uin = 12345;
        assert!(m.sdk.logged_in);
        assert_eq!(m.time_since_startup(10.0), 10.0);
        assert_eq!(m.time_since_startup(-1.0), 0.0);
    }

    #[test]
    fn achievements_marks_debug_mods_cutscenes() {
        let mut a = AchievementManager::new();
        assert_eq!(a.state(5), 0);
        a.set_state(5, 2);
        a.set_array_num(5, 3);
        a.set_reward_state(5, 1);
        assert_eq!((a.state(5), a.array_num(5), a.reward_state(5)), (2, 3, 1));
        assert_eq!(a.add_statistic("walk", 10), 10);
        assert_eq!(a.add_statistic("walk", 5), 15);
        assert_eq!(a.statistic("nope"), 0);
        a.track_id = 7;
        a.clear();
        assert!(a.states.is_empty() && a.track_id == 0);

        let mut m = MapMarkingMgr::new();
        assert!(m.new_shape(0) == 1 && m.new_shape(1) == 2);
        assert!(m.set_line(1, 0.0, 0.0, 1.0, 1.0));
        assert!(m.set_rectangle(2, 0.0, 0.0, 10.0, 5.0) && m.set_circle(2, 1.0, 1.0, 3.0));
        assert_eq!(m.shape_mut(2).unwrap().points.len(), 1);
        assert!(m.set_color(1, 0xFF00FF00) && m.show_shape(1, true) && m.show_shape(2, false));
        assert_eq!(m.visible().count(), 1);
        assert!(!m.set_line(9, 0.0, 0.0, 0.0, 0.0));
        assert!(m.delete_shape(1) && !m.delete_shape(1) && !m.delete_shape(9));
        m.clear();
        assert!(m.shapes.is_empty() && m.next_id == 1);

        let mut d = DebugDataMgr::new();
        assert!(!d.show_render_info);
        assert!(d.toggle_render_info() && !d.toggle_render_info(), "toggles return the new state");
        assert!(d.toggle_menu() && d.menu_open);
        assert!((d.speed_up() - 2.0).abs() < 1e-6);
        assert!((d.speed_down() - 1.0).abs() < 1e-6);
        for _ in 0..10 {
            d.speed_down();
        }
        assert!((d.speed - 0.125).abs() < 1e-6);
        for _ in 0..10 {
            d.speed_up();
        }
        assert!((d.speed - 8.0).abs() < 1e-6);
        d.pause();
        assert!(d.pause);
        d.step();
        assert!(!d.pause);

        let mut mods = ModManager::new();
        assert_eq!(mods.count(), 0);
        let m1 = GameMod { uuid: "u1".into(), name: "m".into(), version: 3, enabled: false, ..Default::default() };
        mods.insert(m1.clone());
        mods.insert(GameMod { version: 4, ..m1.clone() });
        assert_eq!(mods.count(), 1);
        assert_eq!(mods.find("u1").unwrap().version, 4);
        assert!(mods.set_enabled("u1", true));
        assert_eq!(mods.enabled().count(), 1);
        assert_eq!(mods.foreign_to_inner("block", 100_000), 100_001);
        assert_eq!(mods.foreign_to_inner("block", 100_000), 100_001, "stable mapping");
        assert_eq!(mods.foreign_to_inner("block", 5), 5);
        assert_eq!(mods.inner_to_foreign("block", 100_001), Some(100_000));
        mods.remove("u1");
        assert!(mods.find("u1").is_none());
        mods.clear();
        assert_eq!(mods.next_id, ModManager::NEWID_BASE + 1, "inner ids never collide with a foreign id");

        let mut c = CutScenesMgr::new();
        assert!(c.input_enabled);
        c.disable_input();
        assert!(!c.input_enabled);
        c.enable_input();
        c.start_timer(1500);
        assert!(c.tick(500) && c.get_timer() == 1000);
        assert!(c.tick(500) && c.get_timer() == 500);
        assert!(!c.tick(500) && c.get_timer() == 0, "timer ends");
        c.start_timer(100);
        c.stop_timer();
        assert!(!c.tick(10));
        c.set_camera(crate::ogre::math::Vec3::new(1.0, 2.0, 3.0), crate::ogre::math::Vec3::splat(0.0));
        assert!(c.camera.is_some());
        c.reset();
        assert!(c.camera.is_none() && c.input_enabled);
    }
}
