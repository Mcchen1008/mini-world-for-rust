//! Account / buddy / room data: `AccountData`, `AccountItem`,
//! `ClientAccountMgr` (Lua `AccountManager`), `BuddyInfo`, `RoomDesc` and
//! the player's world list.

use std::collections::{BTreeMap, HashMap};

use crate::game::world::WorldDesc;

/// Currencies of `AccountData`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Wallet {
    pub mini_coin: i64,
    pub mini_bean: i64,
    pub diamond: i64,
    pub flower: i64,
    pub water: i32,
    pub worms: i32,
    pub ow_score: i64,
}

/// `AccountData` — persistent per-account data.
#[derive(Clone, Debug)]
pub struct AccountData {
    pub uin: i64,
    pub nick: String,
    pub wallet: Wallet,
    pub vip_level: i32,
    pub vip_type: i32,
    pub level: i32,
    pub create_time: i64,
    pub unlocked_items: Vec<i32>,
    pub unlocked_roles: Vec<i32>,
    pub unlocked_horses: Vec<i32>,
    pub skins: HashMap<i32, i64>,
    pub items: BTreeMap<i32, i32>,
    pub bag_size: i32,
    pub genius_level: i32,
    pub is_paying: bool,
    pub nick_modify_count: i32,
    pub role: i32,
    pub skin: i32,
    pub head_model: i32,
    pub icon_parts: i32,
    pub icon_frame: i32,
    pub collected: Vec<i64>,
    pub first_seven_day: Vec<i32>,
    pub gifts: Vec<i32>,
}

impl Default for AccountData {
    fn default() -> Self {
        AccountData {
            uin: 0,
            nick: String::from("player"),
            wallet: Wallet::default(),
            vip_level: 0,
            vip_type: 0,
            level: 1,
            create_time: 0,
            unlocked_items: Vec::new(),
            unlocked_roles: vec![0],
            unlocked_horses: Vec::new(),
            skins: HashMap::new(),
            items: BTreeMap::new(),
            bag_size: 36,
            genius_level: 0,
            is_paying: false,
            nick_modify_count: 0,
            role: 0,
            skin: 0,
            head_model: 0,
            icon_parts: 0,
            icon_frame: 0,
            collected: Vec::new(),
            first_seven_day: Vec::new(),
            gifts: Vec::new(),
        }
    }
}

impl AccountData {
    pub fn new(uin: i64) -> AccountData {
        AccountData { uin, ..Default::default() }
    }
    pub fn has_item(&self, item_id: i32) -> bool {
        self.items.get(&item_id).copied().unwrap_or(0) > 0
    }
    pub fn item_num(&self, item_id: i32) -> i32 {
        self.items.get(&item_id).copied().unwrap_or(0)
    }
    pub fn add_item(&mut self, item_id: i32, num: i32) -> bool {
        let e = self.items.entry(item_id).or_insert(0);
        *e = (*e + num).max(0);
        true
    }
    pub fn unlock_item(&mut self, item_id: i32) -> bool {
        if self.unlocked_items.contains(&item_id) {
            return false;
        }
        self.unlocked_items.push(item_id);
        true
    }
    pub fn unlock_role(&mut self, role: i32) -> bool {
        if self.unlocked_roles.contains(&role) {
            return false;
        }
        self.unlocked_roles.push(role);
        true
    }
    pub fn unlock_horse(&mut self, horse: i32) -> bool {
        if self.unlocked_horses.contains(&horse) {
            return false;
        }
        self.unlocked_horses.push(horse);
        true
    }
    pub fn is_item_unlocked(&self, item_id: i32) -> bool {
        self.unlocked_items.contains(&item_id)
    }
    pub fn add_mini_coin(&mut self, n: i64) {
        self.wallet.mini_coin = (self.wallet.mini_coin + n).max(0);
    }
    pub fn add_mini_bean(&mut self, n: i64) {
        self.wallet.mini_bean = (self.wallet.mini_bean + n).max(0);
    }
    pub fn add_ow_score(&mut self, n: i64) {
        self.wallet.ow_score = (self.wallet.ow_score + n).max(0);
    }
    pub fn clear(&mut self) {
        self.items.clear();
        self.unlocked_items.clear();
        self.skins.clear();
        self.gifts.clear();
        self.first_seven_day.clear();
        self.collected.clear();
        self.wallet = Wallet::default();
    }
}

