//! `SnapshotMgr` — world thumbnails (`saveCurSnapshot`,
//! `getSnapshotTexture`, `loadMyWorldThumb`) and share snapshots.

use std::sync::Arc;

use crate::ogre::filesystem::FileSystem;
use crate::ogre::resource::Image;

/// Directory (relative to the data root) where thumbnails live.
pub const SNAPSHOT_DIR: &str = "data/snapshot";

#[derive(Clone, Debug, Default)]
pub struct SnapshotMgr {
    /// Last snapshot: (world id, path).
    pub last: Option<(i64, String)>,
    pub cache: Vec<(i64, Arc<Image>)>,
    pub cache_cap: usize,
}

impl SnapshotMgr {
    pub fn new() -> SnapshotMgr {
        SnapshotMgr { last: None, cache: Vec::new(), cache_cap: 16 }
    }

    pub fn path_of(world_id: i64) -> String {
        format!("{}/snapshot_{}_thumb.jpg", SNAPSHOT_DIR, world_id)
    }

    /// `saveCurSnapshot(worldId, image)` — encode as PNG and store it.
    pub fn save_cur_snapshot(&mut self, world_id: i64, image: &Image, fs: &FileSystem) -> Option<String> {
        let png = image.to_png().ok()?;
        // the original wrote JPEG thumbs; PNG is lossless and always available
        let path = Self::path_of(world_id).replace(".jpg", ".png");
        fs.mkdirs(SNAPSHOT_DIR).ok()?;
        fs.write_bytes(&path, &png).ok()?;
        self.cache_push(world_id, image);
        self.last = Some((world_id, path.clone()));
        Some(path)
    }

    fn cache_push(&mut self, world_id: i64, image: &Image) {
        if self.cache.len() >= self.cache_cap {
            self.cache.remove(0);
        }
        self.cache.push((world_id, Arc::new(image.clone())));
    }

    /// `getSnapshotTexture(worldId)` — thumbnail or a placeholder.
    pub fn snapshot_texture(&mut self, world_id: i64, fs: &mut FileSystem) -> Option<Arc<Image>> {
        if let Some((_, img)) = self.cache.iter().find(|(id, _)| *id == world_id) {
            return Some(img.clone());
        }
        let bytes = fs.read_bytes(&Self::path_of(world_id).replace(".jpg", ".png"))?;
        let img = crate::ogre::resource::decode_png(&bytes).ok()?;
        let arc = Arc::new(img);
        self.cache_push(world_id, &arc);
        Some(arc)
    }

    pub fn is_snapshot_texture_exist(&mut self, world_id: i64, fs: &mut FileSystem) -> bool {
        self.cache.iter().any(|(id, _)| *id == world_id) || fs.exists(&Self::path_of(world_id).replace(".jpg", ".png"))
    }

    /// `loadMyWorldThumb(worldId, path)` — register an externally downloaded thumb.
    pub fn load_my_world_thumb(&mut self, world_id: i64, path: &str) -> bool {
        self.last = Some((world_id, path.to_string()));
        true
    }

    pub fn last_path(&self) -> Option<&str> {
        self.last.as_ref().map(|(_, p)| p.as_str())
    }
}

/// Absolute snapshot location for a data directory (used by hosts).
pub fn snapshot_file(data_dir: &std::path::Path, world_id: i64) -> std::path::PathBuf {
    data_dir.join(SNAPSHOT_DIR).join(format!("snapshot_{}_thumb.png", world_id))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp_fs(tag: &str) -> FileSystem {
        let dir = std::env::temp_dir().join(format!("mw-snap-{}-{}", tag, std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        FileSystem::new(std::path::PathBuf::from("assets"), dir)
    }

    #[test]
    fn save_and_load_round_trip() {
        let fs = temp_fs("rt");
        let mut mgr = SnapshotMgr::new();
        assert!(mgr.last.is_none());
        let mut fs = fs;
        assert!(!mgr.is_snapshot_texture_exist(5, &mut fs));
        let img = crate::ogre::resource::Image::new(8, 8, [10, 200, 30, 255]);
        let path = mgr.save_cur_snapshot(5, &img, &fs).unwrap();
        assert!(path.ends_with("snapshot_5_thumb.png"), "{}", path);
        assert!(mgr.is_snapshot_texture_exist(5, &mut fs));
        let got = mgr.snapshot_texture(5, &mut fs).unwrap();
        assert_eq!((got.width, got.height), (8, 8));
        assert_eq!(got.pixel(3, 3), [10, 200, 30, 255]);
        let data = fs.data_dir().to_path_buf();
        // a fresh manager decodes it from disk
        let mut fresh = SnapshotMgr::new();
        let from_disk = fresh.snapshot_texture(5, &mut fs).unwrap();
        assert_eq!(from_disk.pixel(0, 0), [10, 200, 30, 255]);
        assert!(fresh.snapshot_texture(6, &mut fs).is_none());
        assert!(fresh.load_my_world_thumb(6, "dl/6.png"));
        assert_eq!(fresh.last_path(), Some("dl/6.png"));
        let _ = std::fs::remove_dir_all(data);
    }

    #[test]
    fn paths() {
        assert_eq!(SnapshotMgr::path_of(12), "data/snapshot/snapshot_12_thumb.jpg");
        assert!(snapshot_file(std::path::Path::new("/tmp/x"), 3).ends_with("snapshot_3_thumb.png"));
    }
}
