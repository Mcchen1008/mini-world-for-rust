//! Mob behaviour: the prioritised task list the scripts build with
//! `ClientMob:addAiTask*` (the original `AIStyle` / `AI*Task` classes).
//!
//! Every task entry has a priority (the first script argument; smaller runs
//! first), parameters and per-entry state. Each tick the executor keeps the
//! running task while its continue condition holds, otherwise the first
//! entry — in priority order — whose start condition holds takes over
//! (Minecraft-style `EntityAITasks`). The active task then decides where the
//! mob walks, what it looks at, whether it attacks, lays an egg or mates.
//!
//! Tasks that only set a capability (`Swimming`, `Sit`, `RestrictSun`) never
//! take control; tasks whose behaviour is not simulated (`WizardFly`,
//! `GhostBumpAttack`, …) are kept in the list but stay dormant so lower
//! priority tasks still run.

use crate::game::def::DefManager;
use crate::game::world::{physics, World};
use crate::ogre::math::Vec3;
use crate::util::rng::RandomGenerator;

use super::{flag, Actor, ActorMgr};

/// One value of a task's parameter list, in script order.
#[derive(Clone, Debug, PartialEq)]
pub enum TaskArg {
    Num(f64),
    Bool(bool),
    Str(String),
}

impl TaskArg {
    pub fn num(&self) -> f64 {
        match self {
            TaskArg::Num(n) => *n,
            TaskArg::Bool(b) => {
                if *b {
                    1.0
                } else {
                    0.0
                }
            }
            TaskArg::Str(s) => s.trim().parse().unwrap_or(0.0),
        }
    }
}

/// The task kinds whose behaviour is simulated. Everything the scripts
/// register but that is not listed here is kept as [`TaskKind::Dormant`].
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum TaskKind {
    Swimming,
    Wander,
    LookIdle,
    WatchClosest,
    Panic,
    TargetHurtee,
    TargetNearest,
    TargetSpecificEntity,
    TargetNonTamed,
    TargetOwnerHurtee,
    TargetOwnerHurter,
    Tempt,
    FollowOwner,
    FollowParent,
    Beg,
    RandSwim,
    FearPlayer,
    Atk,
    ProjectileAttack,
    BoomAtk,
    Sit,
    FleeSun,
    Separate,
    Mate,
    LayEggs,
    EatGrass,
    Dormant,
}

impl TaskKind {
    /// The task registered as `actor:addAiTask<name>(...)`.
    pub fn from_name(name: &str) -> TaskKind {
        match name {
            "Swimming" => TaskKind::Swimming,
            "Wander" | "PetWander" | "FollowDirection" | "RandFly" | "MoveTowardsRestriction" => TaskKind::Wander,
            "LookIdle" => TaskKind::LookIdle,
            "WatchClosest" => TaskKind::WatchClosest,
            "Panic" | "PlayerPanic" | "ItemPanic" | "SeparatePanic" => TaskKind::Panic,
            "TargetHurtee" => TaskKind::TargetHurtee,
            "TargetNearest" => TaskKind::TargetNearest,
            "TargetSpecificEntity" => TaskKind::TargetSpecificEntity,
            "TargetNonTamed" => TaskKind::TargetNonTamed,
            "TargetOnwnerHurtee" => TaskKind::TargetOwnerHurtee,
            "TargetOnwnerHurter" => TaskKind::TargetOwnerHurter,
            "Tempt" | "FishBeg" | "FlyBeg" => TaskKind::Tempt,
            "FollowOwner" | "PetFollowOwner" => TaskKind::FollowOwner,
            "FollowParent" => TaskKind::FollowParent,
            "Beg" => TaskKind::Beg,
            "RandSwim" => TaskKind::RandSwim,
            "FearPlayer" => TaskKind::FearPlayer,
            "Atk" | "FishAttack" | "FlyAttack" | "JumpAttack" | "LeopardAtk" => TaskKind::Atk,
            // the `addAI*` family of the scripts: approach a block type, patrol
            // a home range, dodge, climb, steal … — all movement without a
            // target, so they wander
            "AttractBlock" | "PosWander" | "HomeRankWander" | "Evade" | "ClimbTree" | "Thief" => TaskKind::Wander,
            "SavageSleep" => TaskKind::Sit,
            "Warning" | "BananaFan" | "BananaFanTamed" => TaskKind::LookIdle,
            "ProjectileAttack" | "ArrowAttack" | "WizardProjectileAttack" | "GhostBombAttack" | "GhostIceAttack" => TaskKind::ProjectileAttack,
            "BoomAtk" => TaskKind::BoomAtk,
            "Sit" => TaskKind::Sit,
            "FleeSun" => TaskKind::FleeSun,
            "Separate" | "Combine" => TaskKind::Separate,
            "Mate" => TaskKind::Mate,
            "LayEggs" | "LayEggInNest" => TaskKind::LayEggs,
            "EatGrass" | "EatLeaf" | "EatFeedBlock" => TaskKind::EatGrass,
            _ => TaskKind::Dormant,
        }
    }
}

