//! Actors: `ClientActor` / `ActorLiving` / `MobAttrib` / `LivingAttrib` and
//! `ClientActorMgr`, plus the AI task registry that drove the original
//! `AI*Task` classes (70+ C++ task classes replaced by one table-driven
//! state machine in [`ai`]).

pub mod ai;
pub mod combat;
pub mod projectile;
pub mod spawn;
pub mod tasks;

use spawn::MobSpawner;

use std::collections::BTreeMap;

use crate::game::def::DefManager;
use crate::game::world::{World, physics};
use crate::ogre::math::{Vec3, IVec3};
use crate::util::rng::RandomGenerator;

/// `ACTORFLAG_*` bits from the Lua constants.
pub mod flag {
    pub const ONGROUND: u32 = 1 << 0;
    pub const SNEAK: u32 = 1 << 1;
    pub const FLY: u32 = 1 << 2;
    pub const INFUSE: u32 = 1 << 3;
    pub const SHEARED: u32 = 1 << 4;
    pub const RUN: u32 = 1 << 6;
    pub const SLEEP: u32 = 1 << 8;
    pub const SIT: u32 = 1 << 9;
    pub const SIT_AI: u32 = 1 << 10;
    pub const SLEEP_AI: u32 = 1 << 11;
    pub const MATE: u32 = 1 << 12;
    pub const EAT: u32 = 1 << 13;
    pub const DANCING: u32 = 1 << 14;
    pub const PERSISTENCE: u32 = 1 << 1;
}

/// A timed buff (`BuffDef` row id + remaining ticks).
#[derive(Clone, Debug, PartialEq)]
pub struct Buff {
    pub id: i32,
    pub ticks: i64,
    pub nature: i32,
}

/// Vitals of an `ActorLiving` (`LivingAttrib`, `PlayerAttrib`).
#[derive(Clone, Debug)]
pub struct LivingAttrib {
    pub hp: i32,
    pub max_hp: i32,
    pub oxygen: i32,
    pub max_oxygen: i32,
    pub food_level: i32,
    pub food_sat: i32,
    pub stamina: i32,
    pub max_stamina: i32,
    pub armor: i32,
    pub exp: i32,
    pub level: i32,
    pub buffs: Vec<Buff>,
    pub team: i32,
    pub invulnerable: bool,
}

impl Default for LivingAttrib {
    fn default() -> Self {
        LivingAttrib { hp: 100, max_hp: 100, oxygen: 300, max_oxygen: 300, food_level: 100, food_sat: 5, stamina: 100, max_stamina: 100, armor: 0, exp: 0, level: 0, buffs: Vec::new(), team: 0, invulnerable: false }
    }
}

impl LivingAttrib {
    pub fn add_hp(&mut self, n: i32) {
        self.hp = (self.hp + n).clamp(0, self.max_hp);
    }
    pub fn is_alive(&self) -> bool {
        self.hp > 0
    }
    pub fn add_buff(&mut self, id: i32, ticks: i64, nature: i32) {
        if let Some(b) = self.buffs.iter_mut().find(|b| b.id == id) {
            b.ticks = b.ticks.max(ticks);
        } else {
            self.buffs.push(Buff { id, ticks, nature });
        }
    }
    pub fn remove_buff(&mut self, id: i32) -> bool {
        let n = self.buffs.len();
        self.buffs.retain(|b| b.id != id);
        n != self.buffs.len()
    }
    pub fn has_buff(&self, id: i32) -> bool {
        self.buffs.iter().any(|b| b.id == id)
    }
    pub fn buff_num(&self) -> usize {
        self.buffs.len()
    }
    /// Tick timers and remove expired buffs; returns the ids that expired.
    pub fn tick(&mut self, ticks: i64) -> Vec<i32> {
        let mut expired = Vec::new();
        for b in &mut self.buffs {
            b.ticks -= ticks;
            if b.ticks <= 0 {
                expired.push(b.id);
            }
        }
        self.buffs.retain(|b| b.ticks > 0);
        expired
    }
    /// Stamina cost per action (`tili_action_*` constants of `ConstAtLua`).
    pub fn stamina_cost(&self, action: i32) -> i32 {
        match action {
            1 => 1,  // jump
            2 => 2,  // sprint jump
            3 => 1,  // walk
            4 => 3,  // sprint
            5 => 2,  // swim
            6 => 4,  // attack
            7 => 3,  // destroy block
            8 => -10, // food to hp (negative = restores)
            _ => 0,  // hurt
        }
    }
}

