//! World: chunk storage, block access, time, game rules and persistence.
//!
//! Original classes: `World`, `Chunk`, `ChunkGenerator`, `WorldManager`,
//! `WorldContainerMgr`, `BlockTickMgr`. Coordinates follow the game:
//!
//! * blocks are addressed by integer `x, y, z` (y up), one block = 100 units
//! * chunks are 16×256×16 blocks (`SECTION:%d/%d` in the debug overlay)
//! * ids are `blockdef.csv` IDs; `data` is the block's 16-bit state
//!   (rotation, inventory id, …)
//!
//! Terrain generation is data driven from `csvdef/biomedef.csv`,
//! `csvdef/oredef.csv` and `terrgen.xml` (see [`worldgen`]); voxel collision
//! replaces PhysX for block interaction (see [`physics`]).

pub mod chunk;
pub mod circuit;
pub mod chunkgen;
pub mod fb;
pub mod lzma;
pub mod noise;
pub mod physics;
pub mod savefmt;
pub mod terrgen;
pub mod worldgen;

use std::collections::HashMap;

use crate::game::def::DefManager;
use crate::ogre::filesystem::FileSystem;
use crate::ogre::math::IVec3;
use crate::util::rng::RandomGenerator;

pub use chunk::{CHUNK_SIZE, Chunk, WORLD_HEIGHT};
pub use savefmt::{ChunkRecord, RegionFile};
pub use physics::{sweep_aabb, MoveResult, RayHit};
pub use terrgen::TerrainIdGenerator;
pub use worldgen::{ChunkGenerator, BiomeInfo, TerrainLayers};

pub const SEA_LEVEL: i32 = 62;
/// One in-game day in ticks at 20 ticks per second (20 real minutes).
pub const DAY_TICKS: i64 = 24_000;
pub const TICKS_PER_SECOND: f64 = 20.0;

/// Game modes as exposed by `World::isCreativeMode()` etc.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum GameMode {
    #[default]
    Survive,
    Creative,
    God,
    Free,
    /// "开发者模式": the map maker / plugin editor.
    GameMaker,
    Extremity,
}

impl GameMode {
    /// `changeGameMode` codes: 0 survive, 1 creative, 2 god, 3 free,
    /// 4 game maker, 5 extremity.
    pub fn from_code(code: i32) -> Option<GameMode> {
        Some(match code {
            0 => GameMode::Survive,
            1 => GameMode::Creative,
            2 => GameMode::God,
            3 => GameMode::Free,
            4 => GameMode::GameMaker,
            5 => GameMode::Extremity,
            _ => return None,
        })
    }
    pub fn code(self) -> i32 {
        match self {
            GameMode::Survive => 0,
            GameMode::Creative => 1,
            GameMode::God => 2,
            GameMode::Free => 3,
            GameMode::GameMaker => 4,
            GameMode::Extremity => 5,
        }
    }
    pub fn is_creative(self) -> bool {
        matches!(self, GameMode::Creative | GameMode::God | GameMode::GameMaker)
    }
}

/// Save-file header written by [`World::save_region`].
pub const REGION_MAGIC: &[u8; 4] = b"MWR1";
/// Chunks per edge of a region file (`ChunkRegionFile`).
pub const REGION: i32 = 32;

fn now_timestamp() -> u32 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as u32).unwrap_or(0)
}

#[derive(Clone, Debug, Default)]
pub struct WorldDesc {
    pub owid: i64,
    pub name: String,
    pub map_id: i32,
    /// `randseed1` of `WorldCreateData`
    pub seed: i32,
    /// `randseed2` of `WorldCreateData`; the terrain seed the original engine
    /// uses is `((seed << 16) ^ seed2)` — see `terrgen::terrain_code_seeds`
    pub seed2: i32,
    pub seed_str: String,
    pub game_mode: GameMode,
    pub creator: String,
    /// `createtime` of the original's world descriptor: the seed of the
    /// region-file key (`WorldDesc+0x24`).
    pub create_time: u32,
}

