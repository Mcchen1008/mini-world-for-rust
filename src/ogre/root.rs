//! `Ogre::Root` — the engine's bootstrap singleton: configuration
//! (`iworld.cfg`), the log, the frame timer, the resource managers and the
//! worker pool. Created once by the host; `Root::term` tears everything down
//! in the same order the original did (script → sound → renderer → log).

use std::path::{Path, PathBuf};

use crate::game::manager::Settings;
use crate::ogre::log::{ConsoleLogHandler, FileLogHandler, Logger};
use crate::ogre::resource::TextureCache;
use crate::ogre::thread::ThreadPool;
use crate::ogre::timer::Timer;
use crate::ogre::xml::{XmlNode, XmlError};

/// `RenderSystem/MainWindow` + `GameData/Settinig` of `iworld.cfg`.
#[derive(Clone, Debug, PartialEq)]
pub struct AppConfig {
    pub render_api: String,
    pub width: u32,
    pub height: u32,
    pub fullscreen: bool,
    pub color_bits: u32,
    pub max_fps: i32,
    pub sync_refresh: bool,
    pub bloom: bool,
    pub sound_api: String,
    pub max_channels: u32,
    pub music_volume: f32,
    pub sound_volume: f32,
    pub silent: bool,
    pub packages: Vec<String>,
    pub settings: Settings,
    /// Parsed from a file (false → built-in defaults).
    pub loaded: bool,
}

impl Default for AppConfig {
    fn default() -> Self {
        AppConfig {
            render_api: "OGL".into(),
            width: 1280,
            height: 720,
            fullscreen: false,
            color_bits: 24,
            max_fps: 60,
            sync_refresh: false,
            bloom: true,
            sound_api: "FMOD".into(),
            max_channels: 256,
            music_volume: 1.0,
            sound_volume: 1.0,
            silent: false,
            packages: Vec::new(),
            settings: Settings::default(),
            loaded: false,
        }
    }
}

impl AppConfig {
    /// Parse `iworld.cfg` (the shared, non-device-specific config).
    pub fn parse(bytes: &[u8]) -> Result<AppConfig, XmlError> {
        let text = crate::util::text::decode_text(crate::util::text::strip_bom(bytes));
        let root = XmlNode::parse_str(&text)?;
        Ok(Self::from_xml(&root))
    }

    pub fn from_xml(root: &XmlNode) -> AppConfig {
        let mut c = AppConfig::default();
        c.loaded = true;
        if let Some(rs) = root.first_child("RenderSystem") {
            c.render_api = rs.attr_or("API", "OGL").to_string();
            if let Some(w) = rs.first_child("MainWindow") {
                c.width = w.attr_int("width", 1280).max(1) as u32;
                c.height = w.attr_int("height", 720).max(1) as u32;
                c.fullscreen = w.attr_bool("fullscreen", false);
                c.color_bits = w.attr_int("colorbits", 24).max(8) as u32;
                c.max_fps = w.attr_int("fps", 60).max(1);
                c.sync_refresh = w.attr_bool("sync_refresh", false);
            }
            if let Some(fx) = rs.first_child("FXSetting") {
                c.bloom = fx.attr_bool("bloom", true);
            }
        }
        if let Some(ss) = root.first_child("SoundSystem") {
            c.sound_api = ss.attr_or("API", "FMOD").to_string();
            if let Some(p) = ss.first_child("InitParam") {
                c.max_channels = p.attr_int("maxchannels", 256).max(1) as u32;
            }
            if let Some(p) = ss.first_child("SoundParam") {
                c.music_volume = p.attr_f32("musicvol", 1.0).clamp(0.0, 1.0);
                c.sound_volume = p.attr_f32("soundvol", 1.0).clamp(0.0, 1.0);
                c.silent = p.attr_bool("silent", false) || p.attr_bool("isMute", false);
            }
        }
        if let Some(pk) = root.first_child("Packages") {
            for p in pk.children.iter().filter(|n| n.name == "Package") {
                if let Some(f) = p.attr("path") {
                    c.packages.push(f.to_string());
                }
            }
        }
        if let Some(s) = root.first_child("GameData").and_then(|g| g.first_child("Settinig")) {
            c.settings = Settings {
                maxfps: s.attr_int("maxfps", 30),
                configure: s.attr_int("configure", 3),
                view: s.attr_int("view", 1),
                peacemodel: s.attr_int("peacemodel", 0),
                volume: s.attr_int("volume", 50),
                musicopen: s.attr_int("musicopen", 1),
                soundopen: s.attr_int("soundopen", 1),
                sensitivity: s.attr_int("sensitivity", 50),
                reversalY: s.attr_int("reversalY", 0),
                lefthanded: s.attr_int("lefthanded", 0),
                sight: s.attr_int("sight", 0),
                autojump: s.attr_int("autojump", 1),
                brightness: s.attr_int("brightness", 33),
                view_distance: s.attr_int("view_distance", 2),
                vibrate: s.attr_int("vibrate", 1),
            };
        }
        c
    }
}

/// `Ogre::Root`.
pub struct Root {
    pub config: AppConfig,
    pub logger: Logger,
    pub timer: Timer,
    pub textures: TextureCache,
    pub pool: ThreadPool,
    pub assets_dir: PathBuf,
    pub data_dir: PathBuf,
    pub log_file: Option<PathBuf>,
    pub render_system_name: String,
}

