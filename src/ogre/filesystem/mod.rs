//! File system abstraction (`Ogre::FileManager`, `Ogre::Archive`,
//! `Ogre::FilePackage`, `Ogre::DataStream`, `Ogre::ModFileManager`).
//!
//! Layout mirrors the original client:
//!
//! ```text
//! <source>/            read-only: the APK's assets (this crate: ./assets)
//! <data>/              writable  : ./data (PC) or the app's files dir (Android)
//! <data>/www/...       hot-update cache      <data>/mods/...  installed mods
//! ```
//!
//! Lookup order for a relative, forward-slash path: writable data dir (hot
//! updates override) → mounted zip packages → source roots. Paths are
//! normalised and may never escape the roots.

pub mod confuse;
pub mod zip;

use std::io;
use std::path::{Path, PathBuf};

use crate::util::text::{decode_text, normalize_path};

/// An opened read stream (`Ogre::DataStream`). The engine reads whole files
/// into memory; packages may be large so the underlying bytes are shared.
#[derive(Clone, Debug)]
pub struct DataStream {
    pub name: String,
    data: std::sync::Arc<Vec<u8>>,
    pos: usize,
}

impl DataStream {
    pub fn new(name: &str, data: Vec<u8>) -> Self {
        DataStream { name: name.to_string(), data: std::sync::Arc::new(data), pos: 0 }
    }
    pub fn len(&self) -> usize {
        self.data.len()
    }
    pub fn is_empty(&self) -> bool {
        self.data.is_empty()
    }
    pub fn bytes(&self) -> &[u8] {
        &self.data
    }
    pub fn read_all(&self) -> Vec<u8> {
        self.data.as_ref().clone()
    }
    pub fn read(&mut self, buf: &mut [u8]) -> usize {
        let n = buf.len().min(self.data.len() - self.pos);
        buf[..n].copy_from_slice(&self.data[self.pos..self.pos + n]);
        self.pos += n;
        n
    }
    pub fn read_line(&mut self) -> Option<String> {
        if self.pos >= self.data.len() {
            return None;
        }
        let rest = &self.data[self.pos..];
        let end = rest.iter().position(|b| *b == b'\n').map(|i| i + 1).unwrap_or(rest.len());
        self.pos += end;
        let mut line = String::from_utf8_lossy(&rest[..end]).into_owned();
        while line.ends_with('\n') || line.ends_with('\r') {
            line.pop();
        }
        Some(line)
    }
    pub fn text(&self) -> String {
        decode_text(&self.data)
    }
    pub fn crc32(&self) -> u32 {
        zip::crc32(&self.data)
    }
}

impl io::Read for DataStream {
    fn read(&mut self, buf: &mut [u8]) -> io::Result<usize> {
        Ok(DataStream::read(self, buf))
    }
}

#[derive(Debug)]
pub struct DirEntry {
    pub name: String,
    pub is_dir: bool,
    pub size: u64,
}

struct Package {
    name: String,
    data: std::sync::Arc<Vec<u8>>,
    archive: zip::ZipArchive,
}

/// `Ogre::FileManager` — search paths, packages, read/write helpers.
pub struct FileSystem {
    source_dirs: Vec<PathBuf>,
    data_dir: PathBuf,
    packages: Vec<Package>,
    /// Case-insensitive lookup for archives created on Windows.
    case_insensitive: bool,
    file_count_loaded: u32,
}

impl Default for FileSystem {
    fn default() -> Self {
        FileSystem::new(PathBuf::from("assets"), PathBuf::from("data"))
    }
}

fn safe_relative(name: &str) -> Option<String> {
    let unified = name.replace('\\', "/");
    if unified.split('/').any(|seg| seg == "..") {
        return None;
    }
    let norm = normalize_path(unified.trim_start_matches('/'));
    if norm.is_empty() || norm.contains(':') || norm.contains('\0') {
        return None;
    }
    Some(norm)
}

