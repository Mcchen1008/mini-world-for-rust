//! Terrain-id generation — a faithful port of the original engine's
//! `TerrainIDGenerator` / `TerrIDGenUnit` / `TGenUnit*` classes
//! (`libAppPlayJNI.so`), so the same 地形码 (world seed) yields the same biome
//! map as the original game.
//!
//! The generator is a chain of "zoom" style units (the same family of
//! algorithms Minecraft 1.7 used for its biome layers), each with its own
//! constant seed. `TerrainIdGenerator::new(world_seed, terrain_type)` builds
//! the chain exactly like `TerrainIDGenerator::TerrainIDGenerator`, and
//! [`TerrainIdGenerator::gen_ids`] returns the biome ids of an area.
//!
//! Two chains are built from the same source: the *biome* chain (… Biome →
//! Hills → … → Smooth) and the *river* chain (… RiverInit → … → River →
//! Smooth); `RiverMix` overlays them and `VoronoiZoom` refines the result to
//! block resolution. All randomness comes from 64-bit LCG "chunk seeds"
//! (`initChunkSeed` / `randInt`) that depend only on the world seed and the
//! coordinates, so any area can be generated independently.


#[cfg(test)]
use std::collections::HashMap;

/// `initChunkSeed` multiplier / increment (also used to scramble world seeds).
const A: u64 = 0x5851_F42D_4C95_7F2D;
const C: u64 = 0x1405_7B7E_F767_814F;

#[inline]
fn mix(v: u64) -> u64 {
    v.wrapping_mul(A).wrapping_add(C)
}

/// The unit's constant seed scrambled three times (`TerrIDGenUnit` constructor).
fn ctor_seed(seed: u64) -> u64 {
    let mut v = seed;
    for _ in 0..3 {
        v = mix(v).wrapping_mul(v).wrapping_add(seed);
    }
    v
}

/// `TerrIDGenUnit::initChunkSeed(world_seed, x, z)`
fn chunk_seed(world_seed: u64, x: i32, z: i32) -> u64 {
    let (x, z) = (x as i64 as u64, z as i64 as u64);
    let v1 = mix(world_seed).wrapping_mul(world_seed).wrapping_add(x);
    let v2 = mix(v1).wrapping_mul(v1).wrapping_add(z);
    let v3 = mix(v2).wrapping_mul(v2).wrapping_add(x);
    mix(v3).wrapping_mul(v3).wrapping_add(z)
}

/// `TerrIDGenUnit::randInt(n)`: `(chunkSeed >> 24) as u32 % n`, then
/// `chunkSeed = (chunkSeed * A + C) * chunkSeed + worldSeed`.
#[inline]
fn rand_int(chunk_seed: &mut u64, world_seed: u64, n: u32) -> u32 {
    let r = ((*chunk_seed >> 24) as u32) % n;
    *chunk_seed = mix(*chunk_seed).wrapping_mul(*chunk_seed).wrapping_add(world_seed);
    r
}

