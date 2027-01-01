//! `DefManager` — all static game data (`assets/csvdef/*.csv`).
//!
//! Each `*Def` class of the original engine is one CSV table. Rows are kept as
//! strings in a [`DefTable`] and converted on access, which keeps loading
//! cheap and lets Lua read any column by name (the tolua property names of
//! `ItemDef`, `BlockDef`, … are the CSV column names, modulo a few aliases).
//!
//! Tables are looked up by a short key (`"itemdef"`, `"blockdef"`, …) which is
//! also the name used in `DefMgr` bindings. Mods may add or override rows:
//! `merge_table` appends a mod's CSV on top of the base definitions.

use std::collections::HashMap;

use crate::ogre::csv::{parse_int, CsvTable};
use crate::ogre::filesystem::FileSystem;

/// Property aliases: Lua name → CSV column (first existing wins).
pub const COLUMN_ALIASES: &[(&str, &[&str])] = &[
    ("EnglishName", &["EnglishName", "ENName"]),
    ("CoolDown", &["CoolDown", "Cooldown"]),
    ("Name", &["Name"]),
    ("Desc", &["Desc", "Name"]),
    ("Icon", &["Icon", "Texture"]),
    ("Texture", &["Texture"]),
    ("TextureID", &["TextureID"]),
    ("Key", &["Key", "ForeignId2Key"]),
];

/// Table kind → file stem under `csvdef/` (some live in `csvdef/autogen/`).
pub const TABLES: &[(&str, &str)] = &[
    ("itemdef", "autogen/itemdef"),
    ("blockdef", "blockdef"),
    ("monsterdef", "autogen/monster"),
    ("stringdef", "autogen/stringdef"),
    ("tooldef", "tooldef"),
    ("projectiledef", "projectiledef"),
    ("gundef", "gundef"),
    ("fooddef", "fooddef"),
    ("craftingdef", "crafting"),
    ("furnacedef", "furnace"),
    ("buffdef", "autogen/buffdef"),
    ("enchantdef", "autogen/enchant"),
    ("achievementdef", "autogen/achievement"),
    ("roledef", "autogen/role"),
    ("roleskindef", "autogen/roleskin"),
    ("storepropdef", "autogen/storeprop"),
    ("minicoindef", "minicoin"),
    ("storehorsedef", "autogen/storehorse"),
    ("horseabilitydef", "autogen/horseability"),
    ("npctradedef", "npctrade"),
    ("signindef", "autogen/signin"),
    ("extremityscoredef", "extremityscore"),
    ("headicondef", "headicon"),
    ("chestdef", "chestdef"),
    ("plantdef", "plant"),
    ("fruitdef", "autogen/fruit"),
    ("bookdef", "autogen/book"),
    ("bookseriesdef", "autogen/bookseries"),
    ("recycledef", "recycle"),
    ("gameruledef", "gamerule"),
    ("ruleoptiondef", "autogen/ruleoption"),
    ("funcswitchdef", "funcswitch"),
    ("taskdef", "autogen/task"),
    ("plotdef", "autogen/plot"),
    ("hotkeydef", "autogen/hotkey"),
    ("keydef", "autogen/key"),
    ("planttreesdef", "planttrees"),
    ("itemskilldef", "itemskilldef"),
    ("biomedef", "biomedef"),
    ("oredef", "oredef"),
    ("dropitemdef", "dropitems"),
    ("npcplotdef", "npcplotdef"),
    ("npctaskdef", "npctaskdef"),
    ("playactdef", "animact"),
    ("filetoload", "restoload"),
    ("modstoload", "modstoload"),
    ("anticrack", "AntiCrack"),
    ("randomname", "random_names"),
    ("filterstring", "autogen/filterstring"),
    ("horseegg", "horseegg"),
    ("character", "character"),
    ("mobspawner", "mobspawner"),
    ("modmodel", "modmodel"),
    ("physicsmaterial", "PhysicsMaterial"),
    ("recordrecord", "RecordEffect"),
    ("monsterbiomedef", "monsterbiomedef"),
    ("planetbiomegenedef", "planetbiomegenedef"),
    ("recycle", "recycle"),
];

