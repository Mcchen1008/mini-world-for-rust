//! Terrain generation (`ChunkGenerator`, `Ecosystem*`, `LandformMod*`,
//! `TGenUnit*`, `ChunkGenNormal`).
//!
//! Everything is data driven from the game's own files, so generated maps use
//! the same materials as the original:
//!
//! * `csvdef/biomedef.csv` — heat/humidity target, height range, fill/top
//!   block, per-chunk decoration weights (`ChunkGrass224`, `ChunkTrees`, …)
//! * `csvdef/oredef.csv`   — ore veins: height range, odds, vein size, host rock
//! * `terrgen.xml`        — bedrock / lava / rock layers and their odds
//!
//! Noise fields (height, heat, humidity, caves) and tree positions are pure
//! functions of the world seed and the coordinates, so a chunk can be
//! generated in isolation, in any order, with a stable result.
//!
//! For normal (non-flat) maps the terrain itself comes from the original
//! engine's pipeline, ported bit-exact in [`crate::game::world::chunkgen`]
//! and [`crate::game::world::terrgen`]: the 地形码 picks the biome map
//! (`TerrainIdGenerator`), the Minecraft-1.7 height field
//! (`ChunkGenNormal::initialize_noise_field` → `noise_to_blocks`) and the
//! surface layers (`replace_ecosys_blocks`). Caves, ores and vegetation are
//! the port's own approximations layered on top.

use crate::game::def::DefManager;
use crate::game::world::chunk::{Chunk, CHUNK_SIZE, WORLD_HEIGHT};
use crate::game::world::chunkgen::{self, BiomeHeight, BiomeSurface, ChunkGenNormal};
use crate::game::world::terrgen::{TerrainIdGenerator, BIOME_NAMES};
use crate::game::world::World;
use crate::ogre::xml::XmlNode;
use crate::util::rng::{Perlin, RandomGenerator};
use std::collections::HashMap;
use std::rc::Rc;
use std::sync::Mutex;

pub const AIR: i32 = 0;
pub const BEDROCK: i32 = 1;
pub const STILL_WATER: i32 = 3;
pub const STILL_LAVA: i32 = 5;
pub const GRASS: i32 = 100;
pub const DIRT: i32 = 101;
pub const STONE: i32 = 104;
pub const SAND: i32 = 106;
pub const ICE: i32 = 123;
pub const SNOW_PANE: i32 = 115;
pub const LOG: i32 = 200;
pub const LEAVES: i32 = 218;

/// A decoration column of biomedef: `Chunk<Name><BlockId>`.
#[derive(Clone, Debug)]
pub struct Decoration {
    pub name: String,
    pub block: i32,
    /// Attempts per chunk = column value / 100 (a column is decorated with
    /// probability attempts / 256, so a chunk sees about `attempts` of them).
    pub attempts: f32,
    /// Grows in water instead of on the surface.
    pub in_water: bool,
}

#[derive(Clone, Debug)]
pub struct BiomeInfo {
    pub type_name: String,
    pub name: String,
    pub min_height: f32,
    pub max_height: f32,
    pub heat: f32,
    pub humid: f32,
    pub fill_block: i32,
    pub fill_depth: i32,
    pub top_block: i32,
    pub snow: bool,
    pub rain: bool,
    /// `ChunkTrees` weight (per 10 000 columns).
    pub trees: i32,
    pub decorations: Vec<Decoration>,
}

/// One `<layer mode="tile" miny= maxy= odds=>` of terrgen.xml.
#[derive(Clone, Debug)]
pub struct TerrainLayer {
    pub name: String,
    pub min_y: i32,
    pub max_y: i32,
    pub odds: f64,
    pub min_falloff: i32,
    pub max_falloff: i32,
}

/// terrgen.xml plus the block each layer name maps to.
#[derive(Clone, Debug, Default)]
pub struct TerrainLayers {
    pub layers: Vec<TerrainLayer>,
}

impl TerrainLayers {
    pub fn parse(xml: &XmlNode) -> TerrainLayers {
        let mut layers = Vec::new();
        // `XmlNode::parse` returns the document element itself (`<Layers>`)
        let root = if xml.name == "Layers" { Some(xml) } else { xml.first_child("Layers") };
        if let Some(root) = root {
            for l in &root.children {
                layers.push(TerrainLayer { name: l.name.clone(), min_y: l.attr_int("miny", 0), max_y: l.attr_int("maxy", 0), odds: l.attr_f64("odds", 0.0), min_falloff: l.attr_int("minfalloff", 0), max_falloff: l.attr_int("maxfalloff", 0) });
            }
        }
        TerrainLayers { layers }
    }

    /// Layer names of terrgen.xml → block ids (`oredef` rows are named in
    /// Chinese, so the ore ids of the stock table are listed here).
    fn block_for(&self, name: &str) -> i32 {
        match name.trim().to_ascii_lowercase().as_str() {
            "bedrock" => BEDROCK,
            "lava" => STILL_LAVA,
            "rock" => STONE,
            "diamond" => 404,
            "gold" => 400,
            "iron" => 401,
            "coal" => 402,
            "redstone" => 405,
            "crystal" | "bluestone" => 403,
            other => other.parse().unwrap_or(STONE),
        }
    }

