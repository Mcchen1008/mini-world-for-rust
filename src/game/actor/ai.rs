//! Mob data: the `ClientMob` state the scripts set, the `monsterdef`
//! parameters the behaviour works with, and spawn position search. The
//! behaviour itself is the task list executor in [`super::tasks`].

use crate::game::def::DefManager;
use crate::game::world::{physics, World};
use crate::ogre::math::Vec3;

/// `ClientMob` state set from Lua.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct MobState {
    pub tamed: bool,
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

/// Per-actor AI state.
#[derive(Clone, Debug)]
pub struct AiState {
    /// The script-registered task list (`addAiTask*`), by priority.
    pub tasks: Vec<super::tasks::TaskEntry>,
    pub home: Vec3,
    /// Actor the mob is fighting.
    pub target: Option<u32>,
    /// Actor that hurt the mob last (for `TargetHurtee`).
    pub hurt_by: Option<u32>,
    pub hurt_ticks: i64,
    pub panic_ticks: i64,
    /// Ticks of "in love" (breeding).
    pub love_ticks: i64,
    /// `uin` of the taming player (0 = wild).
    pub owner: i64,
    pub can_swim: bool,
    /// `tryMoveToXYZ`: walk there at this speed multiplier.
    pub goto: Option<(Vec3, f32)>,
    /// Set by scripts through `setAiTask`.
    pub forced: Option<String>,
    /// Whether AI processing is enabled for the actor.
    pub enabled: bool,
    /// Row parameters of the mob (`monsterdef`).
    pub profile: AiProfile,
    /// Mob state the scripts set through `ClientMob`.
    pub mob: MobState,
}

impl Default for AiState {
    fn default() -> Self {
        AiState { tasks: Vec::new(), home: Vec3::splat(0.0), target: None, hurt_by: None, hurt_ticks: 0, panic_ticks: 0, love_ticks: 0, owner: 0, can_swim: false, goto: None, forced: None, enabled: true, profile: AiProfile::default(), mob: MobState::default() }
    }
}

/// `monsterdef` parameters the behaviour works with.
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
    pub breedable: bool,
    pub rideable: bool,
    pub nature: i32,
    pub team: i32,
    /// `Type`: 0 monster, 1 animal, 2 rare animal, 3 water, 4 vehicle, 5 villager, 6 boss, 7 npc, 8 flying, 9 ball, 10 new villager.
    pub mob_type: i32,
    /// Entity model directory (`Model` column).
    pub model: String,
    pub name: String,
    pub height: f32,
    pub width: f32,
    pub max_hp: i32,
    pub armor_melee: i32,
    pub armor_range: i32,
    /// 0 melee, 1 ranged, 2 explosive.
    pub attack_type: i32,
    pub attack_ticks: i64,
    pub spawn_max_light: i32,
    pub spawn_sun_light: bool,
    pub spawn_min_height: i32,
    pub spawn_max_height: i32,
    pub pack_num: i32,
    pub drop_group: [i32; 2],
    pub drop_group_odds: [i32; 2],
    /// (item, odds in 1/10000, count)
    pub drop_items: Vec<(i32, i32, i32)>,
    pub drop_exp: i32,
    pub baby_id: i32,
    pub grow_time: i32,
    pub hurt_sound: String,
    pub death_sound: String,
    pub say_sound: String,
    pub step_sound: String,
    pub attack_sound: String,
}

impl Default for AiProfile {
    fn default() -> Self {
        AiProfile { hostile: false, view_distance: 1600.0, attack_distance: 160.0, attack: 1, speed: 200.0, tick_period: 20, active_atk: 0, tameable: false, breedable: false, rideable: false, nature: 0, team: 0, mob_type: 0, model: String::new(), name: String::new(), height: 180.0, width: 60.0, max_hp: 100, armor_melee: 0, armor_range: 0, attack_type: 0, attack_ticks: 20, spawn_max_light: 15, spawn_sun_light: false, spawn_min_height: 1, spawn_max_height: 250, pack_num: 1, drop_group: [0; 2], drop_group_odds: [0; 2], drop_items: Vec::new(), drop_exp: 0, baby_id: 0, grow_time: 0, hurt_sound: String::new(), death_sound: String::new(), say_sound: String::new(), step_sound: String::new(), attack_sound: String::new() }
    }
}

