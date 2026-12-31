//! The original save format, byte for byte.
//!
//! A region file `m0/x{cx}z{cz}.r` is the engine's `ChunkRegionFile`: two
//! 4096-byte tables followed by the chunk records. Table entry `i` (chunk
//! `(x, z)` of the 32×32 region, `i = x + z * 32`) is a `u32`
//! `sector_count << 24 | 0x800000 | (sector ^ key[i % 16]) & 0x7fffff`; the
//! key is 16 words derived from the world's creation time
//! ([`region_key`]). A record is `u32 (compress_type << 28 | flat_size)`,
//! `u32 compressed_size`, then the `FBSave::ChunkSave` FlatBuffer compressed
//! with the engine's `CompressTool` type 2 (LZMA, `lc = 3, lp = 0, pb = 2`,
//! 16 KB dictionary).
//!
//! The layout was recovered by running the original `Chunk::saveDBBuffer`,
//! `ChunkIOMgr::getEncryptMd5` and `ChunkRegionFile` under unicorn
//! (`tools/re/save_oracle.py`); the unit tests compare our bytes with theirs.

use crate::game::world::fb::FbBuilder;
use crate::game::world::lzma;

pub const SECTOR: usize = 4096;
pub const REGION: usize = 32;
const ENTRIES: usize = REGION * REGION;
/// `FBSave::ChunkSave` version written by `GetGameVersionInt()` of 0.53.15.
pub const SAVE_VERSION: i32 = 13313;

/// A decoded chunk record: ids (12-bit block ids, top nibble flags) and data per block.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ChunkRecord {
    pub cx: i32,
    pub cz: i32,
    pub map_id: u16,
    pub world_id: u64,
    /// 16 × 16 biome ids (x + z * 16).
    pub biomes: [u8; 256],
    /// Section `s` (y `s * 16 .. s * 16 + 16`), index `y * 256 + z * 16 + x`.
    pub ids: [Vec<u16>; 16],
    pub data: [Vec<u8>; 16],
    pub version: i32,
    /// The inline `Coord3` of the table (zero for a freshly generated chunk).
    pub coord3: [i32; 3],
}

impl ChunkRecord {
    /// Builder for the chunk of a port [`crate::game::world::Chunk`]: `ids` /
    /// `data` are the port's flat arrays (index `(y * 16 + z) * 16 + x`), data
    /// narrowed to the original's one byte per block.
    pub fn from_flat(cx: i32, cz: i32, map_id: u16, world_id: u64, biomes: [u8; 256], ids: &[u16], data: &[u16]) -> ChunkRecord {
        let mut rid = Vec::with_capacity(16);
        let mut rdata = Vec::with_capacity(16);
        for s in 0..16 {
            let mut sid = vec![0u16; 4096];
            let mut sdata = vec![0u8; 4096];
            for z in 0..16 {
                for y in 0..16 {
                    for x in 0..16 {
                        let src = ((s * 16 + y) * 16 + z) * 16 + x;
                        let dst = y * 256 + z * 16 + x;
                        sid[dst] = ids[src] & 0xFFF;
                        sdata[dst] = data[src] as u8;
                    }
                }
            }
            rid.push(sid);
            rdata.push(sdata);
        }
        ChunkRecord { cx, cz, map_id, world_id, biomes, ids: rid.try_into().unwrap(), data: rdata.try_into().unwrap(), version: SAVE_VERSION, coord3: [0; 3] }
    }

    /// Copy into the port's flat arrays (`ids` / `data` of a `Chunk`).
    pub fn to_flat(&self, ids: &mut [u16], data: &mut [u16]) {
        for s in 0..16 {
            for z in 0..16 {
                for y in 0..16 {
                    for x in 0..16 {
                        let src = y * 256 + z * 16 + x;
                        let dst = ((s * 16 + y) * 16 + z) * 16 + x;
                        ids[dst] = self.ids[s][src] & 0xFFF;
                        data[dst] = self.data[s][src] as u16;
                    }
                }
            }
        }
    }

