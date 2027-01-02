//! Host platforms — the equivalent of the original `Java_*` JNI layer
//! (`AppPlayBaseActivity` on Android, `AppPlayWin32` on PC).
//!
//! A host owns the window / lifecycle, feeds [`InputManager`] with events,
//! and drives the frame loop: the headless host calls [`App::on_frame`] (one
//! simulation step and one render per frame), the desktop window calls
//! [`App::on_frame_timed`] (renders as fast as `--max-fps` allows, 0 = no
//! limit, while the simulation keeps its fixed 30 steps per second). Two
//! hosts are provided:
//! a desktop window ([`desktop`], winit + softbuffer) and a windowless
//! renderer for tests and CI ([`headless`]). Both accept the same
//! [`Automation`] (`--frames`, `--click`, `--screenshot`, `--shot-every`,
//! `--lua`), so a desktop window can be exercised on a virtual display the
//! same way as the headless renderer.
//!
//! The desktop window boots the engine on its own thread and shows the
//! startup screen ([`splash`]) while [`crate::ogre::app::BootProgress`] reports
//! the steps of the boot.

pub mod desktop;
pub mod headless;
pub mod splash;

pub use splash::Splash;

use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use crate::ogre::app::App;
use crate::ogre::input::KeyCode;

/// How the desktop window renders its frames.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RenderMode {
    /// The GPU when a hardware adapter works, the software renderer otherwise.
    Auto,
    /// The GPU, even a software adapter (lavapipe, WARP) when that is all there is.
    Gpu,
    /// The software renderer (`softbuffer`), as before.
    Cpu,
}

impl RenderMode {
    pub fn parse(s: &str) -> Option<RenderMode> {
        match s {
            "auto" => Some(RenderMode::Auto),
            "gpu" => Some(RenderMode::Gpu),
            "cpu" => Some(RenderMode::Cpu),
            _ => None,
        }
    }
}

/// What a host did before the engine stopped (for the end-of-run report).
#[derive(Debug, Default)]
pub struct RunInfo {
    pub toc: usize,
    pub errors: Vec<String>,
    pub ui_files: usize,
    pub boot_ms: u128,
    pub screenshot: Option<PathBuf>,
    pub saved: Vec<PathBuf>,
}

/// Frame pacing helper of the desktop host: `max_fps` is the render rate cap
/// (`--max-fps`); 0 (or less) means no cap at all.
pub struct FramePacer {
    /// Time between frame starts; `None` when uncapped.
    interval: Option<Duration>,
    last: Option<Instant>,
}

impl FramePacer {
    pub fn new(max_fps: i32) -> FramePacer {
        let interval = (max_fps > 0).then(|| Duration::from_micros(1_000_000 / max_fps.min(1000) as u64));
        FramePacer { interval, last: None }
    }
    /// Wait until the next frame is due (capped pacers only) and report how
    /// much real time passed since the previous frame began — the frame delta
    /// the simulation has to cover. Uncapped pacers never wait.
    pub fn pace(&mut self) -> f64 {
        if let Some(last) = self.last {
            let since = last.elapsed();
            if let Some(interval) = self.interval {
                if since < interval {
                    std::thread::sleep(interval - since);
                }
            }
        }
        let now = Instant::now();
        // measured after the wait: the whole period between the frame starts
        let dt = self.last.map(|last| (now - last).as_secs_f64()).unwrap_or(0.0);
        self.last = Some(now);
        dt
    }
    /// Time between frame starts; zero when uncapped.
    pub fn interval(&self) -> Duration {
        self.interval.unwrap_or(Duration::ZERO)
    }
    pub fn capped(&self) -> bool {
        self.interval.is_some()
    }
}

/// Common key conversion for desktop hosts.
pub fn key_code(named: &str, ch: Option<char>) -> KeyCode {
    match named {
        "Space" => KeyCode::Space,
        "Enter" => KeyCode::Enter,
        "Escape" => KeyCode::Escape,
        "Tab" => KeyCode::Tab,
        "Backspace" => KeyCode::Backspace,
        "ArrowUp" => KeyCode::Up,
        "ArrowDown" => KeyCode::Down,
        "ArrowLeft" => KeyCode::Left,
        "ArrowRight" => KeyCode::Right,
        "Menu" => KeyCode::Menu,
        s if s.starts_with('F') && s[1..].chars().all(|c| c.is_ascii_digit()) => KeyCode::Function(s[1..].parse().unwrap_or(0)),
        _ => match ch {
            Some(c) if !c.is_control() => KeyCode::Char(c),
            _ => KeyCode::Unknown(0),
        },
    }
}