/// What an actor is besides its `monsterdef` row.
#[derive(Clone, Debug, PartialEq)]
pub enum ActorKind {
    Mob,
    Player,
    /// An item lying on the ground waiting to be picked up.
    Item { item_id: i32, num: i32 },
    /// An arrow / bullet / bomb in flight.
    Projectile(projectile::Projectile),
}

impl Default for ActorKind {
    fn default() -> Self {
        ActorKind::Mob
    }
}

/// Something the actor tick did that the engine has to tell the scripts /
/// the sound system about.
#[derive(Clone, Debug, PartialEq)]
pub enum ActorEvent {
    Hurt { victim: u32, attacker: Option<u32>, damage: i32, killed: bool, sound: String },
    Death { actor: u32, def_id: i32, pos: Vec3, drops: Vec<(i32, i32)>, exp: i32, killer: Option<u32>, sound: String },
    BuffExpired { actor: u32, ids: Vec<i32> },
    Exploded { pos: Vec3, radius: i32 },
    Projectile(projectile::ProjectileEvent),
    Spawned(Vec<u32>),
    Mated { parent: u32, baby: u32 },
    Egg { item: i32, num: i32, pos: Vec3 },
    PickedUp { player: u32, item: i32, num: i32 },
}

/// One entity of the world (player, mob, item drop, vehicle …).
#[derive(Clone, Debug)]
pub struct Actor {
    pub id: u32,
    /// `monsterdef` id; 0 for players.
    pub def_id: i32,
    pub kind: ActorKind,
    /// Item in the hand of a player (`PlayerControl:setItem`).
    pub held_item: Option<i32>,
    pub name: String,
    pub pos: Vec3,
    pub yaw: f32,
    pub pitch: f32,
    pub half: Vec3,
    pub flags: u32,
    pub attrib: LivingAttrib,
    pub anim: String,
    pub play_ticks: i64,
    pub ai: ai::AiState,
    pub player_uin: i64,
    pub is_main_player: bool,
    pub riding: Option<u32>,
    pub scale: f32,
    pub body: String,
    pub ticks_lived: i64,
    pub fire_ticks: i64,
    pub velocity: Vec3,
    pub last_pos: Vec3,
}

impl Actor {
    pub fn new(id: u32, def_id: i32, name: &str, pos: Vec3, defs: &DefManager) -> Actor {
        let mut a = Actor {
            id,
            def_id,
            kind: if def_id == 0 { ActorKind::Player } else { ActorKind::Mob },
            held_item: None,
            name: name.to_string(),
            pos,
            yaw: 0.0,
            pitch: 0.0,
            half: Vec3::new(30.0, 90.0, 30.0),
            flags: 0,
            attrib: LivingAttrib::default(),
            anim: String::from("stand"),
            play_ticks: 0,
            ai: ai::AiState::default(),
            player_uin: 0,
            is_main_player: false,
            riding: None,
            scale: 1.0,
            body: String::new(),
            ticks_lived: 0,
            fire_ticks: 0,
            velocity: Vec3::splat(0.0),
            last_pos: pos,
        };
        if def_id != 0 {
            a.ai.profile = ai::AiProfile::of(defs, def_id);
            a.attrib.max_hp = a.ai.profile.max_hp;
            a.attrib.hp = a.attrib.max_hp;
            a.attrib.team = a.ai.profile.team;
            a.ai.mob.adult = true;
            if a.name.is_empty() {
                a.name = a.ai.profile.name.clone();
            }
            a.half = Vec3::new(a.ai.profile.width * 0.5, a.ai.profile.height * 0.5, a.ai.profile.width * 0.5);
        }
        a
    }
    pub fn is_player(&self) -> bool {
        matches!(self.kind, ActorKind::Player)
    }
    /// Entity model directory of the mob (`Model` column).
    pub fn model(&self) -> String {
        if self.is_player() {
            "player".to_string()
        } else if self.ai.profile.model.is_empty() {
            self.def_id.to_string()
        } else {
            self.ai.profile.model.clone()
        }
    }
    pub fn is_alive(&self) -> bool {
        self.attrib.is_alive()
    }
    pub fn is_on_ground(&self) -> bool {
        self.flags & flag::ONGROUND != 0
    }
    pub fn set_flag(&mut self, bit: u32, on: bool) {
        if on {
            self.flags |= bit;
        } else {
            self.flags &= !bit;
        }
    }
    pub fn has_flag(&self, bit: u32) -> bool {
        self.flags & bit != 0
    }
    pub fn block_pos(&self) -> IVec3 {
        crate::ogre::math::coord_div_block(self.pos)
    }
    pub fn eye_pos(&self) -> Vec3 {
        self.pos + Vec3::new(0.0, 70.0, 0.0)
    }
    pub fn face_dir(&self) -> Vec3 {
        Vec3::from_yaw_pitch(self.yaw, self.pitch)
    }
    /// `playAnim` — sequence name such as `walk` / `SEQ_WALK` number.
    pub fn play_anim(&mut self, seq: &str) {
        self.anim = seq.trim().trim_start_matches("SEQ_").to_ascii_lowercase();
        self.play_ticks = 0;
    }
    /// Move with block collision, gravity and liquid checks.
    pub fn move_in_world(&mut self, world: &mut World, defs: &DefManager, delta: Vec3) -> physics::MoveResult {
        let r = physics::sweep_aabb(world, defs, self.pos, self.half, delta);
        self.velocity = delta;
        self.last_pos = self.pos;
        self.pos = r.position;
        self.set_flag(flag::ONGROUND, r.on_ground);
        if r.in_liquid {
            self.flags |= flag::INFUSE;
        } else {
            self.flags &= !flag::INFUSE;
        }
        r
    }
    pub fn distance_to(&self, other: &Actor) -> f32 {
        self.pos.distance(other.pos)
    }
}