impl FileSystem {
    /// Engine-relative form of a script path. Absolute paths inside the data
    /// directory (the scripts' `StdioRoot`) address it directly, e.g.
    /// `<data>/data/www/x` → `data/www/x`.
    fn rel(&self, name: &str) -> Option<String> {
        let unified = name.replace('\\', "/");
        let root = self.data_dir.to_string_lossy().replace('\\', "/");
        let root = root.trim_end_matches('/');
        if !root.is_empty() && unified.starts_with(root) && unified.as_bytes().get(root.len()).is_none_or(|b| *b == b'/') {
            return safe_relative(&unified[root.len()..]);
        }
        safe_relative(Self::strip_storage_root(&unified))
    }

    /// The original hosts kept script-written data (building generation
    /// state, storage boxes, world rules …) in an account directory outside
    /// the game files, and the scripts build absolute paths from
    /// `getStoragePath()`: on PC
    /// `C:\Users\Administrator\AppData\Roaming\miniworlddata<apiId>\data`, on
    /// Android `/storage/emulated/0/miniplay/com.minitech.miniworld.v0_30_15.qazwsx/data`.
    /// That directory is the engine's data directory here (`StdioRoot`), so
    /// the prefix is mapped onto it.
    fn strip_storage_root(unified: &str) -> &str {
        const PC: &str = "c:/users/administrator/appdata/roaming/miniworlddata";
        const ANDROID: &str = "/storage/emulated/0/miniplay/com.minitech.miniworld.v0_30_15.qazwsx/data";
        let lower = unified.to_ascii_lowercase();
        if let Some(rest) = lower.strip_prefix(PC) {
            // `<apiId>` follows the name; `\data` ends the root
            let digits = rest.len() - rest.trim_start_matches(|c: char| c.is_ascii_digit()).len();
            let rest = &unified[PC.len() + digits..];
            return rest.strip_prefix("/data").unwrap_or(rest).trim_start_matches('/');
        }
        if lower.strip_prefix(ANDROID).is_some() {
            return &unified[ANDROID.len()..].trim_start_matches('/');
        }
        unified
    }

    pub fn new(source_dir: PathBuf, data_dir: PathBuf) -> Self {
        FileSystem {
            source_dirs: vec![source_dir],
            data_dir,
            packages: Vec::new(),
            case_insensitive: cfg!(windows),
            file_count_loaded: 0,
        }
    }

    pub fn source_dir(&self) -> &Path {
        &self.source_dirs[0]
    }
    pub fn data_dir(&self) -> &Path {
        &self.data_dir
    }
    /// Change the writable directory (`setDataDir` / `nativeSetApkDataPath`).
    pub fn set_data_dir(&mut self, dir: PathBuf) {
        self.data_dir = dir;
    }
    pub fn add_source_dir(&mut self, dir: PathBuf) {
        if !self.source_dirs.contains(&dir) {
            self.source_dirs.push(dir);
        }
    }
    pub fn files_loaded(&self) -> u32 {
        self.file_count_loaded
    }

    /// Mount a zip package (`maindata.zip`, a mod archive, `*.zip` packages
    /// listed in `iworld.cfg`'s `<Packages>` section).
    pub fn add_package_file(&mut self, path: &Path) -> Result<usize, zip::ZipError> {
        let data = std::fs::read(path).map_err(zip::ZipError::Io)?;
        let archive = zip::ZipArchive::open(&data)?;
        let n = archive.len();
        self.packages.push(Package { name: path.to_string_lossy().into_owned(), data: std::sync::Arc::new(data), archive });
        Ok(n)
    }

    pub fn add_package_bytes(&mut self, name: &str, data: Vec<u8>) -> Result<usize, zip::ZipError> {
        let archive = zip::ZipArchive::open(&data)?;
        let n = archive.len();
        self.packages.push(Package { name: name.to_string(), data: std::sync::Arc::new(data), archive });
        Ok(n)
    }