    /// Layer block at `y` for a column roll in 0..1 (deepest matching layer wins).
    /// Layer block at `y` for a uniform column roll in 0..1. Every layer
    /// whose vertical range contains `y` replaces the current block with
    /// probability `odds`, tapered to zero over `minfalloff` / `maxfalloff`
    /// blocks above `miny` / below `maxy` (0 = no taper).
    pub fn block_at(&self, y: i32, roll: f64) -> i32 {
        let mut chosen = STONE;
        for l in &self.layers {
            if y < l.min_y || y > l.max_y {
                continue;
            }
            let taper = |dist: i32, falloff: i32| if falloff > 0 { (dist.max(0) as f64 / falloff as f64).min(1.0) } else { 1.0 };
            let p = l.odds * taper(y - l.min_y, l.min_falloff) * taper(l.max_y - y, l.max_falloff);
            if roll < p {
                chosen = self.block_for(&l.name);
            }
        }
        chosen
    }
}

#[derive(Clone, Debug)]
struct OreVein {
    pub id: i32,
    pub min_y: i32,
    pub max_y: i32,
    #[allow(dead_code)]
    pub odds: f64,
    pub max_num: i32,
    pub lode: i32,
    pub replace: i32,
}

/// The original engine's terrain pipeline for one world seed.
struct FaithfulGen {
    gen: ChunkGenNormal,
    tid: TerrainIdGenerator,
    /// `biomedef.csv` values indexed by canonical biome id
    height: Vec<Option<BiomeHeight>>,
    surface: Vec<Option<BiomeSurface>>,
    /// canonical biome id → row of [`ChunkGenerator::biomes`]
    info: Vec<Option<usize>>,
    /// ground level per column of the chunks generated so far
    heights: Mutex<HashMap<(i32, i32), Rc<[[i32; 16]; 16]>>>,
    /// noise-field-only ground levels of chunks that were not generated yet
    noise_heights: Mutex<HashMap<(i32, i32), Rc<[[i32; 16]; 16]>>>,
    /// `getGenEcosystems`-style biome map per chunk (`gen_ids_coarse(16cx, 16cz, 16, 16)`)
    maps: Mutex<HashMap<(i32, i32), Rc<Vec<i32>>>>,
}

impl Clone for FaithfulGen {
    fn clone(&self) -> Self {
        FaithfulGen {
            gen: self.gen.clone(),
            tid: self.tid.clone(),
            height: self.height.clone(),
            surface: self.surface.clone(),
            info: self.info.clone(),
            heights: Mutex::new(HashMap::new()),
            noise_heights: Mutex::new(HashMap::new()),
            maps: Mutex::new(HashMap::new()),
        }
    }
}

/// Voxel terrain generator (`ChunkGenNormal`; `flat` mode is `ChunkGenFlat`).
#[derive(Clone)]
pub struct ChunkGenerator {
    /// `randseed1` of `WorldCreateData`
    pub seed: u32,
    /// `randseed2` of `WorldCreateData`; the 64-bit terrain seed is
    /// `(seed << 16) ^ seed2`
    pub seed2: u32,
    pub map_id: i32,
    pub sea_level: i32,
    pub height_scale: f32,
    pub cave_threshold: f64,
    noise_height: Perlin,
    noise_detail: Perlin,
    noise_heat: Perlin,
    noise_humid: Perlin,
    noise_cave: Perlin,
    pub biomes: Vec<BiomeInfo>,
    pub terrain: TerrainLayers,
    ores: Vec<OreVein>,
    pub flat: bool,
    pub flat_level: i32,
    /// present for non-flat maps with a loaded `biomedef` table
    faithful: Option<FaithfulGen>,
}