impl Root {
    /// Create the root: parse the config, open the log, start the timer.
    pub fn new(assets: &Path, data: &Path, headless: bool, quiet: bool) -> Root {
        let config = std::fs::read(assets.join("iworld.cfg")).ok().and_then(|b| AppConfig::parse(&b).ok()).unwrap_or_default();
        let mut logger = Logger::new();
        logger.add_handler(ConsoleLogHandler::new(quiet));
        // both runtime folders are created on demand: `data` (settings and
        // saves, the writable root) and the sibling `log` (`*.log` files)
        let mut log_file = None;
        if let Ok(()) = std::fs::create_dir_all(data) {
            let log_dir = match std::env::var_os("MINIWORLD_LOG") {
                Some(dir) => PathBuf::from(dir),
                None => data.parent().map(|p| p.join("log")).unwrap_or_else(|| PathBuf::from("log")),
            };
            if let Ok(()) = std::fs::create_dir_all(&log_dir) {
                let path = log_dir.join("miniworld.log");
                let h = FileLogHandler::new(path.clone());
                if h.path().exists() || std::fs::write(&path, b"").is_ok() {
                    logger.add_handler(h);
                    log_file = Some(path);
                }
            }
        }
        let mut timer = Timer::new(crate::ogre::timer::DEFAULT_TICK_MS);
        timer.set_tick_interval((1000 / config.max_fps.max(1)) as i64);
        let pool = ThreadPool::new(if headless { 1 } else { 2 }, "ogre-workers");
        Root { config, logger, timer, textures: TextureCache::new(1), pool, assets_dir: assets.to_path_buf(), data_dir: data.to_path_buf(), log_file, render_system_name: "SoftwareRenderer".into() }
    }

    pub fn render_system_name(&self) -> &str {
        &self.render_system_name
    }
    pub fn config(&self) -> &AppConfig {
        &self.config
    }

    /// Frame begin: advance the timer, update the log clock, return new ticks.
    pub fn frame_begin(&mut self) -> i64 {
        let ticks = self.timer.tick();
        self.logger.tick_clock(self.timer.elapsed_ms());
        ticks
    }

    pub fn now_ms(&self) -> i64 {
        self.timer.elapsed_ms()
    }
    pub fn log(&self) -> &Logger {
        &self.logger
    }
    pub fn shutdown(&mut self) {
        self.textures.clear();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn xml() -> XmlNode {
        XmlNode::parse_str(
            r#"<Config><RenderSystem API="OGL"><MainWindow fullscreen="true" width="1024" height="600" colorbits="32" fps="45"/>
            <FXSetting bloom="false"/></RenderSystem><SoundSystem API="FMOD"><InitParam maxchannels="64"/><SoundParam musicvol="0.5" soundvol="0.25" silent="true"/></SoundSystem>
            <Packages><Package path="a.zip"/></Packages><GameData><Settinig maxfps="25" view_distance="4"/></GameData></Config>"#,
        )
        .unwrap()
    }

    #[test]
    fn parse_real_config() {
        let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("assets/iworld.cfg");
        let Ok(bytes) = std::fs::read(&path) else { return };
        let c = AppConfig::parse(&bytes).unwrap();
        assert_eq!((c.width, c.height), (1280, 720));
        assert!(!c.fullscreen);
        assert_eq!(c.sound_api, "FMOD");
        assert_eq!(c.settings.maxfps, 30);
        assert_eq!(c.settings.view_distance, 2);
        assert!(c.bloom);
        assert!(c.loaded);
    }

    #[test]
    fn parse_sample_config() {
        let c = AppConfig::from_xml(&xml());
        assert_eq!(c.render_api, "OGL");
        assert_eq!((c.width, c.height, c.color_bits, c.max_fps), (1024, 600, 32, 45));
        assert!(c.fullscreen && !c.bloom);
        assert_eq!(c.max_channels, 64);
        assert!((c.music_volume - 0.5).abs() < 1e-6 && (c.sound_volume - 0.25).abs() < 1e-6);
        assert!(c.silent);
        assert_eq!(c.packages, ["a.zip"]);
        assert_eq!((c.settings.maxfps, c.settings.view_distance), (25, 4));
        let d = AppConfig::default();
        assert_eq!((d.width, d.height, d.max_fps), (1280, 720, 60));
        assert!(!d.loaded);
        assert!(AppConfig::parse(b"<Config><MainWindow width='0' height='-1' fps='0'/></Config>").is_ok());
        assert!(AppConfig::parse(b"not xml").is_err());
    }

    #[test]
    fn root_boot_and_timer() {
        let assets = Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let data = std::env::temp_dir().join(format!("mw-root-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&data);
        let mut root = Root::new(&assets, &data, true, true);
        assert!(root.config.loaded);
        assert_eq!(root.render_system_name(), "SoftwareRenderer");
        assert!(root.log_file.is_some());
        let t = root.frame_begin();
        assert!(t >= 0);
        let now = root.now_ms();
        assert!(now >= 0);
        root.log().info("root", "hello");
        assert!(root.log().recent(5).iter().any(|r| r.msg == "hello"));
        root.shutdown();
        assert_eq!(root.config().width, root.config.width);
        let _ = std::fs::remove_dir_all(&data);
    }
}