/// `TGenUnitZoom::getMostFreq(a, b, c, d)`
fn most_freq(cs: &mut u64, ws: u64, a: i32, b: i32, c: i32, d: i32) -> i32 {
    if b == c && c == d {
        return b;
    }
    let (ab, ac, ad) = (a == b, a == c, a == d);
    if ab && (ac || ad) {
        return a;
    }
    if ac && ad {
        return a;
    }
    if ab && c != d {
        return a;
    }
    if b != d && ac {
        return a;
    }
    if b != c && ad {
        return a;
    }
    if b == c && a != d {
        return b;
    }
    if b == d && a != c {
        return b;
    }
    if a != b && c == d {
        return c;
    }
    match rand_int(cs, ws, 4) {
        0 => a,
        1 => b,
        2 => c,
        _ => d,
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Kind {
    Island,
    /// zoom that always picks randomly (even when the four parent cells agree)
    FuzzyZoom,
    /// zoom picking the most frequent value for the fourth cell
    Zoom,
    AddIsland,
    AddSnow,
    AddRedSoil,
    RiverInit,
    River,
    Smooth,
    /// picks a random biome for every land cell of its parent
    Biome { table: Vec<i32>, flag: i32 },
    Hills,
    Shore,
    SwampRiver,
    Variant,
    /// `[0x38]` biome chain, `[0x40]` river chain
    RiverMix { biome: usize, river: usize },
    VoronoiZoom,
}

#[derive(Clone, Debug)]
struct Unit {
    kind: Kind,
    /// `[0x28]` parent unit
    parent: Option<usize>,
    /// `[0x20]` the unit's constant seed, scrambled — added when the world seed is set
    base_seed: u64,
    /// `[0x10]`
    world_seed: u64,
    /// `[0x18]`
    chunk_seed: u64,
    /// `[0x08]` terrain type (only `SwampRiver` stores it)
    terrain_type: i32,
    /// `[0x0c]` unit type (`Hills` reads it: randInt(2) instead of randInt(3) when > 1)
    unit_type: i32,
}

impl Unit {
    fn new(kind: Kind, seed: u64, parent: Option<usize>, terrain_type: i32, unit_type: i32) -> Unit {
        Unit { kind, parent, base_seed: ctor_seed(seed), world_seed: 0, chunk_seed: 0, terrain_type, unit_type }
    }

    fn init_chunk_seed(&mut self, x: i32, z: i32) {
        self.chunk_seed = chunk_seed(self.world_seed, x, z);
    }

    fn rand_int(&mut self, n: u32) -> u32 {
        rand_int(&mut self.chunk_seed, self.world_seed, n)
    }

    /// River id written by `River` / `SwampRiver` / `RiverMix` for this terrain type.
    fn river_id(&self) -> i32 {
        match self.terrain_type {
            5 => 27,
            6 => 32,
            _ => 18,
        }
    }
}

/// Canonical biome ids in the order `loadBiomeCSV` assigns them (the table at
/// `0x27dc030` of the binary): the terrain-id units return these values and
/// `EcosysMgrNormal` indexes its ecosystems by them.
pub const BIOME_NAMES: [&str; 40] = [
    "OCEAN", "PLAINS", "DESERT", "FOREST", "EXTREMEHILLS", "SWAMPLAND", "TAIGA", "JUNGLE", "ICE_PLAINS", "FROZEN_OCEAN",
    "FROZEN_RIVER", "REDSOIL", "REDSOIL_SHORE", "DESERT_HILLS", "FOREST_HILLS", "TAIGA_HILLS", "ICE_MOUNTAINS", "JUNGLE_HILLS", "RIVER", "BEACH",
    "EXTREMEHILLS_EDGE", "Earthcore", "AIR_ISLAND", "BASIN", "BASIN_EDGE", "BASIN_BAMBOO", "BASIN_PEACH", "BIOME_PLANET_SAPCE", "BIOME_PLANET_SAPCE_HILLS",
    "BIOME_PLANET_SAPCE_SUB1", "BIOME_PLANET_SAPCE_SUB2", "BIOME_PLANET_SAPCE_SUB3", "BIOME_PLANET_SAPCE_AIRLANDS_BASE", "BIOME_PLANET_SAPCE_AIRLANDS",
    "BIOME_PLANET_SAPCE_AIRLANDS_SUB1", "BIOME_PLANET_SAPCE_AIRLANDS_SUB2", "BIOME_PLANET_SAPCE_AIRLANDS_SUB3", "BIOME_PLANET_SAPCE_AIRLANDS_SUB4",
    "BIOME_PLANET_SAPCE_AIRLANDS_SUB5", "RAINFOREST",
];

/// 地形码 → `(randseed1, randseed2)` of `WorldCreateData`.
///
/// The original converts the code on the server side (the client only
/// forwards `seedstr` in `PB_WorldCreateData`; the function is not in
/// `libAppPlayJNI.so`), so this is the port's own deterministic mapping: a
/// numeric code is the 64-bit world seed `(seed1 << 16) ^ seed2` itself,
/// any other code is folded as a base-36 number (the alphabet the game's
/// random codes use) into the same 64 bits.
pub fn terrain_code_seeds(code: &str) -> (u32, u32) {
    let code = code.trim();
    let v = match code.parse::<u64>() {
        Ok(v) => v,
        Err(_) => {
            let mut h: u64 = 0;
            for c in code.bytes() {
                let d = match c {
                    b'0'..=b'9' => c - b'0',
                    b'A'..=b'Z' => c - b'A' + 10,
                    b'a'..=b'z' => c - b'a' + 10,
                    _ => continue,
                };
                h = h.wrapping_mul(36).wrapping_add(d as u64);
            }
            h
        }
    };
    ((v >> 16) as u32, (v & 0xFFFF) as u32)
}

/// Biome-id generator (`TerrainIDGenerator`).
#[derive(Clone, Debug)]
pub struct TerrainIdGenerator {
    units: Vec<Unit>,
    river_mix: usize,
    voronoi: usize,
    pub terrain_type: i32,
    /// `TerrainIDGenerator::m_BiomeBits` — biome types whose hills variant / ocean
    /// handling is switched off (bit `n` set = type `n` is *not* allowed)
    pub biome_bits: u64,
}

/// `TGenUnitZoom::magnify(seed, parent, zooms, _)`: `zooms` chained `Zoom` units.
fn magnify(units: &mut Vec<Unit>, seed: u64, parent: usize, zooms: i32, terrain_type: i32) -> usize {
    let mut cur = parent;
    for i in 0..zooms {
        let idx = units.len();
        units.push(Unit::new(Kind::Zoom, (seed + i as u64) & 0xFFFF_FFFF_FFFF_FFFF, Some(cur), terrain_type, 0));
        cur = idx;
    }
    cur
}

impl TerrainIdGenerator {
    /// `TerrainIDGenerator(seed, terrainType)`.
    pub fn new(world_seed: u64, terrain_type: i32) -> TerrainIdGenerator {
        let tt = terrain_type;
        let mut u: Vec<Unit> = Vec::new();
        fn push(u: &mut Vec<Unit>, tt: i32, kind: Kind, seed: u64, parent: Option<usize>) -> usize {
            let idx = u.len();
            let ut = if matches!(kind, Kind::Island) { tt } else { 0 };
            u.push(Unit::new(kind, seed, parent, tt, ut));
            idx
        }
        // river chain source
        let island = push(&mut u, tt, Kind::Island, 1, None);
        let fuzzy = push(&mut u, tt, Kind::FuzzyZoom, 2000, Some(island));
        let add1 = push(&mut u, tt, Kind::AddIsland, 1, Some(fuzzy));
        let zoom1 = push(&mut u, tt, Kind::Zoom, 2001, Some(add1));
        let add2 = push(&mut u, tt, Kind::AddIsland, 2, Some(zoom1));
        let snow = push(&mut u, tt, Kind::AddSnow, 2, Some(add2));
        let zoom2 = push(&mut u, tt, Kind::Zoom, 2002, Some(snow));
        let add3 = push(&mut u, tt, Kind::AddIsland, 3, Some(zoom2));
        let zoom3 = push(&mut u, tt, Kind::Zoom, 2003, Some(add3));
        let add4 = push(&mut u, tt, Kind::AddIsland, 4, Some(zoom3));
        let red_soil = push(&mut u, tt, Kind::AddRedSoil, 5, Some(add4));
        let zoom_amount = if tt != 3 { 4 } else { 6 };
        // `magnify(1000, red_soil, 0, zoom_amount)`: no zoom before RiverInit
        let river_init = push(&mut u, tt, Kind::RiverInit, 100, Some(red_soil));
        let river_zoomed = magnify(&mut u, 1000, river_init, zoom_amount + 2, tt);
        let river = push(&mut u, tt, Kind::River, 1, Some(river_zoomed));
        let river_smooth = push(&mut u, tt, Kind::Smooth, 1000, Some(river));
        // biome chain
        let (table, flag) = biome_table(tt);
        let biome_idx = u.len();
        u.push(Unit::new(Kind::Biome { table, flag }, 200, Some(red_soil), tt, 0));
        let biome_zoomed = magnify(&mut u, 1000, biome_idx, 2, tt);
        let hills = push(&mut u, tt, Kind::Hills, 1000, Some(biome_zoomed));
        let mut cur = hills;
        for i in 0..zoom_amount {
            cur = magnify(&mut u, 1000 + i as u64, cur, 1, tt);
            if i == 0 {
                cur = push(&mut u, tt, Kind::AddIsland, 3, Some(cur));
            }
            if i == 1 {
                cur = push(&mut u, tt, Kind::Shore, 1000, Some(cur));
                cur = push(&mut u, tt, Kind::SwampRiver, 1000, Some(cur));
            }
        }
        cur = push(&mut u, tt, Kind::Variant, 1000, Some(cur));
        let biome_smooth = push(&mut u, tt, Kind::Smooth, 1000, Some(cur));
        let river_mix = push(&mut u, tt, Kind::RiverMix { biome: biome_smooth, river: river_smooth }, 100, None);
        let voronoi = push(&mut u, tt, Kind::VoronoiZoom, 10, Some(river_mix));
        let mut g = TerrainIdGenerator { units: u, river_mix, voronoi, terrain_type: tt, biome_bits: 0 };
        g.reset_world_seed(river_mix, world_seed);
        g.reset_world_seed(voronoi, world_seed);
        g
    }

    /// `TerrainIDGenerator::isBiomeAllowed(t)`: `(1 << t) & m_BiomeBits == 0`
    fn is_biome_allowed(&self, t: u32) -> bool {
        (1u64 << t) & self.biome_bits == 0
    }

    /// `TerrIDGenUnit::resetWorldSeed`
    fn reset_world_seed(&mut self, idx: usize, seed: u64) {
        match self.units[idx].kind {
            Kind::RiverMix { biome, river } => {
                let (b, r) = (biome, river);
                self.reset_world_seed(b, seed);
                self.reset_world_seed(r, seed);
            }
            _ => {
                if let Some(p) = self.units[idx].parent {
                    self.reset_world_seed(p, seed);
                }
            }
        }
        let u = &mut self.units[idx];
        u.world_seed = seed;
        for _ in 0..3 {
            u.world_seed = mix(u.world_seed).wrapping_mul(u.world_seed).wrapping_add(u.base_seed);
        }
    }

    /// `TerrainIDGenerator::getGenIDs(out, x, y, w, h)` — biome ids, row-major (`i + j * w`).
    pub fn gen_ids(&self, x: i32, y: i32, w: i32, h: i32) -> Vec<i32> {
        let mut out = Vec::new();
        self.gen(self.voronoi, &mut out, x, y, w, h);
        out
    }

    /// `TerrainIDGenerator::getGenIDs(out, x, y, w, h)` — the RiverMix unit
    /// (one zoom step, 4 blocks, coarser than [`Self::gen_ids`]). This is the
    /// map `EcosysMgrNormal::getGenEcosystems` hands to the terrain generator:
    /// the height field's 5×5 biome blur and the surface layers read it.
    pub fn gen_ids_coarse(&self, x: i32, y: i32, w: i32, h: i32) -> Vec<i32> {
        let mut out = Vec::new();
        self.gen(self.river_mix, &mut out, x, y, w, h);
        out
    }

    /// Runs `unit->genTerrainIDs(out, x, y, w, h)`.
    fn gen(&self, idx: usize, out: &mut Vec<i32>, x: i32, y: i32, w: i32, h: i32) {
        let mut unit = self.units[idx].clone();
        match unit.kind.clone() {
            Kind::Island => {
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        out[(i + j * w) as usize] = (unit.rand_int(10) == 0) as i32;
                    }
                }
                if x > -w && x <= 0 && y > -h && y <= 0 {
                    out[(-y * w - x) as usize] = 1;
                }
            }
            Kind::FuzzyZoom | Kind::Zoom => {
                let fuzzy = matches!(unit.kind, Kind::FuzzyZoom);
                let (k, l) = ((w >> 1) + 3, (h >> 1) + 3);
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x >> 1, y >> 1, k, l);
                let wk = 2 * k;
                let mut tmp = vec![0i32; (wk * 2 * l) as usize];
                for i1 in 0..(h >> 1) + 2 {
                    for k1 in 0..k - 1 {
                        let a = aint[(k1 + i1 * k) as usize];
                        let b = aint[(k1 + 1 + i1 * k) as usize];
                        let c = aint[(k1 + (i1 + 1) * k) as usize];
                        let d = aint[(k1 + 1 + (i1 + 1) * k) as usize];
                        let base = ((2 * i1) * wk + 2 * k1) as usize;
                        tmp[base] = a;
                        unit.init_chunk_seed(((x >> 1) + k1) * 2, ((y >> 1) + i1) * 2);
                        tmp[base + wk as usize] = if unit.rand_int(2) == 0 { a } else { c };
                        let tr = if unit.rand_int(2) == 0 { a } else { b };
                        tmp[base + 1] = tr;
                        tmp[base + wk as usize + 1] = if fuzzy {
                            // the bottom-right corner is one of the four parents, uniformly
                            match unit.rand_int(4) {
                                0 => a,
                                1 => b,
                                2 => c,
                                _ => d,
                            }
                        } else {
                            // the plain zoom takes the most frequent of the four parent cells
                            most_freq(&mut unit.chunk_seed, unit.world_seed, a, b, c, d)
                        };
                    }
                }
                copy_zoomed(out, &tmp, wk, x, y, w, h);
            }
            Kind::AddIsland => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let p = |dx: i32, dy: i32| aint[((i + dx) + (j + dy) * k) as usize];
                        let (nw, ne, sw, se, c) = (p(0, 0), p(2, 0), p(0, 2), p(2, 2), p(1, 1));
                        let v = if c > 0 {
                            // the coastline (a diagonal neighbour is ocean) may erode
                            if nw == 0 || ne == 0 || sw == 0 || se == 0 {
                                if unit.rand_int(5) == 0 {
                                    if c == 8 { 9 } else { 0 }
                                } else {
                                    c
                                }
                            } else {
                                c
                            }
                        } else if c < 0 {
                            c
                        } else if nw | ne | sw | se == 0 {
                            0
                        } else {
                            // pick one of the surrounding land masses (1 when the
                            // north-west cell is ocean), then 1/3 chance to grow it
                            let mut pick;
                            let mut n = 1;
                            if nw != 0 {
                                pick = nw;
                                unit.rand_int(1);
                                n = 2;
                            } else {
                                pick = 1;
                            }
                            if ne != 0 {
                                if unit.rand_int(n) == 0 {
                                    pick = ne;
                                }
                                n += 1;
                            }
                            if sw != 0 {
                                if unit.rand_int(n) == 0 {
                                    pick = sw;
                                }
                                n += 1;
                            }
                            if se != 0 && unit.rand_int(n) == 0 {
                                pick = se;
                            }
                            if unit.rand_int(3) != 0 {
                                if pick == 8 {
                                    9
                                } else {
                                    0
                                }
                            } else {
                                pick
                            }
                        };
                        out[(i + j * w) as usize] = v;
                    }
                }
            }
            Kind::AddSnow => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let c = aint[((i + 1) + (j + 1) * k) as usize];
                        out[(i + j * w) as usize] = if c == 0 { 0 } else if unit.rand_int(5) == 0 { 8 } else { 1 };
                    }
                }
            }
            Kind::AddRedSoil => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let p = |dx: i32, dy: i32| aint[((i + dx) + (j + dy) * k) as usize];
                        let c = p(1, 1);
                        out[(i + j * w) as usize] = if (c | p(0, 1) | p(2, 1) | p(1, 0) | p(1, 2)) == 0 && unit.rand_int(100) == 0 { 11 } else { c };
                    }
                }
            }
            Kind::RiverInit => {
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x, y, w, h);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        out[(i + j * w) as usize] = if aint[(i + j * w) as usize] > 0 { unit.rand_int(2) as i32 + 2 } else { 0 };
                    }
                }
            }
            Kind::River => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        let p = |dx: i32, dy: i32| aint[((i + dx) + (j + dy) * k) as usize];
                        let c = p(1, 1);
                        // a valley survives only when it and all four neighbours carry
                        // the same value; the survivor is marked with -1
                        let keep = c != 0 && p(0, 1) == c && p(2, 1) == c && p(1, 0) == c && p(1, 2) == c;
                        out[(i + j * w) as usize] = if keep { -1 } else { unit.river_id() };
                    }
                }
            }
            Kind::Smooth => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        let p = |dx: i32, dy: i32| aint[((i + dx) + (j + dy) * k) as usize];
                        let (west, north, east, south, center) = (p(0, 1), p(1, 0), p(2, 1), p(1, 2), p(1, 1));
                        out[(i + j * w) as usize] = if north == south {
                            if west == east {
                                unit.init_chunk_seed(x + i, y + j);
                                if unit.rand_int(2) == 0 { west } else { north }
                            } else {
                                north
                            }
                        } else if west == east {
                            west
                        } else {
                            center
                        };
                    }
                }
            }
            Kind::Biome { table, flag } => {
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x, y, w, h);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let v = aint[(i + j * w) as usize];
                        let tt = unit.terrain_type;
                        let mut value = if v == 0 {
                            if tt == 5 || tt == 6 || !self.is_biome_allowed(0) {
                                random_biome(&mut unit, &table, flag)
                            } else {
                                0
                            }
                        } else if v == 11 || v == 27 || v == 32 {
                            v
                        } else if v == 1 {
                            random_biome(&mut unit, &table, flag)
                        } else {
                            // snow (8) stays snow unless the pick is a swamp (6)
                            let r = random_biome(&mut unit, &table, flag);
                            if r == 6 {
                                r
                            } else {
                                8
                            }
                        };
                        // terrain types 5 / 6 use fixed biome ids for land
                        if tt == 5 && !matches!(value, 0 | 11 | 27 | 32) {
                            value = 27;
                        }
                        if tt == 6 && !matches!(value, 0 | 11 | 27 | 32) {
                            value = 32;
                        }
                        out[(i + j * w) as usize] = value;
                    }
                }
            }
            Kind::Hills => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let p = |dx: i32, dy: i32| aint[((i + dx) + (j + dy) * k) as usize];
                        let c = p(1, 1);
                        let n = if unit.unit_type > 1 { 2 } else { 3 };
                        // with probability 1/n the cell may turn into its "hill" variant,
                        // but only when all four neighbours share its biome
                        let variant = if unit.rand_int(n) != 0 {
                            None
                        } else {
                            match c {
                                2 => Some(13),
                                3 => Some(14),
                                6 => Some(15),
                                1 if !self.is_biome_allowed(3) => None,
                                1 => Some(3),
                                8 => Some(16),
                                7 => Some(17),
                                27 => {
                                    if unit.rand_int(4) == 0 {
                                        Some(29)
                                    } else if unit.rand_int(2) != 0 {
                                        if unit.rand_int(2) == 0 {
                                            Some(30)
                                        } else if unit.rand_int(5) == 0 {
                                            Some(30)
                                        } else if unit.rand_int(6) == 0 {
                                            Some(29)
                                        } else {
                                            Some(31)
                                        }
                                    } else {
                                        Some(28)
                                    }
                                }
                                33 => {
                                    if unit.rand_int(4) != 0 {
                                        if unit.rand_int(5) == 0 {
                                            Some(35)
                                        } else if unit.rand_int(5) == 0 {
                                            Some(36)
                                        } else if unit.rand_int(4) == 0 {
                                            Some(37)
                                        } else {
                                            Some(34)
                                        }
                                    } else {
                                        Some(34)
                                    }
                                }
                                _ => None,
                            }
                        };
                        let v = match variant {
                            Some(v) if p(1, 0) == c && p(0, 1) == c && p(2, 1) == c && p(1, 2) == c => v,
                            _ => c,
                        };
                        out[(i + j * w) as usize] = v;
                    }
                }
            }
            Kind::Shore => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let p = |dx: i32, dy: i32| aint[((i + dx) + (j + dy) * k) as usize];
                        let c = p(1, 1);
                        let (n, s, w_, e) = (p(1, 0), p(1, 2), p(0, 1), p(2, 1));
                        let v = match c {
                            11 => {
                                if n == 0 || e == 0 || w_ == 0 || s == 0 {
                                    12
                                } else {
                                    c
                                }
                            }
                            0 | 18 | 23 | 4 | 5 => match c {
                                4 => {
                                    if n == 4 && e == 4 && w_ == 4 && s == 4 {
                                        c
                                    } else {
                                        20
                                    }
                                }
                                23 => {
                                    let all = (0..3).all(|dy| (0..3).all(|dx| p(dx, dy) == 23));
                                    if all {
                                        c
                                    } else {
                                        24
                                    }
                                }
                                _ => c,
                            },
                            _ => {
                                if n == 0 || e == 0 || w_ == 0 || s == 0 {
                                    19
                                } else {
                                    c
                                }
                            }
                        };
                        out[(i + j * w) as usize] = v;
                    }
                }
            }
            Kind::SwampRiver => {
                let k = w + 2;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x - 1, y - 1, k, h + 2);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed(x + i, y + j);
                        let c = aint[((i + 1) + (j + 1) * k) as usize];
                        let v = match c {
                            5 => {
                                if unit.rand_int(6) == 0 {
                                    unit.river_id()
                                } else {
                                    c
                                }
                            }
                            17 | 7 => {
                                if unit.rand_int(8) == 0 {
                                    unit.river_id()
                                } else {
                                    c
                                }
                            }
                            _ => c,
                        };
                        out[(i + j * w) as usize] = v;
                    }
                }
            }
            Kind::Variant => {
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, x, y, w, h);
                out.clear();
                out.resize((w * h) as usize, 0);
                for j in 0..h {
                    for i in 0..w {
                        unit.init_chunk_seed((x + i).div_euclid(8), (y + j).div_euclid(8));
                        let c = aint[(i + j * w) as usize];
                        out[(i + j * w) as usize] = if c == 23 {
                            match unit.rand_int(3) {
                                0 => 25,
                                1 => 26,
                                _ => 23,
                            }
                        } else {
                            c
                        };
                    }
                }
            }
            Kind::RiverMix { biome, river } => {
                let mut a = Vec::new();
                let mut b = Vec::new();
                self.gen(biome, &mut a, x, y, w, h);
                self.gen(river, &mut b, x, y, w, h);
                out.clear();
                out.resize((w * h) as usize, 0);
                let n = (w * h) as usize;
                for i in 0..n {
                    let (bi, ri) = (a[i], b[i]);
                    // ocean stays ocean; away from a river (-1) the biome is kept;
                    // snow turns the river into ice, swamps / mushroom islands keep
                    // their shore id
                    out[i] = if bi == 0 {
                        0
                    } else if ri < 0 {
                        bi
                    } else if bi == 8 {
                        10
                    } else if bi == 11 || bi == 12 {
                        match unit.terrain_type {
                            5 => 27,
                            6 => 32,
                            _ => 12,
                        }
                    } else {
                        ri
                    };
                }
            }
            Kind::VoronoiZoom => {
                let k = (w >> 2) + 3;
                let l = (h >> 2) + 3;
                let mut aint = Vec::new();
                self.gen(unit.parent.unwrap(), &mut aint, (x - 2) >> 2, (y - 2) >> 2, k, l);
                let wk = 4 * k;
                let mut tmp = vec![0i32; (wk * 4 * l) as usize];
                let cx = (x - 2) >> 2;
                let cy = (y - 2) >> 2;
                for i1 in 0..l - 1 {
                    for j1 in 0..k - 1 {
                        let c0 = aint[(j1 + i1 * k) as usize];
                        let c1 = aint[(j1 + 1 + i1 * k) as usize];
                        let c2 = aint[(j1 + (i1 + 1) * k) as usize];
                        let c3 = aint[(j1 + 1 + (i1 + 1) * k) as usize];
                        // offsets (r / 1024 - 0.5) * 3.6, fused with the "+ 4.0" of the
                        // right / bottom corners exactly like the binary
                        let t = |r: u32| (r as f64 * (1.0 / 1024.0)).mul_add(1.0, -0.5);
                        let (ox0, oy0) = {
                            unit.init_chunk_seed((cx + j1) * 4, (cy + i1) * 4);
                            let ox = t(unit.rand_int(1024)) * 3.6;
                            let oy = t(unit.rand_int(1024)) * 3.6;
                            (ox, oy)
                        };
                        let (ox1, oy1) = {
                            unit.init_chunk_seed((cx + j1 + 1) * 4, (cy + i1) * 4);
                            let ox = t(unit.rand_int(1024)).mul_add(3.6, 4.0);
                            let oy = t(unit.rand_int(1024)) * 3.6;
                            (ox, oy)
                        };
                        let (ox2, oy2) = {
                            unit.init_chunk_seed((cx + j1) * 4, (cy + i1 + 1) * 4);
                            let ox = t(unit.rand_int(1024)) * 3.6;
                            let oy = t(unit.rand_int(1024)).mul_add(3.6, 4.0);
                            (ox, oy)
                        };
                        let (ox3, oy3) = {
                            unit.init_chunk_seed((cx + j1 + 1) * 4, (cy + i1 + 1) * 4);
                            let ox = t(unit.rand_int(1024)).mul_add(3.6, 4.0);
                            let oy = t(unit.rand_int(1024)).mul_add(3.6, 4.0);
                            (ox, oy)
                        };
                        for row in 0..4 {
                            let fy = row as f64;
                            let (d0y, d1y, d2y, d3y) = ((fy - oy0).powi(2), (fy - oy1).powi(2), (fy - oy2).powi(2), (fy - oy3).powi(2));
                            for col in 0..4 {
                                let fx = col as f64;
                                let d0 = (fx - ox0).powi(2) + d0y;
                                let d1 = (fx - ox1).powi(2) + d1y;
                                let d2 = (fx - ox2).powi(2) + d2y;
                                let d3 = (fx - ox3).powi(2) + d3y;
                                let v = if d0 < d1 && d0 < d2 && d0 < d3 {
                                    c0
                                } else if d1 < d2 && d1 < d3 && d0 > d1 {
                                    c1
                                } else if d2 < d3 && d0 > d2 && d1 > d2 {
                                    c2
                                } else {
                                    c3
                                };
                                let ti = ((i1 * 4 + row) * wk + j1 * 4 + col) as usize;
                                if ti < tmp.len() {
                                    tmp[ti] = v;
                                }
                            }
                        }
                    }
                }
                out.clear();
                out.resize((w * h) as usize, 0);
                // the block grid is aligned to multiples of four in (x - 2, y - 2)
                let sx = ((x - 2) & 3) as usize;
                let sy = ((y - 2) & 3) as usize;
                for j in 0..h as usize {
                    let src = sx + (sy + j) * wk as usize;
                    out[j * w as usize..(j + 1) * w as usize].copy_from_slice(&tmp[src..src + w as usize]);
                }
            }
        }
    }
}

