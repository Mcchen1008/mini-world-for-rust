//! `Chunk` / `Section` — a 16×256×16 block volume.
//!
//! Block ids and data are kept in separate flat arrays (y-major, then z, then
//! x) like the original `Chunk`. Saving uses the `MWR1` container: a header,
//! zlib-compressed id and data arrays.

use std::io::{Read, Write};

use crate::ogre::math::IVec3;

pub const CHUNK_SIZE: i32 = 16;
pub const WORLD_HEIGHT: i32 = 256;
const LX: usize = CHUNK_SIZE as usize;
const LY: usize = WORLD_HEIGHT as usize;
const LEN: usize = LX * LY * LX;

#[inline]
pub fn index(x: usize, y: usize, z: usize) -> usize {
    (y * LX + z) * LX + x
}

/// Per-column biome names (16×16) and block storage.
#[derive(Clone, Debug)]
pub struct Chunk {
    pub cx: i32,
    pub cz: i32,
    pub ids: Vec<u16>,
    pub data: Vec<u16>,
    pub biomes: Vec<String>,
    pub dirty: bool,
    pub generated: bool,
    pub light_sky: Vec<u8>,
    /// Counts the edits of the chunk: caches keyed on it (light grids,
    /// terrain meshes of the renderer) rebuild once a block changed.
    pub version: u32,
}

impl Chunk {
    pub fn new(cx: i32, cz: i32) -> Chunk {
        Chunk {
            cx,
            cz,
            ids: vec![0; LEN],
            data: vec![0; LEN],
            biomes: vec![String::new(); LX * LX],
            dirty: false,
            generated: false,
            light_sky: vec![0; LX * LX],
            version: 0,
        }
    }

    pub fn get(&self, x: usize, y: usize, z: usize) -> u16 {
        self.ids[index(x, y, z)]
    }
    pub fn get_data(&self, x: usize, y: usize, z: usize) -> u16 {
        self.data[index(x, y, z)]
    }
    pub fn set(&mut self, x: usize, y: usize, z: usize, id: u16, data: u16) {
        let i = index(x, y, z);
        self.ids[i] = id;
        self.data[i] = data;
        self.dirty = true;
        self.version = self.version.wrapping_add(1);
    }
    pub fn set_data(&mut self, x: usize, y: usize, z: usize, data: u16) {
        self.data[index(x, y, z)] = data;
        self.dirty = true;
        self.version = self.version.wrapping_add(1);
    }
    pub fn set_id(&mut self, x: usize, y: usize, z: usize, id: u16) {
        self.ids[index(x, y, z)] = id;
        self.version = self.version.wrapping_add(1);
    }
    pub fn biome(&self, x: usize, z: usize) -> &str {
        &self.biomes[z * LX + x]
    }
    pub fn set_biome(&mut self, x: usize, z: usize, name: &str) {
        self.biomes[z * LX + x] = name.to_string();
    }

    /// Highest non-air block of a column (y index or -1).
    pub fn height_at(&self, x: usize, z: usize) -> i32 {
        let mut y = LY as i32 - 1;
        while y >= 0 && self.ids[index(x, y as usize, z)] == 0 {
            y -= 1;
        }
        y
    }

    pub fn for_each<F: FnMut(IVec3, u16, u16)>(&self, mut f: F) {
        for y in 0..LY {
            for z in 0..LX {
                for x in 0..LX {
                    let i = index(x, y, z);
                    if self.ids[i] != 0 || self.data[i] != 0 {
                        f(IVec3::new(self.cx * CHUNK_SIZE + x as i32, y as i32, self.cz * CHUNK_SIZE + z as i32), self.ids[i], self.data[i]);
                    }
                }
            }
        }
    }

    pub fn count_non_air(&self) -> usize {
        self.ids.iter().filter(|&&id| id != 0).count()
    }