/// `World` — one loaded map (Lua globals `CurWorld` / `world`).
pub struct World {
    pub desc: WorldDesc,
    pub chunks: HashMap<(i32, i32), Chunk>,
    pub generator: ChunkGenerator,
    pub time_ticks: i64,
    pub rules: HashMap<i32, i32>,
    /// Time never advances while set.
    pub time_locked: bool,
    pub range_xz: i32,
    pub ocean_id: i64,
    pub weather: i32,
    pub last_player_pos: IVec3,
    /// Container blocks (chests, furnaces …) keyed by block position.
    pub containers: HashMap<IVec3, crate::game::item::Container>,
    /// Circuit blocks: scheduled ticks, neighbour notifications (`circuit`).
    pub circuit: circuit::Circuit,
    /// Blocks changed since the last circuit flush (`circuit::Circuit::block_changed`).
    pub circuit_dirty: Vec<IVec3>,
    dirty_chunks: Vec<(i32, i32)>,
    pub block_changes: u64,
    pub seed_rand: RandomGenerator,
}

impl World {
    pub fn new(desc: WorldDesc, generator: ChunkGenerator) -> World {
        let seed = if desc.seed != 0 || desc.seed2 != 0 { desc.seed ^ desc.seed2 } else { 20130511 };
        World {
            desc,
            chunks: HashMap::new(),
            generator,
            time_ticks: DAY_TICKS / 4,
            rules: HashMap::new(),
            time_locked: false,
            range_xz: 512,
            ocean_id: 0,
            weather: 0,
            last_player_pos: IVec3::new(0, 70, 0),
            containers: HashMap::new(),
            circuit: circuit::Circuit::new(),
            circuit_dirty: Vec::new(),
            dirty_chunks: Vec::new(),
            block_changes: 0,
            seed_rand: RandomGenerator::from_seed(seed as u32),
        }
    }

    pub fn game_mode(&self) -> GameMode {
        self.desc.game_mode
    }
    pub fn cur_map_id(&self) -> i32 {
        self.desc.map_id
    }
    pub fn seed(&self) -> i32 {
        self.desc.seed
    }
    pub fn chunk_count(&self) -> usize {
        self.chunks.len()
    }
    /// Coordinates of the chunks modified since the last save.
    pub fn dirty_chunk_list(&self) -> Vec<(i32, i32)> {
        self.dirty_chunks.clone()
    }

    pub fn dirty_count(&self) -> usize {
        self.dirty_chunks.len()
    }

    /// Make sure a chunk is loaded (generated on demand).
    pub fn ensure_chunk(&mut self, cx: i32, cz: i32, defs: &DefManager) -> &mut Chunk {
        if !self.chunks.contains_key(&(cx, cz)) {
            let chunk = self.generator.generate(cx, cz, defs);
            self.chunks.insert((cx, cz), chunk);
        }
        self.chunks.get_mut(&(cx, cz)).unwrap()
    }

    pub fn chunk_mut(&mut self, cx: i32, cz: i32) -> Option<&mut Chunk> {
        self.chunks.get_mut(&(cx, cz))
    }
    pub fn chunk(&self, cx: i32, cz: i32) -> Option<&Chunk> {
        self.chunks.get(&(cx, cz))
    }
    /// Insert a loaded chunk (from a region file).
    pub fn insert_chunk(&mut self, chunk: Chunk) {
        let key = (chunk.cx, chunk.cz);
        self.chunks.insert(key, chunk);
    }