/// Everything the executor needs to know about one task.
#[derive(Clone, Debug, PartialEq)]
pub struct TaskEntry {
    pub kind: TaskKind,
    pub priority: i32,
    /// Numeric parameters after the priority (booleans are 0 / 1).
    pub params: Vec<f64>,
    pub texts: Vec<String>,
    pub running: bool,
    /// Ticks since the task started.
    pub timer: i64,
    /// Ticks before the task may start / fire again.
    pub cooldown: i64,
    /// Position chosen by `Wander` / `RandSwim`.
    pub dest: Option<Vec3>,
}

impl TaskEntry {
    fn param(&self, i: usize, def: f64) -> f64 {
        self.params.get(i).copied().unwrap_or(def)
    }
    /// Speed multiplier relative to the mob's base speed.
    fn speed_mult(&self) -> f32 {
        self.param(0, 1.0).max(0.05) as f32
    }
}

/// Add the task a script requested with `actor:addAiTask<name>(...)`;
/// `args` are the arguments after the method name (the first is the priority).
pub fn add(ai: &mut super::ai::AiState, name: &str, args: &[TaskArg]) {
    let priority = args.first().map(|a| a.num() as i32).unwrap_or(1);
    let kind = TaskKind::from_name(name);
    let mut params = Vec::new();
    let mut texts = Vec::new();
    for a in args.iter().skip(1) {
        match a {
            TaskArg::Num(n) => params.push(*n),
            TaskArg::Bool(b) => params.push(if *b { 1.0 } else { 0.0 }),
            TaskArg::Str(s) => texts.push(s.clone()),
        }
    }
    // scripts re-run `SetAi` after a growth stage change: replace, not stack
    if let Some(old) = ai.tasks.iter_mut().find(|t| t.kind == kind) {
        if old.priority == priority && old.params == params {
            return;
        }
        old.priority = priority;
        old.params = params;
        old.texts = texts;
        old.running = false;
        old.dest = None;
        ai.tasks.sort_by(|a, b| a.priority.cmp(&b.priority));
        return;
    }
    if ai.tasks.len() >= 64 {
        ai.tasks.remove(0);
    }
    ai.tasks.push(TaskEntry { kind, priority, params, texts, running: false, timer: 0, cooldown: 0, dest: None });
    ai.tasks.sort_by(|a, b| a.priority.cmp(&b.priority));
}

/// What the active task made the mob do this tick.
#[derive(Default, Debug)]
pub struct TaskOutput {
    /// Walk here (absolute units), if any.
    pub dest: Option<Vec3>,
    /// Walking speed in units per tick (`None` = stand still).
    pub speed: Option<f32>,
    pub look_at: Option<Vec3>,
    pub anim: Option<&'static str>,
    /// Melee attack this actor.
    pub attack: Option<u32>,
    /// Launch a projectile (table id) at this actor.
    pub ranged: Option<(u32, i32)>,
    /// Explode (creepers).
    pub boom: bool,
    /// Lay the egg item of the `LayEggs` parameters.
    pub lay_egg: Option<(i32, i32)>,
    pub mate_with: Option<u32>,
}

// ---- target searches -------------------------------------------------------

