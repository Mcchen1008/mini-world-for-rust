//! Minimal ZIP archive reader (`Ogre::ZipFilePkg`).
//!
//! Supports stored and deflated entries with 32-bit offsets, which covers
//! the game's `maindata.zip`, mod packages and player made archives.
//! Entries are CRC32-verified on extraction.

use std::io::Read;

#[derive(Debug)]
pub enum ZipError {
    NotAZip(String),
    Unsupported(String),
    Corrupt(String),
    Io(std::io::Error),
}

impl std::fmt::Display for ZipError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            ZipError::NotAZip(m) => write!(f, "not a zip archive: {}", m),
            ZipError::Unsupported(m) => write!(f, "unsupported zip feature: {}", m),
            ZipError::Corrupt(m) => write!(f, "corrupt zip archive: {}", m),
            ZipError::Io(e) => write!(f, "io error: {}", e),
        }
    }
}
impl std::error::Error for ZipError {}

#[derive(Clone, Debug)]
pub struct ZipEntry {
    pub name: String,
    pub method: u16,
    pub crc32: u32,
    pub compressed_size: u32,
    pub uncompressed_size: u32,
    pub local_header_offset: u32,
}

pub struct ZipArchive {
    entries: Vec<ZipEntry>,
    index: std::collections::HashMap<String, usize>,
}

fn u16_at(d: &[u8], o: usize) -> u16 {
    u16::from_le_bytes([d[o], d[o + 1]])
}
fn u32_at(d: &[u8], o: usize) -> u32 {
    u32::from_le_bytes([d[o], d[o + 1], d[o + 2], d[o + 3]])
}

impl ZipArchive {
    /// Parse the central directory of an in-memory zip file.
    pub fn open(data: &[u8]) -> Result<ZipArchive, ZipError> {
        if data.len() < 22 {
            return Err(ZipError::NotAZip("file too small".into()));
        }
        // find End Of Central Directory record (signature 0x06054b50)
        let tail_start = data.len().saturating_sub(22 + 65_535);
        let mut eocd = None;
        let mut i = data.len() - 22;
        loop {
            if u32_at(data, i) == 0x0605_4B50 {
                eocd = Some(i);
                break;
            }
            if i == tail_start {
                break;
            }
            i -= 1;
        }
        let eocd = eocd.ok_or_else(|| ZipError::NotAZip("end of central directory not found".into()))?;
        let (disk, cd_disk, _disk_entries, _total_entries) =
            (u16_at(data, eocd + 4), u16_at(data, eocd + 6), u16_at(data, eocd + 8), u16_at(data, eocd + 10));
        let entries_on_disk = u16_at(data, eocd + 10);
        let cd_size = u32_at(data, eocd + 12) as usize;
        let mut cd_offset = u32_at(data, eocd + 16) as usize;
        if disk != 0 || cd_disk != 0 {
            return Err(ZipError::Unsupported("multi-disk archive".into()));
        }
        if entries_on_disk == 0xFFFF || cd_offset == 0xFFFF_FFFF {
            return Err(ZipError::Unsupported("zip64".into()));
        }
        // Empty comment length check for sanity
        let mut archive = ZipArchive { entries: Vec::new(), index: std::collections::HashMap::new() };
        // Some writers place the central directory behind a prefix (self-extracting
        // archives): compensate if the signature is not where it claims.
        if cd_offset + 4 > data.len() || u32_at(data, cd_offset) != 0x0201_4B50 {
            let real = eocd.saturating_sub(cd_size);
            if real + 4 <= data.len() && u32_at(data, real) == 0x0201_4B50 {
                cd_offset = real;
            } else {
                return Err(ZipError::Corrupt("central directory not found".into()));
            }
        }
        let mut p = cd_offset;
        let end = (cd_offset + cd_size).min(data.len());
        for _ in 0..entries_on_disk {
            if p + 46 > end || u32_at(data, p) != 0x0201_4B50 {
                break;
            }
            let method = u16_at(data, p + 10);
            let crc = u32_at(data, p + 16);
            let csize = u32_at(data, p + 20);
            let usize_ = u32_at(data, p + 24);
            let name_len = u16_at(data, p + 28) as usize;
            let extra_len = u16_at(data, p + 30) as usize;
            let comment_len = u16_at(data, p + 32) as usize;
            let local_offset = u32_at(data, p + 42);
            if csize == 0xFFFF_FFFF || usize_ == 0xFFFF_FFFF || local_offset == 0xFFFF_FFFF {
                return Err(ZipError::Unsupported("zip64 entry".into()));
            }
            let name = String::from_utf8_lossy(&data[p + 46..(p + 46 + name_len).min(end)]).trim_matches('\0').to_string();
            let entry = ZipEntry {
                name: normalize(&name),
                method,
                crc32: crc,
                compressed_size: csize,
                uncompressed_size: usize_,
                local_header_offset: local_offset,
            };
            archive.index.entry(entry.name.clone()).or_insert(archive.entries.len());
            archive.entries.push(entry);
            p += 46 + name_len + extra_len + comment_len;
        }
        Ok(archive)
    }