/// One loaded CSV definition table.
#[derive(Clone, Debug, Default)]
pub struct DefTable {
    pub key: String,
    pub path: String,
    pub csv: CsvTable,
    ids: HashMap<i32, usize>,
}

impl DefTable {
    pub fn load(key: &str, stem: &str, bytes: &[u8]) -> DefTable {
        let csv = CsvTable::parse_bytes(bytes, 2);
        let mut t = DefTable { key: key.to_string(), path: format!("csvdef/{}.csv", stem), csv, ids: HashMap::new() };
        t.reindex();
        t
    }

    pub fn reindex(&mut self) {
        self.ids = self.csv.id_map();
    }

    pub fn len(&self) -> usize {
        self.csv.row_count()
    }
    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }
    pub fn columns(&self) -> &[String] {
        &self.csv.columns
    }

    pub fn row_of(&self, id: i32) -> Option<usize> {
        self.ids.get(&id).copied()
    }
    /// A column whose non-empty cells are all numbers. The original binding
    /// read an empty numeric cell as 0 (the scripts compare and sort such
    /// fields, e.g. `a.ID < b.ID` over the game rules); only text cells read
    /// as nil.
    pub fn column_is_numeric(&self, column: &str) -> bool {
        let Some(c) = self.csv.column_index(column) else { return false };
        self.csv.rows.iter().all(|row| row.get(c).is_none_or(|v| { let v = v.trim(); v.is_empty() || v.parse::<f64>().is_ok() }))
    }
    pub fn id_at(&self, row: usize) -> i32 {
        self.csv.id(row)
    }
    /// All ids in table order.
    pub fn ids(&self) -> Vec<i32> {
        (0..self.csv.row_count()).map(|r| self.csv.id(r)).collect()
    }

    /// String cell by Lua/CSV property name.
    pub fn get(&self, id: i32, property: &str) -> &str {
        static EMPTY: &str = "";
        let Some(row) = self.row_of(id) else { return EMPTY };
        match self.column(property) {
            Some(c) => self.csv.get_at(row, c),
            None => EMPTY,
        }
    }

    /// Column index of a Lua/CSV property name, if the table has it.
    pub fn column(&self, property: &str) -> Option<usize> {
        if let Some(c) = self.csv.column_index(property) {
            return Some(c);
        }
        for &(lua, cols) in COLUMN_ALIASES {
            if lua == property {
                for col in cols {
                    if let Some(c) = self.csv.column_index(col) {
                        return Some(c);
                    }
                }
            }
        }
        None
    }

    /// Row based access (tables such as `biomedef` have no `ID` column).
    pub fn row_get(&self, row: usize, property: &str) -> &str {
        static EMPTY: &str = "";
        match self.column(property) {
            Some(c) => self.csv.get_at(row, c),
            None => EMPTY,
        }
    }
    pub fn row_i32(&self, row: usize, property: &str) -> i32 {
        parse_int(self.row_get(row, property))
    }
    pub fn row_f64(&self, row: usize, property: &str) -> f64 {
        self.row_get(row, property).trim().parse().unwrap_or(0.0)
    }
    pub fn row_bool(&self, row: usize, property: &str) -> bool {
        parse_int(self.row_get(row, property)) != 0
    }

    pub fn get_i32(&self, id: i32, property: &str) -> i32 {
        parse_int(self.get(id, property))
    }
    pub fn get_f64(&self, id: i32, property: &str) -> f64 {
        self.get(id, property).trim().parse().unwrap_or(0.0)
    }
    pub fn get_bool(&self, id: i32, property: &str) -> bool {
        parse_int(self.get(id, property)) != 0
    }
    pub fn exists(&self, id: i32) -> bool {
        self.ids.contains_key(&id)
    }

    /// Append rows from another CSV of the same table (mod content).
    pub fn merge(&mut self, other: &CsvTable) -> usize {
        let mut n = 0;
        let mut merged = self.csv.clone();
        for row in &other.rows {
            let id = row.first().map(|v| parse_int(v)).unwrap_or(0);
            if let Some(r) = merged.find_row(id) {
                let cols = merged.columns.len().min(row.len());
                for c in 0..cols {
                    merged.rows[r][c] = row[c].clone();
                }
            } else {
                let mut padded = row.clone();
                padded.resize(merged.columns.len(), String::new());
                merged.rows.push(padded);
            }
            n += 1;
        }
        self.csv = merged;
        self.reindex();
        n
    }
}