    fn section_is_empty(ids: &[u16], data: &[u8]) -> bool {
        ids.iter().all(|&id| id & 0xFFF == 0) && data.iter().all(|&d| d == 0)
    }

    /// The `FBSave::ChunkSave` FlatBuffer, laid out exactly as the original
    /// `createBuilder(false, true, 0xffff, …)` writes it.
    pub fn build_flatbuffer(&self) -> Vec<u8> {
        let mut b = FbBuilder::new();
        // `A`: the 16 × 16 biome map (first thing the original builds)
        b.start_vector(256, 1);
        for &v in self.biomes.iter().rev() {
            b.push_u8(v);
        }
        let biomes = b.end_vector(256);
        // sections
        let mut sections = Vec::new();
        for (s, (ids, data)) in self.ids.iter().zip(self.data.iter()).enumerate() {
            let _ = Self::section_is_empty(ids, data);
            b.start_vector(4096, 2);
            for &id in ids.iter().rev() {
                b.push_u16(id);
            }
            let ids_off = b.end_vector(4096);
            b.start_vector(4096, 1);
            for &d in data.iter().rev() {
                b.push_u8(d);
            }
            let data_off = b.end_vector(4096);
            let t = b.start_table();
            b.add_offset(8, data_off);
            b.add_offset(6, ids_off);
            b.add_u8(4, s as u8, 0);
            sections.push(b.end_table(t, 7));
        }
        b.start_vector(sections.len() as u32, 4);
        for &s in sections.iter().rev() {
            // vector elements are offsets relative to the element itself
            let rel = b.refer_to(s);
            b.push_u32(rel);
        }
        let sections = b.end_vector(sections.len() as u32);
        // section actors, containers and block schedules: empty vectors
        let empty = |b: &mut FbBuilder| {
            b.start_vector(0, 4);
            b.end_vector(0)
        };
        let actors = empty(&mut b);
        let containers = empty(&mut b);
        let schedules = empty(&mut b);
        // root table: fields are added the way the generated code does —
        // 4-byte fields in reverse schema order, then the bytes
        let t = b.start_table();
        b.add_i32(26, self.version, 0);
        // Coord3 struct (chunk origin in blocks)
        b.align(4);
        let before = b.size();
        for v in self.coord3 {
            b.push_u32(v as u32);
        }
        b.track_struct(before + 12, 14);
        let _ = &before;
        b.add_offset(12, schedules);
        b.add_offset(10, containers);
        b.add_offset(8, actors);
        b.add_offset(6, sections);
        b.add_offset(4, biomes);
        b.add_u8(22, 1, 0);
        b.add_u8(18, 1, 0);
        b.add_u8(16, 0, 1);
        let root = b.end_table(t, 13);
        b.finish(root)
    }

    /// The record the region file stores: 8-byte size header + LZMA stream.
    pub fn encode_record(&self) -> Vec<u8> {
        let fb = self.build_flatbuffer();
        let stream = lzma::encode(lzma::Props::CHUNK, &fb);
        let mut out = Vec::with_capacity(8 + stream.len());
        // `ChunkRegionFile` writes `[u32 compressed length][u32 size field]`
        // (the reverse of the in-memory DB record) and pads to a 4096-byte sector
        out.extend_from_slice(&((lzma::Props::CHUNK.header().len() + stream.len()) as u32).to_le_bytes());
        out.extend_from_slice(&((2u32 << 28) | (fb.len() as u32 & 0x0FFF_FFFF)).to_le_bytes());
        out.extend_from_slice(&lzma::Props::CHUNK.header());
        out.extend_from_slice(&stream);
        out
    }

