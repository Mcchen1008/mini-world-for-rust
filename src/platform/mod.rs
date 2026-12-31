//! Host platforms — the equivalent of the original `Java_*` JNI layer
//! (`AppPlayBaseActivity` on Android, `AppPlayWin32` on PC).
//!
//! A host owns the window / lifecycle, feeds [`InputManager`] with events,
//! and calls [`App::on_frame`] once per frame. Two hosts are provided:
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

/// Frame pacing helper shared by the hosts (`iworld.cfg` `Settinig maxfps`).
pub struct FramePacer {
    interval: Duration,
    last: Option<Instant>,
}

impl FramePacer {
    pub fn new(max_fps: i32) -> FramePacer {
        FramePacer { interval: Duration::from_micros(1_000_000 / max_fps.max(1).min(1000) as u64), last: None }
    }
    /// Sleep until the next frame is due and report the real frame delta.
    pub fn pace(&mut self) -> f64 {
        let now = Instant::now();
        if let Some(last) = self.last {
            let since = now - last;
            if since < self.interval {
                std::thread::sleep(self.interval - since);
            }
        }
        self.last = Some(Instant::now());
        self.interval.as_secs_f64()
    }
    pub fn interval(&self) -> Duration {
        self.interval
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

/// Where a host reads assets and writes data.
pub fn default_dirs() -> (std::path::PathBuf, std::path::PathBuf) {
    let assets = std::env::var("MINIWORLD_ASSETS").map(std::path::PathBuf::from).unwrap_or_else(|_| std::path::PathBuf::from("assets"));
    let data = std::env::var("MINIWORLD_DATA").map(std::path::PathBuf::from).unwrap_or_else(|_| std::path::PathBuf::from("data"));
    (assets, data)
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
        let dt = p.pace();
        assert!((dt - 0.005).abs() < 1e-9);
        assert_eq!(FramePacer::new(0).interval(), Duration::from_secs(1));
        assert_eq!(key_code("Space", None), KeyCode::Space);
        assert_eq!(key_code("F12", None), KeyCode::Function(12));
        assert_eq!(key_code("KeyA", Some('a')), KeyCode::Char('a'));
        assert_eq!(key_code("KeyA", Some('\u{1}')), KeyCode::Unknown(0));
        assert_eq!(key_code("ArrowLeft", None), KeyCode::Left);
    }
}