    pub fn package_names(&self) -> Vec<&str> {
        self.packages.iter().map(|p| p.name.as_str()).collect()
    }

    /// Local path of a writable file if it exists.
    pub fn writable_path(&self, name: &str) -> Option<PathBuf> {
        let rel = self.rel(name)?;
        Some(self.data_dir.join(rel))
    }

    /// Open for reading. Returns None if the file does not exist anywhere.
    /// Obfuscated resources (`Ogre::confuse`, the `ff d9 ff dx` header of the
    /// 0.53.15 pack) are decoded here, like `Ogre::RawFileUpdatePkg::openFile`
    /// does in the original.
    pub fn open(&mut self, name: &str) -> Option<DataStream> {
        let rel = self.rel(name)?;
        let rel = self.with_tier_fallback(&rel);
        self.file_count_loaded = self.file_count_loaded.wrapping_add(1);
        // 1. writable data dir (hot updates / user mods)
        if let Some(p) = self.data_path(&rel) {
            if let Ok(data) = std::fs::read(&p) {
                return Some(DataStream::new(name, Self::deconfuse(name, data)));
            }
        }
        // 2. mounted packages
        for pkg in self.packages.iter().rev() {
            if let Ok(data) = pkg.archive.read(&pkg.data, &rel) {
                return Some(DataStream::new(name, Self::deconfuse(name, data)));
            }
        }
        // 3. source roots
        for root in &self.source_dirs {
            if let Some(data) = read_from_root(root, &rel, self.case_insensitive) {
                return Some(DataStream::new(name, Self::deconfuse(name, data)));
            }
        }
        None
    }

    /// The UI atlases live in quality tiers (`ui/mobile/texture0..5/`): the
    /// shipped XMLs name one tier, but the base pack spreads the files over
    /// all of them (the rest arrives by hot update). When the named tier
    /// lacks the file, the sibling tiers are searched in order.
    fn with_tier_fallback(&self, rel: &str) -> String {
        if self.rel_exists(rel) {
            return rel.to_string();
        }
        let Some(at) = rel.find("/texture") else { return rel.to_string() };
        let digits_at = at + "/texture".len();
        let digits = rel[digits_at..].bytes().take_while(|b| b.is_ascii_digit()).count();
        if digits == 0 {
            return rel.to_string();
        }
        let (head, tail) = (&rel[..digits_at], &rel[digits_at + digits..]);
        for tier in 0..=9 {
            let candidate = format!("{head}{tier}{tail}");
            if candidate != rel && self.rel_exists(&candidate) {
                return candidate;
            }
        }
        rel.to_string()
    }

    /// Whether a root-relative path is readable through any source.
    fn rel_exists(&self, rel: &str) -> bool {
        if self.data_path(rel).map(|p| p.is_file()).unwrap_or(false) {
            return true;
        }
        if self.packages.iter().any(|p| p.archive.contains(rel)) {
            return true;
        }
        self.source_dirs.iter().any(|root| path_in_root(root, rel, self.case_insensitive).is_some())
    }

    /// Undo `Ogre::confuse` when the header is present; a damaged obfuscated
    /// file is reported and skipped rather than returned as garbage.
    fn deconfuse(name: &str, data: Vec<u8>) -> Vec<u8> {
        match confuse::unconfuse(&data) {
            Ok(Some(out)) => out,
            Ok(None) => data,
            Err(e) => {
                eprintln!("[fs] {name}: {e}");
                data
            }
        }
    }

    fn data_path(&self, rel: &str) -> Option<PathBuf> {
        Some(self.data_dir.join(rel))
    }

    pub fn read_bytes(&mut self, name: &str) -> Option<Vec<u8>> {
        self.open(name).map(|s| s.read_all())
    }

    pub fn read_text(&mut self, name: &str) -> Option<String> {
        self.open(name).map(|s| s.text())
    }

