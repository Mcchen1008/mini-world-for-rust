//! Natural mob spawning — the original's `WorldMobSpawner` /
//! `ClientActorMgr::performWorldGenSpawnOne`: every few seconds a pack of
//! mobs is placed around the player, chosen from `monsterbiomedef.csv`
//! (weights per biome) and checked against the row's spawn columns
//! (`SpawnMaxLight`, `SpawnSunLight`, `SpawnMinHeight/MaxHeight`,
//! `PackNum`). Mobs that wander far away are despawned again.

use std::collections::HashMap;

use crate::game::def::DefManager;
use crate::game::world::World;
use crate::ogre::math::Vec3;
use crate::util::rng::RandomGenerator;

use super::{Actor, ActorMgr, ai::AiProfile};

/// Biome name → (mob id, weight) of the `monsterbiomedef` rows.
pub fn biome_mobs(defs: &DefManager) -> HashMap<String, Vec<(i32, i32)>> {
    let mut out: HashMap<String, Vec<(i32, i32)>> = HashMap::new();
    let Some(t) = defs.table("monsterbiomedef") else { return out };
    let cols: Vec<String> = t.columns().to_vec();
    for row in 0..t.len() {
        let id = t.id_at(row);
        if id <= 0 || !defs.table("monsterdef").is_some_and(|t| t.exists(id)) {
            continue;
        }
        // only world creatures: monsters, animals, rare animals, water and flying mobs
        if !matches!(defs.prop_i32("monsterdef", id, "Type"), 0 | 1 | 2 | 3 | 8) {
            continue;
        }
        for col in &cols {
            if col == "ID" || col == "Name" {
                continue;
            }
            let w = t.row_i32(row, col);
            if w > 0 {
                out.entry(col.clone()).or_default().push((id, w));
            }
        }
    }
    out
}

/// The spawner's settings and timer.
#[derive(Clone, Debug)]
pub struct MobSpawner {
    pub enabled: bool,
    /// Ticks between two spawn attempts (20 ticks = 1 s).
    pub interval: i64,
    pub max_mobs: usize,
    /// Spawn attempts per interval.
    pub attempts: u32,
    /// Distance (blocks) within which mobs stay loaded.
    pub despawn_distance: f32,
    timer: i64,
    mobs: HashMap<String, Vec<(i32, i32)>>,
    loaded: bool,
}

impl Default for MobSpawner {
    fn default() -> Self {
        MobSpawner { enabled: true, interval: 200, max_mobs: 36, attempts: 3, despawn_distance: 96.0, timer: 100, mobs: HashMap::new(), loaded: false }
    }
}

impl MobSpawner {
    /// Advance the timer; returns the actors spawned (already in `mgr`).
    pub fn tick(&mut self, mgr: &mut ActorMgr, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator, player: Vec3, is_day: bool) -> Vec<u32> {
        if !self.enabled {
            return Vec::new();
        }
        if !self.loaded {
            self.mobs = biome_mobs(defs);
            self.loaded = true;
        }
        self.despawn_far(mgr, player);
        self.timer -= 1;
        if self.timer > 0 {
            return Vec::new();
        }
        self.timer = self.interval;
        let mut spawned = Vec::new();
        let wild = mgr.actors.values().filter(|a| !a.is_player() && !a.ai.mob.tamed && !a.ai.mob.persistence && a.ai.profile.mob_type != 6).count();
        if wild >= self.max_mobs {
            return spawned;
        }
        let pcx = (player.x / 1600.0).floor() as i32;
        let pcz = (player.z / 1600.0).floor() as i32;
        for _ in 0..self.attempts {
            // 2..3 chunks away (inside the loaded ring, never right next
            // to the player)
            let (dcx, dcz) = loop {
                let (dx, dz) = (rng.range_i64(-3, 3) as i32, rng.range_i64(-3, 3) as i32);
                if dx * dx + dz * dz >= 5 {
                    break (dx, dz);
                }
            };
            let (cx, cz) = (pcx + dcx, pcz + dcz);
            let Some(chunk) = world.chunk(cx, cz) else { continue };
            let (lx, lz) = (rng.below(16) as usize, rng.below(16) as usize);
            let biome = chunk.biome(lx, lz).to_string();
            let Some(candidates) = self.mobs.get(&biome) else { continue };
            let total: i32 = candidates.iter().map(|c| c.1).sum();
            if total <= 0 {
                continue;
            }
            let mut pick = rng.below(total.max(1) as u32) as i32;
            let mut def_id = 0;
            for (id, w) in candidates {
                pick -= w;
                if pick < 0 {
                    def_id = *id;
                    break;
                }
            }
            if def_id == 0 {
                continue;
            }
            let p = AiProfile::of(defs, def_id);
            // light: monsters need darkness (night or underground), sun
            // loving animals need daylight on the surface
            let wants_dark = p.spawn_max_light < 15;
            if wants_dark && is_day && !matches!(p.mob_type, 3 | 8) {
                // only underground spots are dark enough during the day
                if !spawn_underground(world, defs, cx, cz, &p).is_some() {
                    continue;
                }
            }
            if p.spawn_sun_light && !is_day {
                continue;
            }
            let Some(pos) = spawn_spot(world, defs, cx, cz, &p, rng, wants_dark && is_day) else { continue };
            let pack = if p.pack_num > 1 { rng.range_i64(1, p.pack_num as i64 + 1) as i32 } else { 1 };
            for i in 0..pack {
                let jitter = if i == 0 { Vec3::splat(0.0) } else { Vec3::new(rng.range_f32(-300.0, 300.0), 0.0, rng.range_f32(-300.0, 300.0)) };
                let at = Vec3::new(pos.x + jitter.x, pos.y, pos.z + jitter.z);
                let mut a = Actor::new(0, def_id, &p.name.clone(), at, defs);
                a.ai.profile = p.clone();
                a.ai.home = at;
                a.ai.mob.adult = true;
                let id = mgr.spawn(a);
                spawned.push(id);
            }
            if wild + spawned.len() >= self.max_mobs {
                break;
            }
        }
        spawned
    }