fn nearest_player<'a>(mgr: &'a ActorMgr, me: &Actor, radius: f32) -> Option<&'a Actor> {
    mgr.actors
        .values()
        .filter(|a| a.is_player() && a.is_alive() && a.pos.distance(me.pos) <= radius)
        .min_by(|a, b| a.pos.distance(me.pos).partial_cmp(&b.pos.distance(me.pos)).unwrap_or(std::cmp::Ordering::Equal))
}

fn nearest_of_def<'a>(mgr: &'a ActorMgr, me: &Actor, def_id: i32, radius: f32, non_tamed: bool) -> Option<&'a Actor> {
    mgr.actors
        .values()
        .filter(|a| a.id != me.id && a.is_alive() && (def_id == 0 || a.def_id == def_id) && (!non_tamed || !a.ai.mob.tamed) && a.pos.distance(me.pos) <= radius)
        .min_by(|a, b| a.pos.distance(me.pos).partial_cmp(&b.pos.distance(me.pos)).unwrap_or(std::cmp::Ordering::Equal))
}

fn owner_actor<'a>(mgr: &'a ActorMgr, me: &Actor) -> Option<&'a Actor> {
    mgr.actors.values().find(|a| a.is_player() && a.player_uin == me.ai.owner)
}

/// Whoever hurt the owner (`hurtee`) or whoever the owner hurt (`hurter`).
fn owner_target(mgr: &ActorMgr, me: &Actor, hurtee: bool) -> Option<u32> {
    let owner = owner_actor(mgr, me)?;
    let other = if hurtee { owner.ai.hurt_by } else { owner.ai.target };
    other.filter(|&o| mgr.get(o).is_some_and(|a| a.is_alive()))
}

/// The player holding `item` within `radius`.
fn player_holding<'a>(mgr: &'a ActorMgr, me: &Actor, item: i32, radius: f32) -> Option<&'a Actor> {
    mgr.players().into_iter().find(|p| p.held_item == Some(item) && p.pos.distance(me.pos) <= radius)
}

fn nearest_lover(mgr: &ActorMgr, me: &Actor) -> Option<u32> {
    mgr.actors.values().find(|a| a.id != me.id && a.def_id == me.def_id && a.is_alive() && a.ai.love_ticks > 0).map(|a| a.id)
}

fn see_sky(world: &mut World, defs: &DefManager, pos: Vec3) -> bool {
    let b = crate::ogre::math::coord_div_block(pos);
    world.can_block_see_sky(b.x, b.y, b.z, defs)
}

// ---- start / continue conditions ------------------------------------------