/// Strongly typed view of a `blockdef` row.
#[derive(Clone, Debug)]
pub struct BlockDef {
    pub id: i32,
    pub name: String,
    pub en_name: String,
    pub type_name: String,
    pub texture_group: String,
    pub texture1: String,
    pub texture2: String,
    pub move_collide: i32,
    pub click_collide: i32,
    pub hardness: i32,
    pub tool_level: i32,
    pub mine_tool: String,
    pub place_dir: i32,
    pub light_src: i32,
    pub light_atten: i32,
    /// `CoverNeighbor`: 0 never covers a neighbouring face, 1 always, 2 by
    /// thickness, 3 only faces of the same block, 4 only the same liquid.
    pub cover_neighbor: i32,
    pub height: i32,
    pub burn_speed: i32,
    pub catch_fire: i32,
    pub breakable: bool,
    pub replaceable: i32,
    pub model_index: i32,
    pub is_template: bool,
    pub hand_mine_drop: String,
    pub hand_mine_prob: String,
    pub mini_color: String,
    pub sound_walk: String,
    pub sound_dig: String,
    pub sound_place: String,
    pub row: usize,
}

#[derive(Clone, Debug)]
pub struct ItemDef {
    pub id: i32,
    pub name: String,
    pub key: String,
    pub icon: String,
    pub stack_max: i32,
    pub item_type: i32,
    pub quality: i32,
    pub usable: bool,
    pub sort_id: i32,
    pub desc: String,
    pub texture: String,
    pub texture_id: i32,
    pub model: String,
    pub skill_id: i32,
    pub tool_type: i32,
    pub drop_type: i32,
    pub unlock_type: i32,
    pub item_group: i32,
    pub score: i32,
    pub row: usize,
}

/// Language selector for `stringdef.csv` (column suffix).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Language {
    #[default]
    ZhCn,
    ZhTw,
    En,
}

impl Language {
    pub fn from_code(code: &str) -> Language {
        match code.to_ascii_lowercase().as_str() {
            "zh-tw" | "tw" | "zh_hk" => Language::ZhTw,
            "en" | "en-us" | "en-gb" => Language::En,
            _ => Language::ZhCn,
        }
    }
    fn column(&self) -> &'static str {
        match self {
            Language::ZhCn => "Desc",
            Language::ZhTw => "TWDesc",
            Language::En => "ENDesc",
        }
    }
}

/// All definitions. Created empty, filled by `load_all`.
#[derive(Default)]
pub struct DefManager {
    tables: HashMap<String, DefTable>,
    language: Language,
    loaded: Vec<String>,
    missing: Vec<String>,
    /// `MoveCollide` per block id (`-1` = not computed yet) — the physics and
    /// the world renderer query this per block, a CSV round trip per call is
    /// far too slow.
    collide_cache: std::cell::RefCell<Vec<i8>>,
    /// Circuit facts per block id (`kind == 0xff` = not computed yet), see
    /// `world::circuit::CircuitInfo`.
    circuit_cache: std::cell::RefCell<Vec<crate::game::world::circuit::CircuitInfo>>,
}

impl DefManager {
    pub fn new() -> DefManager {
        DefManager { tables: HashMap::new(), language: Language::ZhCn, loaded: Vec::new(), missing: Vec::new(), collide_cache: std::cell::RefCell::new(Vec::new()), circuit_cache: std::cell::RefCell::new(Vec::new()) }
    }