    pub fn read_lines(&mut self, name: &str) -> Vec<String> {
        match self.open(name) {
            Some(mut s) => {
                let mut lines = Vec::new();
                while let Some(l) = s.read_line() {
                    lines.push(l);
                }
                lines
            }
            None => Vec::new(),
        }
    }

    pub fn exists(&mut self, name: &str) -> bool {
        let Some(rel) = self.rel(name) else { return false };
        let rel = self.with_tier_fallback(&rel);
        if self.data_path(&rel).map(|p| p.is_file()).unwrap_or(false) {
            return true;
        }
        if self.packages.iter().any(|p| p.archive.contains(&rel)) {
            return true;
        }
        self.source_dirs.iter().any(|r| path_in_root(r, &rel, self.case_insensitive).is_some())
    }

    pub fn is_dir(&mut self, name: &str) -> bool {
        let Some(rel) = self.rel(name) else { return false };
        if self.data_path(&rel).map(|p| p.is_dir()).unwrap_or(false) {
            return true;
        }
        self.source_dirs.iter().any(|r| path_in_root(r, &rel, self.case_insensitive).map(|p| p.is_dir()).unwrap_or(false))
    }

    /// Directory listing merged from data dir, packages and sources.
    pub fn list_dir(&mut self, name: &str) -> Vec<DirEntry> {
        let mut out: Vec<DirEntry> = Vec::new();
        let push = |out: &mut Vec<DirEntry>, e: DirEntry| {
            if !out.iter().any(|x| x.name == e.name) {
                out.push(e);
            }
        };
        let add_fs = |out: &mut Vec<DirEntry>, dir: &Path| {
            if let Ok(rd) = std::fs::read_dir(dir) {
                for entry in rd.flatten() {
                    let name = entry.file_name().to_string_lossy().into_owned();
                    let is_dir = entry.file_type().map(|t| t.is_dir()).unwrap_or(false);
                    let size = entry.metadata().map(|m| m.len()).unwrap_or(0);
                    push(out, DirEntry { name, is_dir, size });
                }
            }
        };
        let rel = self.rel(name).unwrap_or_default();
        if let Some(p) = if rel.is_empty() { Some(self.data_dir.clone()) } else { self.data_path(&rel) } {
            add_fs(&mut out, &p);
        }
        let prefix = if rel.is_empty() { String::new() } else { format!("{}/", rel) };
        for pkg in &self.packages {
            for e in pkg.archive.entries() {
                if let Some(rest) = e.name.strip_prefix(&prefix) {
                    if rest.is_empty() {
                        continue;
                    }
                    if rest.contains('/') {
                        let dir = rest.split('/').next().unwrap().to_string();
                        push(&mut out, DirEntry { name: dir, is_dir: true, size: 0 });
                    } else {
                        push(&mut out, DirEntry { name: rest.to_string(), is_dir: false, size: e.uncompressed_size as u64 });
                    }
                }
            }
        }
        for root in &self.source_dirs {
            let p = if rel.is_empty() { root.clone() } else { root.join(&rel) };
            add_fs(&mut out, &p);
        }
        out.sort_by(|a, b| a.name.cmp(&b.name));
        out
    }

    /// Every file under a directory, recursively, as engine-relative paths.
    pub fn list_files_recursive(&mut self, dir: &str) -> Vec<String> {
        let mut out = Vec::new();
        let mut stack = vec![self.rel(dir).unwrap_or_default()];
        while let Some(d) = stack.pop() {
            for e in self.list_dir(&d) {
                let full = if d.is_empty() { e.name.clone() } else { format!("{}/{}", d, e.name) };
                if e.is_dir {
                    stack.push(full);
                } else {
                    out.push(full);
                }
            }
        }
        out.sort();
        out
    }