/// `TGenUnitBiome`'s table of biomes (`BiomeProbInfo { id, prob, id }`).
fn biome_table(tt: i32) -> (Vec<i32>, i32) {
    // all biomes are allowed (m_BiomeBits == 0): the table lists ids 2,3,4,5,1,6,7,39
    let table = vec![2, 3, 4, 5, 1, 6, 7, 39];
    let flag = 3;
    let _ = tt;
    (table, flag)
}

/// `TGenUnitBiome::genRandomBiome`
fn random_biome(unit: &mut Unit, table: &[i32], flag: i32) -> i32 {
    match unit.terrain_type {
        5 => return 27,
        6 => return 32,
        _ => {}
    }
    if table.is_empty() {
        return 0;
    }
    let id = table[unit.rand_int(table.len() as u32) as usize];
    if id == 4 {
        if flag == 2 {
            return 23;
        }
        if flag == 3 {
            return if ((unit.chunk_seed >> 30) % 3) == 0 { 23 } else { 4 };
        }
    }
    id
}

/// The copy-out phase of the zoom units: the fine grid starts at `(x & 1, y & 1)`.
fn copy_zoomed(out: &mut Vec<i32>, tmp: &[i32], wk: i32, x: i32, y: i32, w: i32, h: i32) {
    out.clear();
    out.resize((w * h) as usize, 0);
    let (sx, sy) = ((x & 1) as usize, (y & 1) as usize);
    for j in 0..h as usize {
        let src = sx + (sy + j) * wk as usize;
        out[j * w as usize..(j + 1) * w as usize].copy_from_slice(&tmp[src..src + w as usize]);
    }
}

