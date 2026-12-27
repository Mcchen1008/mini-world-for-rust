//! Headless host — runs the complete engine (script boot, ticks, UI
//! layout and software rendering) without a window and writes PNG frames.

use std::path::{Path, PathBuf};

use crate::ogre::app::App;
use crate::ogre::resource::Image;

pub struct HeadlessHost {
    pub app: App,
    pub data_dir: PathBuf,
    pub frames: Vec<PathBuf>,
}

impl HeadlessHost {
    pub fn new(assets: &Path, data: &Path, quiet: bool) -> Result<HeadlessHost, String> {
        let app = App::new(assets, data, true, quiet)?;
        Ok(HeadlessHost { app, data_dir: data.to_path_buf(), frames: Vec::new() })
    }

    /// Boot the script stack and run `frames` frames at 30 fps.
    pub fn run(&mut self, frames: u64, shot_every: u64, shot_dir: Option<&Path>) -> Result<(), String> {
        self.app.max_frames = Some(frames);
        self.app.boot()?;
        let mut n = 0u64;
        while !self.app.quit {
            self.app.on_frame(1.0 / 30.0);
            n += 1;
            if n % shot_every.max(1) == 0 {
                let dir = shot_dir.map(Path::to_path_buf).unwrap_or_else(|| self.data_dir.join("frames"));
                let png = self.app.png();
                if let Some(p) = self.save_frame(&dir, n, png.as_deref()) {
                    self.frames.push(p);
                }
            }
            if n > frames + 2 {
                break;
            }
        }
        Ok(())
    }

    pub fn save_frame(&self, dir: &Path, n: u64, png: Option<&[u8]>) -> Option<PathBuf> {
        let png = png?;
        std::fs::create_dir_all(dir).ok()?;
        let path = dir.join(format!("frame_{:05}.png", n));
        std::fs::write(&path, png).ok()?;
        Some(path)
    }

    /// Decode a saved frame (for inspection).
    pub fn load_frame(path: &Path) -> Option<Image> {
        crate::ogre::resource::decode_png(&std::fs::read(path).ok()?).ok()
    }
}