fn should_start(mgr: &ActorMgr, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator, me: &Actor, ai: &super::ai::AiState, t: &TaskEntry) -> bool {
    let p = &ai.profile;
    match t.kind {
        TaskKind::Swimming | TaskKind::Sit | TaskKind::Dormant => false,
        TaskKind::TargetHurtee => ai.hurt_by.is_some_and(|h| mgr.get(h).is_some_and(|a| a.is_alive())),
        TaskKind::TargetNearest => {
            let chance = t.param(2, 1.0) as f32;
            nearest_player(mgr, me, p.view_distance).is_some() && (chance >= 1.0 || rng.chance(chance as f64))
        }
        TaskKind::TargetSpecificEntity | TaskKind::TargetNonTamed => {
            nearest_of_def(mgr, me, t.param(0, 0.0) as i32, (t.param(1, 10.0) * 100.0) as f32, t.kind == TaskKind::TargetNonTamed).is_some()
        }
        TaskKind::TargetOwnerHurtee => owner_target(mgr, me, true).is_some(),
        TaskKind::TargetOwnerHurter => owner_target(mgr, me, false).is_some(),
        TaskKind::Tempt => t.param(1, 0.0) != 0.0 && player_holding(mgr, me, t.param(1, 0.0) as i32, 1000.0).is_some(),
        TaskKind::FollowOwner => me.ai.owner != 0 && owner_actor(mgr, me).is_some_and(|o| me.pos.distance(o.pos) > (t.param(1, 200.0) * 1.0) as f32),
        TaskKind::FollowParent => !me.ai.mob.adult && nearest_of_def(mgr, me, me.def_id, 1000.0, false).is_some_and(|o| me.pos.distance(o.pos) > 250.0),
        TaskKind::Beg => t.param(1, 0.0) != 0.0 && player_holding(mgr, me, t.param(1, 0.0) as i32, t.param(2, 800.0) as f32).is_some(),
        TaskKind::Wander | TaskKind::RandSwim | TaskKind::LookIdle | TaskKind::EatGrass => t.cooldown <= 0 && rng.below(match t.kind {
            TaskKind::Wander => 12,
            TaskKind::RandSwim => 40,
            TaskKind::LookIdle => 20,
            _ => 60,
        }) == 0,
        TaskKind::WatchClosest => nearest_player(mgr, me, t.param(0, 600.0) as f32).is_some(),
        TaskKind::Panic => ai.panic_ticks > 0,
        TaskKind::FearPlayer => nearest_player(mgr, me, t.param(0, 400.0) as f32).is_some(),
        TaskKind::Atk | TaskKind::ProjectileAttack | TaskKind::BoomAtk => ai.target.is_some_and(|x| mgr.get(x).is_some_and(|a| a.is_alive())),
        TaskKind::FleeSun => world.is_daytime() && see_sky(world, defs, me.pos),
        TaskKind::Separate => nearest_of_def(mgr, me, me.def_id, t.param(0, 30.0) as f32 * 100.0, false).is_some(),
        TaskKind::Mate => me.ai.love_ticks > 0 && nearest_lover(mgr, me).is_some(),
        TaskKind::LayEggs => me.ai.love_ticks > 0 && t.cooldown <= 0,
    }
}

fn should_continue(mgr: &ActorMgr, world: &mut World, defs: &DefManager, me: &Actor, ai: &super::ai::AiState, t: &TaskEntry) -> bool {
    let p = &ai.profile;
    match t.kind {
        TaskKind::Wander | TaskKind::RandSwim => t.dest.is_some(),
        TaskKind::LookIdle => t.timer < 60,
        TaskKind::WatchClosest => t.timer < 100 && nearest_player(mgr, me, t.param(0, 600.0) as f32).is_some(),
        TaskKind::Panic => ai.panic_ticks > 0,
        TaskKind::TargetHurtee | TaskKind::TargetNearest | TaskKind::TargetSpecificEntity | TaskKind::TargetNonTamed | TaskKind::TargetOwnerHurtee | TaskKind::TargetOwnerHurter => {
            ai.target.is_some_and(|x| mgr.get(x).is_some_and(|a| a.is_alive() && me.pos.distance(a.pos) <= p.view_distance * 2.0))
        }
        TaskKind::Tempt => t.param(1, 0.0) != 0.0 && player_holding(mgr, me, t.param(1, 0.0) as i32, 1200.0).is_some(),
        TaskKind::FollowOwner => me.ai.owner != 0 && owner_actor(mgr, me).is_some_and(|o| me.pos.distance(o.pos) > 120.0),
        TaskKind::FollowParent => !me.ai.mob.adult && nearest_of_def(mgr, me, me.def_id, 1000.0, false).is_some_and(|o| me.pos.distance(o.pos) > 150.0),
        TaskKind::Beg => t.timer < 80,
        TaskKind::FearPlayer => nearest_player(mgr, me, 600.0).is_some(),
        TaskKind::Atk | TaskKind::ProjectileAttack | TaskKind::BoomAtk => ai.target.is_some_and(|x| mgr.get(x).is_some_and(|a| a.is_alive() && me.pos.distance(a.pos) <= p.view_distance * 2.0)),
        TaskKind::FleeSun => world.is_daytime() && see_sky(world, defs, me.pos),
        TaskKind::Separate => nearest_of_def(mgr, me, me.def_id, t.param(0, 30.0) as f32 * 100.0, false).is_some(),
        TaskKind::Mate => me.ai.love_ticks > 0 && nearest_lover(mgr, me).is_some(),
        TaskKind::LayEggs => false,
        TaskKind::EatGrass => t.timer < 40,
        TaskKind::Swimming | TaskKind::Sit | TaskKind::Dormant => false,
    }
}