    // ---- block access -----------------------------------------------------
    pub fn get_block_id(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> i32 {
        if y < 0 || y >= WORLD_HEIGHT {
            return 0;
        }
        let (cx, cz) = (x.div_euclid(CHUNK_SIZE), z.div_euclid(CHUNK_SIZE));
        if let Some(c) = self.chunks.get(&(cx, cz)) {
            return c.get(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize) as i32;
        }
        let c = self.generator.generate(cx, cz, defs);
        let v = c.get(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize) as i32;
        self.chunks.insert((cx, cz), c);
        v
    }

    pub fn set_block_all(&mut self, x: i32, y: i32, z: i32, id: i32, data: i32, defs: &DefManager) -> bool {
        if y < 0 || y >= WORLD_HEIGHT || !(0..=65535).contains(&id) {
            return false;
        }
        let (cx, cz) = (x.div_euclid(CHUNK_SIZE), z.div_euclid(CHUNK_SIZE));
        let lx = x.rem_euclid(CHUNK_SIZE);
        let lz = z.rem_euclid(CHUNK_SIZE);
        if !self.chunks.contains_key(&(cx, cz)) {
            let c = self.generator.generate(cx, cz, defs);
            self.chunks.insert((cx, cz), c);
        }
        let c = self.chunks.get_mut(&(cx, cz)).unwrap();
        c.set(lx as usize, y as usize, lz as usize, id as u16, data as u16);
        self.mark_dirty(cx, cz);
        self.block_changes += 1;
        if id == 0 {
            self.containers.remove(&IVec3::new(x, y, z));
        }
        circuit::Circuit::block_changed(&self.chunks, &mut self.circuit_dirty, defs, IVec3::new(x, y, z), id);
        true
    }

    /// Remove a block as a player would (drops handled by the caller).
    pub fn destroy_block(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        self.set_block_all(x, y, z, 0, 0, defs)
    }

    pub fn get_block_data(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> i32 {
        if y < 0 || y >= WORLD_HEIGHT {
            return 0;
        }
        let (cx, cz) = (x.div_euclid(CHUNK_SIZE), z.div_euclid(CHUNK_SIZE));
        if let Some(c) = self.chunks.get(&(cx, cz)) {
            return c.get_data(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize) as i32;
        }
        self.get_block_id(x, y, z, defs);
        self.chunks.get(&(cx, cz)).map(|c| c.get_data(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize) as i32).unwrap_or(0)
    }

    pub fn set_block_data(&mut self, x: i32, y: i32, z: i32, data: i32, defs: &DefManager) -> bool {
        if y < 0 || y >= WORLD_HEIGHT {
            return false;
        }
        let (cx, cz) = (x.div_euclid(CHUNK_SIZE), z.div_euclid(CHUNK_SIZE));
        if !self.chunks.contains_key(&(cx, cz)) {
            let c = self.generator.generate(cx, cz, defs);
            self.chunks.insert((cx, cz), c);
        }
        let c = self.chunks.get_mut(&(cx, cz)).unwrap();
        let id = c.get(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize) as i32;
        c.set_data(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize, data as u16);
        self.mark_dirty(cx, cz);
        circuit::Circuit::block_changed(&self.chunks, &mut self.circuit_dirty, defs, IVec3::new(x, y, z), id);
        true
    }

    pub fn is_block_air(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        self.get_block_id(x, y, z, defs) == 0
    }
    pub fn is_block_solid(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        let id = self.get_block_id(x, y, z, defs);
        defs.block_or_air(id).move_collide == 1
    }
    pub fn is_block_liquid(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        matches!(self.get_block_id(x, y, z, defs), 3 | 4 | 5 | 6 | 11 | 12)
    }
    /// Full opaque cube (no plant / slab geometry).
    pub fn is_block_normal_cube(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        let id = self.get_block_id(x, y, z, defs);
        let b = defs.block_or_air(id);
        b.move_collide == 1 && b.height >= 1
    }
    pub fn is_block_opaque_cube(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        let id = self.get_block_id(x, y, z, defs);
        let b = defs.block_or_air(id);
        b.move_collide == 1 && !b.type_name.contains("glass") && b.height >= 1
    }
    /// A player may place `id` at this position (air or replaceable).
    pub fn can_place_block_at(&mut self, x: i32, y: i32, z: i32, _id: i32, defs: &DefManager) -> bool {
        if y < 0 || y >= WORLD_HEIGHT {
            return false;
        }
        let existing = self.get_block_id(x, y, z, defs);
        let b = defs.block_or_air(existing);
        let is_air = existing == 0 || b.move_collide == 0 && b.replaceable != 0;
        is_air && !self.is_actor_at(x, y, z)
    }

    fn is_actor_at(&self, _x: i32, _y: i32, _z: i32) -> bool {
        // actor overlap is checked by ClientActorMgr; blocks alone never block
        false
    }

    /// Counts / finds blocks of `id` inside a cube (`hasBlockInRange`,
    /// `getBlockNumInRange`, `findBlockFast`, `findAllBlock`).
    pub fn count_block_in_range(&mut self, min: IVec3, max: IVec3, id: i32, defs: &DefManager) -> i32 {
        let mut n = 0;
        for x in min.x.min(max.x)..=min.x.max(max.x) {
            for y in min.y.min(max.y).clamp(0, WORLD_HEIGHT - 1)..=min.y.max(max.y).clamp(0, WORLD_HEIGHT - 1) {
                for z in min.z.min(max.z)..=min.z.max(max.z) {
                    if self.get_block_id(x, y, z, defs) == id {
                        n += 1;
                    }
                }
            }
        }
        n
    }
    pub fn has_block_in_range(&mut self, min: IVec3, max: IVec3, id: i32, defs: &DefManager) -> bool {
        self.count_block_in_range(min, max, id, defs) > 0
    }
    pub fn find_block(&mut self, min: IVec3, max: IVec3, id: i32, limit: usize, defs: &DefManager) -> Vec<IVec3> {
        let mut out = Vec::new();
        'outer: for x in min.x.min(max.x)..=min.x.max(max.x) {
            for y in min.y.min(max.y).clamp(0, WORLD_HEIGHT - 1)..=min.y.max(max.y).clamp(0, WORLD_HEIGHT - 1) {
                for z in min.z.min(max.z)..=min.z.max(max.z) {
                    if self.get_block_id(x, y, z, defs) == id {
                        out.push(IVec3::new(x, y, z));
                        if out.len() >= limit {
                            break 'outer;
                        }
                    }
                }
            }
        }
        out
    }

    /// First non-solid position above the surface at `(x, z)`.
    pub fn surface_y(&mut self, x: i32, z: i32, defs: &DefManager) -> i32 {
        let mut y = WORLD_HEIGHT - 1;
        while y > 0 && self.get_block_id(x, y, z, defs) == 0 {
            y -= 1;
        }
        y + 1
    }
    pub fn chunk_proper_spawn_pos(&mut self, x: i32, z: i32, defs: &DefManager) -> IVec3 {
        let y = self.surface_y(x, z, defs).max(SEA_LEVEL + 1);
        IVec3::new(x, y, z)
    }

    pub fn can_block_see_sky(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        for yy in y + 1..WORLD_HEIGHT {
            if self.get_block_id(x, yy, z, defs) != 0 {
                return false;
            }
        }
        true
    }

    /// Fertilise: grow the sapling / crop at this position one stage.
    pub fn fertilize_block(&mut self, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
        let id = self.get_block_id(x, y, z, defs);
        let b = defs.block_or_air(id);
        if b.type_name.contains("sapling") {
            let gen = self.generator.clone();
            gen.place_tree(self, x, y + 1, z, defs, &mut RandomGenerator::from_seed((x * 31 + z) as u32));
            return true;
        }
        let data = self.get_block_data(x, y, z, defs);
        self.set_block_data(x, y, z, data + 1, defs)
    }

    // ---- time -------------------------------------------------------------
    pub fn advance_time(&mut self, ticks: i64) {
        if !self.time_locked {
            self.time_ticks = (self.time_ticks + ticks).rem_euclid(DAY_TICKS);
        }
    }
    /// Ticks since midnight (0 .. DAY_TICKS).
    pub fn time_in_day(&self) -> i64 {
        self.time_ticks.rem_euclid(DAY_TICKS)
    }
    /// 0..24000 game ticks → hour 0..24 (`getHours`).
    pub fn hours(&self) -> i32 {
        (self.time_in_day() * 24 / DAY_TICKS) as i32
    }
    /// Daytime: between 6:00 and 19:00.
    pub fn is_daytime(&self) -> bool {
        let h = self.hours();
        (6..19).contains(&h)
    }
    pub fn set_time_ticks(&mut self, ticks: i64) {
        self.time_ticks = ticks.rem_euclid(DAY_TICKS);
    }

    // ---- game rules (gamerule.csv ids → ruleoption.csv ids) ----------------
    pub fn rule_option_id(&self, rule: i32) -> i32 {
        *self.rules.get(&rule).unwrap_or(&0)
    }
    pub fn set_game_rule(&mut self, rule: i32, option: i32) {
        self.rules.insert(rule, option);
    }
    pub fn reset_game_rules(&mut self, defs: &DefManager) {
        self.rules.clear();
        if let Some(t) = defs.table("gameruledef") {
            for id in t.ids() {
                self.rules.insert(id, t.get_i32(id, "DefOption1"));
            }
        }
    }
}

impl World {
    fn mark_dirty(&mut self, cx: i32, cz: i32) {
        if !self.dirty_chunks.contains(&(cx, cz)) {
            self.dirty_chunks.push((cx, cz));
        }
    }
    pub fn mark_all_clean(&mut self) {
        self.dirty_chunks.clear();
    }
    /// Whether the chunk has unsaved changes.
    pub fn is_dirty(&self, cx: i32, cz: i32) -> bool {
        self.dirty_chunks.contains(&(cx, cz))
    }
    /// Drop a chunk from memory (it is regenerated or reloaded from the save
    /// when needed). Dirty chunks are kept: their changes are only in memory.
    pub fn unload_chunk(&mut self, cx: i32, cz: i32) -> bool {
        if self.is_dirty(cx, cz) || !self.chunks.contains_key(&(cx, cz)) {
            return false;
        }
        self.chunks.remove(&(cx, cz));
        true
    }
    /// Write modified chunks to `<dir>/region`; returns chunks written.
    pub fn save_dirty(&mut self, fs: &mut FileSystem, dir: &str) -> usize {
        let dirty = std::mem::take(&mut self.dirty_chunks);
        let mut n = 0;
        for (cx, cz) in dirty {
            if let Some(c) = self.chunks.get(&(cx, cz)) {
                let path = format!("{}/region/c.{}.{}.mwr", dir, cx, cz);
                if fs.write_bytes(&path, &c.encode()).is_ok() {
                    n += 1;
                }
            }
        }
        n
    }

