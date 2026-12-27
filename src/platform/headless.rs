//! Headless host — runs the complete engine (script boot, ticks, UI
//! layout and software rendering) without a window.

use std::path::{Path, PathBuf};

use crate::ogre::app::App;
use crate::ogre::resource::Image;

pub struct HeadlessHost {
    pub app: App,
    pub data_dir: PathBuf,
}

impl HeadlessHost {
    pub fn new(assets: &Path, data: &Path, quiet: bool) -> Result<HeadlessHost, String> {
        let app = App::new(assets, data, true, quiet)?;
        Ok(HeadlessHost { app, data_dir: data.to_path_buf() })
    }

    /// Decode a saved frame (for inspection).
    pub fn load_frame(path: &Path) -> Option<Image> {
        crate::ogre::resource::decode_png(&std::fs::read(path).ok()?).ok()
    }
}
