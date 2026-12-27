//! Host platforms — the equivalent of the original `Java_*` JNI layer
//! (`AppPlayBaseActivity` on Android, `AppPlayWin32` on PC).
//!
//! A host owns the window / lifecycle, feeds [`InputManager`] with events,
//! and calls [`App::on_frame`] once per frame. Two hosts are provided:
//! a desktop window ([`desktop`], winit + softbuffer) and a windowless
//! renderer for tests and CI ([`headless`]).

pub mod desktop;
pub mod headless;

use std::time::{Duration, Instant};

use crate::ogre::input::KeyCode;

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