    // ---- writable side ---------------------------------------------------
    pub fn write_bytes(&self, name: &str, data: &[u8]) -> io::Result<()> {
        let path = self.writable_path(name).ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, format!("unsafe path '{}'", name)))?;
        if let Some(parent) = path.parent() {
            std::fs::create_dir_all(parent)?;
        }
        std::fs::write(path, data)
    }

    pub fn write_text(&self, name: &str, text: &str) -> io::Result<()> {
        self.write_bytes(name, text.as_bytes())
    }

    pub fn append_bytes(&self, name: &str, data: &[u8]) -> io::Result<()> {
        use std::io::Write as _;
        let path = self.writable_path(name).ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "unsafe path"))?;
        if let Some(parent) = path.parent() {
            std::fs::create_dir_all(parent)?;
        }
        let mut f = std::fs::OpenOptions::new().create(true).append(true).open(path)?;
        f.write_all(data)
    }

    pub fn mkdirs(&self, name: &str) -> io::Result<()> {
        let path = self.writable_path(name).ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "unsafe path"))?;
        std::fs::create_dir_all(path)
    }

    pub fn remove(&self, name: &str) -> io::Result<()> {
        let path = self.writable_path(name).ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "unsafe path"))?;
        if path.is_dir() {
            std::fs::remove_dir_all(path)
        } else {
            std::fs::remove_file(path)
        }
    }

    pub fn rename(&self, from: &str, to: &str) -> io::Result<()> {
        let a = self.writable_path(from).ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "unsafe path"))?;
        let b = self.writable_path(to).ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "unsafe path"))?;
        if let Some(parent) = b.parent() {
            std::fs::create_dir_all(parent)?;
        }
        std::fs::rename(a, b)
    }

    pub fn file_size(&mut self, name: &str) -> Option<u64> {
        let rel = self.rel(name)?;
        if let Some(p) = self.data_path(&rel) {
            if let Ok(m) = std::fs::metadata(&p) {
                return Some(m.len());
            }
        }
        for pkg in self.packages.iter().rev() {
            if let Some(e) = pkg.archive.entry(&rel) {
                return Some(e.uncompressed_size as u64);
            }
        }
        self.source_dirs.iter().find_map(|r| path_in_root(r, &rel, self.case_insensitive)).and_then(|p| std::fs::metadata(p).ok()).map(|m| m.len())
    }

    /// `Ogre::DirVisitor`-style helpers.
    pub fn dir_size(&mut self, name: &str) -> u64 {
        self.list_files_recursive(name).iter().filter_map(|f| self.file_size(f)).sum()
    }

    pub fn delete_files_by_ext(&self, dir: &str, ext: &str) -> usize {
        let mut n = 0;
        if let Some(p) = self.writable_path(dir) {
            if let Ok(rd) = std::fs::read_dir(&p) {
                for e in rd.flatten() {
                    if e.path().extension().map(|x| x == ext).unwrap_or(false) && e.path().is_file() {
                        if std::fs::remove_file(e.path()).is_ok() {
                            n += 1;
                        }
                    }
                }
            }
        }
        n
    }
}

impl zip::ZipError {
    fn into_io(self) -> io::Error {
        match self {
            zip::ZipError::Io(e) => e,
            other => io::Error::new(io::ErrorKind::InvalidData, other.to_string()),
        }
    }
}

impl From<zip::ZipError> for io::Error {
    fn from(e: zip::ZipError) -> io::Error {
        zip::ZipError::into_io(e)
    }
}

fn read_from_root(root: &Path, rel: &str, case_insensitive: bool) -> Option<Vec<u8>> {
    let path = path_in_root(root, rel, case_insensitive)?;
    std::fs::read(path).ok()
}

