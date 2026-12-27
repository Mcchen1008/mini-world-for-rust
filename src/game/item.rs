//! Items: `BackPackGrid`, `BackPack` (`ClientBackpack` in Lua), `BaseContainer`
//! / `WorldContainer` and the container manager used by `World`.

use std::collections::HashMap;

use crate::ogre::math::IVec3;

/// Number of grids of a regular backpack (`BACKPACK_START_INDEX`…).
pub const BACKPACK_SIZE: usize = 36;
/// Quick bar length (`SHORTCUT_START_INDEX`).
pub const SHORTCUT_SIZE: usize = 8;
/// Default size of a `WorldContainer` (chest / storage box).
pub const CONTAINER_SIZE: usize = 27;

/// One inventory slot.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct BackPackGrid {
    pub item_id: i32,
    pub num: i32,
    pub durability: i32,
    pub max_durability: i32,
    /// Free-form string kept by scripts (`getUserdataStr` / `setUserdataStr`).
    pub user_data: String,
}

impl BackPackGrid {
    pub fn new(item_id: i32, num: i32) -> BackPackGrid {
        BackPackGrid { item_id, num, durability: 0, max_durability: 0, user_data: String::new() }
    }
    pub fn is_empty(&self) -> bool {
        self.item_id <= 0 || self.num <= 0
    }
    pub fn get_item_id(&self) -> i32 {
        self.item_id
    }
    pub fn get_num(&self) -> i32 {
        self.num
    }
    pub fn get_src_item_id(&self, item_def: &dyn Fn(i32) -> i32) -> i32 {
        let mut id = self.item_id;
        let mut guard = 0;
        while guard < 8 {
            let src = item_def(id);
            if src == 0 || src == id {
                break;
            }
            id = src;
            guard += 1;
        }
        id
    }
    pub fn set_item(&mut self, item_id: i32, num: i32) {
        self.item_id = item_id;
        self.num = num;
        if num <= 0 {
            self.item_id = 0;
            self.num = 0;
        }
    }
}

/// Generic list of grids: backpack, chest content, crafting matrix.
#[derive(Clone, Debug)]
pub struct GridList {
    pub grids: Vec<BackPackGrid>,
}

impl GridList {
    pub fn new(size: usize) -> GridList {
        GridList { grids: vec![BackPackGrid::default(); size] }
    }
    pub fn len(&self) -> usize {
        self.grids.len()
    }
    pub fn is_empty(&self) -> bool {
        self.grids.iter().all(BackPackGrid::is_empty)
    }
    pub fn clear(&mut self) {
        for g in &mut self.grids {
            *g = BackPackGrid::default();
        }
    }
    pub fn grid(&self, index: i32) -> Option<&BackPackGrid> {
        usize::try_from(index).ok().and_then(|i| self.grids.get(i))
    }
    pub fn grid_mut(&mut self, index: i32) -> Option<&mut BackPackGrid> {
        usize::try_from(index).ok().and_then(|i| self.grids.get_mut(i))
    }
    /// Count of an item id over all grids.
    pub fn count_of(&self, item_id: i32) -> i32 {
        self.grids.iter().filter(|g| g.item_id == item_id).map(|g| g.num).sum()
    }
    pub fn first_index_of(&self, item_id: i32) -> Option<i32> {
        self.grids.iter().position(|g| g.item_id == item_id && g.num > 0).map(|i| i as i32)
    }
    /// Stack-aware insertion; returns the number that did not fit.
    pub fn add(&mut self, item_id: i32, mut num: i32, durability: i32, stack_max: i32) -> i32 {
        if item_id <= 0 || num <= 0 {
            return num;
        }
        let stack = stack_max.max(1);
        for g in &mut self.grids {
            if g.item_id == item_id && g.num < stack && num > 0 {
                let take = (stack - g.num).min(num);
                g.num += take;
                num -= take;
                if g.max_durability == 0 && durability > 0 {
                    g.durability = durability;
                    g.max_durability = durability;
                }
            }
        }
        for g in &mut self.grids {
            if num <= 0 {
                break;
            }
            if g.is_empty() {
                let take = stack.min(num);
                *g = BackPackGrid { item_id, num: take, durability, max_durability: durability, user_data: String::new() };
                num -= take;
            }
        }
        num
    }
    /// Remove up to `num` of `item_id`; returns how many were removed.
    pub fn remove(&mut self, item_id: i32, mut num: i32) -> i32 {
        let mut removed = 0;
        for g in &mut self.grids {
            if num <= 0 {
                break;
            }
            if g.item_id == item_id {
                let take = g.num.min(num);
                g.num -= take;
                num -= take;
                removed += take;
                if g.num <= 0 {
                    *g = BackPackGrid::default();
                }
            }
        }
        removed
    }
    /// Swap / merge two grids. Returns false when nothing changed.
    pub fn swap_or_merge(&mut self, a: i32, b: i32) -> bool {
        if a == b || a < 0 || b < 0 || a as usize >= self.grids.len() || b as usize >= self.grids.len() {
            return false;
        }
        let (ga, gb) = {
            let (l, r) = self.grids.split_at_mut(b as usize);
            let (x, y) = if a < b { (l.get_mut(a as usize).unwrap(), r.first_mut().unwrap()) } else { (r.get_mut((a - b) as usize).unwrap(), l.first_mut().unwrap()) };
            (x, y)
        };
        if ga.item_id == gb.item_id && ga.item_id > 0 && gb.num < i32::MAX {
            gb.num += ga.num;
            *ga = BackPackGrid::default();
            return true;
        }
        std::mem::swap(ga, gb);
        true
    }
    /// Compact non-empty grids to the front keeping their order.
    pub fn compact(&mut self) {
        self.grids.sort_by_key(|g| g.is_empty());
    }
}