    pub fn len(&self) -> usize {
        self.entries.len()
    }
    pub fn is_empty(&self) -> bool {
        self.entries.is_empty()
    }
    pub fn entries(&self) -> &[ZipEntry] {
        &self.entries
    }
    pub fn contains(&self, name: &str) -> bool {
        self.index.contains_key(&normalize(name))
    }
    pub fn entry(&self, name: &str) -> Option<&ZipEntry> {
        self.index.get(&normalize(name)).map(|i| &self.entries[*i])
    }

    /// Extract an entry, verifying its CRC32.
    pub fn read(&self, data: &[u8], name: &str) -> Result<Vec<u8>, ZipError> {
        let e = self.entry(name).ok_or_else(|| ZipError::NotAZip(format!("no entry '{}'", name)))?;
        let o = e.local_header_offset as usize;
        if o + 30 > data.len() || u32_at(data, o) != 0x0403_4B50 {
            return Err(ZipError::Corrupt(format!("bad local header for '{}'", name)));
        }
        let name_len = u16_at(data, o + 26) as usize;
        let extra_len = u16_at(data, o + 28) as usize;
        let start = o + 30 + name_len + extra_len;
        let end = start + e.compressed_size as usize;
        if end > data.len() {
            return Err(ZipError::Corrupt(format!("entry '{}' truncated", name)));
        }
        let raw = &data[start..end];
        let out = match e.method {
            0 => raw.to_vec(),
            8 => {
                let mut dec = flate2::read::DeflateDecoder::new(raw);
                let mut buf = Vec::with_capacity(e.uncompressed_size as usize);
                dec.read_to_end(&mut buf).map_err(ZipError::Io)?;
                buf
            }
            m => return Err(ZipError::Unsupported(format!("compression method {}", m))),
        };
        let mut crc = flate2::Crc::new();
        crc.update(&out);
        if crc.sum() != e.crc32 {
            return Err(ZipError::Corrupt(format!("crc mismatch for '{}'", name)));
        }
        Ok(out)
    }

    /// Extract every file entry into `dest_dir` (directories are implicit).
    /// Returns the number of files written.
    pub fn extract_all(&self, data: &[u8], dest_dir: &std::path::Path) -> Result<usize, ZipError> {
        let mut n = 0;
        for e in &self.entries {
            if e.name.ends_with('/') {
                continue;
            }
            if e.name.contains("..") || e.name.starts_with('/') {
                return Err(ZipError::Unsupported(format!("unsafe path '{}'", e.name)));
            }
            let path = dest_dir.join(&e.name);
            if let Some(parent) = path.parent() {
                std::fs::create_dir_all(parent).map_err(ZipError::Io)?;
            }
            std::fs::write(&path, self.read(data, &e.name)?).map_err(ZipError::Io)?;
            n += 1;
        }
        Ok(n)
    }
}

fn normalize(name: &str) -> String {
    name.replace('\\', "/").trim_start_matches("./").to_string()
}

/// CRC32 of a byte slice (used by `md5filesdata.dat`-style manifests too).
pub fn crc32(data: &[u8]) -> u32 {
    let mut c = flate2::Crc::new();
    c.update(data);
    c.sum()
}

