//! `PlayerControl` (Lua `CurMainPlayer`, a `ClientPlayer`) — the local
//! player: input state, view mode, game mode, hand item, spectator and
//! stamina bookkeeping.

use crate::game::actor::LivingAttrib;
use crate::game::world::GameMode;
use crate::ogre::math::IVec3;

/// `getViewMode` values (`CCG_*`): 0 default/first person, 1 back, 2 flat, 3 top.
pub const VIEW_DEFAULT: i32 = 0;
pub const VIEW_BACK: i32 = 1;
pub const VIEW_FLAT: i32 = 2;
pub const VIEW_TOP: i32 = 3;

/// `MOUNT_*`.
pub const MOUNT_NOT: i32 = 0;
pub const MOUNT_RIDE: i32 = 1;
pub const MOUNT_SLEEP: i32 = 2;
pub const MOUNT_SIT: i32 = 3;

/// `SPECTATOR_MODE_*` / `SPECTATOR_TYPE_*`.
pub const SPECTATOR_NONE: i32 = 0;
pub const SPECTATOR_FAILURE: i32 = 1;
pub const SPECTATOR_JUDGE: i32 = 2;
pub const SPECTATOR_TYPE_FREE: i32 = 0;
pub const SPECTATOR_TYPE_FOLLOW: i32 = 1;

/// Analogue / keyboard move input.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct MoveInput {
    /// -1..1
    pub x: f32,
    pub y: f32,
    pub jump: bool,
    pub sneak: bool,
    pub sprint: bool,
    pub active: bool,
}

/// `PlayerControl`.
#[derive(Clone, Debug)]
pub struct PlayerControl {
    pub uin: i64,
    pub nick: String,
    pub attrib: LivingAttrib,
    pub view_mode: i32,
    pub game_mode: GameMode,
    pub input: MoveInput,
    /// Item held in the hand (`ITEM_NONE` = fists).
    pub cur_item: i32,
    /// Quick-bar slot selected.
    pub cur_slot: i32,
    /// Vertical speed carried between ticks (gravity integration).
    pub fall_speed: f32,
    pub mount: i32,
    pub riding: Option<u32>,
    /// Face direction used for placing (`getPlaceDirToBlock`, `DIR_*`).
    pub place_dir: i32,
    pub spectator_mode: i32,
    pub spectator_type: i32,
    pub spectator_uin: i64,
    pub sight_mode: bool,
    pub telescope: bool,
    pub bobbing: bool,
    pub trace_block: bool,
    pub accumulator: bool,
    pub move_up: bool,
    pub ui_hidden: bool,
    pub flying: bool,
    pub jumping: bool,
    pub on_ground: bool,
    pub team: i32,
    pub selected_color: i32,
    pub model: i32,
    pub skin: i32,
    pub scale: f32,
    pub skill_id: i32,
    pub skill_cooldowns: Vec<(i32, i64)>,
    pub die_times: i32,
    pub survive_day: i32,
    pub score: i32,
    pub results: i32,
    pub tasks: Vec<i32>,
    pub unlocked_items: Vec<i32>,
    pub last_block: IVec3,
    pub is_key_bindings_set: bool,
    pub shortcut: Vec<i32>,
}

impl Default for PlayerControl {
    fn default() -> Self {
        PlayerControl {
            uin: 0,
            nick: "player".into(),
            attrib: LivingAttrib::default(),
            view_mode: VIEW_DEFAULT,
            game_mode: GameMode::Survive,
            input: MoveInput::default(),
            fall_speed: 0.0,
            cur_item: 0,
            cur_slot: 0,
            mount: MOUNT_NOT,
            riding: None,
            place_dir: 0,
            spectator_mode: SPECTATOR_NONE,
            spectator_type: SPECTATOR_TYPE_FREE,
            spectator_uin: 0,
            sight_mode: false,
            telescope: false,
            bobbing: false,
            trace_block: false,
            accumulator: false,
            move_up: false,
            ui_hidden: false,
            flying: false,
            jumping: false,
            on_ground: false,
            team: 0,
            selected_color: 0,
            model: 0,
            skin: 0,
            scale: 1.0,
            skill_id: 0,
            skill_cooldowns: Vec::new(),
            die_times: 0,
            survive_day: 0,
            score: 0,
            results: 0,
            tasks: Vec::new(),
            unlocked_items: vec![0],
            last_block: IVec3::new(0, 0, 0),
            is_key_bindings_set: false,
            shortcut: vec![0; 8],
        }
    }
}

