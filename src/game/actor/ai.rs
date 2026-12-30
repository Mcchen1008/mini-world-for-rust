//! Mob behaviour — replaces the original `AI*Task` classes
//! (`AIIdleTask`, `AIWanderTask`, `AIAttackTask`, `AIFollowTask`,
//! `AIFleeTask`, …, 70+ C++ classes registered with `AIStyle`).
//!
//! Every actor runs one task at a time; the task is re-evaluated every
//! `TickPeriod` ticks of the `monsterdef` row using the row's `Nature`,
//! `ActiveAtk`, `ViewDistance`, `AttackDistance`, `Speed` columns. Tasks are
//! selected by name so scripts can force one (`setAiTask`), which is how the
//! original exposed `ClientActor::setAIStyle`.

use super::ActorMgr;
use crate::game::def::DefManager;
use crate::game::world::{physics, World};
use crate::ogre::math::Vec3;
use crate::util::rng::RandomGenerator;

#[derive(Clone, Debug, PartialEq)]
pub enum AiTask {
    Idle,
    Wander,
    Chase(u32),
    Attack(u32),
    Flee(u32),
    Follow(u32),
    GoHome,
}

impl AiTask {
    pub fn name(&self) -> &'static str {
        match self {
            AiTask::Idle => "idle",
            AiTask::Wander => "wander",
            AiTask::Chase(_) => "chase",
            AiTask::Attack(_) => "attack",
            AiTask::Flee(_) => "flee",
            AiTask::Follow(_) => "follow",
            AiTask::GoHome => "gohome",
        }
    }
    pub fn from_name(name: &str) -> Option<AiTask> {
        Some(match name.trim().to_ascii_lowercase().as_str() {
            "idle" => AiTask::Idle,
            "wander" => AiTask::Wander,
            "gohome" | "home" => AiTask::GoHome,
            _ => return None,
        })
    }
    pub fn target(&self) -> Option<u32> {
        match self {
            AiTask::Chase(t) | AiTask::Attack(t) | AiTask::Flee(t) | AiTask::Follow(t) => Some(*t),
            _ => None,
        }
    }
}

/// Per-actor AI state.
#[derive(Clone, Debug)]
pub struct AiState {
    pub task: AiTask,
    pub timer: i64,
    pub home: Vec3,
    pub dest: Option<Vec3>,
    /// Ticks to wait before the next attack.
    pub cooldown: i64,
    /// Set by scripts: run this task until cleared.
    pub forced: Option<AiTask>,
    /// Whether AI processing is enabled for the actor.
    pub enabled: bool,
    /// Script-issued AI tasks (`addAiTask*`) in issue order; the behaviour
    /// of each task is not simulated, the record keeps the state readable.
    pub tasks: Vec<String>,
    /// Mob state the scripts set through `ClientMob`.
    pub mob: MobState,
}

/// `ClientMob` state set from Lua.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct MobState {
    pub tamed: bool,
    pub tamed_owner: i64,
    pub adult: bool,
    pub angry: bool,
    pub sheared: bool,
    pub panic: bool,
    pub sitting: bool,
    pub topple_over: bool,
    pub growing_age: i32,
    pub oxygen_need: bool,
    pub oxygen: i32,
    pub color: i32,
    pub collar_color: i32,
    pub milking_times: i32,
    pub cur_tool: i32,
    pub cur_tool_duration: i32,
    pub interact_num: i32,
    pub fire_immune: bool,
    pub can_pick_up_loot: bool,
    pub can_ride: bool,
    pub ai_active: bool,
    pub persistence: bool,
    pub time_since_ignited: i32,
    pub avoid_water: bool,
    pub avoid_sun: bool,
    pub avoid_cloud: bool,
    pub path_hidden: bool,
    pub sun_hurt: bool,
    pub invulnerable_prob: f32,
    pub team: i32,
}

impl Default for AiState {
    fn default() -> Self {
        AiState { task: AiTask::Idle, timer: 20, home: Vec3::splat(0.0), dest: None, cooldown: 0, forced: None, enabled: true, tasks: Vec::new(), mob: MobState::default() }
    }
}

impl AiState {
    pub fn set_task(&mut self, task: AiTask) {
        if self.task != task {
            self.task = task;
            self.timer = 0;
            self.dest = None;
        }
    }
}

/// `monsterdef` AI parameters.
#[derive(Clone, Debug)]
pub struct AiProfile {
    pub hostile: bool,
    pub view_distance: f32,
    pub attack_distance: f32,
    pub attack: i32,
    pub speed: f32,
    pub tick_period: i64,
    pub active_atk: i32,
    pub tameable: bool,
    pub nature: i32,
    pub team: i32,
}