/// Build a tiny zip in memory (stored or deflated entries) — test helper.
#[cfg(test)]
pub(crate) fn make_test_zip(entries: &[(&str, &[u8], bool)]) -> Vec<u8> {
    use std::io::Write as _;
    let mut out = Vec::new();
    let mut central = Vec::new();
    for (name, data, deflate) in entries {
        let offset = out.len() as u32;
        let (method, payload) = if *deflate {
            let mut enc = flate2::write::DeflateEncoder::new(Vec::new(), flate2::Compression::default());
            enc.write_all(data).unwrap();
            (8u16, enc.finish().unwrap())
        } else {
            (0u16, data.to_vec())
        };
        let mut crc = flate2::Crc::new();
        crc.update(data);
        let sizes = |w: &mut Vec<u8>| {
            w.extend_from_slice(&crc.sum().to_le_bytes());
            w.extend_from_slice(&(payload.len() as u32).to_le_bytes());
            w.extend_from_slice(&(data.len() as u32).to_le_bytes());
            w.extend_from_slice(&(name.len() as u16).to_le_bytes());
        };
        // local file header: sig, version needed, flags, method, time, date (30 bytes + name + extra)
        out.extend_from_slice(&0x0403_4B50u32.to_le_bytes());
        out.extend_from_slice(&[20, 0, 0, 0, method as u8, (method >> 8) as u8, 0, 0, 0, 0]);
        sizes(&mut out);
        out.extend_from_slice(&0u16.to_le_bytes()); // extra len
        out.extend_from_slice(name.as_bytes());
        out.extend_from_slice(&payload);
        // central directory header: sig, version made by, version needed, flags, method, time, date
        central.extend_from_slice(&0x0201_4B50u32.to_le_bytes());
        central.extend_from_slice(&[20, 0, 20, 0, 0, 0, method as u8, (method >> 8) as u8, 0, 0, 0, 0]);
        sizes(&mut central);
        central.extend_from_slice(&[0u8; 12]); // extra len, comment len, disk, internal attrs, external attrs
        central.extend_from_slice(&offset.to_le_bytes());
        central.extend_from_slice(name.as_bytes());
    }
    let cd_offset = out.len() as u32;
    out.extend_from_slice(&central);
    let count = entries.len() as u16;
    out.extend_from_slice(&0x0605_4B50u32.to_le_bytes());
    out.extend_from_slice(&[0, 0, 0, 0]);
    out.extend_from_slice(&count.to_le_bytes());
    out.extend_from_slice(&count.to_le_bytes());
    out.extend_from_slice(&(central.len() as u32).to_le_bytes());
    out.extend_from_slice(&cd_offset.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_stored_and_deflated_entries() {
        let text: Vec<u8> = (0..5000).map(|i| b"miniworld "[(i % 10) as usize]).collect();
        let zip = make_test_zip(&[("data/a.txt", b"hello", false), ("data/b.txt", &text, true), ("c/d/", b"", false)]);
        let arc = ZipArchive::open(&zip).unwrap();
        assert_eq!(arc.len(), 3);
        if let Err(e) = arc.read(&zip, "data/b.txt") {
            panic!("read err {}", e);
        }
        assert!(arc.contains("data/a.txt"));
        assert!(arc.contains("data\\a.txt"));
        assert_eq!(arc.read(&zip, "data/b.txt").unwrap(), text);
        assert_eq!(arc.read(&zip, "./data/a.txt").unwrap(), b"hello");
        assert!(arc.read(&zip, "nope").is_err());
        let mut bad = zip.clone();
        let n = bad.len();
        bad[n - 22 - 40] ^= 0xFF; // corrupt some payload byte near the end
        let arc2 = ZipArchive::open(&bad).unwrap();
        assert!(arc2.read(&bad, "c/d/").is_err());
        let dir = std::env::temp_dir().join(format!("mw-zip-test-{}", std::process::id()));
        let written = arc.extract_all(&zip, &dir).unwrap();
        assert_eq!(written, 2);
        assert_eq!(std::fs::read(dir.join("data/a.txt")).unwrap(), b"hello");
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn rejects_non_zip() {
        assert!(ZipArchive::open(b"not a zip at all, really").is_err());
        assert!(ZipArchive::open(&[0u8; 10]).is_err());
    }
}