// ---- the executor ---------------------------------------------------------

/// Targeting tasks only pick a target and yield at once, so the attack task
/// registered after them can take over in the same tick.
fn is_instant(kind: TaskKind) -> bool {
    matches!(kind, TaskKind::TargetHurtee | TaskKind::TargetNearest | TaskKind::TargetSpecificEntity | TaskKind::TargetNonTamed | TaskKind::TargetOwnerHurtee | TaskKind::TargetOwnerHurter)
}

/// Run the task list of actor `id` for one tick; returns what the mob did.
pub fn tick(mgr: &mut ActorMgr, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator, id: u32) -> TaskOutput {
    let mut out = TaskOutput::default();
    let Some(me) = mgr.get(id) else { return out };
    if me.is_player() || !me.ai.enabled || !me.is_alive() {
        return out;
    }
    let mut ai = me.ai.clone();
    if ai.mob.sitting {
        out.anim = Some("sitdown");
        return finish(mgr, id, ai, out);
    }
    for t in &ai.tasks {
        if t.kind == TaskKind::Swimming {
            ai.can_swim = true;
        }
    }
    ai.hurt_ticks = ai.hurt_ticks.saturating_sub(1);
    ai.panic_ticks = ai.panic_ticks.saturating_sub(1);
    ai.love_ticks = ai.love_ticks.saturating_sub(1);
    for t in ai.tasks.iter_mut() {
        t.timer += 1;
        t.cooldown = t.cooldown.saturating_sub(1);
    }
    // the running task keeps control while it wants to
    let mut running = ai.tasks.iter().position(|t| t.running);
    if let Some(i) = running {
        let t = ai.tasks[i].clone();
        if !should_continue(mgr, world, defs, me, &ai, &t) {
            stop(&mut ai, i);
            running = None;
        }
    }
    // a task of higher priority (or any, when nothing runs) may start;
    // targeting tasks hand their target over and step aside right away
    let mut active = running;
    for _ in 0..4 {
        let Some(i) = next_task(mgr, world, defs, rng, me, &ai, active) else { break };
        if let Some(r) = active {
            stop(&mut ai, r);
        }
        ai.tasks[i].running = true;
        ai.tasks[i].timer = 0;
        ai.tasks[i].cooldown = 0;
        let t = ai.tasks[i].clone();
        if !is_instant(t.kind) {
            active = Some(i);
            break;
        }
        apply_target(mgr, me, &mut ai, &t);
        stop(&mut ai, i);
        // the next wanting task may start now
        active = None;
    }
    let Some(active) = active else {
        return finish(mgr, id, ai, out);
    };
    let t = ai.tasks[active].clone();
    let pos = me.pos;
    let base = ai.profile.speed;
    match t.kind {
        TaskKind::Wander => {
            if ai.tasks[active].dest.is_none() {
                let range = (t.param(1, 8.0) as f32 * 100.0).max(300.0);
                let (dx, dz) = (rng.range_f32(-range, range), rng.range_f32(-range, range));
                ai.tasks[active].dest = Some(Vec3::new(ai.home.x + dx, pos.y, ai.home.z + dz));
            }
            out.dest = ai.tasks[active].dest;
            out.speed = Some(base * t.speed_mult() * 0.7);
            out.anim = Some("walk");
        }
        TaskKind::RandSwim => {
            if ai.tasks[active].dest.is_none() {
                let range = (t.param(0, 50.0) as f32 * 100.0).max(200.0);
                let (dx, dz) = (rng.range_f32(-range, range), rng.range_f32(-range, range));
                ai.tasks[active].dest = Some(Vec3::new(ai.home.x + dx, pos.y, ai.home.z + dz));
            }
            out.dest = ai.tasks[active].dest;
            out.speed = Some(base * 0.5);
            out.anim = Some("walk");
        }
        TaskKind::LookIdle => {
            if t.timer % 30 == 1 {
                out.look_at = Some(pos + Vec3::from_yaw_pitch(rng.range_f32(-180.0, 180.0), rng.range_f32(-20.0, 20.0)) * 500.0);
            }
            out.anim = Some("stand");
        }
        TaskKind::WatchClosest | TaskKind::Beg => {
            let target = if t.kind == TaskKind::WatchClosest {
                nearest_player(mgr, me, t.param(0, 600.0) as f32)
            } else {
                player_holding(mgr, me, t.param(1, 0.0) as i32, t.param(2, 800.0) as f32)
            };
            out.look_at = target.map(|p| p.pos + Vec3::new(0.0, 70.0, 0.0));
            out.anim = Some("stand");
        }
        TaskKind::Panic => {
            let threat = ai.hurt_by.and_then(|h| mgr.get(h)).map(|a| a.pos).unwrap_or_else(|| pos + Vec3::from_yaw_pitch(rng.range_f32(-180.0, 180.0), 0.0) * 300.0);
            let away = Vec3::new(pos.x - threat.x, 0.0, pos.z - threat.z).normalize();
            out.dest = Some(pos + away * 500.0);
            out.speed = Some(base * t.speed_mult().max(1.0));
            out.anim = Some("run");
        }
        TaskKind::FearPlayer => {
            if let Some(p) = nearest_player(mgr, me, 600.0) {
                let away = Vec3::new(pos.x - p.pos.x, 0.0, pos.z - p.pos.z).normalize();
                out.dest = Some(pos + away * 500.0);
                out.speed = Some(base * t.speed_mult().max(1.0));
            }
            out.anim = Some("run");
        }
        TaskKind::Tempt => {
            if let Some(p) = player_holding(mgr, me, t.param(1, 0.0) as i32, 1200.0) {
                if me.pos.distance(p.pos) > 200.0 {
                    out.dest = Some(p.pos);
                    out.speed = Some(base * t.speed_mult());
                }
                out.look_at = Some(p.pos + Vec3::new(0.0, 70.0, 0.0));
            }
            out.anim = Some(if out.dest.is_some() { "walk" } else { "stand" });
        }
        TaskKind::FollowOwner | TaskKind::FollowParent => {
            let leader = if t.kind == TaskKind::FollowOwner { owner_actor(mgr, me) } else { nearest_of_def(mgr, me, me.def_id, 1000.0, false) };
            if let Some(l) = leader {
                let d = pos.distance(l.pos);
                let min_d = t.param(1, 250.0) as f32;
                let max_d = t.param(2, 1000.0) as f32;
                if d > max_d {
                    out.dest = Some(l.pos);
                    out.speed = Some(base * t.speed_mult());
                } else if d > min_d {
                    out.dest = Some(l.pos);
                    out.speed = Some(base * t.speed_mult() * 0.8);
                }
            }
            out.anim = Some(if out.dest.is_some() { "walk" } else { "stand" });
        }
        TaskKind::Atk | TaskKind::ProjectileAttack | TaskKind::BoomAtk => {
            let Some(victim) = ai.target.and_then(|x| mgr.get(x)).filter(|v| v.is_alive()) else {
                ai.target = None;
                stop(&mut ai, active);
                return finish(mgr, id, ai, out);
            };
            let d = pos.distance(victim.pos);
            let reach = ai.profile.attack_distance.max(160.0);
            out.look_at = Some(victim.pos + Vec3::new(0.0, 60.0, 0.0));
            if t.kind == TaskKind::BoomAtk {
                if d <= 450.0 {
                    out.boom = true;
                } else {
                    out.dest = Some(victim.pos);
                    out.speed = Some(base * t.speed_mult());
                }
                out.anim = Some("run");
            } else if t.kind == TaskKind::ProjectileAttack {
                let max_r = t.param(2, 20.0) as f32 * 100.0;
                if d <= max_r {
                    if t.cooldown <= 0 {
                        out.ranged = Some((victim.id, t.param(5, 0.0) as i32));
                        ai.tasks[active].cooldown = t.param(3, 60.0).max(10.0) as i64;
                    }
                    out.anim = Some("attack");
                } else {
                    out.dest = Some(victim.pos);
                    out.speed = Some(base * t.speed_mult());
                    out.anim = Some("run");
                }
            } else if d <= reach {
                if t.cooldown <= 0 {
                    out.attack = Some(victim.id);
                    ai.tasks[active].cooldown = attack_interval(defs, me.def_id);
                }
                out.anim = Some("attack");
            } else {
                out.dest = Some(victim.pos);
                out.speed = Some(base * t.speed_mult());
                out.anim = Some("run");
            }
        }
        TaskKind::FleeSun => {
            // walk away from the sunlit spot; any direction out of the light
            // will do, so head for the home position (usually shaded)
            out.dest = Some(ai.home);
            out.speed = Some(base * t.speed_mult());
            out.anim = Some("run");
        }
        TaskKind::Separate => {
            if let Some(o) = nearest_of_def(mgr, me, me.def_id, t.param(0, 30.0) as f32 * 100.0, false) {
                let away = Vec3::new(pos.x - o.pos.x, 0.0, pos.z - o.pos.z).normalize();
                out.dest = Some(pos + away * 200.0);
                out.speed = Some(base);
            }
            out.anim = Some("walk");
        }
        TaskKind::Mate => {
            if let Some(l) = nearest_lover(mgr, me).and_then(|l| mgr.get(l)) {
                if pos.distance(l.pos) > 150.0 {
                    out.dest = Some(l.pos);
                    out.speed = Some(base * t.speed_mult());
                    out.anim = Some("walk");
                } else {
                    out.mate_with = Some(l.id);
                    out.anim = Some("idleaction2");
                }
            }
        }
        TaskKind::LayEggs => {
            out.lay_egg = Some((t.texts.first().and_then(|s| s.parse().ok()).unwrap_or(0), 1));
            ai.tasks[active].cooldown = t.param(0, 6000.0).max(100.0) as i64;
            ai.love_ticks = 0;
        }
        TaskKind::EatGrass => {
            out.anim = Some("idleaction");
            if t.timer >= 40 {
                ai.tasks[active].cooldown = 200;
                stop(&mut ai, active);
            }
        }
        TaskKind::Swimming | TaskKind::Sit | TaskKind::Dormant => {}
        TaskKind::TargetHurtee | TaskKind::TargetNearest | TaskKind::TargetSpecificEntity | TaskKind::TargetNonTamed | TaskKind::TargetOwnerHurtee | TaskKind::TargetOwnerHurter => {}
    }
    finish(mgr, id, ai, out)
}