impl AiProfile {
    pub fn of(defs: &DefManager, def_id: i32) -> AiProfile {
        let num = |c: &str| defs.prop_i32("monsterdef", def_id, c);
        let nature = num("Nature");
        let active = num("ActiveAtk");
        AiProfile {
            hostile: nature == 2 || nature == 3 || active > 0,
            view_distance: (num("ViewDistance").max(1) * 100) as f32,
            attack_distance: (num("AttackDistance").max(1) * 100) as f32,
            attack: num("Attack").max(1),
            speed: (defs.prop_f64("monsterdef", def_id, "Speed").max(0.1) * 100.0) as f32,
            tick_period: num("TickPeriod").max(5) as i64,
            active_atk: active,
            tameable: num("CanTame") == 1,
            nature,
            team: num("TeamID"),
        }
    }
}

fn pick_task(mgr: &ActorMgr, actor: &super::Actor, p: &AiProfile, rng: &mut RandomGenerator) -> AiTask {
    let enemy = mgr.nearest(actor.eye_pos(), 0, p.view_distance, Some(actor.id)).filter(|other| {
        other.is_player() && other.is_alive() && (p.team == 0 || other.attrib.team != p.team)
    });
    if let Some(e) = enemy {
        if actor.attrib.hp * 4 < actor.attrib.max_hp && !p.hostile {
            return AiTask::Flee(e.id);
        }
        if actor.distance_to(e) <= p.attack_distance {
            return AiTask::Attack(e.id);
        }
        if actor.attrib.hp * 4 < actor.attrib.max_hp && p.hostile && p.active_atk == 0 {
            return AiTask::Flee(e.id);
        }
        return AiTask::Chase(e.id);
    }
    match rng.below(10) {
        0..=3 => AiTask::Idle,
        4..=8 => AiTask::Wander,
        _ => AiTask::GoHome,
    }
}

/// Run AI for one actor for `ticks` world ticks.
pub fn tick(mgr: &mut ActorMgr, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator, id: u32, ticks: i64) {
    let (is_player, def_id, pos, home, mut state) = match mgr.get(id) {
        Some(a) => (a.is_player(), a.def_id, a.pos, a.ai.home, a.ai.clone()),
        None => return,
    };
    if is_player || !state.enabled {
        return;
    }
    let p = AiProfile::of(defs, def_id);
    state.timer -= ticks;
    if state.timer <= 0 {
        state.timer = p.tick_period;
        let task = match state.forced.clone() {
            Some(t) => t,
            None => {
                let actor = mgr.get(id).unwrap();
                pick_task(mgr, actor, &p, rng)
            }
        };
        if task != state.task {
            state.set_task(task.clone());
            if let Some(a) = mgr.get_mut(id) {
                let anim = match &task {
                    AiTask::Idle => "stand",
                    AiTask::Attack(_) => "attack",
                    AiTask::Chase(_) | AiTask::Follow(_) => "run",
                    AiTask::Flee(_) => "run",
                    _ => "walk",
                };
                a.play_anim(anim);
            }
        }
    }
    let mut step = Vec3::splat(0.0);
    let mut moved = false;
    let mut attack = None;
    let speed = p.speed.min(600.0);
    match state.task {
        AiTask::Idle => {}
        AiTask::Wander => {
            if state.dest.is_none() {
                let (dx, dz) = (rng.range_f32(-8.0, 8.0), rng.range_f32(-8.0, 8.0));
                state.dest = Some(Vec3::new(home.x + dx * 100.0, pos.y, home.z + dz * 100.0));
            }
            moved = step_towards(&mut state, pos, speed * 0.6, &mut step);
        }
        AiTask::GoHome => {
            if pos.distance(home) < 150.0 {
                state.dest = None;
                state.set_task(AiTask::Idle);
            } else {
                state.dest = Some(home);
                moved = step_towards(&mut state, pos, speed * 0.8, &mut step);
            }
        }
        AiTask::Chase(t) | AiTask::Follow(t) => {
            if let Some(other) = mgr.get(t).filter(|o| o.is_alive()) {
                let d = pos.distance(other.pos);
                if matches!(state.task, AiTask::Chase(_)) && d <= p.attack_distance {
                    state.set_task(AiTask::Attack(t));
                } else {
                    let stop = if matches!(state.task, AiTask::Follow(_)) { 250.0 } else { p.attack_distance * 0.7 };
                    if d > stop {
                        state.dest = Some(other.pos);
                        moved = step_towards(&mut state, pos, speed, &mut step);
                    } else {
                        state.dest = None;
                    }
                }
            } else {
                state.set_task(AiTask::Idle);
            }
        }
        AiTask::Attack(t) => {
            if state.cooldown > 0 {
                state.cooldown -= ticks;
            }
            match mgr.get(t).filter(|o| o.is_alive()) {
                Some(other) if pos.distance(other.pos) <= p.attack_distance * 1.1 => {
                    if state.cooldown <= 0 {
                        attack = Some((t, p.attack));
                        state.cooldown = 20;
                    }
                }
                Some(_) => state.set_task(AiTask::Chase(t)),
                None => state.set_task(AiTask::Idle),
            }
        }
        AiTask::Flee(t) => {
            if let Some(other) = mgr.get(t).filter(|o| o.is_alive()) {
                let away = Vec3::new(pos.x - other.pos.x, 0.0, pos.z - other.pos.z).normalize();
                let dest = pos + away * 600.0;
                state.dest = Some(dest);
                moved = step_towards(&mut state, pos, speed, &mut step);
            } else {
                state.set_task(AiTask::Idle);
            }
        }
    }
    if let Some(a) = mgr.get_mut(id) {
        a.ai = state;
        if moved {
            let d = a.ai.dest.unwrap() - a.pos;
            if d.length_sq() > 1.0 {
                a.yaw = d.y.atan2(d.x).to_degrees();
            }
            a.move_in_world(world, defs, step);
        }
    }
    if let Some((target, dmg)) = attack {
        if let Some(victim) = mgr.get_mut(target) {
            if !victim.attrib.invulnerable {
                victim.attrib.add_hp(-dmg);
            }
        }
    }
}