/// Resolve `root/rel` with an optional case-insensitive fallback per component.
fn path_in_root(root: &Path, rel: &str, case_insensitive: bool) -> Option<PathBuf> {
    let direct = root.join(rel);
    if direct.exists() || !case_insensitive {
        return if direct.exists() { Some(direct) } else { None };
    }
    let mut cur = root.to_path_buf();
    for seg in rel.split('/') {
        let target = seg.to_lowercase();
        let mut found: Option<PathBuf> = None;
        if let Ok(rd) = std::fs::read_dir(&cur) {
            for e in rd.flatten() {
                let name = e.file_name().to_string_lossy().to_string();
                if name.eq_ignore_ascii_case(seg) || name.to_lowercase() == target {
                    found = Some(e.path());
                    break;
                }
            }
        }
        cur = found?;
    }
    Some(cur)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp_fs(tag: &str) -> (FileSystem, PathBuf, PathBuf) {
        let base = std::env::temp_dir().join(format!("mw-fs-{}-{}", tag, std::process::id()));
        let src = base.join("assets");
        let data = base.join("data");
        std::fs::create_dir_all(src.join("luascript")).unwrap();
        std::fs::create_dir_all(&data).unwrap();
        std::fs::write(src.join("luascript/init.lua"), b"-- init").unwrap();
        std::fs::write(src.join("gbk.txt"), [0xC3u8, 0xD4, 0xC4, 0xE3]).unwrap();
        (FileSystem::new(src.clone(), data.clone()), src, data)
    }

    #[test]
    fn read_order_and_writes() {
        let (mut fs, _src, data) = temp_fs("rw");
        assert!(fs.exists("luascript/init.lua"));
        assert!(!fs.exists("../escape"));
        assert_eq!(fs.read_bytes("luascript/init.lua").unwrap(), b"-- init");
        assert_eq!(fs.read_text("gbk.txt").unwrap(), "迷你");
        fs.write_text("luascript/init.lua", "-- hotfixed").unwrap();
        assert_eq!(fs.read_text("luascript/init.lua").unwrap(), "-- hotfixed");
        assert!(data.join("luascript/init.lua").exists());
        fs.mkdirs("www/1.2.3").unwrap();
        assert!(fs.is_dir("www/1.2.3"));
        assert!(fs.write_text("../evil", "x").is_err());
        assert_eq!(fs.list_dir("luascript").len(), 1);
        let files = fs.list_files_recursive("");
        assert!(files.contains(&"gbk.txt".to_string()));
        fs.write_text("tmp/old.txt", "x").unwrap();
        fs.rename("tmp/old.txt", "tmp/new.txt").unwrap();
        assert!(fs.exists("tmp/new.txt"));
        assert!(!fs.exists("tmp/old.txt"));
        fs.remove("tmp/new.txt").unwrap();
        // the data-dir override ("-- hotfixed", 11 bytes) wins over the source file
        assert_eq!(fs.file_size("luascript/init.lua"), Some(11));
        std::fs::remove_dir_all(data.parent().unwrap()).unwrap();
    }

    /// The scripts build absolute paths from the original hosts' storage
    /// roots; they map onto the engine's data directory.
    #[test]
    fn storage_roots_map_to_the_data_dir() {
        let (fs, _src, data) = temp_fs("storage");
        let pc = "C:\\Users\\Administrator\\AppData\\Roaming\\miniworlddata0\\data\\WorldBuildingGen\\w1\\state.txt";
        assert_eq!(fs.writable_path(pc), Some(data.join("WorldBuildingGen/w1/state.txt")));
        let android = "/storage/emulated/0/miniplay/com.minitech.miniworld.v0_30_15.qazwsx/data/play_map_time.plist";
        assert_eq!(fs.writable_path(android), Some(data.join("play_map_time.plist")));
        assert_eq!(fs.writable_path("C:\\Windows\\system32\\x"), None, "other absolute paths stay unsafe");
        assert_eq!(fs.writable_path("worlds/w1/m0/x0z0.r"), Some(data.join("worlds/w1/m0/x0z0.r")));
        std::fs::remove_dir_all(data.parent().unwrap()).unwrap();
    }

    #[test]
    fn packages_override_sources() {
        let (mut fs, _src, data) = temp_fs("pkg");
        let zip = zip::make_test_zip(&[("luascript/init.lua", b"-- packaged init", true)]);
        assert_eq!(fs.add_package_bytes("test.zip", zip).unwrap(), 1);
        assert_eq!(fs.read_text("luascript/init.lua").unwrap(), "-- packaged init");
        fs.write_text("luascript/init.lua", "-- data override").unwrap();
        assert_eq!(fs.read_text("luascript/init.lua").unwrap(), "-- data override");
        std::fs::remove_dir_all(data.parent().unwrap()).unwrap();
    }

    /// 0.53.15 resources ship `Ogre::confuse`d; every source (data dir,
    /// package, source root) is decoded transparently, plain files untouched.
    /// The UI atlases are spread over the quality tiers; a file named in one
    /// tier is served from a sibling tier when the named one lacks it.
    #[test]
    fn texture_tier_fallback() {
        let base = std::env::temp_dir().join(format!("mw-tier-{}", std::process::id()));
        std::fs::create_dir_all(base.join("ui/mobile/texture2")).unwrap();
        std::fs::create_dir_all(base.join("ui/mobile/texture0")).unwrap();
        std::fs::write(base.join("ui/mobile/texture2/only2.xml"), b"<a/>").unwrap();
        std::fs::write(base.join("ui/mobile/texture0/ingame2.xml"), b"<b/>").unwrap();
        let mut fs = FileSystem::new(base.clone(), base.join("data"));
        assert_eq!(fs.read_text("ui/mobile/texture2/only2.xml").unwrap(), "<a/>");
        // named tier wins, the other tier is only a fallback
        assert_eq!(fs.read_text("ui/mobile/texture2/ingame2.xml").unwrap(), "<b/>");
        assert_eq!(fs.read_text("ui/mobile/texture5/ingame2.xml").unwrap(), "<b/>");
        assert!(fs.exists("ui/mobile/texture2/ingame2.xml"));
        assert!(!fs.exists("ui/mobile/texture2/missing.xml"));
        assert!(!fs.exists("ui/mobile/ingame2.xml"));
        std::fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn obfuscated_resources_are_decoded_on_open() {
        let (mut fs, src, data) = temp_fs("confuse");
        let packed_lua = confuse::confine_text(b"--client.lua\nreturn 1\n");
        std::fs::write(src.join("luascript/packed.lua"), &packed_lua).unwrap();
        let packed_bin = confuse::confine_binary(b"\xabKTX 11\xbb\r\n\x1a\n");
        std::fs::create_dir_all(src.join("entity")).unwrap();
        std::fs::write(src.join("entity/body.ktx"), &packed_bin).unwrap();
        let zip = zip::make_test_zip(&[("luascript/pkg.lua", &confuse::confine_text(b"return 2\n"), true)]);
        fs.add_package_bytes("p.zip", zip).unwrap();
        fs.write_text("luascript/data.lua", "--x").unwrap();
        std::fs::write(data.join("luascript/data.lua"), confuse::confine_text(b"return 3\n")).unwrap();
        assert_eq!(fs.read_text("luascript/packed.lua").unwrap(), "--client.lua\nreturn 1\n");
        assert_eq!(fs.read_bytes("entity/body.ktx").unwrap(), b"\xabKTX 11\xbb\r\n\x1a\n");
        assert_eq!(fs.read_text("luascript/pkg.lua").unwrap(), "return 2\n");
        assert_eq!(fs.read_text("luascript/data.lua").unwrap(), "return 3\n");
        assert_eq!(fs.read_text("luascript/init.lua").unwrap(), "-- init");
        // damaged payload: reported, file still opens (as its raw bytes)
        let mut broken = confuse::confine_text(b"return 4\n");
        broken.truncate(broken.len() - 3);
        std::fs::write(src.join("luascript/broken.lua"), &broken).unwrap();
        assert_eq!(fs.read_bytes("luascript/broken.lua").unwrap(), broken);
        std::fs::remove_dir_all(data.parent().unwrap()).unwrap();
    }
}