    /// Parse a record (as stored in a region file).
    pub fn decode_record(record: &[u8]) -> Option<ChunkRecord> {
        if record.len() < 13 {
            return None;
        }
        let clen = u32::from_le_bytes(record[0..4].try_into().ok()?) as usize;
        let size = u32::from_le_bytes(record[4..8].try_into().ok()?);
        let flat_size = (size & 0x0FFF_FFFF) as usize;
        let ctype = size >> 28;
        let body = record.get(8..8 + clen)?;
        let fb = match ctype {
            0 => {
                // zlib
                use std::io::Read;
                let mut out = Vec::new();
                flate2::read::ZlibDecoder::new(body).take(flat_size as u64).read_to_end(&mut out).ok()?;
                out
            }
            2..=5 => {
                if body.len() < 5 {
                    return None;
                }
                let props = lzma::Props::parse(body[0..5].try_into().ok()?)?;
                lzma::decode(props, &body[5..], flat_size)?
            }
            _ => return None,
        };
        Self::parse_flatbuffer(&fb)
    }

    /// Read a `FBSave::ChunkSave` table (positions are offsets into `fb`).
    pub fn parse_flatbuffer(fb: &[u8]) -> Option<ChunkRecord> {
        let u32_at = |p: usize| -> Option<u32> { Some(u32::from_le_bytes(fb.get(p..p + 4)?.try_into().ok()?)) };
        let u16_at = |p: usize| -> Option<u16> { Some(u16::from_le_bytes(fb.get(p..p + 2)?.try_into().ok()?)) };
        let root = u32_at(0)? as usize;
        let field = |table: usize, voffset: u16| -> Option<usize> {
            let soffset = u32_at(table)? as i32;
            let vt = table.checked_sub_signed(soffset as isize)?;
            let vt_size = u16_at(vt)? as usize;
            let slot = voffset as usize;
            if slot + 2 > vt_size {
                return None;
            }
            let off = u16_at(vt + slot)? as usize;
            if off == 0 {
                None
            } else {
                Some(table + off)
            }
        };
        // vectors
        let vector = |pos: usize| -> Option<(usize, usize)> {
            // pos = location of the uoffset
            let start = pos + u32_at(pos)? as usize;
            let len = u32_at(start)? as usize;
            Some((start + 4, len))
        };
        let mut biomes = [0u8; 256];
        if let Some(p) = field(root, 4) {
            let (start, len) = vector(p)?;
            let n = len.min(256);
            biomes[..n].copy_from_slice(fb.get(start..start + n)?);
        }
        let mut ids: [Vec<u16>; 16] = std::array::from_fn(|_| vec![0u16; 4096]);
        let mut data: [Vec<u8>; 16] = std::array::from_fn(|_| vec![0u8; 4096]);
        let mut mask = 0u16;
        if let Some(p) = field(root, 6) {
            let (start, len) = vector(p)?;
            for i in 0..len {
                let ep = start + i * 4;
                let sec = ep + u32_at(ep)? as usize;
                let index = field(sec, 4).map(|q| fb[q]).unwrap_or(0) as usize;
                if index >= 16 {
                    continue;
                }
                mask |= 1 << index;
                if let Some(q) = field(sec, 6) {
                    let (s, l) = vector(q)?;
                    for k in 0..l.min(4096) {
                        ids[index][k] = u16_at(s + k * 2)?;
                    }
                }
                if let Some(q) = field(sec, 8) {
                    let (s, l) = vector(q)?;
                    for k in 0..l.min(4096) {
                        data[index][k] = *fb.get(s + k)?;
                    }
                }
            }
        }
        let _ = mask;
        let mut coord3 = [0i32; 3];
        if let Some(p) = field(root, 14) {
            coord3 = [u32_at(p)? as i32, u32_at(p + 4)? as i32, u32_at(p + 8)? as i32];
        }
        let version = field(root, 26).and_then(|p| u32_at(p)).map(|v| v as i32).unwrap_or(0);
        Some(ChunkRecord { cx: 0, cz: 0, map_id: 0, world_id: 0, biomes, ids, data, version, coord3 })
    }
}