/// A buddy entry (`BuddyInfo`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct BuddyInfo {
    pub uin: i64,
    pub nick: String,
    pub online: bool,
    pub level: i32,
    pub vip: i32,
    pub world_id: i64,
    pub no_read_msgs: i32,
    pub attention: bool,
}

/// A multi-player room (`RoomDesc` / `HotRoomDesc`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct RoomDesc {
    pub host_uin: i64,
    pub host_nick: String,
    pub world_id: i64,
    pub world_name: String,
    pub map_id: i32,
    pub players: i32,
    pub max_players: i32,
    pub ping: i32,
    pub create_time: i64,
    pub has_password: bool,
    pub game_label: i32,
    pub credit: i32,
    pub hot: bool,
}

/// A world of the "my worlds" list (a `WorldDesc` plus download state).
#[derive(Clone, Debug, Default)]
pub struct WorldEntry {
    pub desc: WorldDesc,
    pub downloaded: bool,
    pub download_num: i32,
    pub file_size: i64,
    pub server_players: i32,
}

/// `ClientAccountMgr` (Lua `AccountManager`).
#[derive(Clone, Debug)]
pub struct ClientAccountMgr {
    pub data: AccountData,
    pub logged_in: bool,
    pub bind_account: bool,
    pub bind_tp: bool,
    pub cur_world: Option<WorldDesc>,
    pub my_worlds: Vec<WorldEntry>,
    /// Selected role model / skin / head icon (1-based ids; the offline
    /// account keeps the first model).
    pub role_model: i32,
    pub role_skin: i32,
    pub role_icon: i32,
    /// Avatar head frame (a shop decoration; `AccountManager:setHeadFrameId`).
    pub head_frame_id: i32,
    pub hot_rooms: Vec<RoomDesc>,
    pub rooms: Vec<RoomDesc>,
    pub buddies: Vec<BuddyInfo>,
    pub attention_worlds: Vec<i64>,
    pub watch_worlds: Vec<i64>,
    pub room_list_time: i64,
    pub guide_level: i32,
    pub guide_step: i32,
    pub guide_state: i32,
    /// `getNoviceGuideState("guidekey")` flags (string keyed, as the scripts use them).
    pub novice: BTreeMap<String, i32>,
    pub novice_task: i32,
    pub svr_time_offset: i64,
    pub search_result: Vec<WorldEntry>,
    pub is_searching: bool,
    pub net_isp: String,
    pub net_province: String,
    pub fore_room_uin: i64,
    pub cur_record_button: i32,
    pub last_world_id: i64,
    pub nickname: String,
}

impl Default for ClientAccountMgr {
    fn default() -> Self {
        ClientAccountMgr {
            data: AccountData::default(),
            logged_in: false,
            bind_account: false,
            bind_tp: false,
            cur_world: None,
            my_worlds: Vec::new(),
            role_model: 1,
            role_skin: 0,
            role_icon: 1,
            head_frame_id: 0,
            hot_rooms: Vec::new(),
            rooms: Vec::new(),
            buddies: Vec::new(),
            attention_worlds: Vec::new(),
            watch_worlds: Vec::new(),
            room_list_time: 0,
            guide_level: 0,
            guide_step: 0,
            guide_state: 0,
            novice: BTreeMap::new(),
            novice_task: 0,
            svr_time_offset: 0,
            search_result: Vec::new(),
            is_searching: false,
            net_isp: String::new(),
            net_province: String::new(),
            fore_room_uin: 0,
            cur_record_button: 0,
            last_world_id: 0,
            nickname: String::new(),
        }
    }
}

