//! `PermitsManager` — what guests may do in a hosted world
//! (`banItem`, `canUseItem`, `setBanAttackMode`, …).

use std::collections::{HashMap, HashSet};

/// Guest modes (`setGuestMode`): 0 visitor, 1 guest, 2 friend.
pub const GUEST_VISITOR: i32 = 0;
pub const GUEST_GUEST: i32 = 1;
pub const GUEST_FRIEND: i32 = 2;

/// Random spawn modes (`setRandSpawnMode`): 0 fixed, 1 random, 2 near host.
pub const RAND_SPAWN_FIXED: i32 = 0;
pub const RAND_SPAWN_RANDOM: i32 = 1;
pub const RAND_SPAWN_NEAR_HOST: i32 = 2;

/// Bit flags of `getPlayerPermits` / `setPlayerPermits`.
pub const PERMIT_BREAK: i32 = 1;
pub const PERMIT_PLACE: i32 = 1 << 1;
pub const PERMIT_ATTACK: i32 = 1 << 2;
pub const PERMIT_USE_ITEM: i32 = 1 << 3;
pub const PERMIT_INTERACT: i32 = 1 << 4;
pub const PERMIT_ALL: i32 = 0x7FFF;

#[derive(Clone, Debug)]
pub struct PermitsManager {
    pub guest_mode: i32,
    pub ban_attack_mode: i32,
    pub ban_danger_mode: i32,
    pub rand_spawn_mode: i32,
    pub banned_items: HashSet<i32>,
    pub banned_interact_actors: HashSet<i32>,
    pub banned_interact_blocks: HashSet<i32>,
    pub player_permits: HashMap<u32, i32>,
    pub last_message: String,
}

impl Default for PermitsManager {
    fn default() -> Self {
        PermitsManager {
            guest_mode: GUEST_VISITOR,
            ban_attack_mode: 0,
            ban_danger_mode: 0,
            rand_spawn_mode: RAND_SPAWN_FIXED,
            banned_items: HashSet::new(),
            banned_interact_actors: HashSet::new(),
            banned_interact_blocks: HashSet::new(),
            player_permits: HashMap::new(),
            last_message: String::new(),
        }
    }
}

impl PermitsManager {
    pub fn new() -> PermitsManager {
        PermitsManager::default()
    }

    pub fn set_guest_mode(&mut self, mode: i32) {
        self.guest_mode = mode.clamp(GUEST_VISITOR, GUEST_FRIEND);
    }
    pub fn get_guest_mode(&self) -> i32 {
        self.guest_mode
    }
    pub fn set_ban_attack_mode(&mut self, mode: i32) {
        self.ban_attack_mode = mode;
    }
    pub fn get_ban_attack_mode(&self) -> i32 {
        self.ban_attack_mode
    }
    pub fn set_ban_danger_mode(&mut self, mode: i32) {
        self.ban_danger_mode = mode;
    }
    pub fn get_ban_danger_mode(&self) -> i32 {
        self.ban_danger_mode
    }
    pub fn set_rand_spawn_mode(&mut self, mode: i32) {
        self.rand_spawn_mode = mode;
    }
    pub fn get_rand_spawn_mode(&self) -> i32 {
        self.rand_spawn_mode
    }

    /// `banItem(id, on)` — banned even for the host.
    pub fn ban_item(&mut self, item_id: i32, on: bool) {
        if on {
            self.banned_items.insert(item_id);
        } else {
            self.banned_items.remove(&item_id);
        }
    }
    pub fn is_item_ban(&self, item_id: i32) -> bool {
        self.banned_items.contains(&item_id)
    }
    /// `canUseItem(actorId, itemId)` — host bypasses item bans.
    pub fn can_use_item(&self, actor: u32, item_id: i32) -> bool {
        let p = self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL);
        p & PERMIT_USE_ITEM != 0 && !self.is_item_ban(item_id)
    }
    pub fn can_interactor_block(&self, actor: u32, block_id: i32) -> bool {
        let p = self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL);
        p & PERMIT_INTERACT != 0 && !self.banned_interact_blocks.contains(&block_id)
    }
    pub fn can_interactor_actor(&self, actor: u32, other: i32) -> bool {
        let p = self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL);
        p & PERMIT_INTERACT != 0 && !self.banned_interact_actors.contains(&other)
    }
    pub fn can_break(&self, actor: u32) -> bool {
        self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL) & PERMIT_BREAK != 0
    }
    pub fn can_place(&self, actor: u32) -> bool {
        self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL) & PERMIT_PLACE != 0
    }
    pub fn can_attack(&self, actor: u32) -> bool {
        self.ban_attack_mode == 0 && self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL) & PERMIT_ATTACK != 0
    }
    pub fn get_player_permits(&self, actor: u32) -> i32 {
        self.player_permits.get(&actor).copied().unwrap_or(PERMIT_ALL)
    }
    pub fn set_player_permits(&mut self, actor: u32, permits: i32) {
        self.player_permits.insert(actor, permits & PERMIT_ALL);
    }
    pub fn remove_player(&mut self, actor: u32) {
        self.player_permits.remove(&actor);
    }
    /// `sendPermitMsg(actorId, msg)` — the message is queued for the actor.
    pub fn send_permit_msg(&mut self, actor: u32, msg: &str) -> bool {
        self.last_message = format!("{}:{}", actor, msg);
        self.player_permits.contains_key(&actor)
    }
    pub fn last_message(&self) -> &str {
        &self.last_message
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn modes() {
        let mut p = PermitsManager::new();
        assert_eq!(p.get_guest_mode(), GUEST_VISITOR);
        p.set_guest_mode(9);
        assert_eq!(p.get_guest_mode(), GUEST_FRIEND);
        p.set_guest_mode(-3);
        assert_eq!(p.get_guest_mode(), GUEST_VISITOR);
        p.set_ban_attack_mode(1);
        p.set_ban_danger_mode(2);
        p.set_rand_spawn_mode(RAND_SPAWN_RANDOM);
        assert_eq!((p.get_ban_attack_mode(), p.get_ban_danger_mode(), p.get_rand_spawn_mode()), (1, 2, 1));
    }

    #[test]
    fn items_actors_permits() {
        let mut p = PermitsManager::new();
        assert!(p.can_use_item(1, 11001) && p.can_break(1) && p.can_place(1) && p.can_attack(1));
        p.ban_item(11001, true);
        assert!(p.is_item_ban(11001) && !p.can_use_item(1, 11001));
        p.ban_item(11001, false);
        assert!(!p.is_item_ban(11001));
        p.banned_interact_blocks.insert(801);
        assert!(!p.can_interactor_block(1, 801) && p.can_interactor_block(1, 104));
        p.banned_interact_actors.insert(3005);
        assert!(!p.can_interactor_actor(1, 3005));
        p.set_player_permits(7, PERMIT_BREAK | PERMIT_PLACE);
        assert_eq!(p.get_player_permits(7), PERMIT_BREAK | PERMIT_PLACE);
        assert!(p.can_break(7) && p.can_place(7) && !p.can_attack(7) && !p.can_use_item(7, 1) && !p.can_interactor_block(7, 1));
        assert_eq!(p.get_player_permits(8), PERMIT_ALL);
        assert!(p.send_permit_msg(7, "no"));
        assert_eq!(p.last_message(), "7:no");
        assert!(!p.send_permit_msg(9, "x"));
        p.remove_player(7);
        assert_eq!(p.get_player_permits(7), PERMIT_ALL);
    }
}