impl PlayerControl {
    pub fn new(uin: i64, nick: &str) -> PlayerControl {
        PlayerControl { uin, nick: nick.to_string(), ..Default::default() }
    }

    pub fn set_view_mode(&mut self, mode: i32) -> bool {
        if (VIEW_DEFAULT..=VIEW_TOP).contains(&mode) {
            self.view_mode = mode;
            true
        } else {
            false
        }
    }
    pub fn get_view_mode_num(&self) -> i32 {
        self.view_mode + 1
    }
    pub fn change_game_mode(&mut self, mode: i32) -> bool {
        match GameMode::from_code(mode) {
            Some(m) => {
                self.game_mode = m;
                true
            }
            None => false,
        }
    }
    pub fn set_item(&mut self, item_id: i32) -> bool {
        self.cur_item = item_id;
        true
    }
    pub fn set_cur_shortcut(&mut self, slot: i32) -> bool {
        if (0..self.shortcut.len() as i32).contains(&slot) {
            self.cur_slot = slot;
            true
        } else {
            false
        }
    }
    pub fn shortcut(&self, slot: i32) -> Option<i32> {
        self.shortcut.get(slot as usize).copied()
    }
    pub fn set_shortcut(&mut self, slot: i32, item: i32) -> bool {
        match self.shortcut.get_mut(slot as usize) {
            Some(s) => {
                *s = item;
                true
            }
            None => false,
        }
    }
    pub fn set_spectator(&mut self, mode: i32) {
        self.spectator_mode = mode.clamp(SPECTATOR_NONE, SPECTATOR_JUDGE);
    }
    pub fn set_spectator_type(&mut self, t: i32) {
        self.spectator_type = t.clamp(SPECTATOR_TYPE_FREE, SPECTATOR_TYPE_FOLLOW);
    }
    pub fn is_in_spectator_mode(&self) -> bool {
        self.spectator_mode != SPECTATOR_NONE
    }
    pub fn set_mount(&mut self, m: i32) {
        self.mount = m.clamp(MOUNT_NOT, MOUNT_SIT);
        if self.mount == MOUNT_NOT {
            self.riding = None;
        }
    }
    pub fn clear_all_input_state(&mut self) {
        self.input = MoveInput::default();
        self.move_up = false;
    }
    pub fn set_move_input(&mut self, x: f32, y: f32) {
        self.input.x = x.clamp(-1.0, 1.0);
        self.input.y = y.clamp(-1.0, 1.0);
        self.input.active = x != 0.0 || y != 0.0;
    }
    pub fn set_action_input(&mut self, active: bool) {
        self.input.active = active;
    }
    /// Cooldown of a skill in ticks; 0 when ready.
    pub fn skill_cooldown(&self, skill: i32) -> i64 {
        self.skill_cooldowns.iter().find(|(s, _)| *s == skill).map(|(_, t)| *t).unwrap_or(0)
    }
    pub fn set_skill_cooldown(&mut self, skill: i32, ticks: i64) {
        match self.skill_cooldowns.iter_mut().find(|(s, _)| *s == skill) {
            Some(e) => e.1 = ticks.max(0),
            None => self.skill_cooldowns.push((skill, ticks.max(0))),
        }
    }
    pub fn tick_cooldowns(&mut self, ticks: i64) {
        for (_, t) in &mut self.skill_cooldowns {
            *t = (*t - ticks).max(0);
        }
        self.skill_cooldowns.retain(|(_, t)| *t > 0);
    }
    pub fn add_task(&mut self, task: i32) -> bool {
        if self.tasks.contains(&task) {
            return false;
        }
        self.tasks.push(task);
        true
    }
    pub fn remove_task(&mut self, task: i32) -> bool {
        let n = self.tasks.len();
        self.tasks.retain(|t| *t != task);
        n != self.tasks.len()
    }
    pub fn has_task(&self, task: i32) -> bool {
        self.tasks.contains(&task)
    }
    pub fn is_item_unlocked(&self, item: i32) -> bool {
        self.unlocked_items.contains(&item) || item == 0
    }
    pub fn unlock_item(&mut self, item: i32) -> bool {
        if self.is_item_unlocked(item) {
            return false;
        }
        self.unlocked_items.push(item);
        true
    }
    /// Stamina cost of an action (`tili_action_*`); true when it could be paid.
    pub fn use_stamina(&mut self, action: i32) -> bool {
        let cost = self.attrib.stamina_cost(action);
        if cost < 0 {
            self.attrib.hp = (self.attrib.hp - cost).min(self.attrib.max_hp);
            return true;
        }
        if self.attrib.stamina < cost {
            return false;
        }
        self.attrib.stamina -= cost;
        true
    }
    pub fn add_exp(&mut self, n: i32) -> i32 {
        self.attrib.exp = (self.attrib.exp + n).max(0);
        self.attrib.exp
    }
    /// `eatFood(level, sat)` — restores the food bar.
    pub fn eat_food(&mut self, level: i32, sat: i32) {
        self.attrib.food_level = (self.attrib.food_level + level).clamp(0, 100);
        self.attrib.food_sat = (self.attrib.food_sat + sat).clamp(0, 5);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn modes_and_input() {
        let mut p = PlayerControl::new(7, "n");
        assert_eq!(p.nick, "n");
        assert_eq!(p.view_mode, VIEW_DEFAULT);
        assert!(p.set_view_mode(VIEW_TOP) && !p.set_view_mode(4));
        assert_eq!(p.get_view_mode_num(), 4);
        assert!(p.change_game_mode(1) && p.game_mode.is_creative());
        assert!(p.change_game_mode(0) && !p.change_game_mode(9));
        p.set_move_input(2.0, -3.0);
        assert_eq!((p.input.x, p.input.y, p.input.active), (1.0, -1.0, true));
        p.set_move_input(0.0, 0.0);
        assert!(!p.input.active);
        p.input.jump = true;
        p.move_up = true;
        p.clear_all_input_state();
        assert!(!p.input.jump && !p.move_up);
        p.set_action_input(true);
        assert!(p.input.active);
    }

    #[test]
    fn items_skills_tasks() {
        let mut p = PlayerControl::new(1, "a");
        assert!(p.set_item(11001) && p.cur_item == 11001);
        assert!(p.set_cur_shortcut(3) && p.cur_slot == 3);
        assert!(!p.set_cur_shortcut(8));
        assert!(p.set_shortcut(2, 4001) && p.shortcut(2) == Some(4001));
        assert!(!p.set_shortcut(9, 1));
        p.set_spectator(9);
        assert_eq!(p.spectator_mode, SPECTATOR_JUDGE);
        p.set_spectator_type(-1);
        assert_eq!(p.spectator_type, SPECTATOR_TYPE_FREE);
        p.set_mount(MOUNT_RIDE);
        p.riding = Some(3);
        p.set_mount(MOUNT_NOT);
        assert!(p.riding.is_none());
        p.set_skill_cooldown(5, 100);
        assert_eq!(p.skill_cooldown(5), 100);
        p.set_skill_cooldown(5, 50);
        p.tick_cooldowns(20);
        assert_eq!(p.skill_cooldown(5), 30);
        assert_eq!(p.skill_cooldown(6), 0);
        p.tick_cooldowns(99);
        assert!(p.skill_cooldowns.is_empty());
        assert!(p.add_task(1) && !p.add_task(1));
        assert!(p.has_task(1) && p.remove_task(1) && !p.remove_task(1));
        assert!(p.is_item_unlocked(0) && !p.is_item_unlocked(9));
        assert!(p.unlock_item(9) && !p.unlock_item(9));
        assert_eq!(p.add_exp(5), 5);
        p.eat_food(150, 10);
        assert_eq!((p.attrib.food_level, p.attrib.food_sat), (100, 5));
    }

    #[test]
    fn stamina() {
        let mut p = PlayerControl::new(1, "s");
        p.attrib.stamina = 2;
        assert!(p.use_stamina(1), "jump costs 1");
        assert_eq!(p.attrib.stamina, 1);
        assert!(!p.use_stamina(4), "sprint costs 3: too tired");
        p.attrib.hp = 10;
        assert!(p.use_stamina(8), "food to hp is a gain");
        assert_eq!(p.attrib.hp, 20);
    }
}