impl ChunkGenerator {
    /// Build from the loaded definitions and `terrgen.xml`.
    pub fn from_defs(defs: &DefManager, seed: i32, terrgen_xml: &[u8]) -> ChunkGenerator {
        let seed_u = seed as u32;
        let terrain = XmlNode::parse(terrgen_xml).map(|x| TerrainLayers::parse(&x)).unwrap_or_default();
        let mut biomes = Vec::new();
        let mut by_name: HashMap<String, usize> = HashMap::new();
        let mut height = vec![None; BIOME_NAMES.len()];
        let mut surface = vec![None; BIOME_NAMES.len()];
        if let Some(t) = defs.table("biomedef") {
            // no ID column: rows are addressed by position; the "Times" row
            // holds the per-chunk attempt counts of each decoration type
            for row in 0..t.len() {
                if t.row_i32(row, "MapId") != 0 {
                    continue;
                }
                let mut decorations = Vec::new();
                for col in t.columns() {
                    let Some(rest) = col.strip_prefix("Chunk") else { continue };
                    if rest == "Trees" {
                        continue;
                    }
                    let digits = rest.len() - rest.trim_end_matches(|c: char| c.is_ascii_digit()).len();
                    let (name, blk) = rest.split_at(rest.len() - digits);
                    let block: i32 = blk.parse().unwrap_or(0);
                    let v = t.row_i32(row, col);
                    if v > 0 && block != 0 && digits > 0 {
                        let lower = name.to_ascii_lowercase();
                        decorations.push(Decoration {
                            name: name.to_string(),
                            block,
                            attempts: v as f32 / 100.0,
                            in_water: ["seaplant", "reeds", "duckweed", "waterlily", "corals"].iter().any(|k| lower.contains(k)),
                        });
                    }
                }
                let type_name = t.row_get(row, "TypeName").trim().to_string();
                if type_name.is_empty() || type_name == "Times" {
                    continue;
                }
                let id = BIOME_NAMES.iter().position(|n| *n == type_name);
                if let Some(id) = id {
                    by_name.insert(type_name.clone(), biomes.len());
                    height[id] = Some(BiomeHeight { min: t.row_f64(row, "MinHeight") as f32, max: t.row_f64(row, "MaxHeight") as f32 });
                    surface[id] = Some(BiomeSurface { heat: t.row_f64(row, "Heat") as f32, fill: t.row_i32(row, "FillBlock"), depth: t.row_i32(row, "FillDepth"), top: t.row_i32(row, "TopBlock") });
                }
                biomes.push(BiomeInfo {
                    type_name,
                    name: t.row_get(row, "Name").to_string(),
                    min_height: t.row_f64(row, "MinHeight") as f32,
                    max_height: t.row_f64(row, "MaxHeight") as f32,
                    heat: t.row_f64(row, "Heat") as f32,
                    humid: t.row_f64(row, "Humid") as f32,
                    fill_block: t.row_i32(row, "FillBlock"),
                    fill_depth: t.row_i32(row, "FillDepth"),
                    top_block: t.row_i32(row, "TopBlock"),
                    snow: t.row_bool(row, "EnableSnow"),
                    rain: t.row_bool(row, "EnableRain"),
                    trees: t.row_i32(row, "ChunkTrees").max(0),
                    decorations,
                });
            }
        }
        let mut ores = Vec::new();
        if let Some(t) = defs.table("oredef") {
            for id in t.ids() {
                if t.get_i32(id, "MapID") != 0 {
                    continue;
                }
                ores.push(OreVein {
                    id,
                    min_y: t.get_i32(id, "MinHeight"),
                    max_y: t.get_i32(id, "MaxHeight"),
                    odds: t.get_f64(id, "Odds"),
                    max_num: t.get_i32(id, "MaxNum"),
                    lode: t.get_i32(id, "Lode"),
                    replace: t.get_i32(id, "ReplaceBlock"),
                });
            }
        }
        let mut g = ChunkGenerator {
            seed: seed_u,
            seed2: 0,
            map_id: 0,
            sea_level: crate::game::world::SEA_LEVEL,
            height_scale: 1.0,
            cave_threshold: 0.58,
            noise_height: Perlin::from_seed(seed_u ^ 0x1111_1111),
            noise_detail: Perlin::from_seed(seed_u ^ 0x2222_2222),
            noise_heat: Perlin::from_seed(seed_u ^ 0x3333_3333),
            noise_humid: Perlin::from_seed(seed_u ^ 0x4444_4444),
            noise_cave: Perlin::from_seed(seed_u ^ 0x5555_5555),
            biomes,
            terrain,
            ores,
            flat: false,
            flat_level: 0,
            faithful: None,
        };
        let mut info = vec![None; BIOME_NAMES.len()];
        for (id, name) in BIOME_NAMES.iter().enumerate() {
            info[id] = by_name.get(*name).copied();
        }
        g.faithful = Some(FaithfulGen {
            gen: ChunkGenNormal::new(seed_u, 0),
            tid: TerrainIdGenerator::new((((seed_u as u64) << 16) ^ 0) & 0xFFFF_FFFF_FFFF_FFFF, 1),
            height,
            surface,
            info,
            heights: Mutex::new(HashMap::new()),
            noise_heights: Mutex::new(HashMap::new()),
            maps: Mutex::new(HashMap::new()),
        });
        g
    }

    /// Sets the two `WorldCreateData` seeds and rebuilds the original
    /// engine's generators for them (`seed64 = (seed1 << 16) ^ seed2`).
    pub fn with_seeds(mut self, seed: u32, seed2: u32) -> ChunkGenerator {
        self.seed = seed;
        self.seed2 = seed2;
        self.noise_height = Perlin::from_seed(seed ^ 0x1111_1111);
        self.noise_detail = Perlin::from_seed(seed ^ 0x2222_2222);
        self.noise_heat = Perlin::from_seed(seed ^ 0x3333_3333);
        self.noise_humid = Perlin::from_seed(seed ^ 0x4444_4444);
        self.noise_cave = Perlin::from_seed(seed ^ 0x5555_5555);
        if let Some(f) = &mut self.faithful {
            let seed64 = ((seed as u64) << 16) ^ seed2 as u64;
            f.gen = ChunkGenNormal::new(seed, seed2);
            f.tid = TerrainIdGenerator::new(seed64 & 0xFFFF_FFFF_FFFF_FFFF, 1);
            f.heights.get_mut().unwrap().clear();
            f.noise_heights.get_mut().unwrap().clear();
            f.maps.get_mut().unwrap().clear();
        }
        self
    }

    /// The 64-bit terrain seed the original derives from the two seeds.
    pub fn terrain_seed64(&self) -> u64 {
        (((self.seed as u64) << 16) ^ self.seed2 as u64) & 0xFFFF_FFFF_FFFF_FFFF
    }

    /// `ChunkGenFlat`: a level platform of stone under grass at `level`.
    pub fn flat(seed: i32, level: i32) -> ChunkGenerator {
        let mut g = ChunkGenerator::from_defs(&DefManager::new(), seed, &[]);
        g.flat = true;
        g.faithful = None;
        g.flat_level = level.clamp(2, WORLD_HEIGHT - 20);
        g
    }

    /// Default generator for a map id (`MAPID_GROUND`, `MAPID_EARTHCORE`, …).
    pub fn for_map_id(defs: &DefManager, map_id: i32, seed: i32, terrgen_xml: &[u8]) -> ChunkGenerator {
        ChunkGenerator::for_map_id2(defs, map_id, seed, 0, terrgen_xml)
    }