    /// `w<owid>/m<map>/x{rx}z{rz}.r` (relative to the writable root): the
    /// original's region file of the chunk, 32 × 32 chunks per file.
    pub fn region_path(&self, cx: i32, cz: i32) -> String {
        format!("w{}/m{}/x{}z{}.r", self.desc.owid, self.desc.map_id, cx.div_euclid(REGION), cz.div_euclid(REGION))
    }

    /// The key the original scrambles region table entries with (`None` for
    /// a world whose create time is 0 or 1, as in the original).
    pub fn region_key(&self) -> Option<[u32; 16]> {
        savefmt::world_key(self.desc.create_time)
    }

    /// Write a chunk into its region file in the original's format and
    /// layout (`ChunkRegionFile::saveChunk`); the other chunks of the region
    /// are kept.
    pub fn save_chunk_to_region(&mut self, fs: &mut FileSystem, cx: i32, cz: i32) -> bool {
        let Some(c) = self.chunks.get(&(cx, cz)) else { return false };
        let path = self.region_path(cx, cz);
        let key = self.region_key();
        let mut region = match fs.read_bytes(&path) {
            Some(bytes) => match RegionFile::parse(&bytes, key.as_ref()) {
                Some(r) => r,
                None => return false, // never clobber a file we cannot read
            },
            None => RegionFile::new(),
        };
        let record = ChunkRecord::from_chunk(c, self.desc.map_id as u16, self.desc.owid as u64).encode_record();
        let i = RegionFile::index(cx, cz);
        region.entries[i] = Some((0, record));
        region.timestamps[i] = now_timestamp();
        fs.write_bytes(&path, &region.serialise(key.as_ref())).is_ok()
    }

