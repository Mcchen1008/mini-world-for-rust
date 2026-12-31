//! Damage, death and drops — `ClientActor::hurt`, `ActorLiving::die` and
//! the `monsterdef` drop columns.

use crate::game::def::DefManager;
use crate::game::world::{physics, World};
use crate::ogre::math::Vec3;
use crate::util::rng::RandomGenerator;

use super::{ActorMgr, flag};

/// What one `hurt` call did.
#[derive(Clone, Debug, PartialEq)]
pub struct HurtEvent {
    pub victim: u32,
    pub attacker: Option<u32>,
    pub damage: i32,
    pub killed: bool,
}

/// Apply `amount` damage to `victim` (armour of the row reduces it; the
/// attacker is remembered for `TargetHurtee`, the hit pushes the victim
/// back and panics animals).
pub fn hurt(mgr: &mut ActorMgr, defs: &DefManager, victim: u32, amount: i32, attacker: Option<u32>, ranged: bool) -> HurtEvent {
    let _ = defs;
    let from = attacker.and_then(|a| mgr.get(a)).map(|a| a.pos);
    let alive = mgr.get(victim).map(|v| v.is_alive() && !v.attrib.invulnerable).unwrap_or(false);
    if !alive || amount <= 0 {
        return HurtEvent { victim, attacker, damage: 0, killed: mgr.get(victim).map(|v| !v.is_alive()).unwrap_or(false) };
    }
    let Some(v) = mgr.get_mut(victim) else { return HurtEvent { victim, attacker, damage: 0, killed: false } };
    let armor = if ranged { v.ai.profile.armor_range } else { v.ai.profile.armor_melee };
    let damage = ((amount as f32) * 100.0 / (100.0 + armor.max(0) as f32)).round().max(1.0) as i32;
    v.attrib.hp = (v.attrib.hp - damage).max(0);
    v.ai.hurt_by = attacker.filter(|a| *a != victim);
    v.ai.hurt_ticks = 10;
    if !v.is_player() && !v.ai.profile.hostile {
        v.ai.panic_ticks = 100;
        v.ai.mob.panic = true;
    }
    // knockback away from the attacker
    if let Some(from) = from {
        let away = Vec3::new(v.pos.x - from.x, 0.0, v.pos.z - from.z).normalize();
        v.velocity = v.velocity + Vec3::new(away.x * 180.0, 0.0, away.z * 180.0);
    }
    v.play_anim("behurt");
    HurtEvent { victim, attacker, damage, killed: v.attrib.hp == 0 }
}

/// The items a dead mob of this profile drops (odds in 1/10000).
pub fn drops(defs: &DefManager, p: &super::ai::AiProfile, rng: &mut RandomGenerator) -> Vec<(i32, i32)> {
    let mut out = Vec::new();
    for (id, odds, n) in &p.drop_items {
        if rng.below(10000) < (*odds).max(0).min(10000) as u32 {
            out.push((*id, *n));
        }
    }
    for (i, group) in p.drop_group.iter().enumerate() {
        if *group <= 0 || rng.below(10000) >= p.drop_group_odds[i].clamp(0, 10000) as u32 {
            continue;
        }
        for k in 1..=8 {
            let (item, num, prob) = (defs.prop_i32("dropitemdef", *group, &format!("Item{k}")), defs.prop_i32("dropitemdef", *group, &format!("ItemNum{k}")), defs.prop_i32("dropitemdef", *group, &format!("Prob{k}")));
            if item > 0 && num > 0 && (rng.below(10000) as i32) < prob.clamp(0, 10000) {
                out.push((item, num));
            }
        }
    }
    out
}

/// An explosion (creeper `BoomAtk`, bombs, TNT): hurts every actor within
/// `radius` blocks (falloff with distance), destroys weak blocks in the
/// sphere and pushes actors outward. Returns every hurt applied.
pub fn explode(mgr: &mut ActorMgr, world: &mut World, defs: &DefManager, center: Vec3, radius_blocks: i32, damage: i32, attacker: Option<u32>, break_blocks: bool) -> Vec<HurtEvent> {
    let radius = radius_blocks as f32 * physics::BLOCK_SIZE;
    let mut events = Vec::new();
    let ids = mgr.ids();
    for id in ids {
        let Some(a) = mgr.get(id) else { continue };
        if !a.is_alive() {
            continue;
        }
        let d = a.pos.distance(center);
        if d > radius {
            continue;
        }
        let falloff = 1.0 - d / radius;
        let amount = (damage as f32 * (0.4 + 0.6 * falloff)).round() as i32;
        let away = Vec3::new(a.pos.x - center.x, 0.0, a.pos.z - center.z).normalize();
        if let Some(a) = mgr.get_mut(id) {
            a.velocity = a.velocity + Vec3::new(away.x * 400.0 * falloff, 300.0 * falloff, away.z * 400.0 * falloff);
        }
        events.push(hurt(mgr, defs, id, amount, attacker, true));
    }
    if break_blocks {
        let c = crate::ogre::math::coord_div_block(center);
        let r = radius_blocks;
        for x in c.x - r..=c.x + r {
            for y in (c.y - r).max(1)..=(c.y + r).min(250) {
                for z in c.z - r..=c.z + r {
                    let dd = Vec3::new((x - c.x) as f32, (y - c.y) as f32, (z - c.z) as f32).length();
                    if dd > r as f32 + 0.5 {
                        continue;
                    }
                    let id = world.get_block_id(x, y, z, defs);
                    // bedrock (1) and liquids stay
                    if id > 1 && !physics::is_liquid(id, defs) {
                        world.destroy_block(x, y, z, defs);
                    }
                }
            }
        }
    }
    events
}

/// Items the mob picked up (drop actors that touch a living mob with
/// `CanPickUpLoot`): the backpack of a mob is not simulated, so a mob only
/// removes the drop from the world.
pub fn pick_up_loot(mgr: &mut ActorMgr, id: u32) -> bool {
    mgr.get(id).map(|a| a.ai.mob.can_pick_up_loot && a.is_alive()).unwrap_or(false)
}

/// Falling / fire damage applied by the actor tick.
pub fn environment_damage(mgr: &mut ActorMgr, defs: &DefManager, id: u32, amount: i32) -> Option<HurtEvent> {
    let alive = mgr.get(id)?.is_alive();
    if !alive || amount <= 0 {
        return None;
    }
    let e = hurt(mgr, defs, id, amount, None, false);
    if let Some(a) = mgr.get_mut(id) {
        a.set_flag(flag::INFUSE, a.ai.mob.oxygen_need);
    }
    Some(e)
}