/// A targeting task's effect: remember whom to fight.
fn apply_target(mgr: &ActorMgr, me: &Actor, ai: &mut super::ai::AiState, t: &TaskEntry) {
    ai.target = match t.kind {
        TaskKind::TargetHurtee => ai.hurt_by,
        TaskKind::TargetNearest => nearest_player(mgr, me, ai.profile.view_distance).map(|p| p.id),
        TaskKind::TargetSpecificEntity | TaskKind::TargetNonTamed => nearest_of_def(mgr, me, t.param(0, 0.0) as i32, (t.param(1, 10.0) * 100.0) as f32, t.kind == TaskKind::TargetNonTamed).map(|a| a.id),
        TaskKind::TargetOwnerHurtee | TaskKind::TargetOwnerHurter => owner_target(mgr, me, t.kind == TaskKind::TargetOwnerHurtee),
        _ => ai.target,
    };
}

/// The task to start: the first entry (in priority order) whose start
/// condition holds and that outranks the running one.
fn next_task(mgr: &ActorMgr, world: &mut World, defs: &DefManager, rng: &mut RandomGenerator, me: &Actor, ai: &super::ai::AiState, running: Option<usize>) -> Option<usize> {
    let limit = running.map(|r| ai.tasks[r].priority).unwrap_or(i32::MAX);
    for (i, t) in ai.tasks.iter().enumerate() {
        if t.running || t.priority >= limit {
            continue;
        }
        if should_start(mgr, world, defs, rng, me, ai, t) {
            return Some(i);
        }
    }
    None
}