/// `ClientActorMgr` — all actors of the current world.
#[derive(Clone, Debug, Default)]
pub struct ActorMgr {
    pub actors: BTreeMap<u32, Actor>,
    pub next_id: u32,
    pub main_player: u32,
    /// Natural spawning around the main player.
    pub spawner: MobSpawner,
    /// `MobAddBreedingItem(def, item, count)`: what feeds a mob into love.
    pub breeding_items: Vec<(i32, i32, i32)>,
}

impl ActorMgr {
    pub fn new() -> ActorMgr {
        ActorMgr { actors: BTreeMap::new(), next_id: 1, main_player: 0, spawner: MobSpawner::default(), breeding_items: Vec::new() }
    }

    /// Drop an item on the ground at `pos` (what `ClientMob:dropItem` and
    /// the death drops become).
    pub fn drop_item(&mut self, item_id: i32, num: i32, pos: Vec3, defs: &DefManager) -> u32 {
        let mut a = Actor::new(0, 0, "item", pos, defs);
        a.kind = ActorKind::Item { item_id, num };
        a.half = Vec3::splat(25.0);
        a.attrib.hp = 1;
        a.attrib.max_hp = 1;
        self.spawn(a)
    }

    pub fn spawn(&mut self, mut actor: Actor) -> u32 {
        let id = self.next_id;
        self.next_id = self.next_id.wrapping_add(1).max(1);
        actor.id = id;
        self.actors.insert(id, actor);
        id
    }

    pub fn spawn_player(&mut self, uin: i64, name: &str, pos: Vec3, main: bool, defs: &DefManager) -> u32 {
        let mut a = Actor::new(0, 0, name, pos, defs);
        a.kind = ActorKind::Player;
        a.player_uin = uin;
        a.is_main_player = main;
        a.half = Vec3::new(30.0, 90.0, 30.0);
        let id = self.spawn(a);
        if main {
            self.main_player = id;
        }
        id
    }

    pub fn spawn_monster(&mut self, def_id: i32, name: &str, pos: Vec3, defs: &DefManager) -> u32 {
        self.spawn(Actor::new(0, def_id, name, pos, defs))
    }

    pub fn remove(&mut self, id: u32) -> Option<Actor> {
        if self.main_player == id {
            self.main_player = 0;
        }
        self.actors.remove(&id)
    }