    /// Circuit properties of a block id, derived from its `Type`, `Key`,
    /// `PowerState` and `ConvertID` columns and cached per id
    /// (the circuit engine queries them for every neighbour of every block).
    pub fn circuit_info(&self, id: i32) -> crate::game::world::circuit::CircuitInfo {
        use crate::game::world::circuit::CircuitInfo;
        if id < 0 {
            return CircuitInfo::default();
        }
        {
            let cache = self.circuit_cache.borrow();
            if let Some(v) = cache.get(id as usize) {
                if v.kind != 0xff {
                    return *v;
                }
            }
        }
        let v = match self.tables.get("blockdef").and_then(|t| t.row_of(id).map(|row| (t, row))) {
            Some((t, row)) => CircuitInfo::from_type(t.csv.get(row, "Type"), t.csv.get(row, "Key"), t.get_i32(id, "PowerState") != 0, t.get_i32(id, "ConvertID")),
            None => CircuitInfo::default(),
        };
        let mut cache = self.circuit_cache.borrow_mut();
        if cache.len() <= id as usize {
            cache.resize(id as usize + 1, CircuitInfo { kind: 0xff, ..CircuitInfo::default() });
        }
        cache[id as usize] = v;
        v
    }

    /// `MoveCollide` value of a block id (0 air … 2 liquid, see
    /// `physics::collide_of`); computed once and cached.
    pub fn move_collide(&self, id: i32) -> u8 {
        if id < 0 {
            return 0;
        }
        {
            let cache = self.collide_cache.borrow();
            if let Some(v) = cache.get(id as usize) {
                if *v >= 0 {
                    return *v as u8;
                }
            }
        }
        let v = self.block(id).map(|b| b.move_collide as i8).unwrap_or(0);
        let mut cache = self.collide_cache.borrow_mut();
        if cache.len() <= id as usize {
            cache.resize(id as usize + 1, -1);
        }
        cache[id as usize] = v as i8;
        v as u8
    }

    pub fn loaded_tables(&self) -> &[String] {
        &self.loaded
    }
    pub fn missing_tables(&self) -> &[String] {
        &self.missing
    }
    pub fn set_language(&mut self, code: &str) {
        self.language = Language::from_code(code);
    }
    pub fn language(&self) -> Language {
        self.language
    }

    /// Load every known table (missing files are recorded, not fatal).
    pub fn load_all(&mut self, fs: &mut FileSystem) -> usize {
        let mut n = 0;
        for (key, stem) in TABLES {
            let path = format!("csvdef/{}.csv", stem);
            match fs.read_bytes(&path) {
                Some(bytes) => {
                    let t = DefTable::load(key, stem, &bytes);
                    self.loaded.push(format!("{} ({} rows)", path, t.len()));
                    self.tables.insert(key.to_string(), t);
                    n += 1;
                }
                None => self.missing.push(path),
            }
        }
        n
    }

    pub fn table(&self, key: &str) -> Option<&DefTable> {
        self.tables.get(key)
    }
    pub fn table_mut(&mut self, key: &str) -> Option<&mut DefTable> {
        self.tables.get_mut(key)
    }
    pub fn has_table(&self, key: &str) -> bool {
        self.tables.contains_key(key)
    }
    /// Number of rows of a table (0 when the table is absent).
    pub fn num(&self, key: &str) -> i32 {
        self.tables.get(key).map(|t| t.len() as i32).unwrap_or(0)
    }
    /// Row id by position (catalog `getXxxDefByIndex`).
    pub fn id_by_index(&self, key: &str, index: i32) -> Option<i32> {
        let t = self.tables.get(key)?;
        if index < 0 || index as usize >= t.len() {
            return None;
        }
        Some(t.id_at(index as usize))
    }

    /// Merge a mod's CSV (same columns) into a table.
    pub fn merge_mod_table(&mut self, key: &str, bytes: &[u8]) -> Option<usize> {
        let other = CsvTable::parse_bytes(bytes, 2);
        self.tables.get_mut(key).map(|t| t.merge(&other))
    }