/// `ChunkIOMgr::getEncryptMd5`: 16 words from the world's creation time.
pub fn region_key(create_time: u32) -> [u32; 16] {
    use crate::util::drand48::ChunkRandGen;
    use crate::util::md5::Md5;
    let mut rng = ChunkRandGen::from_seed64((create_time ^ 0x429F_3387) as u64);
    let mut key = [0u32; 16];
    for r in 0..4 {
        let mut text = String::new();
        for _ in 0..3 {
            text.push_str(&rng.next_high32().to_string());
        }
        let mut md5 = Md5::new();
        md5.update(text.as_bytes());
        let digest = md5.finish();
        for w in 0..4 {
            key[r * 4 + w] = u32::from_le_bytes([digest[w * 4], digest[w * 4 + 1], digest[w * 4 + 2], digest[w * 4 + 3]]);
        }
    }
    key
}

/// The region key of a world: the original only scrambles the table entries
/// when the create time is above 1 (`ChunkIOMgr::ChunkIOMgr`).
pub fn world_key(create_time: u32) -> Option<[u32; 16]> {
    (create_time > 1).then(|| region_key(create_time))
}

/// The create time (field 13, voffset 0x1c) of an original `wdesc.fb`
/// (`FBSave::WorldDesc`), the seed of the region key.
pub fn wdesc_create_time(bytes: &[u8]) -> Option<u32> {
    let u32_at = |p: usize| -> Option<u32> { Some(u32::from_le_bytes(bytes.get(p..p + 4)?.try_into().ok()?)) };
    let u16_at = |p: usize| -> Option<u16> { Some(u16::from_le_bytes(bytes.get(p..p + 2)?.try_into().ok()?)) };
    let table = u32_at(0)? as usize;
    let vt = table.checked_sub_signed(u32_at(table)? as i32 as isize)?;
    let vt_size = u16_at(vt)? as usize;
    if 0x1c + 2 > vt_size {
        return None;
    }
    let off = u16_at(vt + 0x1c)? as usize;
    if off == 0 { None } else { u32_at(table + off) }
}

/// The create time of the world stored under `w<owid>` of the writable root: the original's
/// `wdesc.fb` when the folder was made by the original engine, otherwise the
/// port's own `port.desc` marker (created on first use so the key never changes).
pub fn load_create_time(fs: &mut crate::ogre::filesystem::FileSystem, owid: i64) -> u32 {
    let dir = format!("w{owid}");
    if let Some(bytes) = fs.read_bytes(&format!("{dir}/wdesc.fb")) {
        if let Some(t) = wdesc_create_time(&bytes) {
            return t;
        }
    }
    let marker = format!("{dir}/port.desc");
    if let Some(text) = fs.read_text(&marker) {
        if let Ok(t) = text.trim().parse::<u32>() {
            return t;
        }
    }
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as u32).unwrap_or(2).max(2);
    let _ = fs.write_text(&marker, &format!("{now}\n"));
    now
}

impl ChunkRecord {
    /// The record of a port chunk. Biomes are looked up by name in the
    /// original's biome table (unknown names become ocean, id 0); block data
    /// is one byte in the original whatever the port keeps in its `u16`.
    pub fn from_chunk(chunk: &super::Chunk, map_id: u16, world_id: u64) -> ChunkRecord {
        use super::terrgen::BIOME_NAMES;
        let mut biomes = [0u8; 256];
        for (i, name) in chunk.biomes.iter().enumerate().take(256) {
            if let Some(id) = BIOME_NAMES.iter().position(|n| *n == name) {
                biomes[i] = id as u8;
            }
        }
        let mut ids: [Vec<u16>; 16] = std::array::from_fn(|_| vec![0; 4096]);
        let mut data: [Vec<u8>; 16] = std::array::from_fn(|_| vec![0; 4096]);
        for s in 0..16 {
            ids[s].copy_from_slice(&chunk.ids[s * 4096..(s + 1) * 4096]);
            for k in 0..4096 {
                data[s][k] = chunk.data[s * 4096 + k] as u8;
            }
        }
        ChunkRecord { cx: chunk.cx, cz: chunk.cz, map_id, world_id, biomes, ids, data, version: SAVE_VERSION, coord3: [0; 3] }
    }