    /// Mobs (not tamed, not persistent, not bosses) far from the player go.
    pub fn despawn_far(&self, mgr: &mut ActorMgr, player: Vec3) {
        let limit = self.despawn_distance * 100.0;
        let far: Vec<u32> = mgr
            .actors
            .values()
            .filter(|a| !a.is_player() && !a.ai.mob.tamed && !a.ai.mob.persistence && a.ai.profile.mob_type != 6 && a.pos.distance(player) > limit)
            .map(|a| a.id)
            .collect();
        for id in far {
            mgr.actors.remove(&id);
        }
    }
}

fn spawn_underground(world: &mut World, defs: &DefManager, cx: i32, cz: i32, p: &AiProfile) -> Option<crate::ogre::math::IVec3> {
    // a column with a roof: the surface is solid, so look for an air pocket below
    for _ in 0..8 {
        let (x, z) = (cx * 16 + 3, cz * 16 + 3);
        let top = world.surface_y(x, z, defs);
        let mut y = top - 2;
        while y > p.spawn_min_height {
            if world.get_block_id(x, y, z, defs) == 0 && world.get_block_id(x, y + 1, z, defs) == 0 && crate::game::world::physics::is_solid(world.get_block_id(x, y - 1, z, defs), defs) {
                return Some(crate::ogre::math::IVec3::new(x, y, z));
            }
            y -= 1;
        }
    }
    None
}

fn spawn_spot(world: &mut World, defs: &DefManager, cx: i32, cz: i32, p: &AiProfile, rng: &mut RandomGenerator, underground: bool) -> Option<Vec3> {
    if underground {
        return spawn_underground(world, defs, cx, cz, p).map(|b| Vec3::new(b.x as f32 * 100.0 + 50.0, b.y as f32 * 100.0, b.z as f32 * 100.0 + 50.0));
    }
    let pos = super::ai::spawn_position(world, defs, cx, cz, p)?;
    let _ = rng;
    Some(Vec3::new(pos.x as f32 * 100.0 + 50.0, pos.y as f32 * 100.0, pos.z as f32 * 100.0 + 50.0))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn biome_table_lists_spawnable_mobs() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let mut fs = crate::ogre::filesystem::FileSystem::new(root, std::env::temp_dir().join("mw-spawn-data"));
        let mut d = DefManager::new();
        d.load_all(&mut fs);
        if d.num("monsterbiomedef") == 0 {
            return;
        }
        let mobs = biome_mobs(&d);
        let plains = mobs.get("PLAINS").expect("plains column");
        assert!(plains.iter().any(|(id, _)| *id == 3400), "chicken on the plains: {plains:?}");
        assert!(plains.iter().any(|(id, _)| *id == 3101), "savage on the plains");
        // every listed mob exists and is a world-spawned type
        for (biome, list) in &mobs {
            for (id, w) in list {
                assert!(*w > 0 && d.table("monsterdef").is_some_and(|t| t.exists(*id)), "{biome}: {id}");
            }
        }
    }
}