    /// [`Self::for_map_id`] with the second `WorldCreateData` seed; maps
    /// without a `biomedef` table keep the simple generator.
    pub fn for_map_id2(defs: &DefManager, map_id: i32, seed: i32, seed2: i32, terrgen_xml: &[u8]) -> ChunkGenerator {
        let mut g = ChunkGenerator::from_defs(defs, seed, terrgen_xml).with_seeds(seed as u32, seed2 as u32);
        g.map_id = map_id;
        g
    }

    pub fn biome_count(&self) -> usize {
        self.biomes.len()
    }
    pub fn biome(&self, type_name: &str) -> Option<&BiomeInfo> {
        self.biomes.iter().find(|b| b.type_name == type_name)
    }
    pub fn ore_count(&self) -> usize {
        self.ores.len()
    }

    /// Heat / humidity (0..100) at a world position: the biome's targets
    /// (the faithful biome map when available, the climate-noise match otherwise).
    pub fn climate(&self, x: i32, z: i32) -> (f32, f32) {
        if !self.flat {
            if let Some(b) = self.biome_info_at(x, z) {
                return (b.heat.clamp(0.0, 100.0), b.humid.clamp(0.0, 100.0));
            }
        }
        let s = 0.0035;
        let heat = 50.0 + 45.0 * self.noise_heat.octaves2(x as f64 * s, z as f64 * s, 3, 0.5) as f32;
        let humid = 50.0 + 45.0 * self.noise_humid.octaves2(x as f64 * s + 91.7, z as f64 * s - 13.2, 3, 0.5) as f32;
        (heat.clamp(0.0, 100.0), humid.clamp(0.0, 100.0))
    }

    /// Nearest biome by heat/humidity (the simple generator's climate model).
    pub fn biome_at(&self, x: i32, z: i32) -> &BiomeInfo {
        let (heat, humid) = self.climate(x, z);
        self.biomes
            .iter()
            .min_by(|a, b| {
                let da = (a.heat - heat).powi(2) + (a.humid - humid).powi(2);
                let db = (b.heat - heat).powi(2) + (b.humid - humid).powi(2);
                da.partial_cmp(&db).unwrap_or(std::cmp::Ordering::Equal)
            })
            .unwrap_or(&PLAINS_FALLBACK)
    }

    /// The original's biome map of a chunk (`getGenEcosystems(16cx, 16cz, 16, 16)`:
    /// the RiverMix-resolution map, row-major `z * 16 + x`), cached per chunk.
    pub fn biome_map(&self, cx: i32, cz: i32) -> Option<Rc<Vec<i32>>> {
        let f = self.faithful.as_ref()?;
        let mut cache = f.maps.lock().unwrap();
        Some(cache.entry((cx, cz)).or_insert_with(|| Rc::new(f.tid.gen_ids_coarse(cx * 16, cz * 16, 16, 16))).clone())
    }

    /// Canonical biome id of a column, from the original's biome map.
    pub fn biome_id_at(&self, x: i32, z: i32) -> Option<i32> {
        let map = self.biome_map(x >> 4, z >> 4)?;
        map.get(((z & 15) * 16 + (x & 15)) as usize).copied()
    }

    fn biome_info_at(&self, x: i32, z: i32) -> Option<&BiomeInfo> {
        let id = self.biome_id_at(x, z)?;
        let f = self.faithful.as_ref()?;
        self.biomes.get(f.info.get(id as usize).copied().flatten()?)
    }

    /// The biome info of a canonical biome id.
    pub fn biome_by_id(&self, id: i32) -> Option<&BiomeInfo> {
        let f = self.faithful.as_ref()?;
        self.biomes.get(f.info.get(id as usize).copied().flatten()?)
    }

    /// Terrain height of a column before water is applied.
    pub fn height_at(&self, x: i32, z: i32) -> i32 {
        if self.flat {
            return self.flat_level;
        }
        if self.faithful.is_some() {
            let (cx, cz) = (x >> 4, z >> 4);
            if let Some(h) = self.faithful.as_ref().unwrap().heights.lock().unwrap().get(&(cx, cz)) {
                return h[(x & 15) as usize][(z & 15) as usize];
            }
            // not generated yet: the stone/water surface of the noise field
            // (the surface pass only changes it by the erosion roll)
            let f = self.faithful.as_ref().unwrap();
            let mut cache = f.noise_heights.lock().unwrap();
            let h = cache.entry((cx, cz)).or_insert_with(|| Rc::new(self.faithful_heights(f, cx, cz))).clone();
            return h[(x & 15) as usize][(z & 15) as usize];
        }
        let biome = self.biome_at(x, z);
        let t = 0.5 + 0.5 * self.noise_height.octaves2(x as f64 * 0.006, z as f64 * 0.006, 4, 0.5) as f32;
        let detail = self.noise_detail.octaves2(x as f64 * 0.03, z as f64 * 0.03, 3, 0.5) as f32;
        let span = (biome.min_height + (biome.max_height - biome.min_height) * t) * self.height_scale;
        (self.sea_level as f32 + span * 18.0 + detail * 2.5).round() as i32
    }