impl AiProfile {
    pub fn of(defs: &DefManager, def_id: i32) -> AiProfile {
        let num = |c: &str| defs.prop_i32("monsterdef", def_id, c);
        let txt = |c: &str| defs.prop_str("monsterdef", def_id, c);
        let nature = num("Nature");
        let active = num("ActiveAtk");
        let mut drop_items = Vec::new();
        for i in 1..=3 {
            let (id, odds, n) = (num(&format!("DropItem{i}")), num(&format!("DropItemOdds{i}")), num(&format!("DropItemNum{i}")));
            if id > 0 {
                drop_items.push((id, odds, n.max(1)));
            }
        }
        AiProfile {
            hostile: matches!(nature, 2 | 3 | 4 | 5) || (active > 0 && nature != 1),
            view_distance: (num("ViewDistance").max(1) * 100) as f32,
            attack_distance: (num("AttackDistance").max(1) * 100) as f32,
            attack: num("Attack").max(1),
            speed: (defs.prop_f64("monsterdef", def_id, "Speed").max(0.1) * 100.0) as f32,
            tick_period: num("TickPeriod").max(5) as i64,
            active_atk: active,
            tameable: num("CanTame") == 1,
            // animals breed through the scripts' `MobAddBreedingItem`; a baby
            // form is what makes a mob breedable in practice
            breedable: num("CanBreed") == 1 || num("BabyID") > 0,
            rideable: num("CanRide") == 1,
            nature,
            team: num("TeamID"),
            mob_type: num("Type"),
            model: txt("Model"),
            name: txt("Name"),
            height: num("Height").max(1) as f32,
            width: num("Width").max(1) as f32,
            max_hp: num("Life").max(1),
            armor_melee: num("ArmorPunch"),
            armor_range: num("ArmorRange"),
            attack_type: num("AttackType"),
            attack_ticks: num("AttackAnimTicks").max(10) as i64,
            spawn_max_light: num("SpawnMaxLight"),
            spawn_sun_light: num("SpawnSunLight") == 1,
            spawn_min_height: num("SpawnMinHeight").max(1),
            spawn_max_height: num("SpawnMaxHeight").min(250),
            pack_num: num("PackNum").max(1),
            drop_group: [num("DropGroup1"), num("DropGroup2")],
            drop_group_odds: [num("DropGroupOdds1"), num("DropGroupOdds2")],
            drop_items,
            drop_exp: num("DropExp"),
            baby_id: num("BabyID"),
            grow_time: num("GrowTime"),
            hurt_sound: txt("HurtSound"),
            death_sound: txt("DeathSound"),
            say_sound: txt("SaySound"),
            step_sound: txt("StepSound"),
            attack_sound: txt("AttackSound"),
        }
    }
}

/// Where a mob of `def_id` may spawn in chunk `(cx, cz)`: on the surface
/// within `SpawnMinHeight..SpawnMaxHeight` and on a block the mob type
/// suits (land: not liquid; water: liquid; flying: anywhere above ground).
pub fn spawn_position(world: &mut World, defs: &DefManager, cx: i32, cz: i32, p: &AiProfile) -> Option<crate::ogre::math::IVec3> {
    for dx in 0..16 {
        for dz in 0..16 {
            let (x, z) = (cx * 16 + dx, cz * 16 + dz);
            let y = world.surface_y(x, z, defs);
            if y < p.spawn_min_height || y > p.spawn_max_height {
                continue;
            }
            let ground = world.get_block_id(x, y - 1, z, defs);
            let liquid = physics::is_liquid(ground, defs);
            match p.mob_type {
                3 => {
                    if liquid {
                        return Some(crate::ogre::math::IVec3::new(x, y, z));
                    }
                }
                8 => return Some(crate::ogre::math::IVec3::new(x, (y + 6).min(250), z)),
                _ => {
                    if !liquid {
                        return Some(crate::ogre::math::IVec3::new(x, y, z));
                    }
                }
            }
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn profile_from_defs() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let mut fs = crate::ogre::filesystem::FileSystem::new(root, std::env::temp_dir().join("mw-ai-data"));
        let mut d = DefManager::new();
        d.load_all(&mut fs);
        if d.num("monsterdef") == 0 {
            return;
        }
        // 3101 is the 野人 (savage): a hostile monster with a model folder
        let savage = AiProfile::of(&d, 3101);
        assert!(savage.hostile, "nature {}", savage.nature);
        assert_eq!(savage.model, "100026");
        assert_eq!(savage.mob_type, 0);
        assert_eq!(savage.max_hp, 100);
        assert_eq!(savage.hurt_sound, "ent.3101.hit");
        assert!(savage.view_distance > 0.0);
        assert!(!savage.drop_items.is_empty(), "the savage drops something");
        // 3400 is the chicken: a breedable animal with a baby id
        let chicken = AiProfile::of(&d, 3400);
        assert!(!chicken.hostile);
        assert_eq!(chicken.mob_type, 1);
        assert_eq!(chicken.baby_id, 3813);
        assert!(chicken.speed > 0.0);
        assert!(chicken.breedable);
    }
}