    /// Store the record's blocks in `chunk` (coordinates stay the chunk's).
    pub fn apply_to(&self, chunk: &mut super::Chunk) {
        for s in 0..16 {
            chunk.ids[s * 4096..(s + 1) * 4096].copy_from_slice(&self.ids[s]);
            for k in 0..4096 {
                chunk.data[s * 4096 + k] = self.data[s][k] as u16;
            }
        }
        for z in 0..16 {
            for x in 0..16 {
                let id = self.biomes[x + z * 16] as usize;
                chunk.biomes[z * 16 + x] = super::terrgen::BIOME_NAMES.get(id).map(|n| n.to_string()).unwrap_or_default();
            }
        }
        chunk.generated = true;
    }
}

/// A region file: the chunk records by `(x, z)` within the region.
#[derive(Clone, Debug, Default)]
pub struct RegionFile {
    pub entries: Vec<Option<(u32, Vec<u8>)>>,
    pub timestamps: Vec<u32>,
}

impl RegionFile {
    pub fn new() -> RegionFile {
        RegionFile { entries: vec![None; ENTRIES], timestamps: vec![0; ENTRIES] }
    }

    /// `ChunkRegionFile::xz2Index`.
    pub fn index(x: i32, z: i32) -> usize {
        (x.rem_euclid(REGION as i32) + z.rem_euclid(REGION as i32) * REGION as i32) as usize
    }

    /// `ChunkRegionFile::openFile`: parse the two tables and every record.
    pub fn parse(bytes: &[u8], key: Option<&[u32; 16]>) -> Option<RegionFile> {
        if bytes.len() < 2 * SECTOR {
            return None;
        }
        let mut r = RegionFile::new();
        for i in 0..ENTRIES {
            let e = u32::from_le_bytes(bytes[i * 4..i * 4 + 4].try_into().ok()?);
            let ts = u32::from_le_bytes(bytes[SECTOR + i * 4..SECTOR + i * 4 + 4].try_into().ok()?);
            r.timestamps[i] = ts;
            // `getChunkOffset`: the offset is XORed with the key only when bit 23 is set
            let sector = match key {
                Some(k) if e & 0x0080_0000 != 0 => (e ^ k[i % 16]) & 0x7F_FFFF,
                _ => e & 0x7F_FFFF,
            };
            if sector == 0 || sector as usize * SECTOR > bytes.len() {
                continue;
            }
            let start = sector as usize * SECTOR;
            let clen = u32::from_le_bytes(bytes.get(start..start + 4)?.try_into().ok()?) as usize;
            let end = start.checked_add(8)?.checked_add(clen)?;
            let rec = bytes.get(start..end)?.to_vec();
            r.entries[i] = Some((e, rec));
        }
        Some(r)
    }