/// Helpers for tests and the generator: walk a unit chain.
impl TerrainIdGenerator {
    /// Indices of `start` and its ancestors (`[0x28]` links), head first.
    pub fn chain(&self, start: usize) -> Vec<usize> {
        let mut v = Vec::new();
        let mut cur = Some(start);
        while let Some(i) = cur {
            v.push(i);
            cur = self.units[i].parent;
        }
        v
    }

    pub fn river_mix(&self) -> usize {
        self.river_mix
    }

    pub fn kind_name(&self, idx: usize) -> &'static str {
        self.units[idx].kind_name()
    }

    /// `unit->genTerrainIDs(out, x, y, w, h)` for an arbitrary unit.
    pub fn gen_unit(&self, idx: usize, x: i32, y: i32, w: i32, h: i32) -> Vec<i32> {
        let mut out = Vec::new();
        self.gen(idx, &mut out, x, y, w, h);
        out
    }
}

impl Unit {
    pub fn kind_name(&self) -> &'static str {
        match self.kind {
            Kind::Island => "Island",
            Kind::FuzzyZoom => "FuzzyZoom",
            Kind::Zoom => "Zoom",
            Kind::AddIsland => "AddIsland",
            Kind::AddSnow => "AddSnow",
            Kind::AddRedSoil => "AddRedSoil",
            Kind::RiverInit => "RiverInit",
            Kind::River => "River",
            Kind::Smooth => "Smooth",
            Kind::Biome { .. } => "Biome",
            Kind::Hills => "Hills",
            Kind::Shore => "Shore",
            Kind::SwampRiver => "SwampRiver",
            Kind::Variant => "Variant",
            Kind::RiverMix { .. } => "RiverMix",
            Kind::VoronoiZoom => "VoronoiZoom",
        }
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn terrain_code_seeds_are_deterministic() {
        use super::terrain_code_seeds;
        // a numeric code is the 64-bit seed itself
        assert_eq!(terrain_code_seeds("12345"), (0, 12345));
        assert_eq!(terrain_code_seeds(" 7 "), (0, 7));
        // base-36 codes fold into the same 64 bits, independent of case
        let (s1, s2) = terrain_code_seeds("7A3K9Q2M");
        assert_ne!((s1, s2), (0, 0));
        assert_eq!(terrain_code_seeds("7a3k9q2m"), (s1, s2));
        assert_eq!(terrain_code_seeds("ZZ"), (0, 35 * 36 + 35));
    }