    /// Read a chunk from its region file (the original's format).
    pub fn load_chunk_from_region(&mut self, fs: &mut FileSystem, cx: i32, cz: i32) -> Option<Chunk> {
        let bytes = fs.read_bytes(&self.region_path(cx, cz))?;
        let region = RegionFile::parse(&bytes, self.region_key().as_ref())?;
        let (_, record) = region.entries.get(RegionFile::index(cx, cz))?.as_ref()?;
        let mut chunk = Chunk::new(cx, cz);
        ChunkRecord::decode_record(record)?.apply_to(&mut chunk);
        Some(chunk)
    }

    /// Load a chunk from one of the port's own MWR1 chunk files
    /// (`<dir>/region/c.{cx}.{cz}.mwr`, see [`World::save_dirty`]).
    pub fn load_chunk(&mut self, fs: &mut FileSystem, dir: &str, cx: i32, cz: i32) -> bool {
        let path = format!("{}/region/c.{}.{}.mwr", dir, cx, cz);
        match fs.read_bytes(&path).and_then(|b| Chunk::decode(&b)) {
            Some(c) => {
                self.insert_chunk(c);
                true
            }
            None => false,
        }
    }

    /// Load a chunk from disk: the original's region file, else the port's
    /// earlier per-chunk files (`worlds/w<owid>/m0/x{cx}z{cz}.r`, MWR1 payload).
    pub fn load_chunk_any(&mut self, fs: &mut FileSystem, cx: i32, cz: i32) -> bool {
        let loaded = self.load_chunk_from_region(fs, cx, cz).or_else(|| {
            let path = format!("worlds/w{}/m0/x{}z{}.r", self.desc.owid, cx, cz);
            fs.read_bytes(&path).and_then(|b| Chunk::decode(&b))
        });
        match loaded {
            Some(c) => {
                self.insert_chunk(c);
                true
            }
            None => false,
        }
    }