    /// A column near `(x, z)` whose ground is above sea level (spiral search
    /// over `radius` chunks); `None` when everything around is water.
    pub fn find_land_column(&self, x: i32, z: i32, radius: i32) -> Option<(i32, i32)> {
        let (cx0, cz0) = (x >> 4, z >> 4);
        let mut r = 0;
        while r <= radius {
            for cx in cx0 - r..=cx0 + r {
                for cz in cz0 - r..=cz0 + r {
                    if cx.abs_diff(cx0) != r as u32 && cz.abs_diff(cz0) != r as u32 {
                        continue;
                    }
                    for (lx, lz) in [(8, 8), (4, 4), (12, 12), (4, 12), (12, 4), (0, 8), (8, 0), (15, 8), (8, 15)] {
                        let (wx, wz) = (cx * 16 + lx, cz * 16 + lz);
                        let h = self.height_at(wx, wz);
                        if h > self.sea_level && h < WORLD_HEIGHT - 24 {
                            return Some((wx, wz));
                        }
                    }
                }
            }
            r += 1;
        }
        None
    }

    /// Ground level (highest solid block) of every column of a chunk from the
    /// original's noise field, without the surface pass.
    fn faithful_heights(&self, f: &FaithfulGen, cx: i32, cz: i32) -> [[i32; 16]; 16] {
        let grid = f.tid.gen_ids_coarse(cx * 4 - 2, cz * 4 - 2, 9, 9);
        let h9: Vec<Option<BiomeHeight>> = grid.iter().map(|id| f.height.get(*id as usize).copied().flatten()).collect();
        let blocks = f.gen.generate_terrain(&|i| h9[i], 81, cx, cz);
        ground_levels(&blocks)
    }

    /// Tree presence per column: a pure function of (x, z, seed, biome).
    pub fn tree_at(&self, x: i32, z: i32) -> bool {
        let biome = self.biome_info_at(x, z).unwrap_or_else(|| self.biome_at(x, z));
        if biome.trees <= 0 {
            return false;
        }
        hash01(x, z, self.seed ^ 0x7A11) < (biome.trees as f64 / 10_000.0) * 9.0
    }

    /// Hash of a coordinate pair → 0..1.
    fn column_rng(&self, x: i32, z: i32, salt: u32) -> RandomGenerator {
        RandomGenerator::from_seed((x as u32).wrapping_mul(0x9E37_79B9) ^ (z as u32).wrapping_mul(0x85EB_CA6B) ^ self.seed.rotate_left(5) ^ salt)
    }

    /// Generate one chunk: terrain, caves, ores, vegetation.
    pub fn generate(&self, cx: i32, cz: i32, _defs: &DefManager) -> Chunk {
        if let (false, Some(f)) = (self.flat, &self.faithful) {
            return self.generate_faithful(f, cx, cz);
        }
        let mut chunk = Chunk::new(cx, cz);
        let mut heights = [[0i32; 16]; 16];
        for z in 0..CHUNK_SIZE {
            for x in 0..CHUNK_SIZE {
                let (wx, wz) = (cx * CHUNK_SIZE + x, cz * CHUNK_SIZE + z);
                let biome = self.biome_at(wx, wz);
                let mut rng = self.column_rng(wx, wz, 1);
                let h = self.height_at(wx, wz).clamp(4, WORLD_HEIGHT - 20);
                heights[x as usize][z as usize] = h;
                chunk.set_biome(x as usize, z as usize, &biome.type_name);
                // a flat platform is dry stone regardless of the sea level
                let underwater = h < self.sea_level && !self.flat;
                for y in 0..=h {
                    let depth = h - y;
                    let id = if y == 0 {
                        BEDROCK
                    } else if self.flat {
                        STONE
                    } else if depth <= biome.fill_depth.min(3) {
                        if underwater || h <= self.sea_level + 1 {
                            SAND
                        } else if depth == 0 {
                            biome.top_block
                        } else {
                            biome.fill_block
                        }
                    } else {
                        self.terrain.block_at(y, rng.next_f64())
                    };
                    chunk.set_id(x as usize, y as usize, z as usize, id as u16);
                }
                if underwater {
                    for y in h + 1..=self.sea_level {
                        chunk.set_id(x as usize, y as usize, z as usize, STILL_WATER as u16);
                    }
                    if biome.snow {
                        chunk.set_id(x as usize, self.sea_level as usize, z as usize, ICE as u16);
                    }
                } else if biome.snow && h > self.sea_level + 8 && hash01(wx, wz, self.seed ^ 0x5EED) < 0.6 {
                    chunk.set_id(x as usize, (h + 1) as usize, z as usize, SNOW_PANE as u16);
                }
            }
        }
        self.carve_caves(&mut chunk, cx, cz, &heights);
        self.place_ores(&mut chunk, cx, cz);
        self.decorate(&mut chunk, &heights, cx, cz);
        chunk.generated = true;
        chunk.dirty = false;
        chunk
    }