    /// Serialise like `ChunkRegionFile::saveChunk` lays the file out: two
    /// tables, then every record in its own sector run (oldest first).
    pub fn serialise(&self, key: Option<&[u32; 16]>) -> Vec<u8> {
        let mut out = vec![0u8; 2 * SECTOR];
        let mut header = vec![0u32; ENTRIES];
        for (i, entry) in self.entries.iter().enumerate() {
            let Some((_, rec)) = entry else { continue };
            let sectors = (rec.len() + 7).div_ceil(SECTOR);
            let sector = out.len() / SECTOR;
            let mut e = ((sectors as u32) << 24) | (sector as u32 & 0x7F_FFFF);
            if let Some(k) = key {
                e = ((sectors as u32) << 24) | 0x0080_0000 | (((sector as u32) ^ k[i % 16]) & 0x7F_FFFF);
            }
            header[i] = e;
            let ts = self.timestamps.get(i).copied().unwrap_or(0);
            out[SECTOR + i * 4..SECTOR + i * 4 + 4].copy_from_slice(&ts.to_le_bytes());
            out.extend_from_slice(rec);
            let pad = sectors * SECTOR - rec.len();
            out.resize(out.len() + pad, 0);
        }
        for (i, e) in header.iter().enumerate() {
            out[i * 4..i * 4 + 4].copy_from_slice(&e.to_le_bytes());
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn input(n: usize) -> (Vec<u16>, Vec<u8>, i32, i32, u16, u64) {
        let bytes = include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_0.input.bin"));
        let all = [bytes, include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_1.input.bin")).as_slice(), include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_2.input.bin")).as_slice(), include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_3.input.bin")).as_slice()];
        let b = all[n];
        let (cx, cz, map_id, _, world_id) = (i32::from_le_bytes(b[0..4].try_into().unwrap()), i32::from_le_bytes(b[4..8].try_into().unwrap()), u16::from_le_bytes(b[8..10].try_into().unwrap()), 0u16, u64::from_le_bytes(b[14..22].try_into().unwrap()));
        let mut ids = Vec::new();
        for k in 0..16 * 4096 {
            ids.push(u16::from_le_bytes([b[22 + k * 2], b[23 + k * 2]]));
        }
        let data = b[22 + 16 * 4096 * 2..22 + 16 * 4096 * 3].to_vec();
        (ids, data, cx, cz, map_id, world_id)
    }

    fn record_from_input(n: usize) -> ChunkRecord {
        let (ids, data, cx, cz, map_id, world_id) = input(n);
        let mut r = ChunkRecord { cx, cz, map_id, world_id, biomes: [0; 256], ids: std::array::from_fn(|_| vec![0; 4096]), data: std::array::from_fn(|_| vec![0; 4096]), version: SAVE_VERSION, coord3: [0; 3] };
        for s in 0..16 {
            r.ids[s] = ids[s * 4096..(s + 1) * 4096].to_vec();
            r.data[s] = data[s * 4096..(s + 1) * 4096].to_vec();
        }
        r
    }

    /// `MW_DUMP_RECORDS=<dir>` additionally writes our record + payload for
    /// `tools/re/verify_record.py` (the original decompressor under unicorn).
    fn dump_records(n: usize, r: &ChunkRecord) {
        if let Some(dir) = std::env::var_os("MW_DUMP_RECORDS") {
            let base = std::path::Path::new(&dir).join(format!("ours_{n}"));
            std::fs::write(base.with_extension("record.bin"), r.encode_record()).unwrap();
            std::fs::write(base.with_extension("fb.bin"), r.build_flatbuffer()).unwrap();
        }
    }

    #[test]
    fn flatbuffer_matches_the_original() {
        for n in 0..4 {
            let r = record_from_input(n);
            let ours = r.build_flatbuffer();
            dump_records(n, &r);
            let reference: &[u8] = match n {
                0 => include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_0.fb.bin")),
                1 => include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_1.fb.bin")),
                2 => include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_2.fb.bin")),
                _ => include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_3.fb.bin")),
            };
            if ours != reference {
                let at = ours.iter().zip(reference).position(|(a, b)| a != b).unwrap_or(ours.len().min(reference.len()));
                panic!("case {n}: {} vs {} bytes, first difference at {at}", ours.len(), reference.len());
            }
        }
    }

    #[test]
    fn parses_the_original_table() {
        let fb = include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_1.fb.bin"));
        let r = ChunkRecord::parse_flatbuffer(fb).unwrap();
        let expected = record_from_input(1);
        assert_eq!(r.ids, expected.ids);
        assert_eq!(r.data, expected.data);
        assert_eq!(r.version, SAVE_VERSION);
        let fb0 = include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_0.fb.bin"));
        let r0 = ChunkRecord::parse_flatbuffer(fb0).unwrap();
        assert_eq!(r0.ids[5][0], 100);
        assert_eq!(r0.ids[5][256], 104);
    }

    #[test]
    fn record_round_trips_through_our_codec() {
        let r = record_from_input(1);
        let rec = r.encode_record();
        let back = ChunkRecord::decode_record(&rec).unwrap();
        assert_eq!(back.ids, r.ids);
        assert_eq!(back.data, r.data);
    }

    #[test]
    fn decodes_the_original_record() {
        let rec = include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunksave_1.record.bin"));
        // record layout: 0x28-byte header (world id, map id, cx, cz, …, size, len) + stream
        let size = u32::from_le_bytes(rec[0x20..0x24].try_into().unwrap());
        let clen = u32::from_le_bytes(rec[0x24..0x28].try_into().unwrap()) as usize;
        assert_eq!(size >> 28, 2);
        let stream = &rec[0x28..0x28 + clen];
        // frame it the way `ChunkRegionFile` lays a record out on disk
        let mut framed = Vec::new();
        framed.extend_from_slice(&(clen as u32).to_le_bytes());
        framed.extend_from_slice(&size.to_le_bytes());
        framed.extend_from_slice(stream);
        let back = ChunkRecord::decode_record(&framed).unwrap();
        let expected = record_from_input(1);
        assert_eq!(back.ids, expected.ids);
        assert_eq!(back.data, expected.data);
    }

    #[test]
    fn region_key_matches_the_original() {
        // ChunkIOMgr::getEncryptMd5(seed) run under unicorn (tools/re/save_oracle.py)
        let k = region_key(7);
        assert_eq!(k[0], 0x9454_8f20);
        assert_eq!(k[1], 0xf945_efe2);
        assert_eq!(k[15], 0x279c_26b9);
        let k = region_key(12345);
        assert_eq!(k[0], 0x6f34_f483);
        assert_eq!(k[4], 0x5ff2_eb8e);
    }

    /// `MW_DUMP_REGION=<dir>` writes `data/w7/m0/x0z0.r` (the original's layout,
    /// key = region key of create time 7, holding chunks (2, 5) and (31, 7))
    /// for `tools/re/verify_region.py`.
    fn dump_region() {
        if let Some(dir) = std::env::var_os("MW_DUMP_REGION") {
            let mut r = RegionFile::new();
            r.entries[RegionFile::index(2, 5)] = Some((0, record_from_input(0).encode_record()));
            r.entries[RegionFile::index(31, 7)] = Some((0, record_from_input(1).encode_record()));
            r.timestamps[RegionFile::index(2, 5)] = 1234;
            let path = std::path::Path::new(&dir).join("data/w7/m0/x0z0.r");
            std::fs::create_dir_all(path.parent().unwrap()).unwrap();
            std::fs::write(&path, r.serialise(Some(&region_key(7)))).unwrap();
        }
    }

    #[test]
    fn region_file_round_trip() {
        let mut r = RegionFile::new();
        let rec = record_from_input(0).encode_record();
        r.entries[RegionFile::index(2, -3)] = Some((0, rec.clone()));
        r.timestamps[RegionFile::index(2, -3)] = 1234;
        let key = region_key(7);
        let bytes = r.serialise(Some(&key));
        dump_region();
        assert_eq!(bytes.len() % SECTOR, 0);
        let back = RegionFile::parse(&bytes, Some(&key)).unwrap();
        assert_eq!(back.entries[RegionFile::index(2, -3)].as_ref().unwrap().1, rec);
        assert_eq!(back.timestamps[RegionFile::index(2, -3)], 1234);
        assert!(back.entries[RegionFile::index(1, -3)].is_none());
        let plain = RegionFile::parse(&r.serialise(None), None).unwrap();
        assert_eq!(plain.entries[RegionFile::index(2, -3)].as_ref().unwrap().1, rec);
    }
}
