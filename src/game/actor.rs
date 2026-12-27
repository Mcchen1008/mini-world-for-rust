//! Actors: `ClientActor` / `ActorLiving` / `MobAttrib` / `LivingAttrib` and
//! `ClientActorMgr`, plus the AI task registry that drove the original
//! `AI*Task` classes (70+ C++ task classes replaced by one table-driven
//! state machine in [`ai`]).

pub mod ai;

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

/// One entity of the world (player, mob, item drop, vehicle …).
#[derive(Clone, Debug)]
pub struct Actor {
    pub id: u32,
    /// `monsterdef` id; 0 for players.
    pub def_id: i32,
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
            a.attrib.max_hp = defs.prop_i32("monsterdef", def_id, "HP").max(1);
            a.attrib.hp = a.attrib.max_hp;
            a.half = Vec3::new(40.0, 50.0, 40.0);
        }
        a
    }
    pub fn is_player(&self) -> bool {
        self.def_id == 0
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
}

impl ActorMgr {
    pub fn new() -> ActorMgr {
        ActorMgr { actors: BTreeMap::new(), next_id: 1, main_player: 0 }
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
    /// Advance AI, physics and buff timers of every actor. Returns the
    /// (actor, expired buff ids) pairs for `GE_BUFF_CHANGE` notifications.
    pub fn tick(&mut self, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator) -> Vec<(u32, Vec<i32>)> {
        let ids = self.ids();
        let mut expired_all = Vec::new();
        for id in ids {
            ai::tick(self, world, defs, rng, id, 1);
        }
        let mut dead = Vec::new();
        for a in self.actors.values_mut() {
            a.ticks_lived += 1;
            if a.fire_ticks > 0 {
                a.fire_ticks -= 1;
            }
            let expired = a.attrib.tick(1);
            if !expired.is_empty() {
                expired_all.push((a.id, expired));
            }
            if !a.is_alive() && !a.is_player() {
                dead.push(a.id);
            }
        }
        for d in dead {
            self.actors.remove(&d);
        }
        expired_all
    }
}
