//! Projectiles — arrows, bullets and bombs (`projectiledef.csv`): a
//! lightweight actor flying with gravity, hitting blocks and actors, and
//! exploding for the `AttackType` 1 rows.

use crate::game::def::DefManager;
use crate::game::world::{physics, World};
use crate::ogre::math::Vec3;

use super::{combat, Actor, ActorMgr, ActorKind};

/// A projectile in flight (kept on the actor it belongs to).
#[derive(Clone, Debug, PartialEq)]
pub struct Projectile {
    pub def_id: i32,
    pub owner: u32,
    pub velocity: Vec3,
    pub ticks_left: i64,
    pub attack: i32,
    /// `AttackType`: 0 point, 1 explosion.
    pub explosive: bool,
    pub gravity: f32,
    pub decay: f32,
    /// `TriggerCondition`: 1 actor, 2 block, 3 both, 4 on release, 5 never.
    pub trigger: i32,
    /// `Break`: destroys the block it hits.
    pub break_blocks: bool,
    pub sound: String,
}

/// What one projectile did this tick (for sounds / particles).
#[derive(Clone, Debug, PartialEq)]
pub struct ProjectileEvent {
    pub owner: u32,
    pub pos: Vec3,
    pub sound: String,
    pub exploded: bool,
    pub block: Option<crate::ogre::math::IVec3>,
}

/// Launch a projectile of `def_id` from `origin` along `dir`.
pub fn launch(mgr: &mut ActorMgr, defs: &DefManager, owner: u32, origin: Vec3, dir: Vec3, def_id: i32) -> Option<u32> {
    let num = |c: &str| defs.prop_i32("projectiledef", def_id, c);
    let f = |c: &str| defs.prop_f64("projectiledef", def_id, c) as f32;
    let mut a = Actor::new(0, def_id, "projectile", origin, defs);
    a.kind = ActorKind::Projectile(Projectile {
        def_id,
        owner,
        // table speeds are per second (280 ≈ a slow arrow); per tick ≈ / 20
        velocity: dir.normalize() * (f("InitSpeed") / 20.0),
        ticks_left: 300,
        attack: num("AttackValue").max(0),
        explosive: num("AttackType") == 1,
        // table gravity 3 ≈ a visible but flat arc over 20 blocks
        gravity: f("Gravity") * 0.02,
        decay: (1.0 - f("SpeedDecay") * 0.02).max(0.0),
        trigger: num("TriggerCondition").max(1),
        break_blocks: num("Break") == 1,
        sound: defs.prop_str("projectiledef", def_id, "TriggerSound"),
    });
    a.half = Vec3::splat(15.0);
    Some(mgr.spawn(a))
}

/// Advance every projectile by one tick: move, hit actors / blocks, damage
/// or explode, remove the spent projectile.
pub fn tick(mgr: &mut ActorMgr, world: &mut World, defs: &DefManager) -> Vec<ProjectileEvent> {
    let mut events = Vec::new();
    let ids: Vec<u32> = mgr.actors.values().filter(|a| matches!(a.kind, ActorKind::Projectile(_))).map(|a| a.id).collect();
    for id in ids {
        let Some(a) = mgr.get(id) else { continue };
        let ActorKind::Projectile(p) = &a.kind else { continue };
        let mut p = p.clone();
        let origin = a.pos;
        let half = a.half;
        p.velocity.y -= p.gravity;
        p.velocity = p.velocity * p.decay;
        p.ticks_left -= 1;
        let step = p.velocity;
        let len = step.length();
        let dir = if len > 0.0 { step * (1.0 / len) } else { Vec3::splat(0.0) };
        let mut event = ProjectileEvent { owner: p.owner, pos: origin, sound: p.sound.clone(), exploded: false, block: None };
        // actors along the step
        let mut hit_actor = None;
        if matches!(p.trigger, 1 | 3 | 4) {
            let mut best = f32::MAX;
            for other in mgr.actors.values() {
                if other.id == id || other.id == p.owner || !other.is_alive() {
                    continue;
                }
                let along = (other.pos - origin).dot(dir);
                if along < 0.0 || along > len + other.half.length() {
                    continue;
                }
                let gap = (origin + dir * along.clamp(0.0, len)).distance(other.pos);
                if gap <= other.half.length() + 20.0 && along < best {
                    best = along;
                    hit_actor = Some(other.id);
                }
            }
        }
        if let Some(victim) = hit_actor {
            combat::hurt(mgr, defs, victim, p.attack, Some(p.owner), true);
            event.pos = origin + dir * len;
        } else {
            let moved = physics::sweep_aabb(world, defs, origin, half, step);
            event.pos = moved.position;
            if moved.blocked[0] || moved.blocked[1] || moved.blocked[2] {
                if matches!(p.trigger, 2 | 3 | 4) {
                    let probe = moved.position + dir * 30.0;
                    let b = crate::ogre::math::coord_div_block(probe);
                    if world.get_block_id(b.x, b.y, b.z, defs) > 0 {
                        event.block = Some(b);
                    }
                }
            } else if let Some(a) = mgr.get_mut(id) {
                a.pos = moved.position;
                a.yaw = step.y.atan2(step.x).to_degrees();
                a.kind = ActorKind::Projectile(p);
                continue;
            }
        }
        if let Some(b) = event.block {
            if p.break_blocks && world.get_block_id(b.x, b.y, b.z, defs) > 1 {
                world.destroy_block(b.x, b.y, b.z, defs);
            }
        }
        if p.explosive && (hit_actor.is_some() || event.block.is_some() || p.ticks_left <= 0 || p.trigger == 4) {
            combat::explode(mgr, world, defs, event.pos, 3, p.attack, Some(p.owner), true);
            event.exploded = true;
        }
        events.push(event);
        mgr.actors.remove(&id);
    }
    events
}