    // ---- typed accessors -----------------------------------------------------
    pub fn get_string(&self, id: i32) -> Option<String> {
        let t = self.tables.get("stringdef")?;
        if t.row_of(id).is_none() {
            // engine falls back to a placeholder instead of crashing
            return Some(format!("#{}#", id));
        }
        Some(t.get(id, self.language.column()).to_string())
    }

    pub fn string_count(&self) -> i32 {
        self.num("stringdef")
    }

    pub fn block(&self, id: i32) -> Option<BlockDef> {
        let t = self.tables.get("blockdef")?;
        let row = t.row_of(id)?;
        let g = |p: &str| t.csv.get(row, p).to_string();
        Some(BlockDef {
            id,
            name: g("Name"),
            en_name: g("ENName"),
            type_name: g("Type"),
            texture_group: g("TextureGroup"),
            texture1: g("Texture1"),
            texture2: g("Texture2"),
            move_collide: t.get_i32(id, "MoveCollide"),
            click_collide: t.get_i32(id, "ClickCollide"),
            hardness: t.get_i32(id, "Hardness"),
            tool_level: t.get_i32(id, "ToolLevel"),
            mine_tool: g("MineTool"),
            place_dir: t.get_i32(id, "PlaceDir"),
            light_src: t.get_i32(id, "LightSrc"),
            light_atten: t.get_i32(id, "LightAtten"),
            cover_neighbor: t.get_i32(id, "CoverNeighbor"),
            height: t.get_i32(id, "Height"),
            burn_speed: t.get_i32(id, "BurnSpeed"),
            catch_fire: t.get_i32(id, "CatchFire"),
            breakable: t.get_bool(id, "Breakable"),
            replaceable: t.get_i32(id, "Replaceable"),
            model_index: t.get_i32(id, "ModelIndex"),
            is_template: t.get_bool(id, "IsTemplate"),
            hand_mine_drop: g("HandMineDrop"),
            hand_mine_prob: g("HandMineProb"),
            mini_color: g("MiniColor"),
            sound_walk: g("WalkSound"),
            sound_dig: g("DigSound"),
            sound_place: g("PlaceSound"),
            row,
        })
    }

    /// Block definition, or the air definition for unknown ids.
    pub fn block_or_air(&self, id: i32) -> BlockDef {
        self.block(id).or_else(|| self.block(0)).unwrap_or(BlockDef {
            id: 0,
            name: "Air".into(),
            en_name: "Air".into(),
            type_name: "air".into(),
            texture_group: String::new(),
            texture1: String::new(),
            texture2: String::new(),
            move_collide: 0,
            click_collide: 0,
            hardness: 0,
            tool_level: 0,
            mine_tool: String::new(),
            place_dir: 0,
            light_src: 0,
            light_atten: 0,
            cover_neighbor: 0,
            height: 0,
            burn_speed: 0,
            catch_fire: 0,
            breakable: false,
            replaceable: 0,
            model_index: 0,
            is_template: false,
            hand_mine_drop: String::new(),
            hand_mine_prob: String::new(),
            mini_color: String::new(),
            sound_walk: String::new(),
            sound_dig: String::new(),
            sound_place: String::new(),
            row: 0,
        })
    }

    pub fn item(&self, id: i32) -> Option<ItemDef> {
        let t = self.tables.get("itemdef")?;
        let row = t.row_of(id)?;
        let g = |p: &str| t.csv.get(row, p).to_string();
        Some(ItemDef {
            id,
            name: g("Name"),
            key: g("Key"),
            icon: g("Icon"),
            stack_max: t.get_i32(id, "StackMax").max(1),
            item_type: t.get_i32(id, "Type"),
            quality: t.get_i32(id, "Quality"),
            usable: t.get_bool(id, "Usable"),
            sort_id: t.get_i32(id, "SortId"),
            desc: g("Desc"),
            texture: g("Texture"),
            texture_id: t.get_i32(id, "TextureID"),
            model: g("Model"),
            skill_id: t.get_i32(id, "Skills"),
            tool_type: t.get_i32(id, "StuffType"),
            drop_type: t.get_i32(id, "DropType"),
            unlock_type: t.get_i32(id, "UnlockType"),
            item_group: t.get_i32(id, "ItemGroup"),
            score: t.get_i32(id, "Score"),
            row,
        })
    }