    pub fn get(&self, id: u32) -> Option<&Actor> {
        self.actors.get(&id)
    }
    pub fn get_mut(&mut self, id: u32) -> Option<&mut Actor> {
        self.actors.get_mut(&id)
    }
    pub fn num_actors(&self) -> usize {
        self.actors.len()
    }
    pub fn main_player(&self) -> Option<&Actor> {
        self.actors.get(&self.main_player)
    }
    pub fn main_player_mut(&mut self) -> Option<&mut Actor> {
        self.actors.get_mut(&self.main_player)
    }
    pub fn players(&self) -> Vec<&Actor> {
        self.actors.values().filter(|a| a.is_player()).collect()
    }
    pub fn num_players(&self) -> usize {
        self.actors.values().filter(|a| a.is_player()).count()
    }
    pub fn ith_player(&self, i: i32) -> Option<&Actor> {
        self.players().get(usize::try_from(i).ok()?).copied()
    }
    pub fn player_by_uin(&self, uin: i64) -> Option<&Actor> {
        self.actors.values().find(|a| a.is_player() && a.player_uin == uin)
    }
    pub fn find_by_name(&self, name: &str) -> Option<&Actor> {
        self.actors.values().find(|a| a.name == name)
    }
    pub fn clear_mobs(&mut self) {
        self.actors.retain(|_, a| a.is_player());
    }
    pub fn clear(&mut self) {
        self.actors.clear();
        self.main_player = 0;
    }
    pub fn ids(&self) -> Vec<u32> {
        self.actors.keys().copied().collect()
    }
    /// Nearest living actor of `def_id` (any when 0) within `radius`.
    pub fn nearest(&self, pos: Vec3, def_id: i32, radius: f32, exclude: Option<u32>) -> Option<&Actor> {
        self.actors
            .values()
            .filter(|a| a.is_alive() && (def_id == 0 || a.def_id == def_id) && Some(a.id) != exclude)
            .filter(|a| a.pos.distance(pos) <= radius)
            .min_by(|a, b| (a.pos - pos).length_sq().partial_cmp(&(b.pos - pos).length_sq()).unwrap_or(std::cmp::Ordering::Equal))
    }
    /// Advance AI, physics, projectiles and buff timers of every actor and
    /// run the natural spawner. Returns what happened (hurts, deaths,
    /// explosions …) for the engine to report.
    pub fn tick(&mut self, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator) -> Vec<ActorEvent> {
        let mut events = Vec::new();
        let player = self.main_player().map(|p| p.pos).unwrap_or(Vec3::splat(0.0));
        // natural spawning around the player (not while the game is paused)
        if self.main_player != 0 {
            let mut spawner = std::mem::take(&mut self.spawner);
            let spawned = spawner.tick(self, world, defs, rng, player, world.is_daytime());
            self.spawner = spawner;
            if !spawned.is_empty() {
                events.push(ActorEvent::Spawned(spawned));
            }
        }
        // behaviour
        let ids = self.ids();
        for id in ids {
            let goto = self.get(id).filter(|a| !a.is_player()).and_then(|a| a.ai.goto);
            if let Some((dest, mult)) = goto {
                let speed = self.get(id).map(|a| a.ai.profile.speed).unwrap_or(200.0) * mult;
                if self.get(id).map(|a| a.pos.distance(dest) < 60.0).unwrap_or(true) {
                    if let Some(a) = self.get_mut(id) {
                        a.ai.goto = None;
                    }
                } else {
                    tasks::walk(self, world, defs, id, dest, speed);
                    if let Some(a) = self.get_mut(id) {
                        a.play_anim(if speed > 300.0 { "run" } else { "walk" });
                    }
                }
            }
            let out = tasks::tick(self, world, defs, rng, id);
            if let Some(dest) = out.dest {
                if let Some(speed) = out.speed {
                    tasks::walk(self, world, defs, id, dest, speed);
                }
            }
            if let Some(look) = out.look_at {
                if let Some(a) = self.get_mut(id) {
                    let d = look - a.pos;
                    if d.length_sq() > 1.0 {
                        a.yaw = d.y.atan2(d.x).to_degrees();
                    }
                }
            }
            if let Some(victim) = out.attack {
                let (attack, sound, attacker) = self.get(id).map(|a| (a.ai.profile.attack, a.ai.profile.attack_sound.clone(), a.id)).unwrap_or((1, String::new(), id));
                let e = combat::hurt(self, defs, victim, attack, Some(attacker), false);
                events.push(ActorEvent::Hurt { victim, attacker: Some(attacker), damage: e.damage, killed: e.killed, sound });
            }
            if let Some((victim, def)) = out.ranged {
                let origin = self.get(id).map(|a| a.pos + Vec3::new(0.0, a.half.y, 0.0)).unwrap_or_default();
                let dir = self.get(victim).map(|v| (v.pos + Vec3::new(0.0, 60.0, 0.0)) - origin).unwrap_or_else(|| Vec3::splat(0.0));
                projectile::launch(self, defs, id, origin, dir, def);
            }
            if out.boom {
                let (pos, attack) = self.get(id).map(|a| (a.pos, a.ai.profile.attack)).unwrap_or((Vec3::splat(0.0), 0));
                let mine = id;
                combat::explode(self, world, defs, pos, 3, attack.max(40), Some(mine), true);
                self.actors.remove(&mine);
                events.push(ActorEvent::Exploded { pos, radius: 3 });
            }
            if let Some(l) = out.mate_with {
                events.extend(self.mate(id, l, defs));
            }
            if let Some((item, num)) = out.lay_egg {
                let pos = self.get(id).map(|a| a.pos).unwrap_or_default();
                self.drop_item(item, num, pos, defs);
                events.push(ActorEvent::Egg { item, num, pos });
            }
        }
        // projectiles
        for e in projectile::tick(self, world, defs) {
            events.push(ActorEvent::Projectile(e));
        }
        // physics, timers, pickups, deaths
        let mut dead = Vec::new();
        let mut pickups = Vec::new();
        let mut expired_all = Vec::new();
        for a in self.actors.values_mut() {
            a.ticks_lived += 1;
            a.play_ticks += 1;
            if a.fire_ticks > 0 {
                a.fire_ticks -= 1;
            }
            let expired = a.attrib.tick(1);
            if !expired.is_empty() {
                expired_all.push(ActorEvent::BuffExpired { actor: a.id, ids: expired });
            }
            if !a.is_player() && !matches!(a.kind, ActorKind::Projectile(_)) {
                // gravity and knockback velocity
                let vel = a.velocity;
                let step = Vec3::new(vel.x * 0.6, if a.is_on_ground() { -50.0 } else { vel.y - 320.0 }, vel.z * 0.6);
                let r = physics::sweep_aabb(world, defs, a.pos, a.half, step);
                a.last_pos = a.pos;
                a.pos = r.position;
                a.set_flag(flag::ONGROUND, r.on_ground);
                if r.on_ground || r.blocked[0] || r.blocked[2] {
                    a.velocity = Vec3::new(0.0, 0.0, 0.0);
                } else {
                    a.velocity = Vec3::new(vel.x * 0.6, step.y, vel.z * 0.6);
                }
                a.set_flag(flag::INFUSE, r.in_liquid);
            }
            if let ActorKind::Item { item_id, num } = &a.kind {
                let (item, num, pos) = (*item_id, *num, a.pos);
                pickups.push((a.id, item, num, pos));
            }
            if !a.is_alive() && !a.is_player() {
                dead.push(a.id);
            }
        }
        // players pick up drops they touch
        let players: Vec<(u32, Vec3)> = self.players().iter().map(|p| (p.id, p.pos)).collect();
        for (item_actor, item, num, pos) in pickups {
            if self.actors.contains_key(&item_actor) && self.actors.get(&item_actor).is_some_and(|a| a.ticks_lived > 10) {
                if let Some((p, _)) = players.iter().find(|(_, ppos)| ppos.distance(pos) < 180.0) {
                    self.actors.remove(&item_actor);
                    events.push(ActorEvent::PickedUp { player: *p, item, num });
                }
            }
        }
        for d in dead {
            let Some(a) = self.actors.get(&d) else { continue };
            let (def_id, pos, kind) = (a.def_id, a.pos, a.kind.clone());
            if let ActorKind::Item { .. } = kind {
                self.actors.remove(&d);
                continue;
            }
            let p = &a.ai.profile;
            let drops = combat::drops(defs, p, rng);
            let (exp, sound, killer) = (p.drop_exp, p.death_sound.clone(), a.ai.hurt_by);
            self.actors.remove(&d);
            for (item, num) in &drops {
                self.drop_item(*item, *num, pos, defs);
            }
            events.push(ActorEvent::Death { actor: d, def_id, pos, drops, exp, killer, sound });
        }
        events.extend(expired_all);
        events
    }