    /// The original engine's terrain for a chunk: biome maps from the
    /// 地形码, height field, surface layers; then the port's caves, ores and
    /// vegetation on top.
    fn generate_faithful(&self, f: &FaithfulGen, cx: i32, cz: i32) -> Chunk {
        let mut chunk = Chunk::new(cx, cz);
        // the 5x5 biome blur grid of the height field and the chunk's biome map
        let grid = f.tid.gen_ids_coarse(cx * 4 - 2, cz * 4 - 2, 9, 9);
        let h9: Vec<Option<BiomeHeight>> = grid.iter().map(|id| f.height.get(*id as usize).copied().flatten()).collect();
        let map = f.tid.gen_ids_coarse(cx * 16, cz * 16, 16, 16);
        let ecos: Vec<Option<BiomeSurface>> = map.iter().map(|id| f.surface.get(*id as usize).copied().flatten()).collect();
        f.maps.lock().unwrap().insert((cx, cz), Rc::new(map.clone()));
        let mut blocks = f.gen.generate_terrain(&|i| h9[i], 81, cx, cz);
        f.gen.replace_ecosys_blocks(&mut blocks, &ecos, cx, cz);
        for y in 0..128usize {
            for z in 0..16usize {
                for x in 0..16usize {
                    let id = blocks[(y * 16 + z) * 16 + x];
                    if id != 0 {
                        chunk.set_id(x, y, z, id);
                    }
                }
            }
        }
        let heights = ground_levels(&blocks);
        for x in 0..16usize {
            for z in 0..16usize {
                if let Some(name) = usize::try_from(map[z * 16 + x]).ok().and_then(|id| BIOME_NAMES.get(id)) {
                    if self.biome(name).is_some() {
                        chunk.set_biome(x, z, name);
                    }
                }
            }
        }
        f.heights.lock().unwrap().insert((cx, cz), Rc::new(heights));
        self.carve_caves(&mut chunk, cx, cz, &heights);
        self.place_ores(&mut chunk, cx, cz);
        self.decorate(&mut chunk, &heights, cx, cz);
        chunk.generated = true;
        chunk.dirty = false;
        chunk
    }

    /// Caves: cells where 3D noise exceeds the threshold become air, kept
    /// four blocks below the surface so the ground does not collapse.
    fn carve_caves(&self, chunk: &mut Chunk, cx: i32, cz: i32, heights: &[[i32; 16]; 16]) {
        if self.flat {
            return;
        }
        for z in 0..CHUNK_SIZE {
            for x in 0..CHUNK_SIZE {
                let (wx, wz) = (cx * CHUNK_SIZE + x, cz * CHUNK_SIZE + z);
                let h = heights[x as usize][z as usize];
                for y in 6..(h - 4).max(6) {
                    let n = self.noise_cave.noise3(wx as f64 * 0.045, y as f64 * 0.09, wz as f64 * 0.045);
                    if n > self.cave_threshold {
                        chunk.set_id(x as usize, y as usize, z as usize, AIR as u16);
                    }
                }
            }
        }
    }

    fn place_ores(&self, chunk: &mut Chunk, cx: i32, cz: i32) {
        if self.flat {
            return;
        }
        let mut rng = self.column_rng(cx, cz, 0x0E5);
        for ore in &self.ores {
            for _ in 0..ore.lode.max(0) {
                let (x, z) = (rng.below(16) as usize, rng.below(16) as usize);
                let y = if ore.max_y <= ore.min_y { ore.min_y } else { ore.min_y + rng.below((ore.max_y - ore.min_y + 1) as u32) as i32 };
                let mut px = x;
                let mut py = y.clamp(1, WORLD_HEIGHT - 1) as usize;
                let mut pz = z;
                let mut size = rng.below(ore.max_num.max(1) as u32) as i32 + 1;
                while size > 0 {
                    if chunk.get(px, py, pz) as i32 == ore.replace {
                        chunk.set_id(px, py, pz, ore.id as u16);
                    }
                    match rng.below(6) {
                        0 => px = (px + 1) % 16,
                        1 => px = (px + 15) % 16,
                        2 => pz = (pz + 1) % 16,
                        3 => pz = (pz + 15) % 16,
                        4 => py = (py + 1).min(WORLD_HEIGHT as usize - 1),
                        _ => py = py.saturating_sub(1),
                    }
                    size -= 1;
                }
            }
        }
    }

    fn decorate(&self, chunk: &mut Chunk, heights: &[[i32; 16]; 16], cx: i32, cz: i32) {
        if self.flat {
            return;
        }
        // vegetation: each column rolls once per decoration of its biome,
        // with probability attempts/256 so the per-chunk count is as configured
        for z in 0..CHUNK_SIZE {
            for x in 0..CHUNK_SIZE {
                let (wx, wz) = (cx * CHUNK_SIZE + x, cz * CHUNK_SIZE + z);
                let biome = self.biome_info_at(wx, wz).unwrap_or_else(|| self.biome_at(wx, wz));
                let h = heights[x as usize][z as usize];
                for d in &biome.decorations {
                    if d.attempts <= 0.0 || hash01(wx, wz, self.seed ^ 0xD3C0 ^ (d.block as u32)) >= d.attempts as f64 / 256.0 {
                        continue;
                    }
                    if d.in_water {
                        if h < self.sea_level && chunk.get(x as usize, self.sea_level as usize, z as usize) as i32 == STILL_WATER {
                            chunk.set_id(x as usize, self.sea_level as usize, z as usize, d.block as u16);
                        }
                    } else if h > self.sea_level && h + 1 < WORLD_HEIGHT {
                        let top = chunk.get(x as usize, h as usize, z as usize) as i32;
                        if top == biome.top_block && chunk.get(x as usize, (h + 1) as usize, z as usize) == 0 {
                            chunk.set_id(x as usize, (h + 1) as usize, z as usize, d.block as u16);
                        }
                    }
                }
            }
        }
        // trees: every tree whose canopy overlaps this chunk (radius 2). The
        // random stream is consumed identically in every chunk, so a tree
        // growing across a border looks the same on both sides.
        let x0 = cx * CHUNK_SIZE - 2;
        let z0 = cz * CHUNK_SIZE - 2;
        for wx in x0..x0 + CHUNK_SIZE + 4 {
            for wz in z0..z0 + CHUNK_SIZE + 4 {
                if !self.tree_at(wx, wz) {
                    continue;
                }
                let h = self.height_at(wx, wz).clamp(4, WORLD_HEIGHT - 20);
                if h <= self.sea_level || h + 9 >= WORLD_HEIGHT {
                    continue;
                }
                let mut trng = self.column_rng(wx, wz, 0x7EE);
                let height = 4 + trng.below(3) as i32;
                let (lx, lz) = (wx - cx * CHUNK_SIZE, wz - cz * CHUNK_SIZE);
                for dy in -2..=0 {
                    let r: i32 = if dy >= 0 { 1 } else { 2 };
                    for dx in -r..=r {
                        for dz in -r..=r {
                            if r > 0 && dx.abs() == r && dz.abs() == r && trng.chance(0.5) {
                                continue;
                            }
                            let (tx, ty, tz) = (lx + dx, h + 1 + height + dy, lz + dz);
                            if (0..16).contains(&tx) && (0..16).contains(&tz) && ty < WORLD_HEIGHT && chunk.get(tx as usize, ty as usize, tz as usize) == 0 {
                                chunk.set_id(tx as usize, ty as usize, tz as usize, LEAVES as u16);
                            }
                        }
                    }
                }
                if (0..16).contains(&lx) && (0..16).contains(&lz) {
                    for yy in h + 1..h + 1 + height {
                        chunk.set_id(lx as usize, yy as usize, lz as usize, LOG as u16);
                    }
                }
            }
        }
    }