/// `BackPack` — the main player's inventory (`ClientBackpack` in Lua).
#[derive(Clone, Debug)]
pub struct BackPack {
    pub pack: GridList,
    pub shortcut: Vec<i32>,
    /// Crafting matrix and result (`updateCraftContainer`, `doCraft`).
    pub craft: GridList,
    pub craft_product: GridList,
    pub cur_craft_ids: Vec<i32>,
    /// Client index used to tell server-side changes apart (`setBackPackData`).
    pub data_index: i32,
    pub create_mode_shortcut: Vec<i32>,
}

impl Default for BackPack {
    fn default() -> Self {
        BackPack { pack: GridList::new(BACKPACK_SIZE), shortcut: vec![0; SHORTCUT_SIZE], craft: GridList::new(9), craft_product: GridList::new(1), cur_craft_ids: Vec::new(), data_index: 0, create_mode_shortcut: vec![0; SHORTCUT_SIZE] }
    }
}

impl BackPack {
    pub fn new() -> BackPack {
        BackPack::default()
    }
    pub fn get_grid_count(&self) -> i32 {
        self.pack.len() as i32
    }
    pub fn grid(&self, index: i32) -> Option<&BackPackGrid> {
        self.pack.grid(index)
    }
    pub fn grid_mut(&mut self, index: i32) -> Option<&mut BackPackGrid> {
        self.pack.grid_mut(index)
    }
    pub fn set_item(&mut self, index: i32, item_id: i32, num: i32) -> bool {
        match self.pack.grid_mut(index) {
            Some(g) => {
                g.set_item(item_id, num);
                true
            }
            None => false,
        }
    }
    pub fn add_item(&mut self, item_id: i32, num: i32, stack_max: i32) -> bool {
        self.pack.add(item_id, num, 0, stack_max) == 0
    }
    pub fn remove_item(&mut self, item_id: i32, num: i32) -> bool {
        self.pack.remove(item_id, num) == num
    }
    pub fn count_of(&self, item_id: i32) -> i32 {
        self.pack.count_of(item_id)
    }
    pub fn has_item(&self, item_id: i32, num: i32) -> bool {
        self.count_of(item_id) >= num
    }
    pub fn consume_one(&mut self, item_id: i32) -> bool {
        self.pack.remove(item_id, 1) == 1
    }
    pub fn swap_item(&mut self, a: i32, b: i32) -> bool {
        self.pack.swap_or_merge(a, b)
    }
    pub fn move_item(&mut self, from: i32, to: i32) -> bool {
        self.pack.swap_or_merge(from, to)
    }
    pub fn clear(&mut self) {
        self.pack.clear();
    }
    /// Sort by item id (empty grids last).
    pub fn sort(&mut self) {
        self.pack.grids.sort_by_key(|g| if g.is_empty() { i32::MAX } else { g.item_id });
    }
    /// `index2Grid` — index of the first grid holding `item_id`.
    pub fn index2_grid(&self, item_id: i32) -> i32 {
        self.pack.first_index_of(item_id).unwrap_or(-1)
    }
    pub fn is_empty(&self) -> bool {
        self.pack.is_empty()
    }
}

/// A placed block container (chest, storage box, furnace …).
#[derive(Clone, Debug)]
pub struct Container {
    pub kind: String,
    pub title: String,
    pub password: String,
    pub grids: GridList,
    /// Extra values such as furnace burn time / working state.
    pub attrib: HashMap<String, i32>,
    pub dirty: bool,
}