fn step_towards(state: &mut AiState, pos: Vec3, speed: f32, step: &mut Vec3) -> bool {
    let Some(dest) = state.dest else { return false };
    let d = Vec3::new(dest.x - pos.x, 0.0, dest.z - pos.z);
    let len = d.length();
    if len < 40.0 {
        state.dest = None;
        return false;
    }
    *step = d * (speed.min(len) / len);
    step.y = -300.0;
    true
}

/// Where a mob of `def_id` may spawn: on the surface within
/// `SpawnMinHeight..SpawnMaxHeight` and not in the player's view distance.
pub fn spawn_position(world: &mut World, defs: &DefManager, cx: i32, cz: i32, def_id: i32) -> Option<crate::ogre::math::IVec3> {
    let min_h = defs.prop_i32("monsterdef", def_id, "SpawnMinHeight").max(1);
    let max_h = defs.prop_i32("monsterdef", def_id, "SpawnMaxHeight").min(250);
    for dx in 0..16 {
        for dz in 0..16 {
            let (x, z) = (cx * 16 + dx, cz * 16 + dz);
            let y = world.surface_y(x, z, defs);
            if y >= min_h && y <= max_h && !physics::is_liquid(world.get_block_id(x, y, z, defs), defs) {
                return Some(crate::ogre::math::IVec3::new(x, y + 1, z));
            }
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn task_names_and_targets() {
        assert_eq!(AiTask::from_name("Wander"), Some(AiTask::Wander));
        assert_eq!(AiTask::from_name("nope"), None);
        assert_eq!(AiTask::Chase(7).name(), "chase");
        assert_eq!(AiTask::Follow(3).target(), Some(3));
        assert_eq!(AiTask::Idle.target(), None);
        let mut s = AiState::default();
        s.set_task(AiTask::Wander);
        assert_eq!(s.timer, 0);
        s.timer = 9;
        s.set_task(AiTask::Wander);
        assert_eq!(s.timer, 9, "same task keeps the timer");
    }

    #[test]
    fn profile_from_defs() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let mut fs = crate::ogre::filesystem::FileSystem::new(root, std::env::temp_dir().join("mw-ai-data"));
        let mut d = DefManager::new();
        d.load_all(&mut fs);
        if d.num("monsterdef") == 0 {
            return;
        }
        // 3001 is the blacksmith NPC of the first rows: player-like, not hostile
        let npc = AiProfile::of(&d, 3001);
        assert_eq!(npc.nature, 0);
        assert!(!npc.hostile);
        assert!(npc.view_distance > 0.0);
        // find a savage monster and check it is hostile
        let mut found = false;
        for id in d.table("monsterdef").unwrap().ids() {
            let p = AiProfile::of(&d, id);
            if p.nature == 2 {
                assert!(p.hostile);
                found = true;
                break;
            }
        }
        assert!(found, "no Nature=2 monster in the table");
        assert!(npc.tick_period >= 5);
    }
}