    /// Unload far chunks (memory pressure); dirty ones are saved first.
    pub fn unload_beyond(&mut self, center: (i32, i32), radius: i32) -> usize {
        let mut n = 0;
        self.chunks.retain(|&(cx, cz), c| {
            let far = (cx - center.0).abs() > radius || (cz - center.1).abs() > radius;
            if far && !c.dirty {
                n += 1;
            }
            !(far && !c.dirty)
        });
        n
    }
    pub fn tick(&mut self, defs: &DefManager) {
        self.tick_with(defs, &|_| false, &|_| 0);
    }

    /// One game tick; `occupied(pos)` tells whether an actor's bounding box
    /// overlaps the block cell `pos` (pressure plates, sensors, springs)
    /// and `light(pos)` the light value of a cell (light sensors).
    pub fn tick_with(&mut self, defs: &DefManager, occupied: &dyn Fn(IVec3) -> bool, light: &dyn Fn(IVec3) -> i32) {
        self.advance_time(1);
        self.tick_containers(defs);
        // the circuit borrows the world while it edits blocks
        let mut circuit = std::mem::take(&mut self.circuit);
        circuit.tick(self, defs, occupied, light);
        self.circuit = circuit;
    }

    /// A click on the block at `pos` (`BlockMaterial::onTrigger`): levers,
    /// buttons, doors, comparators … react; `false` = no interaction.
    pub fn trigger_block(&mut self, defs: &DefManager, pos: IVec3) -> bool {
        let mut circuit = std::mem::take(&mut self.circuit);
        let hit = circuit.trigger(self, defs, pos);
        self.circuit = circuit;
        hit
    }