    use super::*;

    fn parse(path: &str) -> Vec<(u64, String, usize, i32, i32, i32, i32, Vec<i32>)> {
        let text = std::fs::read_to_string(path).unwrap_or_default();
        text.lines()
            .map(|l| {
                let f: Vec<&str> = l.split_whitespace().collect();
                let seed = u64::from_str_radix(f[0], 10).unwrap();
                let kind = f[1].to_string();
                let n = f[2].parse().unwrap();
                let (x, y, w, h) = (f[3].parse().unwrap(), f[4].parse().unwrap(), f[5].parse().unwrap(), f[6].parse().unwrap());
                (seed, kind, n, x, y, w, h, f[7..].iter().map(|v| v.parse().unwrap()).collect())
            })
            .collect()
    }

    #[test]
    fn matches_the_binary() {
        // outputs of the original `TGenUnit*::genTerrainIDs` under unicorn
        let path = concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/terrain_ids.txt");
        let rows = parse(path);
        assert!(!rows.is_empty(), "reference file missing");
        let mut checked = 0;
        let mut bad: Vec<(String, usize, String)> = Vec::new();
        let mut total: HashMap<(String, usize), usize> = HashMap::new();
        let mut cache: HashMap<u64, TerrainIdGenerator> = HashMap::new();
        for (seed, kind, n, x, y, w, h, expect) in &rows {
            let g = cache.entry(*seed).or_insert_with(|| TerrainIdGenerator::new(*seed, 1));
            *total.entry((kind.clone(), *n)).or_default() += 1;
            let idx = if kind == "VoronoiZoom" {
                g.voronoi
            } else if kind == "RiverMix" {
                g.river_mix
            } else if let Some(rest) = kind.strip_prefix("B:") {
                let (b, _) = match g.units[g.river_mix].kind {
                    Kind::RiverMix { biome, river } => (biome, river),
                    _ => unreachable!(),
                };
                assert_eq!(g.kind_name(g.chain(b)[*n]), rest);
                g.chain(b)[*n]
            } else {
                let (_, r) = match g.units[g.river_mix].kind {
                    Kind::RiverMix { biome, river } => (biome, river),
                    _ => unreachable!(),
                };
                assert_eq!(g.kind_name(g.chain(r)[*n]), &kind[2..]);
                g.chain(r)[*n]
            };
            let got = g.gen_unit(idx, *x, *y, *w, *h);
            checked += 1;
            if &got != expect {
                bad.push((kind.clone(), *n, format!("seed {seed:#x} {kind} #{n} ({x},{y},{w}x{h}): got {got:?} want {expect:?}")));
            }
        }
        let mut kinds: Vec<&(String, usize)> = total.keys().collect();
        kinds.sort();
        let summary: Vec<String> = kinds.iter().map(|k| {
            let nb = bad.iter().filter(|b| &b.0 == &k.0 && b.1 == k.1).count();
            format!("{}#{}:{}/{}", k.0, k.1, total[k] - nb, total[k])
        }).collect();
        let report = std::env::temp_dir().join("terrgen_bad.txt");
        std::fs::write(report, bad.iter().map(|b| b.2.clone()).collect::<Vec<_>>().join("\n")).ok();
        assert!(bad.is_empty(), "{} of {} mismatch\n{}\nfirst: {}", bad.len(), checked, summary.join(" "), bad[0].2);
    }

    #[test]
    fn matches_the_binary_at_the_origin() {
        let g = TerrainIdGenerator::new(0x1234, 1);
        assert_eq!(g.gen_ids(0, 0, 8, 8), vec![5; 64]);
    }
}