fn env_dir(name: &str) -> Option<PathBuf> {
    std::env::var_os(name).filter(|v| !v.is_empty()).map(PathBuf::from)
}

/// Directory that contains `assets/` and `data/` when launching a built
/// executable directly (for example by double-clicking it on Windows).
///
/// The current directory wins so `cargo run` keeps using the checkout. Next
/// comes an `assets` directory beside the executable, then the ancestors of
/// the executable directory (the repository's `target/<profile>/miniworld.exe`
/// layout). The upward search is bounded so an unrelated `assets` directory
/// elsewhere on the drive is never picked up.
fn project_root(current_dir: &Path, exe_dir: Option<&Path>) -> Option<PathBuf> {
    if current_dir.join("assets").is_dir() {
        return Some(current_dir.to_path_buf());
    }
    let exe_dir = exe_dir?;
    for dir in exe_dir.ancestors().take(4) {
        if dir.join("assets").is_dir() {
            return Some(dir.to_path_buf());
        }
    }
    None
}

fn resolve_default_dirs(assets_env: Option<PathBuf>, data_env: Option<PathBuf>, current_dir: &Path, exe_dir: Option<&Path>) -> (PathBuf, PathBuf) {
    let root = if assets_env.is_none() { project_root(current_dir, exe_dir) } else { None };
    let fallback = root.as_deref().unwrap_or(current_dir);
    let assets = assets_env.unwrap_or_else(|| fallback.join("assets"));
    let data = data_env.unwrap_or_else(|| fallback.join("data"));
    (assets, data)
}

/// Where a host reads assets and writes data.
///
/// `MINIWORLD_ASSETS` and `MINIWORLD_DATA` take precedence. Without them the
/// directories are discovered relative to the current directory first and
/// then relative to the executable, so the same binary works from a checkout
/// (including `cargo run`) and when started directly from Explorer.
pub fn default_dirs() -> (PathBuf, PathBuf) {
    let current_dir = std::env::current_dir().unwrap_or_else(|_| PathBuf::from("."));
    let exe_dir = std::env::current_exe().ok();
    resolve_default_dirs(env_dir("MINIWORLD_ASSETS"), env_dir("MINIWORLD_DATA"), &current_dir, exe_dir.as_deref().and_then(Path::parent))
}

/// One scripted click: window pixels at a given frame.
#[derive(Clone, Debug)]
pub struct Click {
    pub frame: u64,
    pub x: f32,
    pub y: f32,
}

/// Hold a key from frame `from` to `to` (movement testing).
#[derive(Clone, Debug)]
pub struct KeyHold {
    pub key: String,
    pub from: u64,
    pub to: u64,
}

/// Scripted input and stop conditions, shared by the hosts.
#[derive(Debug)]
pub struct Automation {
    /// Frame at which the engine stops (`--frames`; `None` = run until closed).
    pub stop_frame: Option<u64>,
    /// Scripted clicks (`--click [F:]X,Y`).
    pub clicks: Vec<Click>,
    /// Last frame as PNG (`--screenshot`).
    pub screenshot: Option<PathBuf>,
    /// Every N-th frame as PNG under `frames_dir` (`--shot-every`).
    pub shot_every: u64,
    /// Lua snippets to run after the boot (`--lua`).
    pub lua: Vec<String>,
    /// Lua snippets to run after the last frame (`--lua-after`).
    pub lua_after: Vec<String>,
    /// Scripted key holds (`--keys w:200-260`).
    pub keys: Vec<KeyHold>,
    /// Lua snippets run when a frame begins (`--lua-at F:CODE`).
    pub lua_at: Vec<(u64, String)>,
    pub frames_dir: PathBuf,
    /// The frame at which the scripted clicks fire.
    pub click_frame: u64,
    saved: Vec<PathBuf>,
}

impl Default for Automation {
    fn default() -> Self {
        Automation { stop_frame: None, clicks: Vec::new(), screenshot: None, shot_every: 0, lua: Vec::new(), lua_after: Vec::new(), keys: Vec::new(), lua_at: Vec::new(), frames_dir: PathBuf::from("data/frames"), click_frame: 20, saved: Vec::new() }
    }
}