    /// Breeding: two mobs in love produce a baby of `BabyID` next to `parent`.
    fn mate(&mut self, parent: u32, other: u32, defs: &DefManager) -> Vec<ActorEvent> {
        let Some(a) = self.get(parent) else { return Vec::new() };
        let baby_id = a.ai.profile.baby_id;
        let pos = a.pos;
        let mut ev = Vec::new();
        for id in [parent, other] {
            if let Some(a) = self.get_mut(id) {
                a.ai.love_ticks = 0;
                a.ai.mob.adult = true;
            }
        }
        if baby_id > 0 {
            let mut baby = Actor::new(0, baby_id, "", pos + Vec3::new(80.0, 0.0, 0.0), defs);
            baby.ai.mob.adult = false;
            baby.ai.home = pos;
            let b = self.spawn(baby);
            ev.push(ActorEvent::Mated { parent, baby: b });
        }
        ev
    }
}

#[cfg(test)]
mod behaviour_tests {
    use super::*;
    use crate::game::world::ChunkGenerator;
    use crate::ogre::filesystem::FileSystem;
    use crate::ogre::math::IVec3;
    use crate::ogre::script_vm::PendingValue;
    use tasks::{TaskArg, TaskKind};

    fn setup() -> (ActorMgr, World, DefManager, RandomGenerator) {
        let mut defs = DefManager::new();
        let mut fs = FileSystem::new(std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets"), std::env::temp_dir().join("mw-actor-data"));
        defs.load_all(&mut fs);
        let mut desc = crate::game::world::WorldDesc::default();
        desc.seed = 42;
        let gen = ChunkGenerator::from_defs(&defs, 42, &[]);
        let mut world = World::new(desc, gen);
        for cx in -2..=2 {
            for cz in -2..=2 {
                world.ensure_chunk(cx, cz, &defs);
            }
        }
        (ActorMgr::new(), world, defs, RandomGenerator::from_seed(7))
    }

    /// Spawn a mob on the surface column and let it settle on the ground
    /// (`surface_y` may be a tree top the box does not fit in).
    fn place(mgr: &mut ActorMgr, world: &mut World, defs: &DefManager, def_id: i32, x: i32, z: i32) -> u32 {
        let y = world.surface_y(x, z, defs);
        let id = mgr.spawn_monster(def_id, "", Vec3::new(x as f32 * 100.0 + 50.0, y as f32 * 100.0 + 1.0, z as f32 * 100.0 + 50.0), defs);
        let mut rng = RandomGenerator::from_seed(1);
        for _ in 0..40 {
            mgr.tick(world, defs, &mut rng);
        }
        mgr.get_mut(id).unwrap().ai.home = mgr.get(id).unwrap().pos;
        id
    }

    #[test]
    fn savage_chases_and_hurts_the_player() {
        let (mut mgr, mut world, defs, mut rng) = setup();
        let spawn = world.chunk_proper_spawn_pos(0, 0, &defs);
        // both on the same column height so the chase is about the chase
        let savage = place(&mut mgr, &mut world, &defs, 3101, 12, 0);
        let sy = mgr.get(savage).unwrap().pos.y;
        let player = mgr.spawn_player(1, "me", Vec3::new(4.0 * 100.0 + 50.0, sy, 50.0), true, &defs);
        let _ = spawn;
        // the 野人's script tasks: target the nearest player, hit it, wander
        tasks::add(&mut mgr.get_mut(savage).unwrap().ai, "TargetNearest", &[TaskArg::Num(1.0), TaskArg::Num(0.0), TaskArg::Bool(true), TaskArg::Num(0.5)]);
        tasks::add(&mut mgr.get_mut(savage).unwrap().ai, "Atk", &[TaskArg::Num(3.0), TaskArg::Num(0.0), TaskArg::Bool(false), TaskArg::Num(1.0)]);
        tasks::add(&mut mgr.get_mut(savage).unwrap().ai, "Wander", &[TaskArg::Num(7.0), TaskArg::Num(1.0)]);
        let start = mgr.get(savage).unwrap().pos;
        let mut hurt_seen = false;
        for _ in 0..600 {
            let events = mgr.tick(&mut world, &defs, &mut rng);
            for ev in events {
                if let ActorEvent::Hurt { victim, damage, .. } = ev {
                    if victim == player && damage > 0 {
                        hurt_seen = true;
                    }
                }
            }
            if hurt_seen {
                break;
            }
        }
        let end = mgr.get(savage).unwrap().pos;
        assert!((start - end).length() > 500.0, "the savage moved toward the player: {start:?} -> {end:?}");
        assert!(hurt_seen, "the savage reached and hit the player");
        assert!(mgr.get(player).unwrap().attrib.hp < mgr.get(player).unwrap().attrib.max_hp);
        assert_eq!(mgr.get(savage).unwrap().ai.target, Some(player));
    }

    #[test]
    fn hurt_panic_drops_and_baby() {
        let (mut mgr, mut world, defs, mut rng) = setup();
        let chicken = place(&mut mgr, &mut world, &defs, 3400, 5, 5);
        tasks::add(&mut mgr.get_mut(chicken).unwrap().ai, "Panic", &[TaskArg::Num(1.0), TaskArg::Num(3.0)]);
        tasks::add(&mut mgr.get_mut(chicken).unwrap().ai, "Wander", &[TaskArg::Num(7.0), TaskArg::Num(1.0)]);
        let hp0 = mgr.get(chicken).unwrap().attrib.hp;
        let e = combat::hurt(&mut mgr, &defs, chicken, 10, None, false);
        assert_eq!(e.damage, 10);
        assert_eq!(mgr.get(chicken).unwrap().attrib.hp, hp0 - 10);
        assert!(mgr.get(chicken).unwrap().ai.panic_ticks > 0, "animals panic when hurt");
        // the next ticks run the panic task: the chicken runs
        let before = mgr.get(chicken).unwrap().pos;
        for _ in 0..10 {
            mgr.tick(&mut world, &defs, &mut rng);
        }
        assert!(mgr.get(chicken).unwrap().ai.tasks.iter().any(|t| t.kind == TaskKind::Panic && t.running));
        assert!(mgr.get(chicken).unwrap().pos.distance(before) > 50.0);
        // breeding: two chickens in love produce a chick (BabyID 3813)
        let mate = place(&mut mgr, &mut world, &defs, 3400, 6, 5);
        tasks::add(&mut mgr.get_mut(chicken).unwrap().ai, "Mate", &[TaskArg::Num(2.0), TaskArg::Num(1.0)]);
        for id in [chicken, mate] {
            mgr.get_mut(id).unwrap().ai.love_ticks = 600;
        }
        let mut baby = None;
        for _ in 0..400 {
            for ev in mgr.tick(&mut world, &defs, &mut rng) {
                if let ActorEvent::Mated { baby: b, .. } = ev {
                    baby = Some(b);
                }
            }
        }
        let baby = baby.expect("a chick was born");
        let b = mgr.get(baby).unwrap();
        assert_eq!(b.def_id, 3813);
        assert!(!b.ai.mob.adult);
        // killing the chicken drops its items and reports the death
        let mut deaths = Vec::new();
        for ev in mgr.tick(&mut world, &defs, &mut rng) {
            if let ActorEvent::Death { actor, .. } = ev {
                deaths.push(actor);
            }
        }
        let _ = deaths;
        let hp = mgr.get(chicken).unwrap().attrib.hp;
        combat::hurt(&mut mgr, &defs, chicken, hp + 5, Some(mate), false);
        let mut death = None;
        for ev in mgr.tick(&mut world, &defs, &mut rng) {
            if let ActorEvent::Death { actor, drops, .. } = ev {
                if actor == chicken {
                    death = Some(drops);
                }
            }
        }
        assert!(mgr.get(chicken).is_none());
        assert!(death.is_some());
        let items: Vec<_> = mgr.actors.values().filter(|a| matches!(a.kind, ActorKind::Item { .. })).collect();
        assert_eq!(items.len(), death.as_ref().map(|d| d.len()).unwrap_or(0));
    }

    #[test]
    fn spawner_populates_the_plains_and_despawns_far_mobs() {
        let (mut mgr, mut world, defs, mut rng) = setup();
        let spawn = world.chunk_proper_spawn_pos(0, 0, &defs);
        let at = Vec3::new(spawn.x as f32 * 100.0 + 50.0, spawn.y as f32 * 100.0 + 1.0, spawn.z as f32 * 100.0 + 50.0);
        mgr.spawn_player(1, "me", at, true, &defs);
        mgr.spawner.interval = 20;
        mgr.spawner.attempts = 6;
        for _ in 0..400 {
            mgr.tick(&mut world, &defs, &mut rng);
        }
        let mobs: Vec<(i32, Vec3)> = mgr.actors.values().filter(|a| !a.is_player() && !matches!(a.kind, ActorKind::Item { .. })).map(|a| (a.ai.profile.mob_type, a.pos)).collect();
        assert!(!mobs.is_empty(), "mobs spawned around the player");
        assert!(mobs.len() <= mgr.spawner.max_mobs, "{} mobs", mobs.len());
        for (mob_type, pos) in &mobs {
            assert!(matches!(mob_type, 0 | 1 | 2 | 3 | 8), "type {mob_type}");
            assert!(pos.y >= 0.0 && pos.y <= 25_600.0, "spawned inside the world: {pos:?}");
            // spawned on solid ground, not inside a block
            let b = crate::ogre::math::coord_div_block(*pos);
            assert!(!crate::game::world::physics::is_solid(world.get_block_id(b.x, b.y, b.z, &defs), &defs), "{pos:?} inside block");
        }
        // walking 150 blocks away despawns the wild mobs left behind
        if let Some(p) = mgr.main_player_mut() {
            p.pos.x += 15_000.0;
        }
        let far = Vec3::new(at.x + 15_000.0, at.y, at.z);
        let mut spawner = std::mem::take(&mut mgr.spawner);
        spawner.despawn_far(&mut mgr, far);
        mgr.spawner = spawner;
        let left = mgr.actors.values().filter(|a| !a.is_player()).count();
        assert!(left < mobs.len(), "{left} mobs left of {}", mobs.len());
    }

    #[test]
    fn projectiles_fly_and_explode() {
        let (mut mgr, mut world, defs, mut rng) = setup();
        let spawn = world.chunk_proper_spawn_pos(0, 0, &defs);
        let eye = Vec3::new(spawn.x as f32 * 100.0 + 50.0, spawn.y as f32 * 100.0 + 200.0, spawn.z as f32 * 100.0 + 50.0);
        let player = mgr.spawn_player(1, "me", eye, true, &defs);
        let target = place(&mut mgr, &mut world, &defs, 3101, spawn.x + 6, spawn.z);
        let origin = eye + Vec3::new(0.0, 0.0, 0.0);
        let dir = (mgr.get(target).unwrap().pos + Vec3::new(0.0, 50.0, 0.0) - origin).normalize();
        let arrow = projectile::launch(&mut mgr, &defs, player, origin, dir, 12051).unwrap();
        let hp0 = mgr.get(target).unwrap().attrib.hp;
        let mut hit = false;
        for _ in 0..120 {
            let before = mgr.actors.contains_key(&arrow);
            mgr.tick(&mut world, &defs, &mut rng);
            if before && !mgr.actors.contains_key(&arrow) {
                hit = true;
            }
        }
        assert!(hit, "the arrow was spent");
        assert!(mgr.get(target).unwrap().attrib.hp < hp0, "the arrow hurt the savage");
        // a bomb explodes and breaks blocks
        let bomb_pos = Vec3::new(spawn.x as f32 * 100.0 + 50.0, (spawn.y + 3) as f32 * 100.0, spawn.z as f32 * 100.0 + 50.0);
        let ground = crate::ogre::math::coord_div_block(bomb_pos - Vec3::new(0.0, 300.0, 0.0));
        let solid_before = crate::game::world::physics::is_solid(world.get_block_id(ground.x, ground.y, ground.z, &defs), &defs);
        let mut bomb = Actor::new(0, 15003, "bomb", bomb_pos, &defs);
        bomb.kind = ActorKind::Projectile(projectile::Projectile { def_id: 15003, owner: player, velocity: Vec3::new(0.0, -50.0, 0.0), ticks_left: 300, attack: 60, explosive: true, gravity: 0.5, decay: 1.0, trigger: 3, break_blocks: true, sound: String::new() });
        bomb.half = Vec3::splat(15.0);
        let bomb = mgr.spawn(bomb);
        let mut exploded = false;
        for _ in 0..200 {
            for ev in mgr.tick(&mut world, &defs, &mut rng) {
                if let ActorEvent::Projectile(p) = ev {
                    if p.exploded {
                        exploded = true;
                    }
                }
            }
        }
        assert!(exploded, "the bomb exploded on the ground");
        assert!(!mgr.actors.contains_key(&bomb));
        if solid_before {
            let broken = !crate::game::world::physics::is_solid(world.get_block_id(ground.x, ground.y, ground.z, &defs), &defs);
            assert!(broken, "the explosion broke the ground block");
        }
        let _ = IVec3::new(0, 0, 0);
        let _ = PendingValue::Nil;
    }
}