    // ---- containers ----------------------------------------------------------
    pub fn container_at(&mut self, pos: IVec3) -> Option<&mut crate::game::item::Container> {
        self.containers.get_mut(&pos)
    }
    pub fn open_container(&mut self, pos: IVec3, kind: &str, size: usize) -> &mut crate::game::item::Container {
        self.containers.entry(pos).or_insert_with(|| crate::game::item::Container::new(kind, size))
    }
    fn tick_containers(&mut self, _defs: &DefManager) {
        for c in self.containers.values_mut() {
            c.tick();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn defs() -> DefManager {
        let mut d = DefManager::new();
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-world-data"));
        d.load_all(&mut fs);
        d
    }

    fn world() -> (World, DefManager) {
        let d = defs();
        let mut desc = WorldDesc::default();
        desc.seed = 42;
        desc.name = "test".into();
        let gen = ChunkGenerator::from_defs(&d, 42, &[]);
        (World::new(desc, gen), d)
    }

    #[test]
    fn block_round_trip() {
        let (mut w, d) = world();
        let y = w.surface_y(8, 8, &d);
        assert!(y > SEA_LEVEL, "surface {}", y);
        let id = w.get_block_id(8, y - 1, 8, &d);
        assert_ne!(id, 0);
        assert!(w.set_block_all(8, y, 8, 104, 5, &d));
        assert_eq!(w.get_block_id(8, y, 8, &d), 104);
        assert_eq!(w.get_block_data(8, y, 8, &d), 5);
        assert!(w.is_block_solid(8, y, 8, &d));
        assert!(w.is_block_air(8, y + 1, 8, &d));
        assert!(!w.is_block_liquid(8, y + 1, 8, &d));
        assert!(w.destroy_block(8, y, 8, &d));
        assert_eq!(w.get_block_id(8, y, 8, &d), 0);
        assert_eq!(w.get_block_id(8, -5, 8, &d), 0);
        assert_eq!(w.get_block_id(8, WORLD_HEIGHT, 8, &d), 0);
        assert!(!w.set_block_all(8, -1, 8, 1, 0, &d));
        assert_eq!(w.block_changes, 2);
    }

    #[test]
    fn negative_coords_map_to_chunks() {
        let (mut w, d) = world();
        assert!(w.set_block_all(-1, 100, -17, 1, 0, &d));
        assert_eq!(w.chunk(-1, -2).unwrap().get(15, 100, 15), 1);
        assert_eq!(w.get_block_id(-1, 100, -17, &d), 1);
        assert_eq!((-1i32).div_euclid(16), -1);
    }

    #[test]
    fn time_rules_and_range() {
        let (mut w, d) = world();
        w.time_ticks = 0;
        assert_eq!(w.hours(), 0);
        assert!(!w.is_daytime());
        w.set_time_ticks(DAY_TICKS / 2);
        assert_eq!(w.hours(), 12);
        assert!(w.is_daytime());
        w.time_locked = true;
        w.advance_time(100);
        assert_eq!(w.time_in_day(), DAY_TICKS / 2);
        w.reset_game_rules(&d);
        assert!(w.rules.len() >= 40, "rules {}", w.rules.len());
        let rule = *w.rules.keys().next().unwrap();
        let def = w.rule_option_id(rule);
        w.set_game_rule(rule, 99);
        assert_eq!(w.rule_option_id(rule), 99);
        assert_ne!(def, 99);
        w.time_ticks = DAY_TICKS - 1;
        w.time_locked = false;
        w.advance_time(2);
        assert_eq!(w.time_in_day(), 1);
    }

    #[test]
    fn save_and_load_region() {
        let (mut w, d) = world();
        w.set_block_all(300, 90, -77, 104, 3, &d);
        w.set_block_all(300, 91, -77, 817, 1, &d);
        let dir = std::env::temp_dir().join(format!("mw-region-{}", std::process::id()));
        let mut fs = FileSystem::new(std::path::PathBuf::from("."), dir.clone());
        assert_eq!(w.save_dirty(&mut fs, "worlds/test"), 1);
        assert_eq!(w.dirty_count(), 0);
        let mut w2 = World::new(w.desc.clone(), w.generator.clone());
        assert!(w2.load_chunk(&mut fs, "worlds/test", 18, -5));
        assert_eq!(w2.get_block_id(300, 90, -77, &d), 104);
        assert_eq!(w2.get_block_data(300, 90, -77, &d), 3);
        assert_eq!(w2.get_block_id(300, 91, -77, &d), 817);
        assert!(!w2.load_chunk(&mut fs, "worlds/test", 99, 99));
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn save_and_load_original_region() {
        let (mut w, d) = world();
        w.desc.owid = 7;
        w.desc.create_time = 1_700_000_000;
        w.set_block_all(300, 90, -77, 104, 3, &d); // chunk (18, -5)
        w.set_block_all(310, 60, -77, 100, 0, &d); // chunk (19, -5), same region file
        w.set_block_all(-33, 40, 720, 817, 200, &d); // chunk (-3, 45), another region
        let dir = std::env::temp_dir().join(format!("mw-region-orig-{}", std::process::id()));
        let mut fs = FileSystem::new(std::path::PathBuf::from("."), dir.clone());
        for (cx, cz) in [(18, -5), (19, -5), (-3, 45)] {
            assert!(w.save_chunk_to_region(&mut fs, cx, cz), "save {cx},{cz}");
        }
        // the original's directory layout: one file per 32 × 32 chunks
        assert!(dir.join("w7/m0/x0z-1.r").is_file(), "{:?}",
            std::fs::read_dir(&dir).unwrap().map(|e| e.unwrap().path()).collect::<Vec<_>>());
        assert!(dir.join("w7/m0/x-1z1.r").is_file());
        let mut w2 = World::new(w.desc.clone(), w.generator.clone());
        assert!(w2.load_chunk_any(&mut fs, 18, -5));
        assert_eq!(w2.get_block_id(300, 90, -77, &d), 104);
        assert_eq!(w2.get_block_data(300, 90, -77, &d), 3);
        assert!(w2.load_chunk_any(&mut fs, 19, -5));
        assert!(w2.load_chunk_any(&mut fs, -3, 45));
        assert_eq!(w2.get_block_id(-33, 40, 720, &d), 817);
        assert_eq!(w2.get_block_data(-33, 40, 720, &d), 200);
        assert!(!w2.load_chunk_any(&mut fs, 5, 5));
        // a world with another create time cannot find the chunks (other key)
        let mut w3 = World::new(w.desc.clone(), w.generator.clone());
        w3.desc.create_time = 1_700_000_001;
        assert!(!w3.load_chunk_any(&mut fs, 18, -5));
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn spawn_and_sky() {
        let (mut w, d) = world();
        let p = w.chunk_proper_spawn_pos(20, -3, &d);
        assert!(p.y > SEA_LEVEL && p.y < WORLD_HEIGHT);
        assert!(w.can_block_see_sky(p.x, p.y - 1, p.z, &d));
        assert!(w.can_place_block_at(p.x, p.y, p.z, 104, &d));
        assert!(!w.can_place_block_at(p.x, p.y - 1, p.z, 104, &d));
        assert!(w.find_block(IVec3::new(0, 0, 0), IVec3::new(15, WORLD_HEIGHT - 1, 15), 1, 1, &d).len() == 1, "bedrock exists");
        assert!(w.count_block_in_range(IVec3::new(0, 0, 0), IVec3::new(15, WORLD_HEIGHT - 1, 15), 1, &d) >= 256);
    }
}