    /// Grow a tree at `(x, y, z)` in a loaded world (`placeTree`, fertilizing).
    pub fn place_tree(&self, world: &mut World, x: i32, y: i32, z: i32, defs: &DefManager, rng: &mut RandomGenerator) {
        let height = 4 + rng.below(3) as i32;
        for yy in y..(y + height).min(WORLD_HEIGHT) {
            world.set_block_all(x, yy, z, LOG, 0, defs);
        }
        for dy in -2..height {
            let r: i32 = if dy >= 0 { 1 } else { 2 };
            for dx in -r..=r {
                for dz in -r..=r {
                    if r > 0 && dx.abs() == r && dz.abs() == r && rng.chance(0.5) {
                        continue;
                    }
                    let (tx, ty, tz) = (x + dx, y + height + dy, z + dz);
                    if ty < WORLD_HEIGHT && world.get_block_id(tx, ty, tz, defs) == 0 {
                        world.set_block_all(tx, ty, tz, LEAVES, 0, defs);
                    }
                }
            }
        }
        if y + height < WORLD_HEIGHT {
            world.set_block_all(x, y + height, z, LEAVES, 0, defs);
        }
    }
}

/// Ground level of every column of a y-major block array
/// (`blocks[(y * 16 + z) * 16 + x]`): the highest block that is neither air
/// nor water (or ice), −1 for an empty column.
fn ground_levels(blocks: &[u16]) -> [[i32; 16]; 16] {
    let mut heights = [[-1i32; 16]; 16];
    for y in 0..128usize {
        for z in 0..16usize {
            for x in 0..16usize {
                let id = blocks[(y * 16 + z) * 16 + x];
                if id != 0 && id != chunkgen::WATER && id != chunkgen::ICE {
                    heights[x][z] = y as i32;
                }
            }
        }
    }
    heights
}

/// Coordinate hash → 0..1 (used for tree and snow placement).
fn hash01(x: i32, z: i32, seed: u32) -> f64 {
    let mut h = (x as u32).wrapping_mul(0x27D4_EB2D) ^ (z as u32).wrapping_mul(0x1656_6B26) ^ seed;
    h ^= h >> 15;
    h = h.wrapping_mul(0x2C1B_3C6D);
    h ^= h >> 12;
    (h as f64) / (u32::MAX as f64)
}