    /// Items whose `Type` column equals `t` (catalog `getItemDefByType`-style queries).
    pub fn items_of_type(&self, t: i32) -> Vec<i32> {
        let mut out = Vec::new();
        if let Some(tbl) = self.tables.get("itemdef") {
            for r in tbl.csv.select("Type", &t.to_string()) {
                out.push(tbl.csv.id(r));
            }
        }
        out
    }

    /// Generic typed cell access by table key.
    pub fn prop_i32(&self, key: &str, id: i32, property: &str) -> i32 {
        self.tables.get(key).map(|t| t.get_i32(id, property)).unwrap_or(0)
    }
    pub fn prop_str(&self, key: &str, id: i32, property: &str) -> String {
        self.tables.get(key).map(|t| t.get(id, property).to_string()).unwrap_or_default()
    }
    pub fn prop_f64(&self, key: &str, id: i32, property: &str) -> f64 {
        self.tables.get(key).map(|t| t.get_f64(id, property)).unwrap_or(0.0)
    }
    pub fn prop_bool(&self, key: &str, id: i32, property: &str) -> bool {
        self.tables.get(key).map(|t| t.get_bool(id, property)).unwrap_or(false)
    }

    /// Random entry of `random_names*.csv` (`getRandomName`).
    pub fn random_name(&self, rng: &mut crate::util::rng::RandomGenerator) -> Option<String> {
        let t = self.tables.get("randomname")?;
        let idx = rng.below(t.len().max(1) as u32) as usize;
        t.csv.rows.get(idx).and_then(|r| r.first().cloned())
    }

    /// Total number of rows across all loaded tables (for logs).
    pub fn total_rows(&self) -> usize {
        self.tables.values().map(|t| t.len()).sum()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn loads_real_tables() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        if !root.exists() {
            return;
        }
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-def-data"));
        let mut dm = DefManager::new();
        let n = dm.load_all(&mut fs);
        // `filterstring.csv` is empty in every pack (the client ships the
        // chat filter by hot update); everything else must load
        assert_eq!(n, TABLES.len() - 1, "tables loaded: {} (missing: {:?})", n, dm.missing_tables());
        assert_eq!(dm.missing_tables(), &["csvdef/autogen/filterstring.csv"]);
        let grass = dm.block(100).unwrap();
        assert_eq!(grass.en_name, "GrassCube");
        assert_eq!(grass.move_collide, 1);
        assert_eq!(grass.name, "草块");
        assert_eq!(grass.texture1, "grass");
        let air = dm.block_or_air(0);
        assert_eq!(air.move_collide, 0);
        assert!(dm.block(12345678).is_none());
        let stone = dm.block_or_air(12345678);
        assert_eq!(stone.id, 0);
        assert!(dm.num("itemdef") > 4000, "items {}", dm.num("itemdef"));
        let item = dm.item(1).unwrap();
        assert_eq!(item.name, "地心基石");
        assert!(item.stack_max >= 1);
        let s = dm.get_string(1).unwrap();
        assert_eq!(s, "当前状态不能睡觉");
        dm.set_language("en");
        assert_eq!(dm.get_string(1).unwrap(), "Cannot sleep with current status");
        assert_eq!(dm.id_by_index("blockdef", 0), Some(4095));
        assert_eq!(dm.id_by_index("blockdef", 10_000), None);
        assert!(dm.total_rows() > 15_000, "{} rows", dm.total_rows());
        assert!(dm.loaded_tables().len() == n as usize);
        println!("missing tables: {:?}", dm.missing_tables());
    }
}