impl ClientAccountMgr {
    pub fn new() -> ClientAccountMgr {
        ClientAccountMgr::default()
    }
    pub fn uin(&self) -> i64 {
        self.data.uin
    }
    pub fn nick_name(&self) -> String {
        self.nickname.clone()
    }
    /// `getNoviceGuideState(key)` — a string keyed flag (`1` / `0`).
    pub fn novice_state(&self, key: &str) -> i32 {
        self.novice.get(key).copied().unwrap_or(0)
    }
    pub fn set_novice_state(&mut self, key: &str, v: i32) {
        if v == 0 {
            self.novice.remove(key);
        } else {
            self.novice.insert(key.to_string(), v);
        }
    }
    /// `createNewbieWorld` — a local world entry for the first game.
    pub fn create_newbie_world(&mut self, map_id: i32, seed: i32, name: &str, _owner: i64) -> WorldDesc {
        let mut d = WorldDesc::default();
        d.owid = 1_000_000 + self.my_worlds.len() as i64 * 7;
        d.name = name.to_string();
        d.map_id = map_id;
        d.seed = seed;
        self.my_worlds.push(WorldEntry { desc: d.clone(), downloaded: true, ..Default::default() });
        self.cur_world = Some(d.clone());
        d
    }
    pub fn set_cur_world(&mut self, world_id: i64) -> bool {
        match self.my_worlds.iter().find(|w| w.desc.owid == world_id) {
            Some(w) => {
                self.cur_world = Some(w.desc.clone());
                true
            }
            None => false,
        }
    }
    pub fn cur_world_desc(&self) -> Option<&WorldDesc> {
        self.cur_world.as_ref()
    }
    pub fn cur_world_id(&self) -> i64 {
        self.cur_world.as_ref().map(|d| d.owid).unwrap_or(0)
    }
    pub fn cur_world_seed(&self) -> i32 {
        self.cur_world.as_ref().map(|d| d.seed).unwrap_or(0)
    }
    pub fn my_world_list(&self) -> &[WorldEntry] {
        &self.my_worlds
    }
    pub fn my_create_world_num(&self) -> i32 {
        self.my_worlds.len() as i32
    }
    pub fn num_open_world(&self) -> i32 {
        self.attention_worlds.len() as i32
    }
    pub fn find_world_desc(&self, world_id: i64) -> Option<&WorldDesc> {
        self.my_worlds.iter().map(|w| &w.desc).find(|d| d.owid == world_id)
    }
    pub fn add_room(&mut self, room: RoomDesc) {
        match self.rooms.iter_mut().find(|r| r.host_uin == room.host_uin && r.world_id == room.world_id) {
            Some(r) => *r = room,
            None => self.rooms.push(room),
        }
    }
    pub fn del_room(&mut self, uin: i64) -> bool {
        let n = self.rooms.len();
        self.rooms.retain(|r| r.host_uin != uin);
        self.hot_rooms.retain(|r| r.host_uin != uin);
        n != self.rooms.len()
    }
    pub fn num_room(&self) -> i32 {
        self.rooms.len() as i32
    }
    pub fn num_hot_room(&self) -> i32 {
        self.hot_rooms.len() as i32
    }
    pub fn ith_room(&self, i: i32) -> Option<&RoomDesc> {
        self.rooms.get(usize::try_from(i).ok()?).or_else(|| self.rooms.iter().find(|r| r.host_uin == i as i64))
    }
    pub fn buddy_num(&self) -> i32 {
        self.buddies.len() as i32
    }
    pub fn buddy(&self, uin: i64) -> Option<&BuddyInfo> {
        self.buddies.iter().find(|b| b.uin == uin)
    }
    pub fn buddy_mut(&mut self, uin: i64) -> Option<&mut BuddyInfo> {
        self.buddies.iter_mut().find(|b| b.uin == uin)
    }
    pub fn add_buddy(&mut self, b: BuddyInfo) -> bool {
        if self.buddy(b.uin).is_some() {
            return false;
        }
        self.buddies.push(b);
        true
    }
    pub fn remove_buddy(&mut self, uin: i64) -> bool {
        let n = self.buddies.len();
        self.buddies.retain(|b| b.uin != uin);
        n != self.buddies.len()
    }
    pub fn attention(&mut self, world_id: i64) {
        if !self.attention_worlds.contains(&world_id) {
            self.attention_worlds.push(world_id);
        }
    }
    pub fn remove_attention(&mut self, world_id: i64) {
        self.attention_worlds.retain(|w| *w != world_id);
    }
    pub fn is_attention_world(&self, world_id: i64) -> bool {
        self.attention_worlds.contains(&world_id)
    }
    pub fn is_in_my_world(&self, world_id: i64) -> bool {
        self.my_worlds.iter().any(|w| w.desc.owid == world_id)
    }
    pub fn svr_time(&self, now_ms: i64) -> i64 {
        now_ms + self.svr_time_offset
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn account_items_and_wallet() {
        let mut a = AccountData::new(42);
        assert_eq!(a.uin, 42);
        assert!(a.add_item(11001, 3) && a.add_item(11001, 2));
        assert_eq!(a.item_num(11001), 5);
        assert!(a.has_item(11001) && !a.has_item(2));
        a.add_item(11001, -10);
        assert_eq!(a.item_num(11001), 0, "never below zero");
        assert!(a.unlock_item(5) && !a.unlock_item(5));
        assert!(a.is_item_unlocked(5));
        assert!(a.unlock_role(2) && !a.unlock_role(2));
        assert!(a.unlock_horse(3) && !a.unlock_horse(3));
        a.add_mini_coin(10);
        a.add_mini_coin(-100);
        assert_eq!(a.wallet.mini_coin, 0);
        a.add_mini_bean(7);
        a.add_ow_score(3);
        assert_eq!((a.wallet.mini_bean, a.wallet.ow_score), (7, 3));
        assert_eq!(a.bag_size, 36);
        a.clear();
        assert!(!a.is_item_unlocked(5) && a.items.is_empty());
    }

    #[test]
    fn world_list_and_rooms() {
        let mut m = ClientAccountMgr::new();
        assert!(!m.logged_in && m.cur_world_id() == 0);
        let d = m.create_newbie_world(0, 7, "home", 1);
        assert_eq!(d.name, "home");
        assert_eq!(m.my_create_world_num(), 1);
        assert_eq!(m.cur_world_id(), d.owid);
        assert_eq!(m.cur_world_seed(), 7);
        assert!(m.set_cur_world(d.owid) && !m.set_cur_world(99));
        assert!(m.find_world_desc(d.owid).is_some());
        assert!(m.is_in_my_world(d.owid));
        m.my_worlds[0].downloaded = false;
        assert_eq!(m.my_world_list()[0].download_num, 0);
        let room = RoomDesc { host_uin: 5, world_id: d.owid, players: 2, max_players: 8, ..Default::default() };
        m.add_room(room.clone());
        m.add_room(RoomDesc { players: 3, ..room.clone() });
        assert_eq!(m.num_room(), 1);
        assert_eq!(m.ith_room(0).unwrap().players, 3);
        m.hot_rooms.push(room.clone());
        assert_eq!(m.num_hot_room(), 1);
        assert!(m.del_room(5) && !m.del_room(5));
        assert_eq!(m.num_hot_room(), 0);
        m.attention(11);
        m.attention(11);
        assert_eq!(m.num_open_world(), 1);
        assert!(m.is_attention_world(11));
        m.remove_attention(11);
        assert!(!m.is_attention_world(11));
        assert_eq!(m.svr_time(1000), 1000);
    }

    #[test]
    fn buddies() {
        let mut m = ClientAccountMgr::new();
        assert_eq!(m.buddy_num(), 0);
        let b = BuddyInfo { uin: 9, nick: "n".into(), online: true, ..Default::default() };
        assert!(m.add_buddy(b.clone()) && !m.add_buddy(b));
        assert_eq!(m.buddy_num(), 1);
        assert!(m.buddy(9).unwrap().online);
        m.buddy_mut(9).unwrap().online = false;
        m.buddy_mut(9).unwrap().no_read_msgs = 2;
        assert!(!m.buddy(9).unwrap().online);
        assert!(m.remove_buddy(9) && !m.remove_buddy(9));
        assert!(m.buddy(9).is_none());
        m.fore_room_uin = 3;
        m.cur_record_button = 1;
        m.last_world_id = 8;
        assert_eq!((m.fore_room_uin, m.cur_record_button, m.last_world_id), (3, 1, 8));
    }
}