static PLAINS_FALLBACK: BiomeInfo = BiomeInfo {
    type_name: String::new(),
    name: String::new(),
    min_height: -0.3,
    max_height: 0.6,
    heat: 65.0,
    humid: 40.0,
    fill_block: DIRT,
    fill_depth: 3,
    top_block: GRASS,
    snow: false,
    rain: true,
    trees: 0,
    decorations: Vec::new(),
};

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::world::WorldDesc;

    fn setup() -> (DefManager, Vec<u8>) {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let mut fs = crate::ogre::filesystem::FileSystem::new(root, std::env::temp_dir().join("mw-gen-data"));
        let mut d = DefManager::new();
        d.load_all(&mut fs);
        let terr = fs.read_bytes("terrgen.xml").unwrap_or_default();
        (d, terr)
    }

    #[test]
    fn deterministic_generation() {
        let (d, terr) = setup();
        if d.num("biomedef") == 0 {
            return;
        }
        let g = ChunkGenerator::from_defs(&d, 7, &terr);
        assert!(g.biome_count() >= 20, "biomes {}", g.biome_count());
        assert!(g.biome("FOREST").is_some());
        assert_eq!(g.terrain.layers.len(), 8, "terrgen.xml layers");
        let a = g.generate(3, -2, &d);
        let b = g.generate(3, -2, &d);
        assert_eq!(a.ids, b.ids, "same seed → same chunk");
        let c = ChunkGenerator::from_defs(&d, 8, &terr).generate(3, -2, &d);
        assert_ne!(a.ids, c.ids);
        assert!(a.generated && !a.dirty);
        let forest = g.biome("FOREST").unwrap();
        assert!(forest.trees > 0);
        assert!(forest.decorations.iter().any(|x| x.block == 224));
        assert!(g.ore_count() >= 10, "ground-map ores {}", g.ore_count());
        assert!(g.ores.iter().any(|o| o.id == 404), "diamond ore present");
        assert_eq!(g.height_at(0, 0), g.height_at(0, 0));
        assert_eq!(g.tree_at(10, 10), g.tree_at(10, 10));
    }

    #[test]
    fn column_structure() {
        let (d, terr) = setup();
        if d.num("biomedef") == 0 {
            return;
        }
        let g = ChunkGenerator::from_defs(&d, 20130511, &terr);
        // find a land column of the original's terrain (the seed decides where the water is)
        let mut found = None;
        'outer: for cx in -12..12 {
            for cz in -12..12 {
                let ch = g.generate(cx, cz, &d);
                for x in 0..16usize {
                    for z in 0..16usize {
                        let v = ch.height_at(x, z);
                        if v > 2 && d.block_or_air(ch.get(x, v as usize, z) as i32).move_collide == 1 {
                            found = Some((ch, x, z, v));
                            break 'outer;
                        }
                    }
                }
            }
        }
        let (ch, x, z, h) = found.expect("no land column near the origin");
        assert!(h < WORLD_HEIGHT);
        assert_eq!(ch.get(x, 0, z), BEDROCK as u16);
        let top = ch.get(x, h as usize, z);
        assert_eq!(d.block_or_air(top as i32).move_collide, 1, "surface is solid: block {}", top);
        assert!(ch.count_non_air() > 3000);
        assert!(!ch.biome(x, z).is_empty());
        let (heat, humid) = g.climate(0, 0);
        assert!((0.0..=100.0).contains(&heat) && (0.0..=100.0).contains(&humid));
        assert!(!g.biome_at(1200, -340).type_name.is_empty());
        assert!(g.biome("NOPE").is_none());
        assert_eq!(g.terrain.block_at(0, 0.0), BEDROCK);
        assert_eq!(g.terrain.block_at(1, 0.5), BEDROCK, "bedrock fills y 0..1");
        assert_eq!(g.terrain.block_at(1, 0.9995), STONE, "roll beyond bedrock's odds");
        assert_eq!(g.terrain.block_at(4, 0.5), STILL_LAVA);
        assert_eq!(g.terrain.block_at(200, 0.5), STONE);
        assert_eq!(g.terrain.block_at(10, 0.0), 405, "ore layers map to their ore blocks");
    }

    #[test]
    fn trees_cross_chunk_borders_consistently() {
        let (d, terr) = setup();
        if d.num("biomedef") == 0 {
            return;
        }
        // a seed with a tree on land next to the chunk border
        let mut g = None;
        for seed in 1..40 {
            let cand = ChunkGenerator::from_defs(&d, seed, &terr);
            let ok = (0..16).any(|wz| {
                let (a, b) = (cand.tree_at(15, wz) && cand.height_at(15, wz) > cand.sea_level, cand.tree_at(16, wz) && cand.height_at(16, wz) > cand.sea_level);
                a || b
            });
            if ok {
                g = Some(cand);
                break;
            }
        }
        let g = g.expect("no seed with a border tree");
        let a = g.generate(0, 0, &d);
        let b = g.generate(1, 0, &d);
        // a tree rooted at x = 15 has leaves at x = 16 (chunk 1, x = 0) and
        // a tree rooted at x = 16 has leaves at x = 15 (chunk 0, x = 15)
        let mut checked = 0;
        for wz in 0..16 {
            if g.tree_at(15, wz) && g.height_at(15, wz) > g.sea_level {
                let h = g.height_at(15, wz).clamp(4, WORLD_HEIGHT - 20);
                let height = 4 + g.column_rng(15, wz, 0x7EE).below(3) as i32;
                for yy in h + 1..h + 1 + height {
                    assert_eq!(a.get(15, yy as usize, wz as usize), LOG as u16, "trunk at x=15 y={} z={}", yy, wz);
                }
                let v = b.get(0, (h + 1 + height) as usize, wz as usize);
                assert!(v == LEAVES as u16 || v == LOG as u16, "leaf across border: {}", v);
                checked += 1;
            }
            if g.tree_at(16, wz) && g.height_at(16, wz) > g.sea_level {
                let h = g.height_at(16, wz).clamp(4, WORLD_HEIGHT - 20);
                let height = 4 + g.column_rng(16, wz, 0x7EE).below(3) as i32;
                for yy in h + 1..h + 1 + height {
                    assert_eq!(b.get(0, yy as usize, wz as usize), LOG as u16);
                }
                let v = a.get(15, (h + 1 + height) as usize, wz as usize);
                assert!(v == LEAVES as u16 || v == LOG as u16, "leaf across border: {}", v);
                checked += 1;
            }
        }
        assert!(checked > 0, "no tree near the border in this seed; adjust the seed");
        let flat = ChunkGenerator::flat(1, 20);
        let fc = flat.generate(0, 0, &d);
        assert_eq!(fc.height_at(3, 3), 20);
        assert_eq!(fc.get(3, 20, 3), STONE as u16);
        let mut w = World::new(WorldDesc::default(), ChunkGenerator::from_defs(&d, 5, &terr));
        let mut rng = RandomGenerator::from_seed(3);
        let base = 80;
        g.place_tree(&mut w, 2, base, 2, &d, &mut rng);
        assert_eq!(w.get_block_id(2, base + 1, 2, &d), LOG);
        assert_eq!(w.get_block_id(2, base + 4, 2, &d), LEAVES);
    }
}