impl Automation {
    /// Headless runs stop after 30 frames unless `--frames` says otherwise;
    /// a window runs until closed.
    pub fn new(stop_frame: Option<u64>, data: &Path) -> Automation {
        Automation { stop_frame, frames_dir: data.join("frames"), ..Default::default() }
    }

    pub fn with_clicks(mut self, clicks: Vec<Click>) -> Automation {
        self.click_frame = clicks.iter().map(|c| c.frame).min().unwrap_or(20);
        self.clicks = clicks;
        self
    }
    pub fn with_shots(mut self, screenshot: Option<PathBuf>, shot_every: u64) -> Automation {
        self.screenshot = screenshot;
        self.shot_every = shot_every;
        self
    }
    pub fn with_keys(mut self, keys: Vec<KeyHold>) -> Automation {
        self.keys = keys;
        self
    }
    pub fn with_lua(mut self, lua: Vec<String>, lua_after: Vec<String>) -> Automation {
        self.lua = lua;
        self.lua_after = lua_after;
        self
    }
    /// `--lua-at F:CODE`: run `CODE` when frame `F` begins (results go to stdout).
    pub fn with_lua_at(mut self, lua_at: Vec<(u64, String)>) -> Automation {
        self.lua_at = lua_at;
        self
    }

    /// Run the `--lua` snippets on the booted stack; results go to `out`.
    pub fn after_boot(&self, app: &mut App, out: &mut dyn std::io::Write) {
        self.run_snippets(app, &self.lua, out);
    }

    /// Run the `--lua-after` snippets after the frame loop.
    pub fn after_frames(&self, app: &mut App, out: &mut dyn std::io::Write) {
        self.run_snippets(app, &self.lua_after, out);
    }

    fn run_snippets(&self, app: &mut App, codes: &[String], out: &mut dyn std::io::Write) {
        for code in codes {
            match app.eval_lua(code) {
                Ok(values) => {
                    if !values.is_empty() {
                        let _ = writeln!(out, "lua> {}", values.join("\t"));
                    }
                }
                Err(e) => {
                    let _ = writeln!(out, "lua error: {}", e);
                }
            }
        }
    }

    /// Scripted input of a frame: every click fires once at its frame, key
    /// holds press/release at their range ends.
    pub fn before_frame(&mut self, app: &mut App) {
        let frame = app.frames;
        let due: Vec<(f32, f32)> = self.clicks.iter().filter(|c| c.frame == frame).map(|c| (c.x, c.y)).collect();
        for (x, y) in due {
            app.tap(x, y);
        }
        for k in self.keys.iter().filter(|k| k.from == frame) {
            app.set_key(&k.key, true);
        }
        for k in self.keys.iter().filter(|k| k.to == frame) {
            app.set_key(&k.key, false);
        }
        let snippets: Vec<String> = self.lua_at.iter().filter(|(f, _)| *f == frame).map(|(_, c)| c.clone()).collect();
        for code in snippets {
            match app.eval_lua(&code) {
                Ok(values) if !values.is_empty() => println!("lua[{}]> {}", frame, values.join("\t")),
                Ok(_) => {}
                Err(e) => println!("lua[{frame}] error: {e}"),
            }
        }
    }

    /// Periodic screenshots after a frame.
    pub fn after_frame(&mut self, app: &mut App) {
        if self.shot_every == 0 || app.frames == 0 || app.frames % self.shot_every != 0 {
            return;
        }
        if let Some(p) = self.save(app.png().as_deref(), app.frames) {
            self.saved.push(p);
        }
    }

    fn save(&self, png: Option<&[u8]>, n: u64) -> Option<PathBuf> {
        let png = png?;
        std::fs::create_dir_all(&self.frames_dir).ok()?;
        let path = self.frames_dir.join(format!("frame_{:05}.png", n));
        std::fs::write(&path, png).ok()?;
        Some(path)
    }

    /// The last frame, written by `--screenshot`.
    /// Returns the PNG and the path written.
    pub fn finish(&mut self, app: &mut App) -> (Option<Vec<u8>>, Option<PathBuf>) {
        let png = app.png();
        let written = self.screenshot.as_ref().and_then(|path| {
            let _ = std::fs::create_dir_all(path.parent().unwrap_or(Path::new(".")));
            std::fs::write(path, png.as_deref()?).ok().map(|_| path.clone())
        });
        (png, written)
    }