impl Container {
    pub fn new(kind: &str, size: usize) -> Container {
        Container { kind: kind.to_string(), title: String::new(), password: String::new(), grids: GridList::new(size), attrib: HashMap::new(), dirty: true }
    }
    pub fn is_empty(&self) -> bool {
        self.grids.is_empty()
    }
    pub fn matches_password(&self, pwd: &str) -> bool {
        self.password.is_empty() || self.password == pwd
    }
    /// One world tick: a working furnace burns one unit of `fuel`.
    pub fn tick(&mut self) {
        let working = *self.attrib.get("working").unwrap_or(&0) != 0;
        let fuel = *self.attrib.get("fuel").unwrap_or(&0);
        if working && fuel > 0 {
            self.attrib.insert("fuel".into(), fuel - 1);
            self.attrib.insert("progress".into(), self.attrib.get("progress").copied().unwrap_or(0) + 1);
            self.dirty = true;
        } else if self.attrib.get("progress").copied().unwrap_or(0) != 0 {
            self.attrib.insert("progress".into(), 0);
        }
    }
}

/// `WorldContainerMgr` — all containers of a world keyed by block position.
#[derive(Clone, Debug, Default)]
pub struct ContainerMgr {
    pub containers: HashMap<IVec3, Container>,
}

impl ContainerMgr {
    pub fn new() -> ContainerMgr {
        ContainerMgr::default()
    }
    pub fn open(&mut self, pos: IVec3, kind: &str, size: usize) -> &mut Container {
        self.containers.entry(pos).or_insert_with(|| Container::new(kind, size))
    }
    pub fn get(&self, pos: IVec3) -> Option<&Container> {
        self.containers.get(&pos)
    }
    pub fn get_mut(&mut self, pos: IVec3) -> Option<&mut Container> {
        self.containers.get_mut(&pos)
    }
    pub fn remove(&mut self, pos: IVec3) -> Option<Container> {
        self.containers.remove(&pos)
    }
    pub fn len(&self) -> usize {
        self.containers.len()
    }
    pub fn is_empty(&self) -> bool {
        self.containers.is_empty()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn grid_list_add_remove_stack() {
        // a single grid: only the stack limit applies
        let mut g = GridList::new(1);
        assert_eq!(g.add(1, 5, 0, 64), 0);
        assert_eq!(g.add(1, 70, 0, 64), 11, "stack 64: 59 fit");
        assert_eq!(g.count_of(1), 64);
        assert_eq!(g.grids[0].num, 64);
        assert_eq!(g.remove(1, 10), 10);
        assert_eq!(g.remove(2, 1), 0);
        assert_eq!(g.count_of(1), 54);
        g.clear();
        assert!(g.is_empty());
        assert_eq!(g.add(0, 1, 0, 64), 1, "id 0 never fits");
    }

    #[test]
    fn backpack_operations() {
        let mut bp = BackPack::new();
        assert_eq!(bp.get_grid_count(), BACKPACK_SIZE as i32);
        assert!(bp.add_item(12002, 10, 64));
        assert_eq!(bp.index2_grid(12002), 0);
        assert!(bp.set_item(3, 11001, 2));
        assert!(bp.set_item(3, 0, 0));
        assert_eq!(bp.grid(3).unwrap().item_id, 0);
        assert!(bp.has_item(12002, 10));
        assert!(bp.consume_one(12002));
        assert_eq!(bp.count_of(12002), 9);
        assert!(bp.swap_item(0, 5));
        assert_eq!(bp.grid(5).unwrap().num, 9);
        assert!(!bp.swap_item(0, 0));
        bp.set_item(1, 11002, 1);
        bp.sort();
        assert_eq!(bp.grid(0).unwrap().item_id, 11002);
        assert!(!bp.is_empty());
        bp.clear();
        assert!(bp.is_empty());
        assert!(!bp.set_item(-1, 1, 1));
        assert!(!bp.remove_item(5, 1));
    }

    #[test]
    fn containers() {
        let mut m = ContainerMgr::new();
        let pos = IVec3::new(1, 2, 3);
        let c = m.open(pos, "WorldContainer", CONTAINER_SIZE);
        c.title = "chest".into();
        c.grids.add(4001, 12, 0, 64);
        assert!(m.get(pos).unwrap().matches_password(""));
        m.get_mut(pos).unwrap().password = "12".into();
        assert!(!m.get(pos).unwrap().matches_password("1"));
        assert!(m.get(pos).unwrap().matches_password("12"));
        assert_eq!(m.remove(pos).unwrap().grids.count_of(4001), 12);
        assert!(m.is_empty());
    }
}