fn stop(ai: &mut super::ai::AiState, i: usize) {
    ai.tasks[i].running = false;
    ai.tasks[i].dest = None;
    ai.tasks[i].timer = 0;
}

/// Ticks between two melee hits: the row's `AttackAnimTicks` (1/20 s each).
pub fn attack_interval(defs: &DefManager, def_id: i32) -> i64 {
    defs.prop_i32("monsterdef", def_id, "AttackAnimTicks").max(10) as i64
}

fn finish(mgr: &mut ActorMgr, id: u32, ai: super::ai::AiState, out: TaskOutput) -> TaskOutput {
    if let Some(a) = mgr.get_mut(id) {
        a.ai = ai;
        if let Some(anim) = out.anim {
            // one-shot actions (attack, hurt) restart only when asked for
            // again after they played; loops are simply kept
            if a.anim != anim && (a.play_ticks >= 30 || !matches!(a.anim.as_str(), "attack" | "behurt" | "idleaction" | "idleaction2")) {
                a.play_anim(anim);
            }
        }
    }
    out
}

/// The walking part of a tick: moves the actor toward `dest` at `speed`
/// (units per tick) with gravity, jumping one block when blocked.
pub fn walk(mgr: &mut ActorMgr, world: &mut World, defs: &DefManager, id: u32, dest: Vec3, speed: f32) -> bool {
    let Some(a) = mgr.get(id) else { return false };
    let (pos, half, on_ground) = (a.pos, a.half, a.is_on_ground());
    let d = Vec3::new(dest.x - pos.x, 0.0, dest.z - pos.z);
    let len = d.length();
    if len < 40.0 {
        return false;
    }
    let mut step = d * (speed.min(len) / len);
    step.y = -300.0;
    let probe = physics::sweep_aabb(world, defs, pos, half, Vec3::new(step.x, 0.0, step.z));
    if (probe.blocked[0] || probe.blocked[2]) && on_ground {
        // hop up a block
        step.y = 420.0;
    }
    let Some(a) = mgr.get_mut(id) else { return false };
    a.yaw = d.y.atan2(d.x).to_degrees();
    let r = a.move_in_world(world, defs, step);
    let _ = r;
    mgr.get_mut(id).map(|a| a.set_flag(flag::RUN, speed > 300.0));
    true
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tasks_are_sorted_and_not_duplicated() {
        let mut ai = super::super::ai::AiState::default();
        add(&mut ai, "LookIdle", &[TaskArg::Num(9.0)]);
        add(&mut ai, "Swimming", &[TaskArg::Num(1.0)]);
        add(&mut ai, "Wander", &[TaskArg::Num(7.0), TaskArg::Num(1.0)]);
        assert_eq!(ai.tasks.iter().map(|t| t.kind).collect::<Vec<_>>(), vec![TaskKind::Swimming, TaskKind::Wander, TaskKind::LookIdle]);
        // the same registration again keeps one entry
        add(&mut ai, "Wander", &[TaskArg::Num(7.0), TaskArg::Num(1.0)]);
        assert_eq!(ai.tasks.len(), 3);
        // booleans and strings are kept
        add(&mut ai, "Tempt", &[TaskArg::Num(5.0), TaskArg::Num(1.25), TaskArg::Num(229.0), TaskArg::Bool(false)]);
        let tempt = ai.tasks.iter().find(|t| t.kind == TaskKind::Tempt).unwrap();
        assert_eq!(tempt.params, vec![1.25, 229.0, 0.0]);
        add(&mut ai, "GhostBumpAttack", &[TaskArg::Num(3.0), TaskArg::Num(2000.0)]);
        assert!(ai.tasks.iter().any(|t| t.kind == TaskKind::Dormant));
        assert_eq!(ai.tasks.iter().map(|t| t.priority).collect::<Vec<_>>(), vec![1, 3, 5, 7, 9]);
    }

    #[test]
    fn unknown_tasks_are_dormant() {
        assert_eq!(TaskKind::from_name("GhostBumpAttack"), TaskKind::Dormant);
        assert_eq!(TaskKind::from_name("Milking"), TaskKind::Dormant);
        assert_eq!(TaskKind::from_name("TargetOnwnerHurter"), TaskKind::TargetOwnerHurter);
    }
}