    // ---- persistence (MWR1) ------------------------------------------------
    pub fn encode(&self) -> Vec<u8> {
        let mut out = Vec::with_capacity(LEN * 2);
        out.extend_from_slice(b"MWR1");
        out.extend_from_slice(&self.cx.to_le_bytes());
        out.extend_from_slice(&self.cz.to_le_bytes());
        let zipped = |bytes: &[u8]| -> Vec<u8> {
            let mut enc = flate2::write::ZlibEncoder::new(Vec::new(), flate2::Compression::fast());
            enc.write_all(bytes).expect("vec write");
            enc.finish().expect("finish")
        };
        let ids = zipped(&self.ids.iter().flat_map(|w| w.to_le_bytes()).collect::<Vec<u8>>());
        let data = zipped(&self.data.iter().flat_map(|w| w.to_le_bytes()).collect::<Vec<u8>>());
        out.extend_from_slice(&(ids.len() as u32).to_le_bytes());
        out.extend_from_slice(&ids);
        out.extend_from_slice(&(data.len() as u32).to_le_bytes());
        out.extend_from_slice(&data);
        let mut names = String::new();
        for b in &self.biomes {
            names.push_str(b);
            names.push('\n');
        }
        out.extend_from_slice(&(names.len() as u32).to_le_bytes());
        out.extend_from_slice(names.as_bytes());
        out
    }

    pub fn decode(bytes: &[u8]) -> Option<Chunk> {
        if bytes.len() < 24 || &bytes[0..4] != b"MWR1" {
            return None;
        }
        let cx = i32::from_le_bytes(bytes[4..8].try_into().ok()?);
        let cz = i32::from_le_bytes(bytes[8..12].try_into().ok()?);
        let mut p = 12usize;
        let read_blob = |p: &mut usize| -> Option<Vec<u8>> {
            if *p + 4 > bytes.len() {
                return None;
            }
            let n = u32::from_le_bytes(bytes[*p..*p + 4].try_into().ok()?) as usize;
            *p += 4;
            if *p + n > bytes.len() {
                return None;
            }
            let raw = &bytes[*p..*p + n];
            *p += n;
            let mut dec = flate2::read::ZlibDecoder::new(raw);
            let mut out = Vec::new();
            dec.read_to_end(&mut out).ok()?;
            Some(out)
        };
        let ids = read_blob(&mut p)?;
        let data = read_blob(&mut p)?;
        if ids.len() != LEN * 2 || data.len() != LEN * 2 {
            return None;
        }
        let ids: Vec<u16> = ids.chunks_exact(2).map(|c| u16::from_le_bytes([c[0], c[1]])).collect();
        let data: Vec<u16> = data.chunks_exact(2).map(|c| u16::from_le_bytes([c[0], c[1]])).collect();
        // the biome-name block is plain UTF-8 (it barely compresses)
        if p + 4 > bytes.len() {
            return None;
        }
        let n = u32::from_le_bytes(bytes[p..p + 4].try_into().ok()?) as usize;
        p += 4;
        let Some(names) = bytes.get(p..p + n) else { return None };
        let text = String::from_utf8_lossy(names).into_owned();
        let biomes: Vec<String> = text.split('\n').map(|s| s.to_string()).collect();
        let mut biomes = if biomes.len() >= LX * LX { biomes } else { vec![String::new(); LX * LX] };
        biomes.truncate(LX * LX);
        Some(Chunk { cx, cz, ids, data, biomes, dirty: false, generated: true, light_sky: vec![0; LX * LX], version: 0 })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn index_and_access() {
        let mut c = Chunk::new(3, -7);
        c.set(1, 70, 2, 104, 9);
        assert_eq!(c.get(1, 70, 2), 104);
        assert_eq!(c.get_data(1, 70, 2), 9);
        assert_eq!(c.height_at(1, 2), 70);
        assert_eq!(c.height_at(5, 5), -1);
        assert_eq!(c.count_non_air(), 1);
        c.set_data(1, 70, 2, 11);
        assert_eq!(c.get_data(1, 70, 2), 11);
        c.set_biome(4, 4, "PLAINS");
        assert_eq!(c.biome(4, 4), "PLAINS");
        assert!(c.dirty);
    }

    #[test]
    fn encode_decode_round_trip() {
        let mut c = Chunk::new(2, -3);
        for i in 0..2000 {
            c.set(i % 16, i / 16 % 256, (i * 7) % 16, 104, (i % 60000) as u16);
        }
        c.set_biome(0, 0, "FOREST");
        let bytes = c.encode();
        assert!(bytes.len() < LEN * 4);
        let d = Chunk::decode(&bytes).unwrap();
        assert_eq!(d.cx, 2);
        assert_eq!(d.cz, -3);
        assert_eq!(d.ids, c.ids);
        assert_eq!(d.data, c.data);
        assert_eq!(d.biome(0, 0), "FOREST");
        assert!(d.generated && !d.dirty);
        assert!(Chunk::decode(b"XXXX").is_none());
        assert!(Chunk::decode(&bytes[..20]).is_none());
    }
}