    pub fn saved(&self) -> &[PathBuf] {
        &self.saved
    }
}

/// Is a display available for a window?
pub fn display_available() -> bool {
    #[cfg(not(target_os = "linux"))]
    {
        true
    }
    #[cfg(target_os = "linux")]
    {
        std::env::var("DISPLAY").is_ok() || std::env::var("WAYLAND_DISPLAY").is_ok()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pacer_and_keys() {
        let mut p = FramePacer::new(200);
        assert_eq!(p.interval(), Duration::from_millis(5));
        assert!(p.capped());
        assert_eq!(p.pace(), 0.0, "the first frame has no predecessor");
        let started = Instant::now();
        let dt = p.pace();
        assert!(started.elapsed() >= Duration::from_millis(5), "capped: waits for the interval");
        assert!(dt >= 0.005 && dt < 0.05, "and reports the real frame time, got {dt}");
        // 0 (or less) is no cap: never waits, reports the real frame time
        let mut p = FramePacer::new(0);
        assert_eq!(p.interval(), Duration::ZERO);
        assert!(!p.capped());
        assert_eq!(FramePacer::new(-1).interval(), Duration::ZERO);
        let started = Instant::now();
        assert_eq!(p.pace(), 0.0);
        std::thread::sleep(Duration::from_millis(12));
        let dt = p.pace();
        assert!(started.elapsed() < Duration::from_millis(50), "uncapped: no waiting");
        assert!((0.010..=0.040).contains(&dt), "the slept time is the frame delta, got {dt}");
        assert_eq!(FramePacer::new(1).interval(), Duration::from_secs(1));
        assert_eq!(FramePacer::new(5000).interval(), Duration::from_millis(1), "explicit caps stay >= 1 ms");
        assert_eq!(key_code("Space", None), KeyCode::Space);
        assert_eq!(key_code("F12", None), KeyCode::Function(12));
        assert_eq!(key_code("KeyA", Some('a')), KeyCode::Char('a'));
        assert_eq!(key_code("KeyA", Some('\u{1}')), KeyCode::Unknown(0));
        assert_eq!(key_code("ArrowLeft", None), KeyCode::Left);
    }

    #[test]
    fn default_dirs_follow_checkout_and_executable_layouts() {
        let base = std::env::temp_dir().join(format!("mw-platform-dirs-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&base);
        let checkout = base.join("checkout");
        std::fs::create_dir_all(checkout.join("assets")).unwrap();
        let exe_dir = checkout.join("target").join("release");
        std::fs::create_dir_all(&exe_dir).unwrap();

        // Started from target/release (Explorer): find the checkout root.
        let elsewhere = base.join("elsewhere");
        std::fs::create_dir_all(&elsewhere).unwrap();
        assert_eq!(resolve_default_dirs(None, None, &elsewhere, Some(&exe_dir)), (checkout.join("assets"), checkout.join("data")));

        // Started from the checkout (cargo run): keep both directories there.
        assert_eq!(resolve_default_dirs(None, None, &checkout, Some(&exe_dir)), (checkout.join("assets"), checkout.join("data")));

        // Environment overrides are independent.
        let custom_assets = base.join("custom-assets");
        let custom_data = base.join("custom-data");
        assert_eq!(
            resolve_default_dirs(Some(custom_assets.clone()), None, &elsewhere, Some(&exe_dir)),
            (custom_assets.clone(), elsewhere.join("data"))
        );
        assert_eq!(
            resolve_default_dirs(None, Some(custom_data.clone()), &checkout, Some(&exe_dir)),
            (checkout.join("assets"), custom_data)
        );

        // No checkout beside either starting location: retain the relative defaults.
        let no_checkout = base.join("empty");
        std::fs::create_dir_all(&no_checkout).unwrap();
        let empty_exe = no_checkout.join("bin");
        std::fs::create_dir_all(&empty_exe).unwrap();
        assert_eq!(resolve_default_dirs(None, None, &no_checkout, Some(&empty_exe)), (no_checkout.join("assets"), no_checkout.join("data")));
        let _ = std::fs::remove_dir_all(&base);
    }
}
