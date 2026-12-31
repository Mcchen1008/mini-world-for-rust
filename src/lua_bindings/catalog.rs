//! Generated catalog of the original engine's native Lua API.
//!
//! Rebuilt by symbolic execution of the tolua++ registration functions that
//! live inside the original `libAppPlayJNI.so` (tolua_ClientToLuaM_open and
//! tolua_UITolua_open). Each `BindingModule` mirrors one tolua module /
//! class: its methods (`tolua_function`), properties (`tolua_variable`),
//! constants (`tolua_constant`, with recovered double values) and arrays.
//!
//! DO NOT EDIT BY HAND - regenerate with `tools/gen_catalog.py`.
//!
//! All names registered here exist in Lua exactly as in the original engine;
//! members without a hand-written Rust implementation fall back to a logging
//! stub (see `lua_bindings::stub`), so scripts always see the complete API.
#![allow(non_upper_case_globals)]

/// One tolua module / class as registered by the original binding code.
pub struct BindingModule {
    /// Lua path, e.g. "World", "WorldContainer", "(root).Foo" for a nested module.
    pub path: &'static str,
    /// Base class name (tolua_cclass base argument).
    pub base: Option<&'static str>,
    /// tolua_function names.
    pub methods: &'static [&'static str],
    /// tolua_variable names (properties with get/set accessors).
    pub vars: &'static [&'static str],
    /// tolua_constants with the recovered double values.
    pub consts: &'static [(&'static str, f64)],
    /// tolua_array names.
    pub arrays: &'static [&'static str],
}

impl BindingModule {
    pub fn members(&self) -> impl Iterator<Item = (&'static str, MemberKind)> + '_ {
        self.methods.iter().map(|m| (*m, MemberKind::Method))
            .chain(self.vars.iter().map(|v| (*v, MemberKind::Var)))
            .chain(self.consts.iter().map(|c| (c.0, MemberKind::Const)))
            .chain(self.arrays.iter().map(|a| (*a, MemberKind::Array)))
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum MemberKind { Method, Var, Const, Array }

pub mod client {
    use super::*;
// Rebuilt from the binary's tolua++ registration function `tolua_ClientToLuaM_open`
pub static ROOT: BindingModule = BindingModule {
    path: "",
    base: None,
    methods: &["CheckModeDynamicLib", "DebugString", "GEOHASH_get_disance", "GEOHASH_get_distance2", "IsGridIndexType", "MobAddBreedingItem", "gFunc_deleteStdioFile", "gFunc_getBigFileMd5", "gFunc_getCountry", "gFunc_getImageFileFormat", "gFunc_getOperatorAndNetworkType", "gFunc_getSmallFileMd5", "gFunc_getSmallFileTxt", "gFunc_getStdioFileSize", "gFunc_getStdioFilepath", "gFunc_getmd5", "gFunc_isFileExist", "gFunc_isNot404", "gFunc_isStdioDirExist", "gFunc_isStdioFileExist", "gFunc_jpg2pngFile", "gFunc_makeStdioDir", "gFunc_openBrowserUrl", "gFunc_openWebp", "gFunc_readTxtFile", "gFunc_reloadGameUI", "gFunc_reloadLUA", "gFunc_reloadXML", "gFunc_renameStdioPath", "gFunc_setAppMode", "gFunc_setCountry", "gFunc_setGzipFlag", "gFunc_urlEscape", "gFunc_writeTxtFile", "SetTextColor", "SetFontType", "SetShadowColor"],
    vars: &[],
    consts: &[("ACHIEVEMENT_BOATDIST", 17.0), ("ACHIEVEMENT_BREEDMOB", 8.0), ("ACHIEVEMENT_CARTDIST", 16.0), ("ACHIEVEMENT_CLIMBDIST", 13.0), ("ACHIEVEMENT_CRAFTITEM", 2.0), ("ACHIEVEMENT_DIECOUNT", 21.0), ("ACHIEVEMENT_DIGITEM", 6.0), ("ACHIEVEMENT_FALLDIST", 12.0), ("ACHIEVEMENT_FLYDIST", 14.0), ("ACHIEVEMENT_FURNACEITEM", 3.0), ("ACHIEVEMENT_JUMPCOUNT", 20.0), ("ACHIEVEMENT_KILLMOB", 7.0), ("ACHIEVEMENT_NPCTRADER", 36.0), ("ACHIEVEMENT_NULL", 0.0), ("ACHIEVEMENT_PICKITEM", 1.0), ("ACHIEVEMENT_RIDEHORSE_DIST", 19.0), ("ACHIEVEMENT_RIDEPIG_DIST", 18.0), ("ACHIEVEMENT_SURVIVEDAY", 37.0), ("ACHIEVEMENT_SWIMDIST", 11.0), ("ACHIEVEMENT_TAMEMOB", 9.0), ("ACHIEVEMENT_UNDERWATER_DIST", 15.0), ("ACHIEVEMENT_USEITEM", 4.0), ("ACHIEVEMENT_WALKDIST", 10.0), ("ACHIEVEMENT_WEAROUT", 5.0), ("ACTIVATE_COMPLETE", 3.0), ("ACTIVATE_UNCOMPLETE", 2.0), ("ACTORFLAG_AI_BREATHE", 20.0), ("ACTORFLAG_AI_BUMP", 22.0), ("ACTORFLAG_AI_CONCEAL", 19.0), ("ACTORFLAG_AI_CRAFT", 27.0), ("ACTORFLAG_AI_DANCING", 14.0), ("ACTORFLAG_AI_DIE", 24.0), ("ACTORFLAG_AI_EAT", 13.0), ("ACTORFLAG_AI_HOLD", 21.0), ("ACTORFLAG_AI_HUNGERSIT", 23.0), ("ACTORFLAG_AI_MATE", 12.0), ("ACTORFLAG_AI_MILKING", 15.0), ("ACTORFLAG_AI_NPCSLEEP", 25.0), ("ACTORFLAG_AI_SCROLL", 18.0), ("ACTORFLAG_AI_SIT", 10.0), ("ACTORFLAG_AI_SIT_COMMAND", 16.0), ("ACTORFLAG_AI_SLEEP", 11.0), ("ACTORFLAG_AI_TIRED", 26.0), ("ACTORFLAG_AI_TOPPLEOVER", 17.0), ("ACTORFLAG_FLY", 3.0), ("ACTORFLAG_INFUSE", 4.0), ("ACTORFLAG_ONGROUND", 0.0), ("ACTORFLAG_PERSISTENCE", 1.0), ("ACTORFLAG_RUN", 6.0), ("ACTORFLAG_SHEARED", 5.0), ("ACTORFLAG_SIT", 9.0), ("ACTORFLAG_SLEEP", 8.0), ("ACTORFLAG_SNEAK", 2.0), ("ACTOR_MOD", 2.0), ("ANSWER_COMPLETE_TASK", 4.0), ("ANSWER_CONTINUE", 0.0), ("ANSWER_SKIP", 1.0), ("ANSWER_STOP", 2.0), ("ANSWER_TASK", 3.0), ("BACKPACK_START_INDEX", 0.0), ("BIOME_AIRISLAND", 22.0), ("BIOME_BASIN", 23.0), ("BIOME_BASIN_BAMBOO", 25.0), ("BIOME_BASIN_EDGE", 24.0), ("BIOME_BASIN_PEACH", 26.0), ("BIOME_BEACH", 19.0), ("BIOME_DESERT", 2.0), ("BIOME_DESERT_HILLS", 13.0), ("BIOME_EARTHCORE", 21.0), ("BIOME_EXTREMEHILLS", 4.0), ("BIOME_EXTREMEHILLS_EDGE", 20.0), ("BIOME_FOREST", 3.0), ("BIOME_FOREST_HILLS", 14.0), ("BIOME_FROZEN_OCEAN", 9.0), ("BIOME_FROZEN_RIVER", 10.0), ("BIOME_ICE_MOUNTAINS", 16.0), ("BIOME_ICE_PLAINS", 8.0), ("BIOME_JUNGLE", 7.0), ("BIOME_JUNGLE_HILLS", 17.0), ("BIOME_OCEAN", 0.0), ("BIOME_PLAINS", 1.0), ("BIOME_PLANET_SAPCE", 27.0), ("BIOME_PLANET_SAPCE_AIRLANDS", 33.0), ("BIOME_PLANET_SAPCE_AIRLANDS_BASE", 32.0), ("BIOME_PLANET_SAPCE_AIRLANDS_SUB1", 34.0), ("BIOME_PLANET_SAPCE_AIRLANDS_SUB2", 35.0), ("BIOME_PLANET_SAPCE_AIRLANDS_SUB3", 36.0), ("BIOME_PLANET_SAPCE_AIRLANDS_SUB4", 37.0), ("BIOME_PLANET_SAPCE_AIRLANDS_SUB5", 38.0), ("BIOME_PLANET_SAPCE_HILLS", 28.0), ("BIOME_PLANET_SAPCE_SUB1", 29.0), ("BIOME_PLANET_SAPCE_SUB2", 30.0), ("BIOME_PLANET_SAPCE_SUB3", 31.0), ("BIOME_REDSOIL", 11.0), ("BIOME_REDSOIL_SHORE", 12.0), ("BIOME_RIVER", 18.0), ("BIOME_SWAMPLAND", 5.0), ("BIOME_TAIGA", 6.0), ("BIOME_TAIGA_HILLS", 15.0), ("BLOCK_AIR", 0.0), ("BLOCK_ARITHMATIC", 1033.0), ("BLOCK_BALLCOLLIDER", 1040.0), ("BLOCK_BAMBOO", 251.0), ("BLOCK_BAMBOO_SHOOTS", 253.0), ("BLOCK_BED", 828.0), ("BLOCK_BEDROCK", 1.0), ("BLOCK_BLUEPRINT", 1063.0), ("BLOCK_BOOK_SHELF", 820.0), ("BLOCK_BRICK_MOSSY", 503.0), ("BLOCK_BUILDBULEPRINT", 1064.0), ("BLOCK_BURYLAND", 103.0), ("BLOCK_CACTUS", 242.0), ("BLOCK_CARROT", 236.0), ("BLOCK_CHAOSDRAGON_CUP", 742.0), ("BLOCK_CHEST", 801.0), ("BLOCK_CHESTLOCKED_M", 846.0), ("BLOCK_CHESTLOCKED_S", 845.0), ("BLOCK_CHEST_DUNGEON", 734.0), ("BLOCK_CHEST_NORMAL", 801.0), ("BLOCK_CHEST_PASSWORD_M", 1056.0), ("BLOCK_CHEST_PASSWORD_S", 1055.0), ("BLOCK_CHEST_WELL", 730.0), ("BLOCK_CLAY", 114.0), ("BLOCK_COBBLESTONE", 505.0), ("BLOCK_COBBLE_WALL", 548.0), ("BLOCK_COCOA", 237.0), ("BLOCK_COLLIDER", 1037.0), ("BLOCK_COMPARATOR_OFF", 704.0), ("BLOCK_CRAFTTABLE", 800.0), ("BLOCK_CRYSTAL", 10.0), ("BLOCK_DIRT", 101.0), ("BLOCK_EMERALD", 406.0), ("BLOCK_EMERALDBLOCK", 409.0), ("BLOCK_EMITTER", 717.0), ("BLOCK_FARMLAND", 102.0), ("BLOCK_FENCE", 534.0), ("BLOCK_FENCEGATE", 535.0), ("BLOCK_FENCEGATE_BOO", 569.0), ("BLOCK_FENCE_HELL", 538.0), ("BLOCK_FIRE", 500.0), ("BLOCK_FLAG0", 919.0), ("BLOCK_FLOWER_END", 313.0), ("BLOCK_FLOW_HONEY", 12.0), ("BLOCK_FLOW_LAVA", 6.0), ("BLOCK_FLOW_WATER", 4.0), ("BLOCK_FURNACE_OXYGEN", 1045.0), ("BLOCK_GLASS_END", 648.0), ("BLOCK_GLASS_START", 633.0), ("BLOCK_GLOWSTONE", 536.0), ("BLOCK_GRASS", 100.0), ("BLOCK_GRAVEL", 107.0), ("BLOCK_HARDWIRE_B", 706.0), ("BLOCK_HARDWIRE_R", 1009.0), ("BLOCK_HIVE_EMPTY", 133.0), ("BLOCK_HIVE_FULL", 134.0), ("BLOCK_HONEY_PRODUCT1", 558.0), ("BLOCK_HONEY_PRODUCT2", 559.0), ("BLOCK_HONEY_PRODUCT3", 560.0), ("BLOCK_HONEY_PRODUCT4", 561.0), ("BLOCK_HOTCRYSTAL", 132.0), ("BLOCK_HOTSAND", 125.0), ("BLOCK_ICE", 123.0), ("BLOCK_INITITEMBOX", 998.0), ("BLOCK_IRONDOOR", 814.0), ("BLOCK_LADDER", 813.0), ("BLOCK_LEAVE_BAMBOO", 252.0), ("BLOCK_LEAVE_BIRCH", 220.0), ("BLOCK_LEAVE_JUNGLE", 221.0), ("BLOCK_LEAVE_OAK", 218.0), ("BLOCK_LEAVE_PEACH", 255.0), ("BLOCK_LEAVE_SPUCE", 219.0), ("BLOCK_MECHA_MARKER1", 1004.0), ("BLOCK_MECHA_MARKER4", 1007.0), ("BLOCK_MECHA_ROTATE", 1010.0), ("BLOCK_MECHA_SLIDER", 1008.0), ("BLOCK_MELONSTEM", 240.0), ("BLOCK_MOBCOLLIDER", 1038.0), ("BLOCK_MOD", 1.0), ("BLOCK_MOSSY_WALL", 549.0), ("BLOCK_MUSHROOM", 226.0), ("BLOCK_MUSHROOM_RED", 227.0), ("BLOCK_OBSIDIAN", 112.0), ("BLOCK_OXYGEN_JAR_EMPTY", 1047.0), ("BLOCK_OXYGEN_JAR_FULL", 1048.0), ("BLOCK_PATH_DIR", 1011.0), ("BLOCK_PATH_STOP", 1012.0), ("BLOCK_PETROLEUM", 448.0), ("BLOCK_PISTON_BASE", 719.0), ("BLOCK_PISTON_EXTENSION", 840.0), ("BLOCK_PISTON_MOVING", 841.0), ("BLOCK_PISTON_MOVING2", 1025.0), ("BLOCK_PISTON_STICKYBASE", 718.0), ("BLOCK_PLANTSPACE_BURYLAND", 137.0), ("BLOCK_PLANTSPACE_CLOUD", 118.0), ("BLOCK_PLANTSPACE_DIRTBASE", 1050.0), ("BLOCK_PLANTSPACE_DRYDIRT", 119.0), ("BLOCK_PLANTSPACE_GAS", 0.0), ("BLOCK_PLANTSPACE_GIANTBATTLETOTEM", 139.0), ("BLOCK_PLANTSPACE_GIANTTOTEM", 1049.0), ("BLOCK_PLANTSPACE_HASLEAF_LEAVS", 258.0), ("BLOCK_PLANTSPACE_HASLEAF_SAPLING", 259.0), ("BLOCK_PLANTSPACE_HASLEAF_WOODS", 257.0), ("BLOCK_PLANTSPACE_JEWS", 1043.0), ("BLOCK_PLANTSPACE_MUTANTMUSHROOM_LEAVS", 266.0), ("BLOCK_PLANTSPACE_MUTANTMUSHROOM_RED_LEAVS", 267.0), ("BLOCK_PLANTSPACE_MUTANTMUSHROOM_RED_WOODS", 286.0), ("BLOCK_PLANTSPACE_MUTANTMUSHROOM_WOODS", 268.0), ("BLOCK_PLANTSPACE_OXYGEN", 20.0), ("BLOCK_PLANTSPACE_OXYGEN_FRUIT", 1051.0), ("BLOCK_PLANTSPACE_POLLUTION", 138.0), ("BLOCK_PLANTSPACE_RAINBOWGRASS", 269.0), ("BLOCK_PLANTSPACE_SEEDS", 118.0), ("BLOCK_PLANTSPACE_SOIL", 117.0), ("BLOCK_PLANTSPACE_STARMUSHROOM_LEAVS", 270.0), ("BLOCK_PLANTSPACE_STARMUSHROOM_SAPLING", 263.0), ("BLOCK_PLANTSPACE_STARMUSHROOM_WOODS", 261.0), ("BLOCK_PLANTSPACE_STONE", 116.0), ("BLOCK_PLANTSPACE_TOTEM", 1042.0), ("BLOCK_PLANTSPACE_WOODS", 260.0), ("BLOCK_PORTAL", 9.0), ("BLOCK_PORTAL_FRAME", 8.0), ("BLOCK_POTATO", 241.0), ("BLOCK_PRESSURE_BAMBOO", 713.0), ("BLOCK_PRESSURE_STONE", 712.0), ("BLOCK_PRESSURE_WOOD", 711.0), ("BLOCK_PUMKIN", 230.0), ("BLOCK_PUMKINSTEM", 231.0), ("BLOCK_RAIL", 725.0), ("BLOCK_RAIL_ACCEL", 729.0), ("BLOCK_RANDITEMBOX", 1035.0), ("BLOCK_RANGE_PISTON", 1023.0), ("BLOCK_RANGE_PISTON_STICKY", 1024.0), ("BLOCK_REDSOIL", 233.0), ("BLOCK_REED", 228.0), ("BLOCK_REFLECT_MIRROR", 1060.0), ("BLOCK_REGIONREPLICATOR", 1062.0), ("BLOCK_REPEATER_OFF", 702.0), ("BLOCK_REPEATER_ON", 703.0), ("BLOCK_REPLICATOR_OFF", 1000.0), ("BLOCK_REPLICATOR_ON", 1002.0), ("BLOCK_REVIVEITEMBOX", 999.0), ("BLOCK_RICE", 234.0), ("BLOCK_SAND", 106.0), ("BLOCK_SANDSTONE", 108.0), ("BLOCK_SAPLING_BIRCH", 214.0), ("BLOCK_SAPLING_JUNGLE", 215.0), ("BLOCK_SAPLING_OAK", 212.0), ("BLOCK_SAPLING_PEACH", 256.0), ("BLOCK_SAPLING_SPUCE", 213.0), ("BLOCK_SIGNS_HANG", 818.0), ("BLOCK_SIGNS_STAND", 815.0), ("BLOCK_SNOW", 122.0), ("BLOCK_SNOWPANE", 115.0), ("BLOCK_SPRING_EXTENSION", 843.0), ("BLOCK_SPRING_GOLD", 844.0), ("BLOCK_SPRING_IRON", 842.0), ("BLOCK_STAR", 1021.0), ("BLOCK_STILL_HONEY", 11.0), ("BLOCK_STILL_LAVA", 5.0), ("BLOCK_STILL_WATER", 3.0), ("BLOCK_STONE", 104.0), ("BLOCK_STONE_BUTTON", 716.0), ("BLOCK_STONE_MONUMENT", 1058.0), ("BLOCK_SULPHURROCK", 124.0), ("BLOCK_SUN_FLOWER", 300.0), ("BLOCK_TALL_GRASS", 224.0), ("BLOCK_TEAMSPAWN0", 990.0), ("BLOCK_TEAM_PREPOINT", 1036.0), ("BLOCK_THROWER", 720.0), ("BLOCK_TNT", 834.0), ("BLOCK_TORCH", 817.0), ("BLOCK_TORCH_OFF", 1046.0), ("BLOCK_TRAPDOOR", 731.0), ("BLOCK_UNLOAD", 4095.0), ("BLOCK_VINE", 232.0), ("BLOCK_WATERMELON", 239.0), ("BLOCK_WHEAT", 229.0), ("BLOCK_WHITEHARDSAND", 667.0), ("BLOCK_WOODDOOR", 812.0), ("BLOCK_WOOD_BIRCH", 202.0), ("BLOCK_WOOD_JUNGLE", 203.0), ("BLOCK_WOOD_OAK", 200.0), ("BLOCK_WOOD_PEACH", 254.0), ("BLOCK_WOOD_SPUCE", 201.0), ("BLOCK_WOOL", 600.0), ("BLUEPRINT_START_INDEX", 26000.0), ("BODYFX_ACCUMFIRE", 3.0), ("BODYFX_AI_ANGRY", 27.0), ("BODYFX_AI_HUNGRY", 36.0), ("BODYFX_AI_NEEDREEDS", 10.0), ("BODYFX_AI_SLEEP", 28.0), ("BODYFX_BALL_CHARGE", 37.0), ("BODYFX_BALL_SHOOT_RELEASE", 38.0), ("BODYFX_CONCEAL", 31.0), ("BODYFX_DANCE", 21.0), ("BODYFX_DEADPROTECT", 14.0), ("BODYFX_DISAPPEAR", 19.0), ("BODYFX_DIZZY", 33.0), ("BODYFX_DRAGONDIE0", 15.0), ("BODYFX_DRAGONDIE1", 16.0), ("BODYFX_DRAGONDIE2", 17.0), ("BODYFX_DRAGONFIRE", 4.0), ("BODYFX_DRAGONSUMMON", 5.0), ("BODYFX_ENCH_FALL", 39.0), ("BODYFX_FEAR", 11.0), ("BODYFX_FIRE", 1.0), ("BODYFX_FORBIDDEN", 30.0), ("BODYFX_HORSE_BENTENG", 20.0), ("BODYFX_HORSE_FLY", 18.0), ("BODYFX_HURT", 0.0), ("BODYFX_INTERACTION", 23.0), ("BODYFX_MAKETROUBLE", 34.0), ("BODYFX_MILKING", 26.0), ("BODYFX_PORTAL", 2.0), ("BODYFX_ROLECOLLECT", 12.0), ("BODYFX_ROLEJUMP", 13.0), ("BODYFX_TAME_FAILED", 7.0), ("BODYFX_TAME_FOOD", 8.0), ("BODYFX_TAME_NOFOOD", 9.0), ("BODYFX_TAME_SUCCEED", 6.0), ("BODYFX_TRAINMOVE", 35.0), ("BODYFX_TRANSPORT", 29.0), ("BODYFX_WEAPON_FIRE", 32.0), ("BUILDBLUEPRINT_START_INDEX", 27000.0), ("BUILD_PRODUCT_LIST_INDEX", 13000.0), ("CAMERA_EDIT_STATE_EDIT", 1.0), ("CAMERA_EDIT_STATE_NULL", 0.0), ("CAMERA_EDIT_STATE_TEST", 2.0), ("CAMERA_OPTION_INDEX_AUTO_ZOOM", 7.0), ("CAMERA_OPTION_INDEX_CAMERA_MOTION", 3.0), ("CAMERA_OPTION_INDEX_CONFIG_SET", 0.0), ("CAMERA_OPTION_INDEX_CROSSHAIR", 1.0), ("CAMERA_OPTION_INDEX_FACE", 6.0), ("CAMERA_OPTION_INDEX_MAX", 8.0), ("CAMERA_OPTION_INDEX_MOVEMENT_LIMIT", 2.0), ("CAMERA_OPTION_INDEX_ROTATING", 4.0), ("CAMERA_OPTION_INDEX_ROTATING_LIMIT", 5.0), ("CAR_FIXED_CAMERA", 1.0), ("CAR_FOLLOWED_CAMERA", 0.0), ("CAZ_AUTO_ZOOM_NO", 0.0), ("CAZ_AUTO_ZOOM_YES", 1.0), ("CCG_BACKVIEW", 1.0), ("CCG_CONFIG_GROUP_MAX", 4.0), ("CCG_FLATVIEW", 2.0), ("CCG_SYSTEM_DEFAULT", 0.0), ("CCG_TOPVIEW", 3.0), ("CCT_BODY_EYES", 1.0), ("CCT_SCREEN_CENTER", 0.0), ("CFBD_NO_TURN_FACE", 0.0), ("CFBD_YES_TURN_FACE", 1.0), ("CML_NO_LIMIT", 0.0), ("CML_ONLY_X", 1.0), ("CML_ONLY_XY", 3.0), ("CML_ONLY_Y", 2.0), ("COMMON_PRODUCT_LIST_INDEX", 11000.0), ("COMMON_START_INDEX", 6000.0), ("CRAFT_MOD", 4.0), ("CRAFT_START_INDEX", 4000.0), ("CRL_NO_LIMIT", 0.0), ("CRL_ONLY_X", 1.0), ("CRL_ONLY_Y", 2.0), ("CRT_CAMERA_AND_BODY", 0.0), ("CRT_NOTHING", 1.0), ("CRT_ONLY_BODY", 2.0), ("CRT_ONLY_CAMERA", 3.0), ("CustomBiome", 10.0), ("CustomBlock", 0.0), ("CustomBuff", 6.0), ("CustomCrafting", 8.0), ("CustomFood", 5.0), ("CustomFurnace", 9.0), ("CustomHorse", 2.0), ("CustomItem", 3.0), ("CustomItemSkill", 11.0), ("CustomMonster", 1.0), ("CustomOre", 12.0), ("CustomPlot", 13.0), ("CustomProjectile", 7.0), ("CustomTask", 14.0), ("CustomTool", 4.0), ("DOWNBTN_CONTINUE_DOWNLOAD", 2.0), ("DOWNBTN_DOWNLOAD", 1.0), ("DOWNBTN_ENTERWORLD", 4.0), ("DOWNBTN_PAUSE_DOWNLOAD", 3.0), ("EMITTER_START_INDEX", 20000.0), ("ENCHANT_START_INDEX", 16000.0), ("EQUIP_PRODUCT_LIST_INDEX", 12000.0), ("EQUIP_START_INDEX", 8000.0), ("EXIT_INTERACT", 3.0), ("EXP_STAR_RATIO", 100.0), ("FLUSH_ALL", 0.0), ("FLUSH_HOT", 1.0), ("FLUSH_RECOMMENT", 2.0), ("FR_CompressFail", -12.0), ("FR_Md5NotMatch", -16.0), ("FR_MissingOWorld", -14.0), ("FR_NotRealOwner", -10.0), ("FR_ServerMissingMap", -15.0), ("FR_ServerRetErr", -11.0), ("FR_TestZipValidFail", -17.0), ("FR_UncompressFail", -13.0), ("FUNNEL_START_INDEX", 19000.0), ("FURNACE_MOD", 5.0), ("FURNACE_OXY_START_INDEX", 24000.0), ("FURNACE_START_INDEX", 9000.0), ("GE_ACHIEVEMENT_CHANGE", 21.0), ("GE_ACHIEVEMENT_REWARD", 22.0), ("GE_ADDBUDDY_NOTIFY", 13.0), ("GE_ADDBUDDY_RES", 14.0), ("GE_ADDBUDDY_SUCCESS", 23.0), ("GE_BACKPACK_ATTRIB_CHANGE", 6.0), ("GE_BACKPACK_CHANGE", 1.0), ("GE_BUDDYLIST_CHANGE", 11.0), ("GE_BUDDY_CHAT", 16.0), ("GE_CLOSE_CONTAINER", 27.0), ("GE_CUSTOMGAME_STAGE", 63.0), ("GE_ENCHANT_RESULT", 28.0), ("GE_ENTER_GAME", 17.0), ("GE_FIRST_LOGIN", 7.0), ("GE_GAME_NOTICE", 64.0), ("GE_GAME_RESUME_FRONT", 90.0), ("GE_HIDE_UI", 32.0), ("GE_HTTP_DOWNLOADFILE_PROGRESS", 77.0), ("GE_HTTP_DOWNLOAD_PROGRESS", 2.0), ("GE_HTTP_UPLOADFILE_PROGRESS", 76.0), ("GE_LOAD_COMPLETE", 20.0), ("GE_LOAD_PROGRESS", 19.0), ("GE_LOGIN_ONLINE", 8.0), ("GE_MAINPLAYER_DIE", 12.0), ("GE_MAP_LOADED_RESULT", 85.0), ("GE_MAP_TRANSFER", 78.0), ("GE_MODLIST_CHANGE", 79.0), ("GE_NEED_CONTAINER_PASSSWORD", 26.0), ("GE_OFFLINE_CHAT", 65.0), ("GE_OPEN_CHEST", 68.0), ("GE_OPEN_CONTAINER", 25.0), ("GE_PLAYERATTR_CHANGE", 4.0), ("GE_REG_ACCOUNT", 18.0), ("GE_REPAIR_RESULT", 29.0), ("GE_SHORTCUT_SELECTED", 3.0), ("GE_SHOW_OXYGEN", 5.0), ("GE_SIGNIN_CHANGE", 60.0), ("GE_STATISTIC", 91.0), ("GE_SYNC_GAS_TIME", 86.0), ("GE_SYNC_PLAYER_NUM", 87.0), ("GE_SYNC_WORLD_LIST", 80.0), ("GE_TCPSOCKET_CONNECTED", 82.0), ("GE_TCPSOCKET_RECVMSG", 83.0), ("GE_TOGGLE_GAMEMODE", 62.0), ("GE_TPLOGIN", 81.0), ("GE_TRACE_ROUTE_PARAM", 89.0), ("GE_UPDATE_BUDDY_MSG", 31.0), ("GE_UPDATE_CHATMSG", 15.0), ("GE_UPDATE_CHEST_TREE", 66.0), ("GE_UPDATE_STORAGEBOX_POINT", 30.0), ("GE_USE_STASH_RESULT", 61.0), ("GE_VISIT_BUDDY_CHEST", 67.0), ("GE_WATCHBUDDY_SUCCESS", 24.0), ("GE_WATCH_AD_RESULT", 84.0), ("GE_WORLDLIST_CHANGE", 9.0), ("GE_WORLD_CHANGE", 10.0), ("GIE_APPBACK_PRESSED", 39.0), ("GIE_ATTENTION_OWWATCH_RESULT", 50.0), ("GIE_BLOCK_DIALOGUE", 48.0), ("GIE_BUDDY_FIND", 33.0), ("GIE_BUFF_CHANGE", 51.0), ("GIE_CLOSE_DIALOGUE", 93.0), ("GIE_CLOSE_HOST_STARTGAME", 88.0), ("GIE_CLOSE_MEASURE_DISTANCE", 96.0), ("GIE_COMPASS_CHANGE", 52.0), ("GIE_ENTER_WORLD", 43.0), ("GIE_FLYMODE_CHANGE", 35.0), ("GIE_GAME_DIALOGUE", 47.0), ("GIE_INFO_TIPS", 41.0), ("GIE_LAST_PING", 58.0), ("GIE_LEAVE_WORLD", 44.0), ("GIE_MINIBEAN_CHANGE", 69.0), ("GIE_MINICOIN_CHANGE", 56.0), ("GIE_MINIMAP_CHANGE", 38.0), ("GIE_MISSION_COMPLETE", 46.0), ("GIE_NET_ANOMALY", 34.0), ("GIE_NET_CHANGE", 37.0), ("GIE_ON_ROTATEUPDATE", 94.0), ("GIE_OPEN_DIALOGUE", 92.0), ("GIE_OPEN_MEASURE_DISTANCE", 95.0), ("GIE_OWCOMMENT", 73.0), ("GIE_OWCOMMENTDEL", 75.0), ("GIE_OWCOMMENTLIST", 74.0), ("GIE_OWWATCH_RESULT", 49.0), ("GIE_PAY_RESULT", 57.0), ("GIE_PING_RESULT", 54.0), ("GIE_POKEDEX_CHANGE", 70.0), ("GIE_RIDING_CHANGE", 42.0), ("GIE_RSCONNECT_RESULT", 55.0), ("GIE_SETACCOUNT_RESULT", 59.0), ("GIE_SHARE_GIFT_INFO", 72.0), ("GIE_UPDATE_BOSS_STATE", 45.0), ("GIE_UPDATE_ROOM", 53.0), ("GIE_WAITHOST_STARTGAME", 71.0), ("GIE_WORLD_DOWNLOAD_COMPLETE", 40.0), ("GIE_WORLD_OPENPUSH", 36.0), ("GRID_INDEX_BASIS", 1000.0), ("HORSE_EQUIP_INDEX", 21000.0), ("HORSE_SKILL_BENTENG", 7.0), ("HORSE_SKILL_BOUNCE", 8.0), ("HORSE_SKILL_BREED", 1.0), ("HORSE_SKILL_BURST", 2.0), ("HORSE_SKILL_GLIDE", 5.0), ("HORSE_SKILL_JUMP", 4.0), ("HORSE_SKILL_LAVAWALK", 6.0), ("HORSE_SKILL_MUTATE_FLY", 10.0), ("HORSE_SKILL_TWO_PEOPLE", 9.0), ("HORSE_SKILL_WATERWALK", 3.0), ("HUDFX_HEADSHOT", 24.0), ("HUDFX_NORMALSHOT", 25.0), ("INTERPRETER_START_INDEX", 25000.0), ("ITEM_AERO_FUEL", 11096.0), ("ITEM_ARBATOR", 12283.0), ("ITEM_ARROW", 12051.0), ("ITEM_ATTRACT", 12008.0), ("ITEM_BLOCK", 1.0), ("ITEM_BLOCK_LASER", 12009.0), ("ITEM_BLUEPRINT", 1064.0), ("ITEM_BOAT", 13807.0), ("ITEM_BOMB", 12280.0), ("ITEM_BONE_POWDER", 11500.0), ("ITEM_BOTTLED_MILK", 12509.0), ("ITEM_BOW", 12050.0), ("ITEM_BOW2", 12056.0), ("ITEM_BOW3", 12291.0), ("ITEM_BUCKET", 11050.0), ("ITEM_BUCKET_HONEY", 11053.0), ("ITEM_BUCKET_LAVA", 11052.0), ("ITEM_BUCKET_MILK", 12509.0), ("ITEM_BUCKET_WATER", 11051.0), ("ITEM_COBBLE", 12282.0), ("ITEM_COLORED_EGG", 12248.0), ("ITEM_COLORED_EGGBULLET", 12249.0), ("ITEM_COLORED_EGG_SMALL", 12240.0), ("ITEM_COLORED_GUN", 12247.0), ("ITEM_CRAFT", 2.0), ("ITEM_EGG", 12052.0), ("ITEM_EGG2", 12053.0), ("ITEM_ENDER_EYE", 11315.0), ("ITEM_FIRE_ROCKET", 12822.0), ("ITEM_FLINTSTEEL", 11055.0), ("ITEM_FOOTBALLWEAR", 12821.0), ("ITEM_HANDGUN", 15002.0), ("ITEM_HOOK", 12006.0), ("ITEM_IMPULSE", 12292.0), ("ITEM_INSTRUCTION", 11809.0), ("ITEM_JETPACK", 12253.0), ("ITEM_LASER", 12007.0), ("ITEM_LASER_BOSS_BLUE", 15510.0), ("ITEM_LASER_BOSS_RED", 15509.0), ("ITEM_LASER_BOSS_WHITE", 15511.0), ("ITEM_LETTERS", 11806.0), ("ITEM_LETTERS_USED", 11804.0), ("ITEM_MISSILE", 12285.0), ("ITEM_MOD", 3.0), ("ITEM_NONE", 0.0), ("ITEM_OXYGEN_PACK", 12275.0), ("ITEM_ROCKET", 13803.0), ("ITEM_ROCKET_CRAFT", 11072.0), ("ITEM_RPG18", 12284.0), ("ITEM_SHEARS", 11056.0), ("ITEM_SLINGSHOT", 12281.0), ("ITEM_SMALL_GLASS_BOTTLE", 11320.0), ("ITEM_SNOWBALL", 12054.0), ("ITEM_TOOL", 3.0), ("ITEM_TRAINCAR", 13800.0), ("ITEM_TRAINCAR_HEAD", 13802.0), ("ITEM_TYPE_ACCOUNT", 6.0), ("ITEM_TYPE_BLOCK", 1.0), ("ITEM_TYPE_BLOCK_FOOD", 14.0), ("ITEM_TYPE_BOW", 7.0), ("ITEM_TYPE_EQUIP", 9.0), ("ITEM_TYPE_FOOD", 11.0), ("ITEM_TYPE_GROUP", 4.0), ("ITEM_TYPE_GUN", 10.0), ("ITEM_TYPE_MISC", 2.0), ("ITEM_TYPE_MONSTER", 5.0), ("ITEM_TYPE_NULL", 0.0), ("ITEM_TYPE_PROJECTILE", 8.0), ("ITEM_TYPE_TOOL", 3.0), ("ITEM_TYPE_TOOL_FOOD", 13.0), ("ITEM_TYPE_TOOL_PROJECTILE", 12.0), ("ITEM_USE_ACCOUNTREPO", 7.0), ("ITEM_USE_ADVANCEDDIG", 6.0), ("ITEM_USE_BOW", 4.0), ("ITEM_USE_CHARGETHROW", 9.0), ("ITEM_USE_CLICKBLOCK", 1.0), ("ITEM_USE_CLICKBUTTON", 3.0), ("ITEM_USE_CLICKLIQUID", 2.0), ("ITEM_USE_GUN", 8.0), ("ITEM_USE_HOOK", 10.0), ("ITEM_USE_NORMAL", 0.0), ("ITEM_USE_PRESSFOOD", 5.0), ("ITEM_WOODEN_BUCKET", 11048.0), ("ITEM_WOODEN_BUCKET_WATER", 11049.0), ("ITEM_WRENCH", 11070.0), ("KILL_MOB", 1.0), ("LMF_Default", 4294967295.0), ("LMF_ParseComponents", 1.0), ("LOCK", 0.0), ("MACHINE_PRODUCT_LIST_INDEX", 14000.0), ("MAX_ACHIEVEMENT_DESC", 256.0), ("MAX_ACHIEVEMENT_NAME", 64.0), ("MAX_ACHIEVEMENT_SCRIPT", 256.0), ("MAX_BIOME_BUILDS", 8.0), ("MAX_BIOME_CORAL", 8.0), ("MAX_BIOME_FLOWER", 4.0), ("MAX_BIOME_GRASS", 4.0), ("MAX_BIOME_JARS", 3.0), ("MAX_BIOME_MOBS", 8.0), ("MAX_BIOME_MONSTERS", 48.0), ("MAX_BIOME_PLANTS", 8.0), ("MAX_BIOME_PROPS", 8.0), ("MAX_BIOME_SEAPLANT", 4.0), ("MAX_BIOME_TREE", 2.0), ("MAX_BIOME_TREE_GEN", 10.0), ("MAX_BIOME_TYPE", 39.0), ("MAX_BLOCK_DESC", 256.0), ("MAX_BLOCK_ID", 4095.0), ("MAX_BLOCK_NAME", 64.0), ("MAX_BUFF_ATTRIBS", 5.0), ("MAX_CHESTDEF_ITEMS", 10.0), ("MAX_EDITOR_OPTION", 5.0), ("MAX_FOOD_BUFF", 3.0), ("MAX_GET_NUM", 100.0), ("MAX_HORSE_SKILL", 3.0), ("MAX_MONSTER_DROPGROUP", 2.0), ("MAX_MONSTER_DROPITEM", 3.0), ("MAX_PACKINDEX_TYPE", 28.0), ("MAX_PLANTSPACE_STARMUSHROOM_LEAVS_TYPE", 13.0), ("MAX_PLAYER_NUM", 41.0), ("MAX_RECYCLE_GET", 2.0), ("MAX_REWARD_TASK", 3.0), ("MAX_RULE_DEFOPT", 4.0), ("MAX_RULE_NAME", 64.0), ("MAX_RULE_OPTION", 10.0), ("MAX_SEED_STR", 64.0), ("MAX_SEQ", 72.0), ("MAX_SIG_STR", 32.0), ("MAX_SKIN_BUYTYPE", 3.0), ("MAX_SKIN_EFFECT", 5.0), ("MAX_TOOLMINE_DROP", 2.0), ("MAX_TOOL_TYPE", 12.0), ("MAX_TOTEM_NUM", 10.0), ("MAX_TREE_TYPE", 6.0), ("MINICRAFT_START_INDEX", 2000.0), ("MMARK_CIRCLE", 2.0), ("MMARK_LINE", 0.0), ("MMARK_RECTANGLE", 1.0), ("MOUNT_NOT", 0.0), ("MOUNT_RIDE", 1.0), ("MOUNT_SIT", 3.0), ("MOUNT_SLEEP", 2.0), ("MOUSE_PICKITEM_INDEX", 7000.0), ("MULTI_RELOAD", 2.0), ("ModType_MaterialNonFree", 1.0), ("ModType_Normal", 0.0), ("NO_RELOAD", 0.0), ("NO_TYPE", 0.0), ("NPCTRADE_START_INDEX", 18000.0), ("OPENPUSH_CLEAR", 0.0), ("OPENPUSH_DOWNLOADING", 4.0), ("OPENPUSH_DOWNLOAD_PAUSED", 6.0), ("OPENPUSH_EMPTYWORLD", 3.0), ("OPENPUSH_UPLOADING", 1.0), ("OPENPUSH_UPLOAD_PAUSED", 2.0), ("OPENPUSH_WAITDOWNLOAD", 5.0), ("PARSEMODTYPE_EDITOR", 1.0), ("PARSEMODTYPE_INGAME", 0.0), ("PAY_ITEM", 2.0), ("PLANT_LVUP_REWARD", 5.0), ("PLATFORM_ANDROID", 2.0), ("PLATFORM_APPLE", 3.0), ("PLATFORM_LINUXPC", 4.0), ("PLATFORM_WIN32", 1.0), ("PLAYAD_FAILED", 1002.0), ("PLAYAD_SUCCESS", 1001.0), ("PLAYAD_UNPREPARED", 1003.0), ("PLOT_INTERACT", 1.0), ("PLOT_MOD", 6.0), ("PRODUCT_LIST_TWO_INDEX", 10000.0), ("RECIPE_PRODUCT_LIST_INDEX", 23000.0), ("REPAIR_START_INDEX", 15000.0), ("REQAD_CONFIG_FAILED", 2000.0), ("REQAD_SDK_FAILED", 3000.0), ("REWARD_CAN_RECEIVE", 1.0), ("REWARD_RECEIVED", 2.0), ("REWARD_UNRECEIVE", 0.0), ("SAID_CreateRecommendRoom", 621.0), ("SAID_CreateRoom", 601.0), ("SAID_CreateRoomEx", 611.0), ("SAID_DeleteWorld", 302.0), ("SAID_EnterWorld", 301.0), ("SAID_JoinRoom", 602.0), ("SAID_JoinRoomEx", 612.0), ("SAID_JoinRoomSucceed", 603.0), ("SAID_JoinRoomSucceedEx", 613.0), ("SAID_MiniworksDownMap", 401.0), ("SENSOR_START_INDEX", 22000.0), ("SEQ_ATTACK", 2.0), ("SEQ_BEHIT", 7.0), ("SEQ_BUMP_PRE", 49.0), ("SEQ_DIE", 3.0), ("SEQ_DIG_CHARGE", 38.0), ("SEQ_DIG_MULTI", 37.0), ("SEQ_DISAPPEAR", 35.0), ("SEQ_EAT", 27.0), ("SEQ_FLY", 30.0), ("SEQ_GET_UP", 52.0), ("SEQ_GIANT_ATKAIR", 69.0), ("SEQ_GIANT_ATKGROUND", 63.0), ("SEQ_GIANT_BORN", 64.0), ("SEQ_GIANT_BOW", 62.0), ("SEQ_GIANT_REVENGEROAR", 68.0), ("SEQ_GIANT_ROCKWAVE_CAST", 67.0), ("SEQ_GIANT_ROCKWAVE_READY", 66.0), ("SEQ_GIANT_STUN", 65.0), ("SEQ_GIANT_TRANSFORM", 70.0), ("SEQ_GUN_FIRE", 44.0), ("SEQ_GUN_IDLE", 43.0), ("SEQ_GUN_RELOAD", 45.0), ("SEQ_HALFGIANT_BORN", 59.0), ("SEQ_HALFGIANT_BOTHHANDSATK", 58.0), ("SEQ_HALFGIANT_LEFTHANDATK", 57.0), ("SEQ_HALFGIANT_RIGHTHANDATK", 56.0), ("SEQ_HALFGIANT_STUN", 60.0), ("SEQ_HALFGIANT_TRANSFORM", 61.0), ("SEQ_HUNGER_SIT", 53.0), ("SEQ_IDLEACTION", 5.0), ("SEQ_IDLEACTION2", 6.0), ("SEQ_ITEMSKILL_ATTACK", 42.0), ("SEQ_ITEMSKILL_START", 41.0), ("SEQ_JUMP", 4.0), ("SEQ_JUMPTWO", 31.0), ("SEQ_KICK_BALL", 46.0), ("SEQ_LAYDOWN", 8.0), ("SEQ_MOBBREATHE", 23.0), ("SEQ_MOBCONCEAL", 20.0), ("SEQ_MOBDANCE", 14.0), ("SEQ_MOBDODGE", 19.0), ("SEQ_MOBEAT", 12.0), ("SEQ_MOBHOLD", 24.0), ("SEQ_MOBHOWL", 21.0), ("SEQ_MOBKICK", 18.0), ("SEQ_MOBLOGGERHEAD", 16.0), ("SEQ_MOBMAKETROUBLE", 22.0), ("SEQ_MOBREVERSE", 25.0), ("SEQ_MOBSCROLL", 17.0), ("SEQ_MOBSLEEP", 13.0), ("SEQ_MOBTOPPLEOVER", 15.0), ("SEQ_PLAY_ACT", 71.0), ("SEQ_RUB_HAND", 51.0), ("SEQ_RUN", 11.0), ("SEQ_SCREAM", 54.0), ("SEQ_SHOOTARROW", 26.0), ("SEQ_SHOOTARROW_WALK", 28.0), ("SEQ_SHOWTIME", 36.0), ("SEQ_SITCHAIR", 34.0), ("SEQ_SITDOWN", 9.0), ("SEQ_SKINFLY", 32.0), ("SEQ_SKINSTAND", 33.0), ("SEQ_STAND", 0.0), ("SEQ_SWIM", 10.0), ("SEQ_TACKLE", 47.0), ("SEQ_TAMED", 29.0), ("SEQ_THINK", 50.0), ("SEQ_TIRED", 55.0), ("SEQ_TOOL_ATTACK", 40.0), ("SEQ_TOOL_LOOP", 39.0), ("SEQ_WALK", 1.0), ("SEQ_WIZARDMAGIC", 48.0), ("SHARE_FACEBOOKURLTEXT", 7.0), ("SHARE_GOOGLEPLUSURLTEXT", 6.0), ("SHARE_QQURLTEXT", 4.0), ("SHARE_QQURLTITLE", 3.0), ("SHARE_SHAREURLICON", 0.0), ("SHARE_SINAURLTITLE", 5.0), ("SHARE_TWITTERURLTEXT", 8.0), ("SHARE_WECHATURLTEXT", 2.0), ("SHARE_WECHATURLTITLE", 1.0), ("SHORTCUT_START_INDEX", 1000.0), ("SIGNS_START_INDEX", 17000.0), ("SINGLE_RELOAD", 1.0), ("SPECTATOR_MODE_FAILURE", 1.0), ("SPECTATOR_MODE_JUDGE", 2.0), ("SPECTATOR_MODE_NONE", 0.0), ("SPECTATOR_TYPE_FOLLW", 1.0), ("SPECTATOR_TYPE_FREE", 0.0), ("STORAGE_START_INDEX", 3000.0), ("TASK_CAN_COMPLETE", 1.0), ("TASK_COMPLETED", 2.0), ("TASK_INTERACT", 2.0), ("TASK_MOD", 7.0), ("TASK_UNCOMPLETED", 0.0), ("TOOLFX_JETPACK2", 22.0), ("TP_SCREEN_IMAGE_CAPTURER", 97.0), ("UDWA_Download", 5.0), ("UDWA_PostUpload", 3.0), ("UDWA_PreDownload", 4.0), ("UDWA_PreUpload", 0.0), ("UDWA_Upload", 1.0), ("UDWA_UploadThumbnail", 2.0), ("UNLOCK_UNACTIVATE", 1.0), ("USER_MOD_NEWID_BASE", 100000.0), ("VIP_NONE", 0.0), ("VIP_QQ_BLUE", 1.0), ("VIP_QQ_BLUEDELUXE", 2.0), ("VIP_QQ_BLUEDELUXE_YEARLY", 4.0), ("VIP_QQ_BLUE_YEARLY", 3.0), ("VIP_QQ_YELLOW", 5.0), ("VIP_QQ_YELLOWDELUXE", 6.0), ("VIP_QQ_YELLOWDELUXE_YEARLY", 8.0), ("VIP_QQ_YELLOW_YEARLY", 7.0)],
    arrays: &[],
};

pub static M_ScriptIntArray: BindingModule = BindingModule {
    path: "ScriptIntArray",
    base: None,
    methods: &["clear", "get", "new", "new_local", "num", "pushBack"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GEOpenContainer: BindingModule = BindingModule {
    path: "GEOpenContainer",
    base: None,
    methods: &[],
    vars: &["baseindex", "blockid"],
    consts: &[],
    arrays: &[],
};

pub static M_GENeedContainerPassword: BindingModule = BindingModule {
    path: "GENeedContainerPassword",
    base: None,
    methods: &[],
    vars: &["pos_x", "pos_y", "pos_z", "state"],
    consts: &[],
    arrays: &[],
};

pub static M_GECloseContainer: BindingModule = BindingModule {
    path: "GECloseContainer",
    base: None,
    methods: &[],
    vars: &["baseindex"],
    consts: &[],
    arrays: &[],
};

pub static M_GEEnchantResult: BindingModule = BindingModule {
    path: "GEEnchantResult",
    base: None,
    methods: &[],
    vars: &["gridindex"],
    consts: &[],
    arrays: &[],
};

pub static M_GERepairResult: BindingModule = BindingModule {
    path: "GERepairResult",
    base: None,
    methods: &[],
    vars: &["gridindex"],
    consts: &[],
    arrays: &[],
};

pub static M_GEBackpackChange: BindingModule = BindingModule {
    path: "GEBackpackChange",
    base: None,
    methods: &[],
    vars: &["grid_index"],
    consts: &[],
    arrays: &[],
};

pub static M_GEHttpDownloadProgress: BindingModule = BindingModule {
    path: "GEHttpDownloadProgress",
    base: None,
    methods: &[],
    vars: &["progress", "task_id", "user_data"],
    consts: &[],
    arrays: &[],
};

pub static M_GETraceRouteResult: BindingModule = BindingModule {
    path: "GETraceRouteResult",
    base: None,
    methods: &[],
    vars: &["index", "traceInfo"],
    consts: &[],
    arrays: &[],
};

pub static M_GEShortcutSelected: BindingModule = BindingModule {
    path: "GEShortcutSelected",
    base: None,
    methods: &[],
    vars: &["selectgrid"],
    consts: &[],
    arrays: &[],
};

pub static M_GEPlayerAttrChange: BindingModule = BindingModule {
    path: "GEPlayerAttrChange",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GEShowOxygen: BindingModule = BindingModule {
    path: "GEShowOxygen",
    base: None,
    methods: &[],
    vars: &["show"],
    consts: &[],
    arrays: &[],
};

pub static M_GEWorldListChange: BindingModule = BindingModule {
    path: "GEWorldListChange",
    base: None,
    methods: &[],
    vars: &["myworld", "openchangetype"],
    consts: &[],
    arrays: &[],
};

pub static M_GEWorldChange: BindingModule = BindingModule {
    path: "GEWorldChange",
    base: None,
    methods: &[],
    vars: &["from_http", "fromowid", "owid"],
    consts: &[],
    arrays: &[],
};

pub static M_GEAddBuddyNotify: BindingModule = BindingModule {
    path: "GEAddBuddyNotify",
    base: None,
    methods: &[],
    vars: &["nickname", "result", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_GEChatData: BindingModule = BindingModule {
    path: "GEChatData",
    base: None,
    methods: &[],
    vars: &["chattype", "content", "language", "speaker", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_GEBuddyChat: BindingModule = BindingModule {
    path: "GEBuddyChat",
    base: None,
    methods: &[],
    vars: &["uin"],
    consts: &[],
    arrays: &[],
};

pub static M_GEEnterGame: BindingModule = BindingModule {
    path: "GEEnterGame",
    base: None,
    methods: &[],
    vars: &["firsttime", "result"],
    consts: &[],
    arrays: &[],
};

pub static M_GERegAccount: BindingModule = BindingModule {
    path: "GERegAccount",
    base: None,
    methods: &[],
    vars: &["result", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_GELoadProgress: BindingModule = BindingModule {
    path: "GELoadProgress",
    base: None,
    methods: &[],
    vars: &["content", "progress"],
    consts: &[],
    arrays: &[],
};

pub static M_GEAchievementChange: BindingModule = BindingModule {
    path: "GEAchievementChange",
    base: None,
    methods: &[],
    vars: &["achievementid"],
    consts: &[],
    arrays: &[],
};

pub static M_GEAchievementReward: BindingModule = BindingModule {
    path: "GEAchievementReward",
    base: None,
    methods: &[],
    vars: &["achievementid", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_GEAddBuddy: BindingModule = BindingModule {
    path: "GEAddBuddy",
    base: None,
    methods: &[],
    vars: &["nickName", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_GEUIHide: BindingModule = BindingModule {
    path: "GEUIHide",
    base: None,
    methods: &[],
    vars: &["isHide"],
    consts: &[],
    arrays: &[],
};

pub static M_GENetAnomaly: BindingModule = BindingModule {
    path: "GENetAnomaly",
    base: None,
    methods: &[],
    vars: &["type"],
    consts: &[],
    arrays: &[],
};

pub static M_GENetChange: BindingModule = BindingModule {
    path: "GENetChange",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GEBlockPos: BindingModule = BindingModule {
    path: "GEBlockPos",
    base: None,
    methods: &[],
    vars: &["px", "py"],
    consts: &[],
    arrays: &[],
};

pub static M_GEMinimapData: BindingModule = BindingModule {
    path: "GEMinimapData",
    base: None,
    methods: &[],
    vars: &["inSpectator", "mode", "posx", "posy"],
    consts: &[],
    arrays: &["totempos"],
};

pub static M_GEDownloadWorld: BindingModule = BindingModule {
    path: "GEDownloadWorld",
    base: None,
    methods: &[],
    vars: &["worldid"],
    consts: &[],
    arrays: &[],
};

pub static M_GEInfoTips: BindingModule = BindingModule {
    path: "GEInfoTips",
    base: None,
    methods: &[],
    vars: &["info"],
    consts: &[],
    arrays: &[],
};

pub static M_GERidingChange: BindingModule = BindingModule {
    path: "GERidingChange",
    base: None,
    methods: &[],
    vars: &["ridetype"],
    consts: &[],
    arrays: &[],
};

pub static M_GEEnterLeaveWorld: BindingModule = BindingModule {
    path: "GEEnterLeaveWorld",
    base: None,
    methods: &[],
    vars: &["mapid"],
    consts: &[],
    arrays: &[],
};

pub static M_GEUpdateBossState: BindingModule = BindingModule {
    path: "GEUpdateBossState",
    base: None,
    methods: &[],
    vars: &["hp", "id"],
    consts: &[],
    arrays: &[],
};

pub static M_GEMissionComplete: BindingModule = BindingModule {
    path: "GEMissionComplete",
    base: None,
    methods: &[],
    vars: &["id"],
    consts: &[],
    arrays: &[],
};

pub static M_GEGameDialogue: BindingModule = BindingModule {
    path: "GEGameDialogue",
    base: None,
    methods: &[],
    vars: &["info"],
    consts: &[],
    arrays: &[],
};

pub static M_GEBlockDialogue: BindingModule = BindingModule {
    path: "GEBlockDialogue",
    base: None,
    methods: &[],
    vars: &["content", "title"],
    consts: &[],
    arrays: &[],
};

pub static M_GEOWWatchResult: BindingModule = BindingModule {
    path: "GEOWWatchResult",
    base: None,
    methods: &[],
    vars: &["result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEAttentionOWWatchResult: BindingModule = BindingModule {
    path: "GEAttentionOWWatchResult",
    base: None,
    methods: &[],
    vars: &["result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEPlayersPos: BindingModule = BindingModule {
    path: "GEPlayersPos",
    base: None,
    methods: &[],
    vars: &["px"],
    consts: &[],
    arrays: &[],
};

pub static M_GECompassData: BindingModule = BindingModule {
    path: "GECompassData",
    base: None,
    methods: &[],
    vars: &["rotmode"],
    consts: &[],
    arrays: &["playerpos", "totempos"],
};

pub static M_GERoomData: BindingModule = BindingModule {
    path: "GERoomData",
    base: None,
    methods: &[],
    vars: &["failreason", "result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEPintRoom: BindingModule = BindingModule {
    path: "GEPintRoom",
    base: None,
    methods: &[],
    vars: &["pingms"],
    consts: &[],
    arrays: &[],
};

pub static M_GERSData: BindingModule = BindingModule {
    path: "GERSData",
    base: None,
    methods: &[],
    vars: &["detailreason", "result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEPayData: BindingModule = BindingModule {
    path: "GEPayData",
    base: None,
    methods: &[],
    vars: &["productId", "result", "tradeId"],
    consts: &[],
    arrays: &[],
};

pub static M_GELastPing: BindingModule = BindingModule {
    path: "GELastPing",
    base: None,
    methods: &[],
    vars: &["lastPing"],
    consts: &[],
    arrays: &[],
};

pub static M_GESetAccount: BindingModule = BindingModule {
    path: "GESetAccount",
    base: None,
    methods: &[],
    vars: &["phonenum", "result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEUseStash: BindingModule = BindingModule {
    path: "GEUseStash",
    base: None,
    methods: &[],
    vars: &["num"],
    consts: &[],
    arrays: &["getitemid", "getitemnum"],
};

pub static M_GECustomGameStage: BindingModule = BindingModule {
    path: "GECustomGameStage",
    base: None,
    methods: &[],
    vars: &["gametime"],
    consts: &[],
    arrays: &[],
};

pub static M_GEGameNotice: BindingModule = BindingModule {
    path: "GEGameNotice",
    base: None,
    methods: &[],
    vars: &["code", "forceupdate", "interval", "showcount", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_GEUpdateChestTree: BindingModule = BindingModule {
    path: "GEUpdateChestTree",
    base: None,
    methods: &[],
    vars: &["result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEVisitBuddyChest: BindingModule = BindingModule {
    path: "GEVisitBuddyChest",
    base: None,
    methods: &[],
    vars: &["level"],
    consts: &[],
    arrays: &[],
};

pub static M_GEOpenChest: BindingModule = BindingModule {
    path: "GEOpenChest",
    base: None,
    methods: &[],
    vars: &["optype"],
    consts: &[],
    arrays: &[],
};

pub static M_GEShareGiftInfo: BindingModule = BindingModule {
    path: "GEShareGiftInfo",
    base: None,
    methods: &[],
    vars: &["dayGetMax", "dayGetTimes", "dayTimes", "miniBean", "multiple", "result", "weekGetTimes"],
    consts: &[],
    arrays: &[],
};

pub static M_GEEventResult: BindingModule = BindingModule {
    path: "GEEventResult",
    base: None,
    methods: &[],
    vars: &["result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEMapTransfer: BindingModule = BindingModule {
    path: "GEMapTransfer",
    base: None,
    methods: &[],
    vars: &["code", "fromowid", "owid", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_GESyncWorldList: BindingModule = BindingModule {
    path: "GESyncWorldList",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GETPLogin: BindingModule = BindingModule {
    path: "GETPLogin",
    base: None,
    methods: &[],
    vars: &["result", "token", "uid", "username"],
    consts: &[],
    arrays: &[],
};

pub static M_GETcpMessage: BindingModule = BindingModule {
    path: "GETcpMessage",
    base: None,
    methods: &[],
    vars: &["msgbuffer", "msgid"],
    consts: &[],
    arrays: &[],
};

pub static M_GEWatchADResult: BindingModule = BindingModule {
    path: "GEWatchADResult",
    base: None,
    methods: &[],
    vars: &["result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEMapLoadedResult: BindingModule = BindingModule {
    path: "GEMapLoadedResult",
    base: None,
    methods: &[],
    vars: &["fromowid", "owid", "result"],
    consts: &[],
    arrays: &[],
};

pub static M_GEGasTimerInfo: BindingModule = BindingModule {
    path: "GEGasTimerInfo",
    base: None,
    methods: &[],
    vars: &["beg_time", "cur_time", "end_time"],
    consts: &[],
    arrays: &[],
};

pub static M_GEPlayerInfo: BindingModule = BindingModule {
    path: "GEPlayerInfo",
    base: None,
    methods: &[],
    vars: &["alive", "all"],
    consts: &[],
    arrays: &[],
};

pub static M_GEStatisticInfo: BindingModule = BindingModule {
    path: "GEStatisticInfo",
    base: None,
    methods: &[],
    vars: &["id", "param1", "param2", "param3", "param4", "worldtype"],
    consts: &[],
    arrays: &[],
};

pub static M_OpenDialogueInfo: BindingModule = BindingModule {
    path: "OpenDialogueInfo",
    base: None,
    methods: &[],
    vars: &["itemid"],
    consts: &[],
    arrays: &[],
};

pub static M_sensorRotateInfo: BindingModule = BindingModule {
    path: "sensorRotateInfo",
    base: None,
    methods: &[],
    vars: &["v0", "v1", "v2", "v3"],
    consts: &[],
    arrays: &[],
};

pub static M_MeasureDistanceInfo: BindingModule = BindingModule {
    path: "MeasureDistanceInfo",
    base: None,
    methods: &[],
    vars: &["nDist1", "nDist2", "nDist3", "nDist4", "nDist5", "nDist6"],
    consts: &[],
    arrays: &[],
};

pub static M_GameEventBody: BindingModule = BindingModule {
    path: "GameEventBody",
    base: None,
    methods: &[],
    vars: &["achievementChange", "achievementReward", "addBuddy", "addbuddy", "attentionresult", "attrchange", "backpack", "blockdlg", "bossstate", "buddychat", "buddychest", "cgstage", "chat", "closecontainer", "compass", "dialogue", "downloadWorld", "enchantresult", "entergame", "enterworld", "gameNotice", "gameevent", "gastimeinfo", "httpprogress", "infotips", "lastPing", "loadprogress", "maploadedresult", "maptransfer", "measuredistanceinfo", "minimap", "mission", "needContainerpassword", "netAnomaly", "openchest", "opencontainer", "opendialogueinfo", "owresult", "oxygen", "paydata", "pingroom", "playerinfo", "regaccount", "repairresult", "ridingchange", "room", "roomseverdata", "sensorrotateinfo", "setAccount", "sharegiftinfo", "shortcut", "statisticinfo", "syncworldlist", "tplogin", "traceroute", "uiHide", "updatechesttree", "useStash", "watchadresult", "worldchange", "worldlist"],
    consts: &[],
    arrays: &[],
};

pub static M_GameEvent: BindingModule = BindingModule {
    path: "GameEvent",
    base: None,
    methods: &[],
    vars: &["body", "getype"],
    consts: &[],
    arrays: &[],
};

pub static M_GameEventQue: BindingModule = BindingModule {
    path: "GameEventQue",
    base: None,
    methods: &["getCurEvent", "postAchievementChange", "postAchievementReward", "postAddBuddySuccess", "postAttentionOWWatchResult", "postBackPackAttribChange", "postBackpackChange", "postBlockDialogue", "postBossState", "postBuddyChat", "postBuddyFind", "postBuffChange", "postChatEvent", "postCloseContainer", "postClosePlotDialogue", "postCurPlayerNum", "postCustomGameStage", "postEnchantResult", "postEnterGame", "postEnterMiniLobbyFrame", "postEnterWater", "postEventResult", "postGameDialogue", "postGameNotice", "postGameResume", "postGasTimer", "postHideUI", "postHttpDownloadProgress", "postHTTPFileDownloadProgress", "postHTTPFileUploadProgress", "postInfoTips", "postLastPing", "postLoadProgress", "postMapLoadedResult", "postMapTransfer", "postMiniBeanChange", "postMiniCoinChange", "postMissionComplete", "postModListChange", "postNeedContainerPassword", "postNetAnomaly", "postNetChange", "postOfflineChat", "postOpenChest", "postOpenContainer", "postOpenMeasureDistance", "postOpenPlotDialogue", "postOWWatchResult", "postPayResult", "postPingRoom", "postPlayerAttrChange", "postPokedexChange", "postRegAccount", "postRepairResult", "postRidingChange", "postRSConnect", "postScreenImageCapturer", "postSensorRotate", "postSetAccount", "postShareGiftInfo", "postShortcutSelected", "postSignInChange", "postSimpleEvent", "postStatistic", "postStorageboxUpdatePoint", "postSyncWorldList", "postTcpSocketConnected", "postTcpSocketRecvMsg", "postTPLoginResult", "postTraceRouteResult", "postUpdateBuddyMsg", "postUpdateChestTree", "postUpdateRoom", "postUseStash", "postVisitBuddyChest", "postWatchADResult", "postWatchBuddySuccess", "postWorldChange", "postWorldDownComplete", "postWorldListChange", "postWorldOpenPush"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_BackPackGrid: BindingModule = BindingModule {
    path: "BackPackGrid",
    base: None,
    methods: &["getItemID", "getNum", "getSrcItemID", "getUserdataStr", "setItem", "setUserdataStr"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_BaseContainer: BindingModule = BindingModule {
    path: "BaseContainer",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_PackContainer: BindingModule = BindingModule {
    path: "PackContainer",
    base: Some("BaseContainer"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ClientWorldContainer: BindingModule = BindingModule {
    path: "ClientWorldContainer",
    base: Some("PackContainer"),
    methods: &["StartWorking", "getAttrib", "getText", "needSetPassword", "setPassword"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldContainer: BindingModule = BindingModule {
    path: "WorldContainer",
    base: Some("BaseContainer"),
    methods: &["StartWorking", "getAttrib", "getBPFileName", "getPassword"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldFurnace: BindingModule = BindingModule {
    path: "WorldFurnace",
    base: Some("WorldContainer"),
    methods: &["getHeatPercent", "getMeltTicksPercent"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldFurnaceOxy: BindingModule = BindingModule {
    path: "WorldFurnaceOxy",
    base: Some("WorldFurnace"),
    methods: &["GetDegree", "GetOxygenValue"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldBlueprint: BindingModule = BindingModule {
    path: "WorldBlueprint",
    base: Some("WorldContainer"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldStorageBox: BindingModule = BindingModule {
    path: "WorldStorageBox",
    base: Some("WorldContainer"),
    methods: &["checkEmptyGrid", "getAppend", "setItem"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldStorageBoxPassword: BindingModule = BindingModule {
    path: "WorldStorageBoxPassword",
    base: Some("WorldStorageBox"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldContainerMgr: BindingModule = BindingModule {
    path: "WorldContainerMgr",
    base: None,
    methods: &["addFurnace", "addStorageBox", "getFurnace", "getStorageBox", "removeFurnace", "removeStorageBox"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_BackPack: BindingModule = BindingModule {
    path: "BackPack",
    base: None,
    methods: &["addBackPackData", "addCraftProduct", "addItem", "canPutItem", "checkCanCraftNum", "checkOneMaterialCraftNum", "clearPack", "consumeOneMaterial", "doRepair", "enoughGridForItem", "getCurCraftId", "getCurCraftIdsNum", "getGridCount", "getGridDuration", "getGridEnchantColor", "getGridEnchantId", "getGridEnchantNum", "getGridEnough", "getGridItem", "getGridItemName", "getGridMaxDuration", "getGridMaxStack", "getGridNum", "getGridSortId", "getGridToolType", "getGridUserdata", "getGridUserdataStr", "index2Grid", "moveItem", "removeItem", "removeItemInNormalPack", "replaceItem", "setBackPackData", "setCreateModeShortCut", "setItem", "shiftMoveItem", "showRecipeProduct", "simulationDoCrafting", "swapItem", "updateCraftContainer", "updateProductContainer"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorBuff: BindingModule = BindingModule {
    path: "ActorBuff",
    base: None,
    methods: &[],
    vars: &["buffid", "bufflv", "def", "ticks"],
    consts: &[],
    arrays: &[],
};

pub static M_ActorAttrib: BindingModule = BindingModule {
    path: "ActorAttrib",
    base: None,
    methods: &["addHP", "getHP", "getMaxHP", "immuneToFire"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_LivingAttrib: BindingModule = BindingModule {
    path: "LivingAttrib",
    base: Some("ActorAttrib"),
    methods: &["SetBuffTick", "addBuff", "addBuffOnLoad", "addBuffTimeExtended", "addEnchant", "addModAttrib", "addOxygen", "attackedByBuff", "clearAllBadBuff", "clearBuff", "clearRandomBadBuff", "clearRandomBuff", "getArmorPointLua", "getBuffIndex", "getBuffInfo", "getBuffNum", "getModAttrib", "getOxygen", "hasBuff", "hasBuffByNature", "isActionDisabled", "removeBuff", "removeBuffByNature", "removeEnchant", "staminaUsed"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MobAttrib: BindingModule = BindingModule {
    path: "MobAttrib",
    base: Some("LivingAttrib"),
    methods: &["getMoveSpeed"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_PlayerAttrib: BindingModule = BindingModule {
    path: "PlayerAttrib",
    base: Some("LivingAttrib"),
    methods: &["addExp", "ApplyWeaponEnchantEffect", "eatFood", "getArmorPoint", "getArmorPointLua", "getCurLevel", "getCurLevelExp", "getCurShotcut", "getExp", "getFoodLevel", "getFoodSatLevel", "getLevelExp", "getMaxLevel", "SyncWeaponEnchantEffect", "useStamina"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorBody: BindingModule = BindingModule {
    path: "ActorBody",
    base: None,
    methods: &["addAvatarPartModel", "addAvatarPlay", "alterAvatarPartColor", "attachUIModelView", "changeGeniusLv", "detachUIModelView", "exchangePartFace", "getBindPointPos", "getBodyScale", "getBodyType", "getGeniusLv", "getModelID", "getSkinID", "hideAvatarPartModel", "isAvatarModel", "isPlayer", "lerpRotateTo", "playAct", "playAnim", "playAnimBySeqId", "playEffectParticle", "resetAcotorTexture", "rotateBodyTo", "rotateTo", "setAct", "setAnimSwitchIsCall", "setBodyAmbient", "setBodyComplexion", "setBodyType", "setCurAnim", "setCustomDiffuseTexture", "setHeadRotRange", "setHighlight", "setScale", "stopAnim"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ClientActor: BindingModule = BindingModule {
    path: "ClientActor",
    base: None,
    methods: &["changeBodyTex", "dropItem", "findFarBlock", "findNearestBlockFast", "getAge", "getAttrib", "getAvoidCloud", "getAvoidSun", "getAvoidWater", "getBody", "getCanFly", "getCanPassClosedWoodenDoors", "getCanPassOpenWoodenDoors", "getCanSwimming", "getCurPlaceDir", "getFaceDir", "getFlagBit", "getFlying", "getLocoMotion", "getPosition", "getRun", "getSitting", "getSneaking", "getSunHurt", "getVision", "isBurning", "jumpOnce", "kill", "notifyPlayAnim2Tracking", "onHurtByActor", "playAnim", "playAvatarParticles", "playBodyEffect", "playParticles", "playSound", "setAiInvulnerableProb", "setAvoidCloud", "setAvoidSun", "setAvoidWater", "setCanFly", "setCanPassClosedWoodenDoors", "setCanPassOpenWoodenDoors", "setCanSwimming", "setFire", "setFlagBit", "setFlying", "setPathHide", "setRun", "setSitting", "setSneaking", "setSunHurt", "stopBodyEffect"],
    vars: &["m_LiveTicks"],
    consts: &[],
    arrays: &[],
};

pub static M_ActorLiving: BindingModule = BindingModule {
    path: "ActorLiving",
    base: Some("ClientActor"),
    methods: &["attachUIModelView", "detachUIModelView", "getLivingAttrib", "getTeam", "getUIViewBody", "setTeam"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ClientPlayer: BindingModule = BindingModule {
    path: "ClientPlayer",
    base: Some("ActorLiving"),
    methods: &["accountHorseEgg", "addCurDorsumDuration", "addCurToolDuration", "addTask", "addUnlockItem", "calcEnchantCost", "calcRepairCost", "canBePushed", "canEnchant", "canRepair", "changeOPWay", "changePlayerModel", "clearAccountHorseLiveAge", "completeTask", "composePlayerIndex", "createEnderEye", "createFirework", "enchant", "enchantRandom", "gainItems", "gainItemsByIndex", "getAccountHorseLiveAge", "getBackPack", "getCacheMob", "getCurDorsumID", "getCurItemSkillID", "getCurShortcut", "getCurToolID", "getCurWorldMapId", "getDieTimes", "getDistanceToPos", "getEquipItemDuration", "getFreeStandPlaceDir", "getGameRanking", "getGameResults", "getGameScore", "getHorseEnergy", "getLeftLifeNum", "getNickname", "getOPWay", "getPlaceDirToBlock", "getSelectedColor", "getSkillCD", "getSpectatorMode", "getSpectatorType", "getSpectatorUin", "getSurviveDay", "getTaskInfo", "getTaskInfoByIndex", "getTaskInfoByPlot", "getTaskNum", "getTaskState", "getToSpectatorPlayer", "getToSpectatorUin", "getTotalSkillCD", "getUin", "hasTask", "isChargeWalkSlow", "isFlying", "isHorseTired", "isHost", "isInSpectatorMode", "isPlayerControl", "isRidingMutateFlyHorse", "isUnlockItem", "moveItemInner", "npcTrade", "placeBlock", "playAct", "playBlockDigSound", "playBlockPlaceSound", "playCurToolSound", "postInfoTips", "removeBackpackItem", "removeItemInNormalPack", "removeTask", "repair", "selectAllCacheMobsNum", "sendWorldTimesUpdate", "setAccountHorseEquip", "setActorSkin", "setCurItemSkillID", "setGameResults", "setJumping", "setMainPlayerAttrib", "setOPWay", "setScale", "setSelectedColor", "setSpectatorMode", "setSpectatorType", "setSpectatorUin", "setUserDataStr", "setWorldTime", "shortcutItemUsed", "sortPack", "sortStorageBox", "starConvert", "storeItem", "summonAccountHorse", "teleportHome", "throwBackpackItem", "throwBall", "throwItem", "updateTask", "useSpecialItem", "writeBlueprint", "writeInstruction", "writeLetters"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_InteractFuncDef: BindingModule = BindingModule {
    path: "InteractFuncDef",
    base: None,
    methods: &[],
    vars: &["ID", "InteractionType", "Show"],
    consts: &[],
    arrays: &[],
};

pub static M_ClientMob: BindingModule = BindingModule {
    path: "ClientMob",
    base: Some("ActorLiving"),
    methods: &["addAIAttractBlock", "addAIBananaFan", "addAIBananaFanTamed", "addAICeilingAtk", "addAIClimbTree", "addAICraftItem", "addAIDigBlock", "addAIEatFood", "addAIEatThenMutate", "addAIEvade", "addAIGetSpecialAttackattr", "addAIGoCeiling", "addAIHoldMonster", "addAIHomeRankWander", "addAIHunger", "addAIJumpAttack", "addAiLeapAtTarget", "addAILeopardAtk", "addAiLoggerHeads", "addAILoveBlock", "addAiMate", "addAIMutateFly", "addAINpcSleep", "addAIPatrolOnBlock", "addAIPickupItem", "addAIPlant", "addAIPosWander", "addAISavageSleep", "addAIStoreItem", "addAITakeItem", "addAITargetFollowingPlayer", "addAiTargetMutate", "addAITargetPanicBuff", "addAITargetScream", "addAiTaskArrowAttack", "addAiTaskAtk", "addAiTaskBeg", "addAiTaskBoomAtk", "addAiTaskBreakDoor", "addAITaskBumpAttack", "addAiTaskClosestDance", "addAiTaskCombine", "addAITaskDissolvedByItem", "addAiTaskEatFeedBlock", "addAITaskEatFlower", "addAiTaskEatGrass", "addAiTaskEatLeaf", "addAITaskFearItem", "addAiTaskFearPlayer", "addAiTaskFishAttack", "addAiTaskFishBeg", "addAiTaskFleeSun", "addAiTaskFlyAttack", "addAiTaskFlyBeg", "addAiTaskFlyLoveBlock", "addAiTaskFollowDirection", "addAiTaskFollowOwner", "addAiTaskFollowParent", "addAiTaskGhostBombAttack", "addAiTaskGhostBumpAttack", "addAiTaskGhostIceAttack", "addAiTaskHatch", "addAITaskHungry", "addAiTaskItemPanic", "addAiTaskKickAway", "addAiTaskLayEggInNest", "addAiTaskLayEggs", "addAiTaskLookIdle", "addAiTaskMakeTrouble", "addAiTaskMilking", "addAiTaskMoveTowardsRestriction", "addAiTaskPanic", "addAiTaskPetDanceToPlayer", "addAiTaskPlayerPanic", "addAiTaskProjectileAttack", "addAiTaskRandFly", "addAiTaskRandSwim", "addAiTaskRestrictSun", "addAiTaskRide", "addAiTaskSeparate", "addAiTaskSeparatePanic", "addAiTaskSit", "addAITaskSitbyItem", "addAiTaskSleep", "addAITaskSpecialAct", "addAiTaskSwimming", "addAiTaskTargetHurtee", "addAiTaskTargetNearest", "addAiTaskTargetNonTamed", "addAiTaskTargetOnwnerHurtee", "addAiTaskTargetOnwnerHurter", "addAiTaskTargetSpecificEntity", "addAiTaskTempt", "addAITaskToppleOver", "addAiTaskTransfiguration", "addAiTaskWander", "addAiTaskWatchClosest", "addAiTaskWizardAttack", "addAiTaskWizardFly", "addAiTaskWizardProjectileAttack", "addAIThief", "addAIWarning", "addBagsItem", "addCurToolDuration", "addInitEquip", "calUnmountPos", "canFeed", "ClearMob", "destroyBlock", "followOwnerAttack", "getAifire", "getAISitting", "getAIToppleOver", "getAngry", "getCanRideByPlayer", "getCollarColor", "getColor", "getCombineID", "getCurToolID", "GetDanceState", "getDef", "getDefID", "getEquipItem", "getGrowingAge", "getHomeDist", "getInfuse", "getInteractDef", "getInteractNum", "getMilkingTimes", "getMobAttrib", "getMonsterDef", "getNearbyItem", "getNearbyMate", "getNearbyMob", "getNearbyMobForCombine", "getPanic", "getPersistance", "getSheared", "getTamed", "getTamedOwner", "getTamedOwnerID", "getTimeSinceIgnited", "getTraceDist", "interactBlock", "isAdult", "isBreedItem", "isInHate", "isInHomeDist", "isInLove", "isInQuite", "isSameTeam", "mobAdult", "mobTamed", "mountActor", "onFeed", "playBlockDigSound", "playBlockPlaceSound", "playDeathSound", "playHurtSound", "playInteractionEffect", "playSaySound", "playStepSound", "playTameEffect", "removeItemInNormalPack", "selectAllMobs", "selectNearMob", "setAIActive", "setAifire", "setAISitting", "setAIToppleOver", "setAngry", "setCanPickUpLoot", "setCanRideByPlayer", "setCollarColor", "setColor", "setColorEx", "setCombineID", "SetDanceState", "setGrowingAge", "setHome", "setHomeDist", "setImmuneToFire", "setInfuse", "setInLove", "setMilkingTimes", "setOxygenNeed", "setPanic", "setPersistance", "setSheared", "setTamedOwnerUin", "setTimeSinceIgnited", "setTraceDist", "shortcutItemUsed", "showSkin", "tryMoveToXYZ"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorTrainCar: BindingModule = BindingModule {
    path: "ActorTrainCar",
    base: Some("ClientActor"),
    methods: &["create"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_PlayerControl: BindingModule = BindingModule {
    path: "PlayerControl",
    base: Some("ClientPlayer"),
    methods: &["applyCurCameraConfig", "beginTraceBlock", "cancelMoveUp", "changeGameMode", "CheckSpectatorPlayerShow", "clearAllInputState", "closeContainer", "closePlotDialogue", "craftItem", "discardItem", "dismountActor", "doPick", "doReload", "enchant", "enchantRandom", "findNearOneClientItemPos", "getAngleToScreen", "getBlockX", "getBlockY", "getBlockZ", "getBobbingByRocket", "getCameraConfigFov", "getCameraConfigLookDir", "getCameraConfigOption", "getCameraConfigPosition", "getCollideInFaceX", "getCollideInFaceY", "getCollideInFaceZ", "getCurCameraConfig", "getCustomModel", "getDrivingVehicle", "getMountType", "getOverLookAngleToScreen", "getPlayerYaw", "getPointToScreen", "getRidingHorse", "getRidingRocket", "getSkinID", "getToSpectatorPlayerUin", "getViewMode", "getViewModeNum", "hasSightingTelescope", "isGameMakerToolMode", "isInsideNoOxygenBlock", "isShapeShift", "isShowMoveDir", "isSightMode", "isUnlockItemById", "isVehicleController", "lerpRotationTo", "lootItem", "mergeItem", "moveItem", "OnPlayerEyeEnterWater", "OnPlayerEyeOutOfWater", "pickLiquid", "playAct", "playGuideSound2D", "repair", "resetCameraPos", "resetCurCameraConfig", "resetInput", "revive", "setAccumulatorState", "setActionInputActive", "setAllKeyBindState", "setBobbingByRocket", "setCameraConfigFov", "setCameraConfigLookDir", "setCameraConfigOption", "setCameraConfigPosition", "setCameraRotate", "setContainerText", "setCurShortcut", "setInputActive", "setItem", "setMoveInputActive", "setMoveUp", "setOneKeyBindState", "setReloadMagazine", "setSightingTelescope", "setSightMode", "setSpectatorMode", "setSpectatorType", "setToSpectatorPlayerUin", "setTraceBlockState", "setUIHide", "setViewMode", "showUI", "sortPack", "sortStorageBox", "spawnItem", "storeItem", "swapItem", "takeAccountItemsToHost", "triggerHeadshotTip", "triggerNormalshotTip"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_PlayerBriefInfo: BindingModule = BindingModule {
    path: "PlayerBriefInfo",
    base: None,
    methods: &[],
    vars: &["GVMicswitch", "GVmemberid", "GVmemberrole", "GVspeakerswitch", "customjson", "geniuslv", "hp", "inSpectator", "mapid", "model", "nickname", "skinid", "teamid", "uin", "vipinfo", "x", "y", "z"],
    consts: &[],
    arrays: &["cgamevar"],
};

// `setOperateUI` is called by the shipped panels (message box, palette, …)
// although the registration trace only lists it for later builds; provided here.
pub static M_ClientGame: BindingModule = BindingModule {
    path: "ClientGame",
    base: None,
    // `getMainPlayer` / `getMainPlayerAttrib` are virtual members of the
    // native base class (the scripts call them on `ClientCurGame` in every
    // stage); the trace only recorded them on `SurviveGame`
    // `getRuleOptionVal` / `getNumPlayerBriefInfo` are SurviveGame members the
    // scripts also call on `ClientCurGame` in the lobby (spectator HUD, friend
    // list update); the trace only recorded them on `SurviveGame`
    methods: &["applyPermits", "getMainPlayer", "getMainPlayerAttrib", "getGameStage", "getMaxPlayerNum", "getName", "getNumPlayerBriefInfo", "getNumPlayers", "getNumTeam", "getRuleOptionVal", "getTeamResults", "getTypeName", "isInGame", "isInModifyKey", "isInSetting", "isOperateUI", "replyApplyPermits", "setInModifyKey", "setInSetting", "setOperateUI"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SimpleLoadingStage: BindingModule = BindingModule {
    path: "SimpleLoadingStage",
    base: Some("ClientGame"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MainMenuStage: BindingModule = BindingModule {
    path: "MainMenuStage",
    base: Some("ClientGame"),
    methods: &["createClickPos", "getSelectRoleIndex", "loadBGWorld", "setClickEffectEnabled", "unloadBGWorld"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SurviveGame: BindingModule = BindingModule {
    path: "SurviveGame",
    base: Some("ClientGame"),
    methods: &["InviteJoinRoom", "ResetOperateState", "SetSigns", "addmob", "changePlayerTeam", "enableMinimap", "findPlayerInfoByUin", "getGameTimeHour", "getGameTimeMinute", "getHaveJudge", "getHostUin", "getIthPlayerInArray", "getJudgeUin", "getMainPlayer", "getNumPlayerBriefInfo", "getNumPlayers", "getNumTeam", "getPlayerBriefInfo", "getPlayerByUin", "getRandomPlayer", "getRuleOptionVal", "getTeamResults", "getTeamScore", "hostStartGame", "isHost", "isOperateUI", "playEffect", "playEffectInRoleFront", "requireArrayOfPlayers", "resetGameRuleData", "sendChat", "setCameraDepth", "setOperateUI", "setPlayerVisibleDispayName", "setPlayersResults", "setTeamResults", "setTeamScore", "showOperateUI", "stopEffect", "summonAccountHorse", "world2RadarDist", "world2RadarPos"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ClientManager: BindingModule = BindingModule {
    path: "ClientManager",
    base: None,
    methods: &["AdvertisementsLoadStatus", "AdvertisementsPreLoad", "appalyGameSetData", "ApplestatisticsGameEvent", "AppsFlyerStatisticsGameEvent", "BeginDownloadAllFile", "changeNetState", "CheckAppExist", "checkCmd", "clearThumbFile", "clickCopy", "clientLog", "clientVersion", "clientVersionFromStr", "clientVersionStr", "clientVersionToStr", "debugBreak", "DeleteMemFile", "disableVoice", "DownLoadModFile", "DownLoadModFileByPath", "EndTraceRoute", "frameCount", "frameDeltaTime", "gameExit", "GetAllModFileSumSize", "getApiId", "getAudit", "getCaptainNoticeCode", "getContrlMode", "getCurrentGameMapId", "getCurTick", "getDataDir", "getDataFiles", "getDataTransferState", "getDeviceID", "getDeviceToken", "getDeviceVender", "getEnterParam", "getFcmRate", "getFps", "getGameData", "getGameDataPath", "getGameHotkey", "getGameNoiceBrief", "getGameNoticeContent", "getGameVar", "getHotkeyName", "getImsi", "getInfostr", "getIsIpv6Env", "getItemIcon", "getMobileType", "getNetworkState", "getNoticeCode", "getNoticeType", "getNullItemIcon", "getPartialTick", "GetPCDesktopDir", "getPlatform", "getPlatformStr", "getRealItemIcon", "getRoomHostType", "getSchemeJson", "getSdkAdvertisementsInfo", "getShareLink", "getStatistics", "getUserAccountInfo", "getVersionParamInt", "getVersionParamIntNoCheck", "getVersionParamStr", "getVersionParamStrNoCheck", "getWorldidByIntentFromowid", "gotoGame", "GVoiceEnable", "hasTPPay", "hasVersionParamsLoaded", "hideCameraBackground", "InitAdvertisementsSDK", "initGameDataStep", "isActivationCodeRewardEnabled", "IsAllFileDownloadComplete", "isAppFront", "IsDevBuild", "isEducationLiteGame", "IsFileExistedForDownload", "isFullscreen", "IsLoadCompleted", "IsLoadCompletedByPath", "isMobile", "IsModExisted", "IsNeedAntiAddictionTip", "isPC", "isPureServer", "isQQGamePcApi", "isSdkToStartGame", "isShareEnabled", "isSharingOWorld", "isStartingRoom", "jumpToOppoGameCenter", "loadGameCfgXml", "logFabric", "moreGameEgame", "omletDeepLink", "onImagePicked", "onRespWatchAD", "onTakeARAvatar", "OpenMyie", "parseLuaFileInXml", "parseUIInXml", "playMusic", "playSound2D", "playSound2DControl", "playStoreSound2D", "postStatisticsData", "pullTPApp", "ReadMemFile", "reloadUI", "reqSdkAD", "RequestReview", "saveUserAccountInfo", "ScreenCaptureCallback", "sdkAccountBinding", "sdkAdvertisementsOnClick", "sdkAdvertisementsShow", "sdkForum", "sdkGameCenter", "sdkLogin", "sdkLogout", "sdkRealNameAuth", "sdkSwitch", "sendStatistics", "setAccount", "setAccountEx", "setAdult", "setApiId", "setBlockedLogLevel", "setCaptainNoticeCode", "setClickEffectEnabled", "setDataDir", "setDownloadOrder", "setDownloadStop", "setFcmRate", "setFullscreen", "setGameData", "setGameDataPath", "setGameHotkey", "setGameVar", "setHashParam", "setIsARMode", "setMinimapRenderMode", "setMusicVolume", "setNoticeCode", "setOneKeyBindCode", "setPause", "setPayExtendParams", "setPayExtendParamsByQQ", "setPayExtendParamsToSdk", "setSdkFloatMenu", "setSdkRoleInfo", "setStartingRoom", "setStatistics", "showCameraBackground", "showImagePicker", "startOnlineShare", "startServerRoom", "StartTraceRouteInfo", "startUpdate", "statisticsCreateRoom", "statisticsDeleteWorld", "statisticsEnterWorld", "statisticsGameBuyRole", "statisticsGameChooseRole", "statisticsGameEvent", "statisticsGamePurchaseMiniCoin", "statisticsGameRewardMiniCoin", "statisticsJoinRoom", "statisticsJoinRoomSucceed", "statisticsMiniworksDownMap", "statisticsOnChargeRequest", "statisticsOnChargeSuccess", "stopMusic", "stopServerRoom", "takeARCameraAvatar", "testForLogcat", "timeAntiaddictionStartup", "timeSinceStartup", "UiBreakAllLoad", "useTpRealNameAuth", "vibrate", "WriteMemFile", "zipAndUploadFile", "zipAndUploadSpecFile", "getClientBuildTime"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldCreateData: BindingModule = BindingModule {
    path: "WorldCreateData",
    base: None,
    methods: &["new", "new_local"],
    vars: &["biomes", "flags", "randseed1", "randseed2", "rolemodel", "seedstr", "sig", "terrtype", "xtiles", "ztiles"],
    consts: &[],
    arrays: &[],
};

pub static M_WorldDesc: BindingModule = BindingModule {
    path: "WorldDesc",
    base: None,
    methods: &["new", "new_local"],
    vars: &["active", "canrecord", "closepermits", "createdata", "createtime", "credit", "creditfloat", "curplayers", "downloadNum", "downloaduin", "fileSize", "flag", "fromowid", "gameLabel", "logintime", "memo", "normalpermits", "open", "openpushprocess", "openpushtype", "otherpermits", "ownerCltVer", "ownerIconFrame", "ownerIconParts", "ownernick", "owneruin", "realModel", "realNickName", "realowneruin", "shareVersion", "worldid", "worldname", "worldtype"],
    consts: &[],
    arrays: &[],
};

pub static M_WorldList: BindingModule = BindingModule {
    path: "WorldList",
    base: None,
    methods: &["findWorldDesc", "getDownRecordNum", "getDownWorldNum", "getMyCreateRecordNum", "getMyCreateWorldNum", "getNumOpenWorld", "getNumWorld", "getWorldDesc", "getWorldGameLabel"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_RoomDesc: BindingModule = BindingModule {
    path: "RoomDesc",
    base: None,
    methods: &["new", "new_local"],
    vars: &["ApiID", "createtime", "desc", "extraData", "from_http", "game_stage", "gamelabel", "gametype", "gotpic", "isCollect", "isServer", "isp", "lastPing", "locked", "map_type", "nplayers", "owid", "owid_md5", "ownericon", "ownername", "owneruin", "password", "province", "regionIp", "roomIp", "roomPort", "roomname", "serverIp", "serverPort", "thumbnail_ext", "thumbnail_md5", "thumbnail_url"],
    consts: &[],
    arrays: &[],
};

pub static M_HotRoomDesc: BindingModule = BindingModule {
    path: "HotRoomDesc",
    base: None,
    methods: &[],
    vars: &["count", "mark", "owid", "owname", "thumbnailmd5", "thumbnailurl"],
    consts: &[],
    arrays: &[],
};

pub static M_NetInfo: BindingModule = BindingModule {
    path: "NetInfo",
    base: None,
    methods: &[],
    vars: &["isp", "province"],
    consts: &[],
    arrays: &[],
};

pub static M_OworldCommentInfo: BindingModule = BindingModule {
    path: "OworldCommentInfo",
    base: None,
    methods: &[],
    vars: &["apiId", "cltver", "commentTime", "content", "nickName", "owid", "uin"],
    consts: &[],
    arrays: &[],
};

// `requestEnterGame` / `requestEnterGameByOpenstring` are called by the shipped
// login and auto-jump scripts; the registration trace only captured
// `requestEnterGame2New`, so they are listed here as well.
pub static M_ClientAccountMgr: BindingModule = BindingModule {
    path: "ClientAccountMgr",
    base: None,
    methods: &["addAttentionIds", "addFeedBack", "addLoadWorldData", "addMyChat", "addOWScore", "addWater", "addWorms", "avatar_free_seat_list", "avatar_seat_cfg", "avatar_seat_current", "avatar_seat_info", "avatar_seat_list", "canEditMod", "checkLoadWorld", "checkRoomServerLogin", "clearAttentionOW", "clearExceptOW", "clearHotRoomList", "clearRoomList", "clearWatchOW", "continueDownloadWorld", "createNewbieWorld", "createRoom", "delLoadWorldData", "delOwComment", "delRoom", "enterGame2New", "findRoom", "findWorldDesc", "get_active_days", "getAccountData", "getAccountName", "getAchievementFinishNum", "getAchievementPoints", "getAttentionOwNum", "getAttentionWorldDesc", "getBlueVipIconStr", "getBuddyNum", "getCredit", "getCurGuideLevel", "getCurGuideStep", "getCurHostRoom", "getCurNoviceGuideTask", "getCurWorldDesc", "getCurWorldId", "getCurWorldRecordButton", "getCurWorldSeed", "getDiamond", "getFansInfo", "getFansMsgNum", "getFansNum", "getFeedBack", "getFlower", "getForeRoomUin", "getHeadModel", "getHotRoomDesc", "getIthRoom", "getModDescByUUID", "getMultiPlayer", "getMyWorldList", "getNetIsp", "getNetProvince", "getNickName", "GetNotDefaultModMaterialUUID", "getNoviceGuideState", "getNoviceGuideStateInt", "getNumHotRoom", "getNumOwCommentList", "getNumRoom", "getOffsetOwComment", "getOpenWorldList", "getOwCommentInfo", "getRoleIcon", "getRoleModel", "getRoleSkinModel", "getRoomListEarliestCreateTime", "getNearbySwitch", "getRSLatestVersion", "getRSMaxVersion", "getRSMinVersion", "getSearchedMapNum", "getSearchMapResult", "getSelfPing", "getSvrTime", "getUin", "getWarchOwDesc", "getWatchOwNum", "getWatchOWOffset", "getWater", "getWorms", "initHistoryData", "isAttentionWorld", "isBindAccount", "isBindTPAccount", "isExistMod", "isFreeze", "isGradeOW", "isInMyWorld", "isLogin", "isOWSnapLocked", "isSameDay", "isSameWeek", "isSearchMapFinished", "loginRoomServer", "logoutRoomServer", "needGetRoomPic", "onRoomModsUploaded", "onRoomThumbnailUploaded", "parseLuaFileInXml", "parseUIInXml", "pauseDownloadWorld", "performResumeUpdateMyWorldList", "removeAttentionIds", "removeFans", "ReqReEnterRoom", "requestAbortOpenWorld", "requestChangeOWorldName", "requestConnectWorld", "requestContinueOpenWorld", "requestCreateWorld", "requestDeleteWorld", "requestDownWorld", "requestEnterGame", "requestEnterGame2New", "requestEnterGameByOpenstring", "requestEnterWorld", "requestHotRoomList", "requestJoinWorld", "requestLoadWorld", "requestLockOWorld", "requestMemoOWorld", "requestOpenOWorld", "requestPauseOpenWorld", "requestRoomKickPlayer", "requestRoomList", "requestRoomListByCollect", "requestRoomListByUin", "requestShareGiftInfo", "respSearchMap", "sendToClientKickInfo", "setCurGuideLevel", "setCurGuideStep", "setCurNoviceGuideTask", "setCurWorldRecordButton", "setForeRoomUin", "setHeadFrameId", "setNearbySwitch", "setNoviceGuideState", "setNoviceGuideStateInt", "setOWSnapLock", "skin_can_show", "tryRoomServerLoginHttp", "uniAchievementFinish", "uploadRoomMods", "uploadRoomThumbnail"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyDetail: BindingModule = BindingModule {
    path: "BuddyDetail",
    base: None,
    methods: &[],
    vars: &["credit", "isonline", "model", "nickname", "skinid", "uin", "vipinfo", "yvid"],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyChatInfo: BindingModule = BindingModule {
    path: "BuddyChatInfo",
    base: None,
    methods: &[],
    vars: &["content", "frombuddy"],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyAchievement: BindingModule = BindingModule {
    path: "BuddyAchievement",
    base: None,
    methods: &[],
    vars: &["id", "state"],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyAchievementInfo: BindingModule = BindingModule {
    path: "BuddyAchievementInfo",
    base: None,
    methods: &[],
    vars: &["achievement", "finishnum", "num"],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyWorldDesc: BindingModule = BindingModule {
    path: "BuddyWorldDesc",
    base: None,
    methods: &[],
    vars: &["createTime", "credit", "creditfloat", "downloadNum", "fileSize", "gameLabel", "lastLoginmodel", "lastlogin", "memo", "open", "owernickname", "owid", "owname", "ownerCltVer", "owtype", "owuin", "shareVersion", "worldtype"],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyChatMsg: BindingModule = BindingModule {
    path: "BuddyChatMsg",
    base: None,
    methods: &[],
    vars: &["msg", "time", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_NoReadBuddyMsg: BindingModule = BindingModule {
    path: "NoReadBuddyMsg",
    base: None,
    methods: &[],
    vars: &["num", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_AlreadyCreditInfo: BindingModule = BindingModule {
    path: "AlreadyCreditInfo",
    base: None,
    methods: &[],
    vars: &["owid", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_NearbyPlayerInfo: BindingModule = BindingModule {
    path: "NearbyPlayerInfo",
    base: None,
    methods: &[],
    vars: &["model", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_BuddyInfo: BindingModule = BindingModule {
    path: "BuddyInfo",
    base: None,
    methods: &["addChatInfo", "addCredit", "delete", "getAchievementInfo", "getAchievementScore", "getBuddyOWorld", "getChatInfo", "getCredit", "getDiamond", "getFlower", "getModel", "getNickName", "getNumChatInfo", "getSkinMode", "getUin", "getVipLevel", "getWorldDesc", "getWorldNum", "new", "new_local", "setBuddyInfo", "setBuddyWorldInfo"],
    vars: &["m_achievementinfo", "m_achievementscore", "m_credit", "m_diamond", "m_flower", "m_model", "m_nickname", "m_oworld", "m_skinModel", "m_uin", "m_viplevel", "m_worlddesc", "m_worldnum"],
    consts: &[],
    arrays: &[],
};

pub static M_ClientBuddyMgr: BindingModule = BindingModule {
    path: "ClientBuddyMgr",
    base: None,
    // `getOfflineChat` pulls the offline chat cache; the client's hook stub
    // may be replaced by the raw singleton mid-session (`client.lua` rebuilds
    // the hook), so the member has to answer on the native class as well
    methods: &["ClearWatchBuddy", "addFriendChat", "answerAddBuddy", "friend_check_newchat", "getOfflineChat", "query_friend_list", "clearCurChatBuddyNoReadNum", "clearNoReadMsgForUin", "findBuddy", "getBuddyDetail", "getBuddyDetailByUin", "getBuddyDetailByYvID", "getBuddyFindInfo", "getBuddyFindNum", "getBuddyNum", "getChatMsg", "getChatMsgNum", "getChatMsgNumForUin", "getChatNoReadMsgNumForUin", "getCloseBuddy", "getCreditNumToday", "getFriendChat", "getNewChatType", "getNormalBuddy", "getNumCloseBuddy", "getNumNormalBuddy", "getWatchBuddyInfo", "isBuddy", "isNewChatUin", "removeNewChatUin", "requestBuddyChg", "sendPrivateChat"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_WorldRenderer: BindingModule = BindingModule {
    path: "WorldRenderer",
    base: None,
    methods: &["addGlobalEffect", "removeGlobalEffect", "setGlobalEffectPos", "setGlobalEffectScale"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_World: BindingModule = BindingModule {
    path: "World",
    base: None,
    methods: &["canBlockSeeTheSky", "canPlaceBlockAt", "clearGmaeMakerEventScripts", "coordDivBlock", "createActorFirework", "destroyBlock", "fertilizeBlock", "findAllBlock", "findBlockFast", "genRandomInt", "getActorMgr", "getBGMusicMode", "getBlockData", "getBlockID", "getBlockLightValue", "getBlockNumInRange", "getBlockPowerStatus", "getBlockSunIllum", "getBlockTorchIllum", "getCameraEditState", "getChunkProperSpawnPos", "getContainerMgr", "getCurMapID", "getCustomCameraConfig", "getCustomCameraFov", "getCustomCameraLookDir", "getCustomCameraOption", "getCustomCameraPosition", "getCustonGameTime", "getFullBlockLightValue", "getGravity", "getHeat", "getHours", "getHumidity", "getOWID", "getRangeXZ", "getRenderer", "getReviveMode", "getRuleOptionID", "getSeaLevel", "getTimeInDay", "getWorldProxy", "hasBlockInRange", "ignoreSave", "isBlockAir", "isBlockLiquid", "isBlockNormalCube", "isBlockOpaqueCube", "isBlockSolid", "isCreateRunMode", "isCreativeMode", "isCustomGame", "isDaytime", "isExtremityMode", "isFreeMode", "isGameMakerMode", "isGameMakerRunMode", "isGameMakerToolMode", "isGodMode", "isSurviveMode", "isUnlockItem", "placeTree", "resetGameRuleOptions", "setBlockAll", "setBlockData", "setCameraEditState", "setCustomCameraFov", "setCustomCameraLookDir", "setCustomCameraOption", "setCustomCameraPosition", "setGameRule", "shootArrowAuto", "shootImpulseAuto", "shootProjectileAuto", "spawnItem", "throwItemAuto", "tryCreatePortal"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GameMod: BindingModule = BindingModule {
    path: "GameMod",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ModDesc: BindingModule = BindingModule {
    path: "ModDesc",
    base: None,
    methods: &[],
    vars: &["author", "filename", "uuid", "version"],
    consts: &[],
    arrays: &[],
};

pub static M_BiomeDef: BindingModule = BindingModule {
    path: "BiomeDef",
    base: None,
    methods: &["new", "new_local"],
    vars: &["ChunkCactus", "ChunkCrystal", "ChunkDeadBush", "ChunkDuckweed", "ChunkMushroom", "ChunkNest", "ChunkPile", "ChunkPumpkin", "ChunkRainbowGrass", "ChunkReeds", "ChunkTrees", "ChunkWaterlily", "ChunkWatermelon", "EnableRain", "EnableSnow", "FillBlock", "FillDepth", "GrassColor", "Heat", "Humid", "ID", "MaxHeight", "MinHeight", "ModDescInfo", "Name", "TopBlock", "WaterColor", "copyId", "gamemod", "geneRate", "mapId", "parentId"],
    consts: &[],
    arrays: &["ChunkCoralNum", "ChunkCorals", "ChunkFlowerNum", "ChunkFlowers", "ChunkGrass", "ChunkGrassNum", "ChunkJarNum", "ChunkJars", "ChunkSeaPlantNum", "ChunkSeaPlants", "ChunkTreeNum", "ChunkTreex", "biomeMonster", "biomeMonsterNum"],
};

pub static M_PlanetBiomeGeneDef: BindingModule = BindingModule {
    path: "PlanetBiomeGeneDef",
    base: None,
    methods: &["new", "new_local"],
    vars: &["airland_base_height_y", "airland_bottom_noise_data", "airland_min_height", "airland_noise_data", "bottom_base_height_y", "bottom_base_max_height_y", "bottom_noise_data", "commicshop_chunk_offset", "commicshop_chunk_trynum", "commicshop_min_height", "totem_chunk_offset", "totem_chunk_trynum", "totem_oxygen_fruit_prob"],
    consts: &[],
    arrays: &[],
};

pub static M_BiomePlantTryDef: BindingModule = BindingModule {
    path: "BiomePlantTryDef",
    base: None,
    methods: &[],
    vars: &["BigMushroom", "Cactus", "Crystal", "DeadBush", "Mushroom", "Pumpkin", "Reeds", "Trees", "Watermelon"],
    consts: &[],
    arrays: &["CoralNum", "Corals", "FlowerNum", "Flowers", "Grass", "GrassNum", "JarNum", "Jars", "SeaPlantNum", "SeaPlants"],
};

pub static M_OreDef: BindingModule = BindingModule {
    path: "OreDef",
    base: None,
    methods: &["new", "new_local"],
    vars: &["GenMethod", "ID", "MaxFalloff", "MaxHeight", "MaxVeinBlocks", "MinFalloff", "MinHeight", "ReplaceBlock", "TryGenCount", "copyId", "gamemod"],
    consts: &[],
    arrays: &[],
};

pub static M_DropItemDef: BindingModule = BindingModule {
    path: "DropItemDef",
    base: None,
    methods: &["new", "new_local"],
    vars: &["item", "odds"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemDef: BindingModule = BindingModule {
    path: "ItemDef",
    base: None,
    methods: &["getClassificationType", "getClassificationTypeNum", "getSkinID", "getSkinIDNum"],
    vars: &["CanExtract", "Chip", "ChipNum", "ChipPrice", "CondUnlcokType", "CoolDown", "CopyID", "CostFoodLevel", "Crc", "CreateType", "Desc", "DropScale", "DropType", "EditType", "EmitScript", "EnchantAfterID", "EnchantTag", "EnglishName", "FilterType", "ForeignId2Key", "GainWay", "HandEffect", "HandEffectScale", "ID", "Icon", "IconEffect", "InvolvedID", "IsDefFood", "IsDefGun", "IsDefProjectile", "IsDefTool", "IsMeshModel", "IsTemplate", "ItemGroup", "ModDescInfo", "Model", "Name", "Quality", "Range", "ReplaceID", "Score", "SkillID", "SortId", "StackMax", "StuffType", "Texture", "TextureID", "ThirdPersonScale", "Type", "UnlockFlag", "UnlockType", "Usable", "UseScript", "UseTarget", "WieldPeriod", "WieldScale", "gamemod"],
    consts: &[],
    arrays: &[],
};

pub static M_BlockDef: BindingModule = BindingModule {
    path: "BlockDef",
    base: None,
    methods: &["new", "new_local"],
    vars: &["AntiExplode", "BlockFlow", "BluePrintFlag", "Breakable", "BurnSpeed", "CatchFire", "ClickCollide", "ConvertID", "CopyID", "CoverNeighbor", "DigSound", "DropExp", "DropExpOdds", "EditType", "EffectName", "EnglishName", "GravityEffect", "HandMineDrops", "Hardness", "Height", "ID", "IsTemplate", "LightAtten", "LightSrc", "MineTool", "MiniColor", "ModelIndex", "MoveCollide", "PlaceDir", "PlaceSound", "PowerState", "PreciseDrop", "PushFlag", "Replaceable", "SampleMode", "Score", "Slipperiness", "Texture1", "Texture2", "TextureGroup", "TickPeriod", "ToolLevel", "Type", "UseNeighborLight", "WalkSound", "gamemod"],
    consts: &[],
    arrays: &["ToolMineDrops", "UserData"],
};

pub static M_ToolDef: BindingModule = BindingModule {
    path: "ToolDef",
    base: None,
    methods: &[],
    vars: &["AccumulatorTime", "AccumulatorType", "AtkDuration", "AtkSound", "AttackType", "BodyAtkEffect", "BodyAtkSeq", "BodyDigSeq", "BodyLoopSeq", "BodyStandSeq", "CanThrow", "CollectDuration", "ConsumeCount", "ConsumeID", "Duration", "Efficiency", "Enchant", "EnchantEffectScale", "FireSound", "HandAtkSeq", "HandDigSeq", "HandLoopSeq", "HandStartSeq", "ID", "IsPlayerCustom", "Level", "MoveSpeed", "RepairExp", "Score", "SkillCD", "SpeedAdd", "SwitchModel", "ToolAtkSeq", "ToolLoopSeq", "ToolStartSeq", "Type", "UseSound"],
    consts: &[],
    arrays: &["Armors", "RepairAmount", "RepairId"],
};

pub static M_ProjectileDef: BindingModule = BindingModule {
    path: "ProjectileDef",
    base: None,
    methods: &[],
    vars: &["AttackType", "AttackValue", "BeAmmunition", "Bounds", "Break", "BuffId", "BuffLevel", "Gravity", "ID", "InitSpeed", "LocomotionType", "ModelRelevantID", "Pickable", "SpeedDecay", "TailEffect", "TriggerCondition", "TriggerDelay", "TriggerEffect", "TriggerSound"],
    consts: &[],
    arrays: &[],
};

pub static M_GunDef: BindingModule = BindingModule {
    path: "GunDef",
    base: None,
    methods: &[],
    vars: &["Aim", "AimAnimFps", "AimShootAnimFps", "BulletFileName", "BulletID", "ContinuousFire", "Crosshair", "DrawAnimFps", "EmptyShootSound", "FireInterval", "GunType", "ID", "IdleAnimFps", "IdleAnimTps", "InitSpread", "Magazines", "ManualAnimFps", "ManualDelayTime", "ManualSound", "ManualTime", "MaxRecoil", "MaxSpread", "NeedBullet", "Range", "RecoilRecoverySpeed", "RecoilSpeed", "ReloadAnimFps", "ReloadAnimTps", "ReloadSound", "ReloadTime", "ShootAnimFps", "ShootAnimTps", "ShootEffect", "ShootSound", "SpeedAdd", "SpreadRecoverySpeed", "SpreadSpeed", "Weight"],
    consts: &[],
    arrays: &[],
};

pub static M_CraftingDef: BindingModule = BindingModule {
    path: "CraftingDef",
    base: None,
    methods: &[],
    vars: &["CopyID", "EnglishName", "ForeignId2Key", "GridX", "GridY", "ID", "IsFollowMe", "IsGroup", "IsTemplate", "ModDescInfo", "MoneyCount", "MoneyID", "ResultCount", "ResultID", "Score", "Type", "UseExp", "gamemod"],
    consts: &[],
    arrays: &["ContainerID", "MaterialCount", "MaterialID"],
};

pub static M_MonsterDef: BindingModule = BindingModule {
    path: "MonsterDef",
    base: None,
    methods: &[],
    vars: &["ActiveAtk", "ArmorIncrease", "ArmorMagic", "ArmorRange", "Attack", "AttackAnimTicks", "AttackDistance", "AttackFire", "AttackIncrease", "AttackPoison", "AttackType", "AttackWither", "AvoidWater", "BabyID", "BagNum", "BreedScore", "BuffId", "BurnDropItem", "BurnDropItemOdds", "CanBreed", "CanPassClosedWoodenDoors", "CanRide", "CanTalk", "CanTame", "CopyID", "DeathSound", "Desc", "DescDisplay", "Dialogue", "DropExp", "DropExpOdds", "EnglishName", "EquipGroup", "EquipOdds", "FeedItem", "FeedOdds", "Food", "FoodReduce", "ForeignId2Key", "HasAvatar", "Height", "HitHeight", "HitThickness", "HitWidth", "HurtSound", "ID", "Icon", "InteractionFunction", "IsPlayerCustom", "IsTemplate", "KillScore", "Life", "LifeIncrease", "Mass", "MinRandomScale", "ModDescInfo", "ModelScale", "ModelType", "Name", "NameDisPlay", "Nature", "PackNum", "ParentID", "PathHide", "PickItemOdds", "SaySound", "SpawnMaxHeight", "SpawnMaxLight", "SpawnMinHeight", "SpawnSunLight", "Speed", "StepSound", "SunHurt", "TameScore", "TeamID", "Texture", "TextureID", "Thickness", "TickPeriod", "TickScript", "Type", "ViewDistance", "Width"],
    consts: &[],
    arrays: &["Armors", "DropGroup", "DropGroupOdds", "DropItem", "DropItemOdds", "SpawnWeight"],
};

pub static M_MonsterDef_MonsterDef_InteractFuncDef: BindingModule = BindingModule {
    path: "MonsterDef.MonsterDef::InteractFuncDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MonsterDef_InteractFuncDef: BindingModule = BindingModule {
    path: "MonsterDef.InteractFuncDef",
    base: None,
    methods: &[],
    vars: &["ID", "InteractionType"],
    consts: &[],
    arrays: &[],
};

pub static M_AnswerDef: BindingModule = BindingModule {
    path: "AnswerDef",
    base: None,
    methods: &[],
    vars: &["FuncType", "Val"],
    consts: &[],
    arrays: &[],
};

pub static M_DialogueDef: BindingModule = BindingModule {
    path: "DialogueDef",
    base: None,
    methods: &["getAnswerDef", "getAnswerNum"],
    vars: &["Action", "Answers", "ID", "Sound"],
    consts: &[],
    arrays: &[],
};

pub static M_NpcPlotDef: BindingModule = BindingModule {
    path: "NpcPlotDef",
    base: None,
    methods: &["getConditionDef", "getConditionNum", "getCreateTaskID", "getCreateTaskIDNum", "getDialogueDef", "getDialogueNum"],
    vars: &["Conditions", "CreateTaskIDs", "Dialogues", "EditType", "ForeignId2Key", "ID", "Icon", "InteractID", "IsTemplate", "ModDescInfo"],
    consts: &[],
    arrays: &[],
};

pub static M_NpcPlotDef_NpcPlotDef_ConditionDef: BindingModule = BindingModule {
    path: "NpcPlotDef.NpcPlotDef::ConditionDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_NpcPlotDef_ConditionDef: BindingModule = BindingModule {
    path: "NpcPlotDef.ConditionDef",
    base: None,
    methods: &["GetTaskIDByIndex", "GetTaskIDsNum"],
    vars: &["EndTime", "ItemID", "ItemNum", "StartTime", "TaskIDs", "Type"],
    consts: &[],
    arrays: &[],
};

pub static M_NpcTaskDef: BindingModule = BindingModule {
    path: "NpcTaskDef",
    base: None,
    methods: &["getTaskContentDeNum", "getTaskContentDef", "getTaskRewardDeNum", "getTaskRewardDef"],
    vars: &["Completeds", "ID", "InteractID", "IsDeliver", "IsRepeat", "Plots", "ShowInNote", "TaskContents", "TaskRewards", "UnCompleteds", "UseInteract"],
    consts: &[],
    arrays: &[],
};

pub static M_NpcTaskDef_NpcTaskDef_TaskContentDef: BindingModule = BindingModule {
    path: "NpcTaskDef.NpcTaskDef::TaskContentDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_NpcTaskDef_TaskContentDef: BindingModule = BindingModule {
    path: "NpcTaskDef.TaskContentDef",
    base: None,
    methods: &[],
    vars: &["ID", "Num", "Type"],
    consts: &[],
    arrays: &[],
};

pub static M_NpcTaskDef_NpcTaskDef_TaskRewardDef: BindingModule = BindingModule {
    path: "NpcTaskDef.NpcTaskDef::TaskRewardDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_NpcTaskDef_TaskRewardDef: BindingModule = BindingModule {
    path: "NpcTaskDef.TaskRewardDef",
    base: None,
    methods: &[],
    vars: &["ID", "Num", "Type"],
    consts: &[],
    arrays: &[],
};

pub static M_HorseDef: BindingModule = BindingModule {
    path: "HorseDef",
    base: None,
    methods: &[],
    vars: &["ArmorSlotProb", "BornArmor", "BornSaddle", "EggBlock", "EggGenTicks", "ID", "MaxFlySpeed", "MaxHP", "MaxJumpHeight", "MaxLandSpeed", "MaxSwimSpeed", "MinFlySpeed", "MinHP", "MinJumpHeight", "MinLandSpeed", "MinSwimSpeed", "RideHeight", "SaddleModel", "UIScale"],
    consts: &[],
    arrays: &["BornSkills"],
};

pub static M_FoodDef: BindingModule = BindingModule {
    path: "FoodDef",
    base: None,
    methods: &[],
    vars: &["AddFood", "AddFoodSat", "ClearBuff", "Container", "EffectRadius", "HealAmount", "HealAnimal", "ID", "RandomBuff", "UseMethod", "UseTime"],
    consts: &[],
    arrays: &["BuffID", "BuffLevel", "BuffOdds"],
};

pub static M_BuffDef: BindingModule = BindingModule {
    path: "BuffDef",
    base: None,
    methods: &[],
    vars: &["AtkEffectTypeSID", "BodyModel", "Desc", "DisableAction", "EffectName", "EffectTicks", "ID", "IconName", "Level", "Nature", "NeedSwitchTPS", "NumAttr", "PartScale", "ScriptName", "SoundName", "SoundType", "Type", "UpdatePeriod"],
    consts: &[],
    arrays: &["AttrTypes", "AttrValues"],
};

pub static M_EnchantDef: BindingModule = BindingModule {
    path: "EnchantDef",
    base: None,
    methods: &[],
    vars: &["AttackType", "AttrDesc", "Color", "ConflictID", "EnchantLevel", "EnchantType", "ID", "Name", "TargetType", "Weight", "effect", "effect2"],
    consts: &[],
    arrays: &["EnchantValue", "ToolType"],
};

pub static M_EnchantMentDef: BindingModule = BindingModule {
    path: "EnchantMentDef",
    base: None,
    methods: &[],
    vars: &["Cost", "CurrencyType", "StuffType"],
    consts: &[],
    arrays: &["AttrWeight", "LevelWeight", "MergeCost", "NpcAttrWeight", "NpcLevelWeight"],
};

pub static M_FurnaceDef: BindingModule = BindingModule {
    path: "FurnaceDef",
    base: None,
    methods: &[],
    vars: &["ContainerID", "CopyID", "EditType", "EnglishName", "Exp", "ExpOdds", "ForeignId2Key", "Heat", "ID", "IsTemplate", "MaterialID", "ModDescInfo", "Name", "OxyValue", "Result", "Score", "Type", "gamemod"],
    consts: &[],
    arrays: &[],
};

pub static M_AchievementDef: BindingModule = BindingModule {
    path: "AchievementDef",
    base: None,
    methods: &[],
    vars: &["Desc", "Goal", "GoalId", "GoalNum", "GridX", "GridY", "Group", "ID", "IconID", "IsGroup", "Name", "Point", "Script", "TrackDesc", "Type"],
    consts: &[],
    arrays: &["FrontID", "RewardID", "RewardNum", "RewardType"],
};

pub static M_RoleDef: BindingModule = BindingModule {
    path: "RoleDef",
    base: None,
    methods: &[],
    vars: &["BuyTips", "BuyTipsType", "Desc", "GeniusDesc", "GeniusLv", "GeniusLvDesc", "GeniusName", "GeniusType", "HitThickness", "ID", "Model", "Name", "Ratio", "ULConsumeID", "ULConsumeType", "ULConsumeValue"],
    consts: &[],
    arrays: &["GeniusValue"],
};

pub static M_RoleSkinDef: BindingModule = BindingModule {
    path: "RoleSkinDef",
    base: None,
    methods: &["getEffect"],
    vars: &["BuyTips", "BuyTipsType", "ChangeType", "Desc", "ID", "Effect", "Effect2", "EffectDesc1", "EffectDesc2", "EffectDesc3", "EffectDesc4", "EffectDesc5", "EffectIcon1", "EffectIcon2", "EffectIcon3", "EffectIcon4", "EffectIcon5", "EffectType", "EffectType2", "Head", "LimitBeginTime", "LimitEndTime", "Model", "Name", "OpenApiId", "ShowTimeEffect", "Sound", "Tag", "TextureID"],
    consts: &[],
    arrays: &["ItemID", "MoneyType", "Price", "UseDays"],
};

pub static M_AvatarModelDef: BindingModule = BindingModule {
    path: "AvatarModelDef",
    base: None,
    methods: &[],
    vars: &["AstringID", "AvatarID", "BeginTime", "BuyTips", "CloseEnv", "CostNum", "CostType", "EndTime", "ExchangeRate", "ExperienceItemID", "ExperienceTime", "ItemID", "ModelID", "Name", "Part", "Photo", "ResIsOwn", "ResPath", "Sex", "Tag", "UIN", "ps"],
    consts: &[],
    arrays: &[],
};

pub static M_AvatarPartModelDef: BindingModule = BindingModule {
    path: "AvatarPartModelDef",
    base: None,
    methods: &[],
    vars: &["BackModelEndTime", "BackModelID", "BrowModelEntTime", "BrowModelID", "ClothingModelEndTime", "ClothingModelID", "FacingModelEndTime", "FacingModelID", "HandModelEndTime", "HandModelID", "HeadModeEndTime", "HeadModelID", "IntactModelID", "PantsModelEndTime", "PantsModelID", "PartUIN", "ShoesModelEndTime", "ShoesModelID", "UIN"],
    consts: &[],
    arrays: &[],
};

pub static M_StorePropDef: BindingModule = BindingModule {
    path: "StorePropDef",
    base: None,
    methods: &[],
    vars: &["BuyNum", "Cost", "CurrencyType", "Num", "ProductID", "Tag"],
    consts: &[],
    arrays: &[],
};

pub static M_MiniCoinDef: BindingModule = BindingModule {
    path: "MiniCoinDef",
    base: None,
    methods: &[],
    vars: &["Cost", "IconId", "IsHide", "Name", "Num", "Tag"],
    consts: &[],
    arrays: &[],
};

pub static M_StoreHorseDef: BindingModule = BindingModule {
    path: "StoreHorseDef",
    base: None,
    methods: &[],
    vars: &["BaseHorseID", "BuyTips", "BuyTipsType", "HeadID", "Level", "Ratio", "Sound", "UnlockItemID", "UnlockType"],
    consts: &[],
    arrays: &["Skill"],
};

pub static M_HorseAbilityDef: BindingModule = BindingModule {
    path: "HorseAbilityDef",
    base: None,
    methods: &[],
    vars: &["EffectID", "Name"],
    consts: &[],
    arrays: &["Effect"],
};

pub static M_NpcTradeDef: BindingModule = BindingModule {
    path: "NpcTradeDef",
    base: None,
    methods: &[],
    vars: &["ADShow", "EnchPriceCeil", "EnchPriceFloor", "EnchantFlag", "GroupID", "ItemID", "LockNum", "NpcID", "NumCeil", "NumFloor", "PayItemID", "PayItemNumCeil", "PayItemNumFloor", "Price", "PriceCeil", "PriceFloor", "TradeType", "Weight"],
    consts: &[],
    arrays: &[],
};

pub static M_SignInDef: BindingModule = BindingModule {
    path: "SignInDef",
    base: None,
    methods: &[],
    vars: &["RewardIcon", "RewardIntegral", "RewardName", "RewardTips", "SignInType", "WhatDay"],
    consts: &[],
    arrays: &[],
};

pub static M_ExtremityScoreDef: BindingModule = BindingModule {
    path: "ExtremityScoreDef",
    base: None,
    methods: &[],
    vars: &["GoalID", "Name", "Num", "Score", "Type"],
    consts: &[],
    arrays: &[],
};

pub static M_HeadIconDef: BindingModule = BindingModule {
    path: "HeadIconDef",
    base: None,
    methods: &[],
    vars: &["Color", "IconID", "Name", "SeriesID", "SeriesName", "UnlockID"],
    consts: &[],
    arrays: &[],
};

pub static M_ChestDef: BindingModule = BindingModule {
    path: "ChestDef",
    base: None,
    methods: &[],
    vars: &["GroupOdds", "ID", "Key", "OddsMethod"],
    consts: &[],
    arrays: &["ItemID", "ItemNum", "ItemOdds"],
};

pub static M_PlantDef: BindingModule = BindingModule {
    path: "PlantDef",
    base: None,
    methods: &[],
    vars: &["ArchiveNum", "BuddyNum", "Exp", "ID", "ModelID"],
    consts: &[],
    arrays: &[],
};

pub static M_FruitDef: BindingModule = BindingModule {
    path: "FruitDef",
    base: None,
    methods: &[],
    vars: &["ID", "Name", "OpCost", "RipeCost1", "RipeCost2"],
    consts: &[],
    arrays: &[],
};

pub static M_BookDef: BindingModule = BindingModule {
    path: "BookDef",
    base: None,
    methods: &[],
    vars: &["ID", "ItemID", "ItemName", "SeriesID", "TypeID", "TypeName"],
    consts: &[],
    arrays: &[],
};

pub static M_BookSeriesDef: BindingModule = BindingModule {
    path: "BookSeriesDef",
    base: None,
    methods: &[],
    vars: &["ID", "Name"],
    consts: &[],
    arrays: &[],
};

pub static M_RecycleDef: BindingModule = BindingModule {
    path: "RecycleDef",
    base: None,
    methods: &[],
    vars: &["ID", "InvolvedID"],
    consts: &[],
    arrays: &["GetID", "GetNum"],
};

pub static M_GameRuleDef: BindingModule = BindingModule {
    path: "GameRuleDef",
    base: None,
    methods: &[],
    vars: &["ID", "Name", "OrderID", "TypeID", "TypeName"],
    consts: &[],
    arrays: &["DefOption", "OptionID"],
};

pub static M_RuleOptionDef: BindingModule = BindingModule {
    path: "RuleOptionDef",
    base: None,
    methods: &[],
    vars: &["AfterDesc", "DefaultDesc", "ID", "MaxVal", "MinVal"],
    consts: &[],
    arrays: &[],
};

pub static M_FuncSwitchDef: BindingModule = BindingModule {
    path: "FuncSwitchDef",
    base: None,
    methods: &[],
    vars: &["AccEncode", "AccSwitch", "EmailBinding", "FeedBack", "HomeChest", "ID", "MobileBinding", "QQWalletPay", "Reservation", "SdkPay", "SecurityBinding", "Share", "SmsPay"],
    consts: &[],
    arrays: &[],
};

pub static M_TaskDef: BindingModule = BindingModule {
    path: "TaskDef",
    base: None,
    methods: &[],
    vars: &["ID", "Icon", "Name", "TargetNum"],
    consts: &[],
    arrays: &["Reward", "RewardNum"],
};

pub static M_PlotDef: BindingModule = BindingModule {
    path: "PlotDef",
    base: None,
    methods: &[],
    vars: &["Face", "ID", "Icon", "PlotDialog", "PlotID", "Position", "SoundIdx"],
    consts: &[],
    arrays: &[],
};

pub static M_HotkeyDef: BindingModule = BindingModule {
    path: "HotkeyDef",
    base: None,
    methods: &[],
    vars: &["DefaultCode", "FuncName", "ID", "Name", "TypeName"],
    consts: &[],
    arrays: &[],
};

pub static M_KeyDef: BindingModule = BindingModule {
    path: "KeyDef",
    base: None,
    methods: &[],
    vars: &["Code", "Name"],
    consts: &[],
    arrays: &[],
};

pub static M_PlantTreesDef: BindingModule = BindingModule {
    path: "PlantTreesDef",
    base: None,
    methods: &[],
    vars: &["x", "y", "z"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef: BindingModule = BindingModule {
    path: "ItemSkillDef",
    base: None,
    methods: &["getSkillFunction", "getSkillFunctionNum"],
    vars: &["AttackEffect", "AttackSound", "CDTime", "ChargeEffect", "ChargeMove", "ChargeSound", "ChargeTime", "ChargeType", "Class", "ControlInterval", "Desc", "Distance", "EffectTarget", "FpsAttackAct", "FpsChargeAct", "FpsStartAct", "ID", "Icon", "ItemSkillCosts", "Key", "Name", "RangeType", "RangeVal1", "RangeVal2", "RangeVal3", "SkillFuncions", "SkillType", "StartEffect", "StartSound", "TargetCamp", "TargetClass", "TargetEffectArea", "TargetEffectValue", "TargetID", "TargetType", "TpsAttackAct", "TpsChargeAct", "TpsStartAct"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_ItemSkillDef_ItemSkillCostsDef: BindingModule = BindingModule {
    path: "ItemSkillDef.ItemSkillDef::ItemSkillCostsDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_ItemSkillCostsDef: BindingModule = BindingModule {
    path: "ItemSkillDef.ItemSkillCostsDef",
    base: None,
    methods: &[],
    vars: &["CostTarget", "CostType", "CostVal"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_ItemSkillDef_SkillFuncionsDef: BindingModule = BindingModule {
    path: "ItemSkillDef.ItemSkillDef::SkillFuncionsDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Block_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Block_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Block_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Block_Def",
    base: None,
    methods: &[],
    vars: &["ActionType", "BlockID", "DropOut"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Attack_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Attack_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Attack_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Attack_Def",
    base: None,
    methods: &[],
    vars: &["AttackType", "AttackVal"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Buff_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Buff_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Buff_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Buff_Def",
    base: None,
    methods: &[],
    vars: &["BuffID", "Duration", "Odds"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Drift_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Drift_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Drift_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Drift_Def",
    base: None,
    methods: &[],
    vars: &["BlowUpPower", "RepelPower"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Summon_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Summon_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Summon_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Summon_Def",
    base: None,
    methods: &[],
    vars: &["CallNum", "Duration", "IsFollow", "MobID"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Cure_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Cure_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Cure_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Cure_Def",
    base: None,
    methods: &[],
    vars: &["TreatType", "TreatVal"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Throw_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Throw_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Throw_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Throw_Def",
    base: None,
    methods: &[],
    vars: &["ProjectileID", "SpeedAdd"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_UnlockCraft_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_UnlockCraft_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_UnlockCraft_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_UnlockCraft_Def",
    base: None,
    methods: &[],
    vars: &["itemID", "unlockType"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Interact_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Interact_Def",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Interact_Def: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillFunctions_Interact_Def",
    base: None,
    methods: &[],
    vars: &["id", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_SkillFuncionsUnionDef: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.ItemSkillDef::SkillFuncionsDef::SkillFuncionsUnionDef",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef_SkillFuncionsUnionDef: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef.SkillFuncionsUnionDef",
    base: None,
    methods: &[],
    vars: &["attackfun", "blockfun", "bufffun", "curefun", "driftfun", "interactfun", "summonfun", "throwfun", "unlockfun"],
    consts: &[],
    arrays: &[],
};

pub static M_ItemSkillDef_SkillFuncionsDef: BindingModule = BindingModule {
    path: "ItemSkillDef.SkillFuncionsDef",
    base: None,
    methods: &[],
    vars: &["func", "oper_id"],
    consts: &[],
    arrays: &[],
};

pub static M_FileToLoad: BindingModule = BindingModule {
    path: "FileToLoad",
    base: None,
    methods: &[],
    vars: &["ID", "strPathName", "uiLoad"],
    consts: &[],
    arrays: &[],
};

pub static M_ModsToLoad: BindingModule = BindingModule {
    path: "ModsToLoad",
    base: None,
    methods: &[],
    vars: &["ID", "strPathName"],
    consts: &[],
    arrays: &[],
};

pub static M_AntiCrack: BindingModule = BindingModule {
    path: "AntiCrack",
    base: None,
    methods: &[],
    vars: &["ID", "Type"],
    consts: &[],
    arrays: &[],
};

pub static M_PlayActDef: BindingModule = BindingModule {
    path: "PlayActDef",
    base: None,
    methods: &[],
    vars: &["ActID", "Effect", "Face", "ID", "Name", "icon"],
    consts: &[],
    arrays: &[],
};

pub static M_DefManager: BindingModule = BindingModule {
    path: "DefManager",
    base: None,
    methods: &["Name2ModAttrib", "checkFilterString", "filterString", "findCrafting", "getAchievementDef", "getAchievementDefNum", "getAnswerDefByDialogue", "getAntiCrackToLoadDef", "getAntiCrackToLoadNum", "getAvatarSkinByIndex", "getAvatarSkinDef", "getAvatarSkinNum", "getBiomeDef", "getBiomeDefCount", "getBiomeDefId", "getBiomeDefNum", "getBlockDef", "getBlockDefNum", "getBookDefByID", "getBookDefByItemID", "getBookNum", "getBookSeriesDef", "getBuffDef", "getBuffDefByIndex", "getBuffDefNum", "getChestDef", "getCraftingDef", "getCraftingDefByIndex", "getCraftingDefNum", "getCurAccordEnchantDef", "getCurAccordEnchantsNum", "getDialogueDef", "getDialogueNum", "getEnchantDef", "getEnchantMentDef", "getExtremityScoreDef", "getFileToLoadDef", "getFileToLoadNum", "getFoodDef", "getFruitDef", "getFuncSwitchDef", "getFurnaceDef", "getFurnaceDefByIndex", "getFurnaceDefByMaterialID", "getFurnaceDefNum", "getGameRuleDef", "getGameRuleNum", "getGunDef", "getHeadIconDef", "getHeadIconNum", "getHorseAbilityDef", "getHorseDef", "getHotkeyDef", "getHotkeyDefByKey", "getHotkeyNum", "getItemDef", "getItemNum", "getItemSkillDef", "getKeyName", "getMiniCoinDef", "getMiniCoinNum", "getModsToLoadDef", "getModsToLoadNum", "getMonsterDef", "getMonsterDefByIndex", "getMonsterDefNum", "getNpcPlotDef", "getNpcPlotDefByIndex", "getNpcPlotDefNum", "getNpcTaskDef", "getNpcTaskDefByIndex", "getNpcTaskDefNum", "getNpcTradeDef", "getNpcTradeNum", "getOriginBlockDef", "getOriginItemDef", "getOriginalBiomeArrayVal", "getOriginalBiomeDefById", "getOriginalOreDefById", "getPlantDef", "getPlantTreesDef", "getPlantTreesNum", "getPlayActDef", "getPlayActDefByIndex", "getPlayActDefNum", "getPlotDef", "getProjectileDef", "getProjectileDefByIndex", "getProjectileDefNum", "getRandomDungeonSpawner", "getRandomName", "getRecycleDef", "getRoleDef", "getRoleDefNum", "getRoleSkinByIndex", "getRoleSkinDef", "getRoleSkinNum", "getRuleOptionDef", "getSignInDef", "getStoreHorseByID", "getStoreHorseByIndex", "getStoreHorseNum", "getStorePropByID", "getStorePropByIndex", "getStorePropNum", "getStringDef", "getTaskDef", "getToolDef", "isNpcTrade", "setCurAccordEnchants", "setLanguage", "getPhysicsMaterialDefNum", "getPhysicsMaterialDef", "getPhysicsMaterialDefByIndex"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ClientActorMgr: BindingModule = BindingModule {
    path: "ClientActorMgr",
    base: None,
    methods: &["clearMobs", "getIthPlayer", "getNumPlayer", "showDialogPlotNpc", "spawnActor", "spawnMonster", "throwItemMotion"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GameStatistics: BindingModule = BindingModule {
    path: "GameStatistics",
    base: None,
    methods: &[],
    vars: &["goal", "id", "num"],
    consts: &[],
    arrays: &[],
};

pub static M_AchievementInfo: BindingModule = BindingModule {
    path: "AchievementInfo",
    base: None,
    methods: &[],
    vars: &["achievementDef", "achievementState", "arryNum", "rewardState"],
    consts: &[],
    arrays: &[],
};

pub static M_AchievementManager: BindingModule = BindingModule {
    path: "AchievementManager",
    base: None,
    methods: &["getAchievementArryNum", "getAchievementDef", "getAchievementRewardState", "getAchievementSize", "getAchievementState", "getCurTrackID", "getTotalGameStatistics", "initAchievementState", "setAchievementArryNum", "setAchievementRewardState", "setAchievementState", "setCurTrackID", "setTotalGameStatistics"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MpGameSurvive: BindingModule = BindingModule {
    path: "MpGameSurvive",
    base: Some("SurviveGame"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_StandaloneServer: BindingModule = BindingModule {
    path: "StandaloneServer",
    base: Some("MpGameSurvive"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GameSurviveRecord: BindingModule = BindingModule {
    path: "GameSurviveRecord",
    base: Some("MpGameSurvive"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MachineLocation: BindingModule = BindingModule {
    path: "MachineLocation",
    base: None,
    methods: &[],
    vars: &["latitude", "longitude"],
    consts: &[],
    arrays: &[],
};

pub static M_PlatformSdkManager: BindingModule = BindingModule {
    path: "PlatformSdkManager",
    base: None,
    methods: &["BrowserShowWebpage", "GetContactPerson", "QueryContactPersons", "ShowCameraQRScanner", "addQQFriend", "checkQQLogin", "getApplePayTransactId", "getMachineLocation", "getQQUserInfo", "getTpLoginAccount", "getTpLoginAccountParams", "openQQBuLuo", "openQQVip", "payResult", "payToNew", "payToNew2", "setApplePayTransactId", "shareToQQ"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SnapshotMgr: BindingModule = BindingModule {
    path: "SnapshotMgr",
    base: None,
    methods: &["getSnapshotTexture", "isSnapshotTextureExist", "loadMyWorldThumb", "requestSnapshot", "saveCurSnapshot"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SnapshotForShare: BindingModule = BindingModule {
    path: "SnapshotForShare",
    base: None,
    methods: &["getParam", "isSnapshotFinished", "requestSaveSnapshot", "saveSnapshot", "setParam"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_AccountItem: BindingModule = BindingModule {
    path: "AccountItem",
    base: None,
    methods: &[],
    vars: &["itemId", "num"],
    consts: &[],
    arrays: &[],
};

pub static M_UnlockHorse: BindingModule = BindingModule {
    path: "UnlockHorse",
    base: None,
    methods: &[],
    vars: &["horseId", "level"],
    consts: &[],
    arrays: &[],
};

pub static M_AccountData: BindingModule = BindingModule {
    path: "AccountData",
    base: None,
    methods: &["OperationAccountItem", "OperationUnlockHorse", "OperationUnlockItemFlag", "OperationUnlockRole", "OperationVipInfo", "addAccountItem", "addAlreadyBuyNum", "addCollectUin", "addMiniBean", "addMiniCoin", "addNickModify", "addOWScore", "buyRoleSkin", "clearAccountData", "clearRole", "delCollectUin", "delOWScore", "getAccountItem", "getAccountItemNum", "getActivityGift", "getActivityGiftTime", "getAlreadyBuyNum", "getBagSize", "getCollectUinNum", "getFirstSeventDayGift", "getFirstSeventDayTimeGift", "getGenuisLv", "getHorse", "getHorseLevel", "getHorseNum", "getMiniBean", "getMiniCoin", "getNickModify", "getNickModifyCost", "getOWHighestScore", "getOWScore", "getQQLoginInfo", "getSevenDayGiftFlag", "getSkinTime", "getVipInfo", "getVipLevel", "getVipType", "isActivity", "isCollectUin", "isItemSeriesAward", "isItemUnlock", "isPaying", "notifyServerClearCharge", "setMiniBean", "setPayExtendParamsToServer", "unlockRole", "upgradeGenuisLv"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorContainerMob: BindingModule = BindingModule {
    path: "ActorContainerMob",
    base: Some("ClientMob"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorTrader: BindingModule = BindingModule {
    path: "ActorTrader",
    base: Some("ActorContainerMob"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorBoat: BindingModule = BindingModule {
    path: "ActorBoat",
    base: Some("ClientActor"),
    methods: &["create"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorRiverLantern: BindingModule = BindingModule {
    path: "ActorRiverLantern",
    base: Some("ClientActor"),
    methods: &["create"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorHorse: BindingModule = BindingModule {
    path: "ActorHorse",
    base: Some("ActorContainerMob"),
    methods: &["armorSlotOpen", "getCurCharge", "getEnergy", "getHorseCanAgeTick", "getHorseDef", "getHorseSkillList", "getMaxCharge", "getMaxJumpHeight", "getRiddenFlySpeed", "getRiddenLandSpeed", "hasHorseSkill", "isAccountBind", "isTired"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorBall: BindingModule = BindingModule {
    path: "ActorBall",
    base: Some("ClientActor"),
    methods: &["create"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorRocket: BindingModule = BindingModule {
    path: "ActorRocket",
    base: Some("ClientActor"),
    methods: &["create", "teleportMap"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ChestInfo: BindingModule = BindingModule {
    path: "ChestInfo",
    base: None,
    methods: &[],
    vars: &["state", "time", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_VisitInfo: BindingModule = BindingModule {
    path: "VisitInfo",
    base: None,
    methods: &[],
    vars: &["action", "model", "nickName", "skin", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_ChestTreeInfo: BindingModule = BindingModule {
    path: "ChestTreeInfo",
    base: None,
    methods: &[],
    vars: &["addLevel", "chestNum", "exp", "isLevelUp", "level", "water"],
    consts: &[],
    arrays: &[],
};

pub static M_ChestGiftItem: BindingModule = BindingModule {
    path: "ChestGiftItem",
    base: None,
    methods: &[],
    vars: &["itemID", "num"],
    consts: &[],
    arrays: &[],
};

pub static M_ChestGiftInfo: BindingModule = BindingModule {
    path: "ChestGiftInfo",
    base: None,
    methods: &[],
    vars: &["exp", "minibean", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_HomeChest: BindingModule = BindingModule {
    path: "HomeChest",
    base: None,
    methods: &["getBuddyChestTreeLevel", "getChestGiftInfo", "getChestGiftItem", "getChestGiftItemsNum", "getChestInfo", "getChestInfosNum", "getSelfChestTreeInfo", "getVisitInfo", "getVisitInfosNum", "isFreeOpenGrowUp"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_VipInfo: BindingModule = BindingModule {
    path: "VipInfo",
    base: None,
    methods: &["LoadFromBriefInfo", "SaveToBriefInfo", "new", "new_local"],
    vars: &["vipExp", "vipLevel", "vipType"],
    consts: &[],
    arrays: &[],
};

pub static M_FansData: BindingModule = BindingModule {
    path: "FansData",
    base: None,
    methods: &[],
    vars: &["model", "nickname", "skin", "uin", "vipinfo", "yvid"],
    consts: &[],
    arrays: &[],
};

pub static M_HttpDownloadMgr: BindingModule = BindingModule {
    path: "HttpDownloadMgr",
    base: None,
    methods: &["downloadHttpFile", "downloadHttpFileHttps", "getDownloadHttpProgress", "getFileName", "getHttpContentSize", "getHttpContentStr", "httpPost", "report", "reportPost", "rpc"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_HttpFileUpDownMgr: BindingModule = BindingModule {
    path: "HttpFileUpDownMgr",
    base: None,
    methods: &["downloadFile", "getTaskProgress", "getTaskRespCode", "getTaskRespData", "getTaskRespString", "setDownloadSpeed", "stopTask", "uploadFile"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_DebugDataMgr: BindingModule = BindingModule {
    path: "DebugDataMgr",
    base: Some("Ogre::Singleton<DebugDataMgr>"),
    methods: &["closePanel", "getCameraFov", "getCameraInfo", "getRelativePos", "pause", "play", "renderInfoSwitchFPS", "screenshot", "setRenderInfoFPS", "speedDown", "speedUp", "step", "switchCameraControlType", "toggleDebugMenu", "toggleRenderDraw", "setRenderInfoPhysx"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_CutScenesMgr: BindingModule = BindingModule {
    path: "CutScenesMgr",
    base: Some("Ogre::Singleton<CutScenesMgr>"),
    methods: &["disableInput", "enableInput", "getTimer", "lerpCamera", "moveActor", "playCutScene", "reset", "setCameraTransform", "spawnNoAIMob", "startTimer", "stopTimer", "translateCamera"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_PermitsManager: BindingModule = BindingModule {
    path: "PermitsManager",
    base: None,
    methods: &["banItem", "canInteractorActor", "canInteractorBlock", "canUseItem", "getBanAttackMode", "getBanDangerMode", "getGuestMode", "getPlayerPermits", "getRandSpawnMode", "isItemBan", "sendPermitMsg", "setBanAttackMode", "setBanDangerMode", "setGuestMode", "setPlayerPermits", "setRandSpawnMode"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_UIActorBodyMgr: BindingModule = BindingModule {
    path: "UIActorBodyMgr",
    base: None,
    methods: &["changeHSBToRGB", "getAvatarBody", "getAvatarHeadBody", "getChatShareBody", "getHorseBody", "getItemsBody", "getMonsterBody", "getPlantBody", "getPlayerBody", "getRoleBody", "getScreenColor", "getSkinBody", "getSkinBodyIcon", "newShareHorseBody", "newShareRoleBody", "newShareSkinBody", "releaseActorBody", "releaseAvatarBody", "releaseChatShareBody", "releaseFriendChatShareBody", "resetAcotorTexture", "setStretchScreenState", "unAvatarResZip"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SnapshotForPC: BindingModule = BindingModule {
    path: "SnapshotForPC",
    base: None,
    methods: &["checkDirectory", "isSnapshotFinished", "requestSaveSnapshot", "saveSnapshot"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ClientCSMgr: BindingModule = BindingModule {
    path: "ClientCSMgr",
    base: None,
    methods: &["CheckWorldSig", "CreateWorldSig", "beforeSwitchAccount", "blockcmd", "calcWorldSig", "closeLuaWebSocket", "createWorldRecord", "getAccountCreateTime", "getCltTye", "getDeviceID", "getHttpFriendServer", "getHttpMailServer", "getHttpMapServer", "getHttpServer", "getLatitude", "getLongtitude", "getOpenString", "getPasswd", "getResolveDnsFriendip", "getResolveDnsInfo", "getResolveDnsRoomip", "getWorldType", "init", "isWorldRecordHaveCamera", "onLogin", "onSwitchAccountSucceed", "openLuaWebSocket", "startGameRecord", "stopGameRecord", "getHttpCheckStringServer"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_UpDownWorldInfoPOD: BindingModule = BindingModule {
    path: "UpDownWorldInfoPOD",
    base: None,
    methods: &["new", "new_local"],
    vars: &["activity", "authormodel", "authoruin", "authorvip", "createtime", "downloadCount", "from_tdr", "gamelabel", "open", "rank", "shareVersion"],
    consts: &[],
    arrays: &[],
};

pub static M_MapInfoHttp: BindingModule = BindingModule {
    path: "MapInfoHttp",
    base: None,
    methods: &["new_local"],
    vars: &["author_icon", "author_name", "author_uin", "author_vip", "canrecord", "client_ver", "create_time", "download_count", "download_dir", "download_node", "download_thumb_md5", "from_tdr", "have_mod", "label", "last_upload_time", "memo", "open", "rank", "record_original_uin", "share_version", "upload_count", "week_download_count", "worldtype"],
    consts: &[],
    arrays: &[],
};

pub static M_UpDownWorldInfo: BindingModule = BindingModule {
    path: "UpDownWorldInfo",
    base: None,
    methods: &["new_local"],
    vars: &["action", "authorname", "download_dir", "download_node", "download_servers", "download_tried_servers", "from_owid", "memo", "pod", "taskid", "uploadtoken", "uploadurl", "worldname"],
    consts: &[],
    arrays: &[],
};

pub static M_WorldBackupInfo: BindingModule = BindingModule {
    path: "WorldBackupInfo",
    base: None,
    methods: &["new_local"],
    vars: &["clientVer", "isOnlineBackup", "thumb_path", "time", "uin"],
    consts: &[],
    arrays: &[],
};

pub static M_ClientCSOWorld: BindingModule = BindingModule {
    path: "ClientCSOWorld",
    base: None,
    methods: &["ContinueDownloadMap", "DownloadMap", "PauseDownloadMap", "addDownloadServer", "checkWorldHasBackup", "cleanupDownload", "cleanupUpload", "createWorldBackup", "deleteWorldAllBackups", "deleteWorldBackup", "downloadFail", "downloadSucceed", "getDownWorldBtnState", "getDownloadServerNum", "getMapServer", "getS2", "getWorldBackupDir", "getWorldBackupInfo", "getWorldBackupInfoNum", "getWorldBackupThumbPath", "getWorldBackupZipPath", "getWorldOrdinaryBackupInfoNum", "isDownloading", "isGmCommandsEnabled", "isQQMap", "loadWorldBackupInfos", "notifyServerDownloadFinish", "onGameEvent", "onSyncMyWorldFromServer", "onSyncMyWorldFromServerFinish", "reqDeleteUpload", "reqDownload", "reqPostUpload", "reqPreUpload", "reqSetMapBlack", "reqSetMapChosen", "reqStopDownload", "reqStopUpload", "reqUpload", "resotreWorldBackup", "respDownload", "respPostUpload", "respPreUpload", "respUpload", "setMapServer", "setS2"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_LuaWebSocket: BindingModule = BindingModule {
    path: "LuaWebSocket",
    base: None,
    methods: &["close", "getState", "open", "send", "setLuaCallback", "setLuaStateCallback", "tick"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ModManager: BindingModule = BindingModule {
    path: "ModManager",
    base: Some("Ogre::Singleton<ModManager>"),
    // `tryGetMonsterDef` is used by the item icon code for mob-egg items
    // (`ModMgr:tryGetMonsterDef(itemId - 10000)`) but the trace only recorded
    // it on the editor's ModEditorManager
    methods: &["checkUserModDir", "clearDisableWorldMods", "tryGetMonsterDef", "copyModFromLibraryToWorld", "deleteModByPath", "enableClearMapDefaultOreWorld", "findModFromLibrary", "flushMods", "foreignActorId2InnerId", "foreignBlockId2InnerId", "foreignCraftingId2InnerId", "foreignFurnaceId2InnerId", "foreignItemId2InnerId", "foreignNpcPlotId2InnerId", "foreignNpcTaskId2InnerId", "getAllModCount", "getBiomeModCount", "getCurUserModVersion", "getGameModActorCount", "getGameModBiomeCount", "getGameModBlockCount", "getGameModCraftCount", "getGameModFurnaceCount", "getGameModItemCount", "getGameModNpcPlotCount", "getGameModNpcTaskCount", "getMapDefaultModUUID", "getMapModByIndex", "getMapModByUUID", "getMapModCount", "getMapModDescByIndex", "getMapModDescByUUID", "getModDesc", "getModDescByUUID", "getMonsterIdByName", "GetNotDefaultModMaterialUUID", "getOreModCount", "getSelecedMods", "getSurvivalMapDefaultModUUID", "getUserDefaultModUUID", "idValidate", "isExistMod", "loadSelectModsFromLib", "loadWorldMods", "loadWorldModsFromDir", "markForAddMod", "requestDeleteModByPath", "resetAllocatedIdBase", "SetBiomeChunkArrayValByIndex", "SetBiomeMonsterValByID", "setDisableWorldMod", "tryGetBlockDef", "tryGetBlockDefByIndex", "tryGetItemDef", "tryGetItemDefByIndex", "unLoadCurMods", "updateModList"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_EditorEntryDef: BindingModule = BindingModule {
    path: "EditorEntryDef",
    base: None,
    methods: &[],
    vars: &["Class", "Desc", "ENDesc", "ENName", "ID", "InputType", "Name", "ParameterID", "ParameterType", "ShowID", "TWDesc", "maxValue", "minValue", "step"],
    consts: &[],
    arrays: &["OptionNameID", "OptionShowID", "OptionVal"],
};

pub static M_ModModelDef: BindingModule = BindingModule {
    path: "ModModelDef",
    base: None,
    methods: &[],
    vars: &["Class", "ClassNameID", "ID", "RelevantID", "Type"],
    consts: &[],
    arrays: &[],
};

pub static M_EditorItemInfo: BindingModule = BindingModule {
    path: "EditorItemInfo",
    base: None,
    methods: &["new", "new_local"],
    vars: &["AccumulatorTime", "AddFood", "AddFoodSat", "Attack", "AttackType", "AttackValue", "Desc", "Duration", "Efficiency", "Gravity", "HealAmount", "InitSpeed", "IsDefFood", "IsDefProjectile", "IsDefTool", "Name", "Pickable", "ProjectileAttackType", "SpeedDecay", "TriggerCondition", "TriggerDelay", "UseTarget", "UseTime"],
    consts: &[],
    arrays: &[],
};

pub static M_EditorBlockInfo: BindingModule = BindingModule {
    path: "EditorBlockInfo",
    base: None,
    methods: &["new", "new_local"],
    vars: &["AntiExplode", "BurnSpeed", "CatchFire", "Hardness", "LightSrc", "Name", "Slipperiness"],
    consts: &[],
    arrays: &[],
};

pub static M_EditorActorInfo: BindingModule = BindingModule {
    path: "EditorActorInfo",
    base: None,
    methods: &["new", "new_local"],
    vars: &["ArmorExplode", "ArmorPunch", "ArmorRange", "Attack", "Life", "ModelScale", "Name", "PackNum", "ViewDistance"],
    consts: &[],
    arrays: &[],
};

pub static M_ModEditorManager: BindingModule = BindingModule {
    path: "ModEditorManager",
    base: Some("Ogre::Singleton<ModEditorManager>"),
    methods: &["ReLoadNpcPlotMod", "ReLoadNpcTaskMod", "addBlockDef", "addBlockItemDef", "addCraftingDef", "addFoodDef", "addFurnaceDef", "addGunDef", "addItemDef", "addMonsterDef", "addNpcPlotDef", "addNpcTaskDef", "addProjectileDef", "addToolDef", "checkFileExit", "clearBiomeDef", "clearItemSkillID", "clearMonsterAIID", "clearOreDef", "copyActor", "copyBlock", "copyCrafting", "copyFurnace", "copyItem", "copyPlot", "copyTask", "delModSlotFile", "delModSlotFileById", "ensureMapHasDefualtMod", "getActorForeignIds", "getActorKey", "getBiomeDef", "getBiomeDefByID", "getBlockDef", "getBlockDefById", "getBlockForeignIds", "getBlockItemDefById", "getBlockKey", "getCraftingDef", "getCraftingDefById", "getCraftingForeignIds", "getCraftingKey", "getCurrentEditMod", "getCurrentEditModDesc", "getCurrentEditModPath", "getCurrentEditModUuid", "getCustomBioemCount", "getCustomBlockCount", "getCustomCraftingCount", "getCustomFurnaceCount", "getCustomItemCount", "getCustomMonsterCount", "getCustomNpcPlotCount", "getCustomNpcTaskCount", "getCustomOreCount", "getEditorEntryDefByID", "getEntryCount", "getEntryDef", "getFoodDefById", "getFurnaceDef", "getFurnaceDefById", "getFurnaceForeignIds", "getFurnaceKey", "getGunDefById", "getItemAllSkillString", "getItemDef", "getItemDefById", "getItemForeignIds", "getItemKey", "getItemSkillDefById", "getModModelDef", "getModModelDefCount", "getMonsterAINum", "getMonsterAIString", "getMonsterAllAIString", "getMonsterDef", "getMonsterDefById", "getNpcPlotDef", "getNpcPlotDefById", "getNpcPlotForeignIds", "getNpcPlotKey", "getNpcTaskDef", "getNpcTaskDefById", "getNpcTaskForeignIds", "getNpcTaskKey", "getOreDef", "getOreDefByID", "getProjectileDefById", "getToolDefById", "isModEditing", "modVersionToStr", "onImagePicked", "onleaveEditCurrentMod", "requestChooseModIcon", "requestCreateActor", "requestCreateBiome", "requestCreateBlock", "requestCreateCrafting", "requestCreateFurnace", "requestCreateItem", "requestCreateMod", "requestCreateOre", "requestCreatePlot", "requestCreateTask", "requestCreateTempMapMod", "requestEditMod", "requestImportPngTexture", "requestModifyActor", "requestModifyBlock", "requestReplaceModIcon", "requestSaveModSetting", "requestSaveTempMapModSetting", "requestSaveUserModAllocatedId", "resetCurrentEditMod", "retriveTempBiomeDef", "retriveTempOreDef", "saveItemSkillID", "saveMonsterAIID", "setActorForeignId", "setBlockForeignId", "setCraftingForeignId", "setFurnaceForeignId", "setItemForeignId", "setNpcPlotForeignId", "setNpcTaskForeignId"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_IdAllocateInfo: BindingModule = BindingModule {
    path: "IdAllocateInfo",
    base: None,
    methods: &[],
    vars: &["idAllocated", "idCountRequset", "idEnd", "idStart", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_IdAllocated: BindingModule = BindingModule {
    path: "IdAllocated",
    base: None,
    methods: &[],
    vars: &["actorIdAllocated", "biomeIdAllocated", "blockIdAllocated", "buffIdAllocated", "craftingIdAllocated", "foodIdAllocated", "furnaceIdAllocated", "horseIdAllocated", "itemIdAllocated", "npcplotIdAllocated", "npctaskIdAllocated", "toolIdAllocated"],
    consts: &[],
    arrays: &[],
};

pub static M_GameModDesc: BindingModule = BindingModule {
    path: "GameModDesc",
    base: None,
    methods: &["new", "new_local"],
    vars: &["allocated_id_count", "apiVersion", "author", "authorUin", "description", "headicon", "iconPath", "modtype", "name", "openedit", "packVersion", "rootDir", "size", "standalone", "uuid"],
    consts: &[],
    arrays: &[],
};

pub static M_ConstAtLua: BindingModule = BindingModule {
    path: "ConstAtLua",
    base: None,
    methods: &[],
    vars: &["cactus_shanghai_beilv", "chongci_yidong_beilv", "default_shanghai_beilv", "falling_shanghai_beilv", "food_beilv", "foodlevel", "houtui_yidong_beilv", "hpmax", "kaijing_sensitivity_xishu", "kaijing_yidong_xishu", "kongshou_shanghai_beilv", "nishui_shanghai_beilv", "planet_cloud_crackperiod", "planet_cloud_delperiod", "planet_cloud_genperiod", "planet_daynight_beilv", "planet_gravity_beilv", "planet_lightatten_beilv", "planet_oxygenhurt_beilv", "planet_oxygenuse_beilv", "planet_safearea_radius", "planet_tili_beilv", "planet_totem_activeage", "planet_totem_pollutionradius", "planet_totem_pollutionspeed", "sneaking_yidong_beilv", "swimming_honey_yidong_beilv", "swimming_yidong_beilv", "tili_action_attack", "tili_action_destroyblock", "tili_action_food2hp", "tili_action_hurt", "tili_action_jump", "tili_action_sprint", "tili_action_sprintjump", "tili_action_swim", "tili_action_walk", "xukong_shanghai_beilv", "xuli_yidong_beilv", "yanjiang_shanghai_beilv", "zhixi_shanghai_beilv"],
    consts: &[],
    arrays: &[],
};

pub static M_LuaInterface: BindingModule = BindingModule {
    path: "LuaInterface",
    base: None,
    methods: &["band", "bnot", "bor", "dofile", "foo", "getAccountName", "getApiId", "getBindedEmailWithEncryption", "getCltTye", "getCltVersion", "getDeviceID", "getLantitude", "getLongtitude", "getOpenString", "getPasswd", "getRoleInfo", "getRoleInfoWithAvatarSkin", "getStdioRoot", "getUin", "get_lua_const", "geturl", "io_close", "io_dir_exsit", "io_line", "io_open", "io_read", "io_write", "isdebug", "ispc", "loadpackage", "log", "lshift", "os_mkdir", "postUseStashExec", "postUseStashPrepare", "postUseStashSetItem", "random", "randomseed", "readline", "rshift", "setRoleInfo", "setRoleInfoWithAvatarSkin"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_GVoiceManager: BindingModule = BindingModule {
    path: "GVoiceManager",
    base: None,
    methods: &["applyMessageKey", "applyMsgKeySuc", "changeNationalRole", "closeMic", "closeSpeaker", "forbidMemberVoice", "getNationalRole", "init", "isInit", "isJoinRoom", "isNationalVoice", "joinNationalRoom", "joinSpectatorRoom", "joinTeamRoom", "joinVoiceRoom", "openMic", "openSpeaker", "quitRoom", "sendToClientChangeRole", "sendToHostChangeRoleResult", "sendToHostVoice", "setAppInfo", "setMode", "setNationalRole"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_TApmManager: BindingModule = BindingModule {
    path: "TApmManager",
    base: None,
    methods: &["markLevelLoad", "putKVI", "putKVS"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_CameraConfig: BindingModule = BindingModule {
    path: "CameraConfig",
    base: None,
    methods: &["copyFrom", "getCameraLookDir", "getCameraPosition", "getFov", "getOption", "isEqual", "setCameraLookDir", "setCameraPosition", "setFov", "setOption"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MapMarkingMgr: BindingModule = BindingModule {
    path: "MapMarkingMgr",
    base: None,
    methods: &["deleteShape", "newShape", "setShapeColor", "showShape", "updateCircle", "updateLine", "updateRectangle"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_BallConfig: BindingModule = BindingModule {
    path: "BallConfig",
    base: None,
    methods: &["new", "new_local"],
    vars: &["ball_knock_up_motionX", "ball_knock_up_motionY", "ball_knock_up_motionZ", "can_knock_up_motion", "catch_ball_move_ratio", "catch_ball_range", "catch_cd_tick", "charge_move_speed_ratio", "football_way__move_ratio", "hit_ball_motionX", "hit_ball_motionY", "hit_ball_motionZ", "ignore_delay_max_charge", "invalid_catch_tick", "kick_ball_angularX_v", "kick_ball_angularY_v", "kick_ball_angularZ_v", "normal_catch_maxv", "not_onground_tackle_radio", "pass_ball_uint", "pass_ball_uintY", "pb_full_charge_time", "pb_initial_minV", "pb_initial_motionY", "pb_jump_initial_minV", "pb_jump_initial_motionY", "pb_keep_full_charge_time", "pb_offset_motionY", "physXscene_gravity", "phys_Angular_damping", "phys_dynamic_friciton", "phys_linear_damping", "phys_mass", "phys_restitution", "phys_static_friciton", "section_dynamic_friciton", "section_restitution", "section_static_friciton", "shoot_full_charge_time", "shoot_initial_minV", "shoot_initial_motionY", "shoot_jump_initial_minV", "shoot_jump_initial_motionY", "shoot_keep_full_charge_time", "shoot_offset_motionY", "shoot_uint", "shoot_uintY", "strength_charge", "tackle_box_ex_height", "tackle_box_ex_size", "tackle_catch_maxv", "tackle_cd_tick", "tackle_initial_v", "tackle_stop_motion", "threshold"],
    consts: &[],
    arrays: &[],
};

pub static M_RocketConfig: BindingModule = BindingModule {
    path: "RocketConfig",
    base: None,
    methods: &["new", "new_local"],
    vars: &["add_max_v", "add_v", "dismount_state", "drop_v", "flying_ticks", "flying_v", "landing_height", "landing_v", "rotate"],
    consts: &[],
    arrays: &[],
};

pub static M_NpcConfig: BindingModule = BindingModule {
    path: "NpcConfig",
    base: None,
    methods: &[],
    vars: &["namedisplay_dist", "namedisplay_offset_y"],
    consts: &[],
    arrays: &[],
};

pub static M_SurviveGameConfig: BindingModule = BindingModule {
    path: "SurviveGameConfig",
    base: None,
    methods: &[],
    vars: &["ballconfig", "npcconfig", "rocketconfig"],
    consts: &[],
    arrays: &[],
};

pub static M_WorldManager: BindingModule = BindingModule {
    path: "WorldManager",
    base: None,
    methods: &["addBluePrint", "addTotemPoint", "buildBluePrint", "getBaseSettingManager", "getFromWorldID", "getMaterialInfoByBP", "getMaterialNumByBP", "getScriptVar", "getSpawnPoint", "getSurviveGameConfig", "getTotemPointNum", "getWorldTime", "resetRandSeed", "sendScriptVars2Client", "setScriptVar"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_TerrainPrewView: BindingModule = BindingModule {
    path: "TerrainPrewView",
    base: Some("CustomView"),
    methods: &["clearTempWorld", "refreshWorld", "setCenter", "setTempWorld"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_TerrainMonsterPreview: BindingModule = BindingModule {
    path: "TerrainMonsterPreview",
    base: Some("CustomView"),
    methods: &["getNeedAddNumForShowOneMonster", "setBiomeMonster"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_CameraNodeLua: BindingModule = BindingModule {
    path: "CameraNodeLua",
    base: None,
    methods: &[],
    vars: &["pitch", "relatenext", "speed", "start_time", "x", "y", "yaw", "z"],
    consts: &[],
    arrays: &[],
};

pub static M_PlayInfoSoundNode: BindingModule = BindingModule {
    path: "PlayInfoSoundNode",
    base: None,
    methods: &[],
    vars: &["content", "continued_time", "loop", "start_time"],
    consts: &[],
    arrays: &[],
};

pub static M_PlayInfoCharactorNode: BindingModule = BindingModule {
    path: "PlayInfoCharactorNode",
    base: None,
    methods: &[],
    vars: &["content", "continued_time", "front", "pos", "start_time"],
    consts: &[],
    arrays: &[],
};

pub static M_RecordPkgManager: BindingModule = BindingModule {
    path: "RecordPkgManager",
    base: None,
    methods: &["addPatchNum", "clearSound", "delCameraPos", "delCharacter", "delSound", "executePkgToTick", "getCameraCurrentNode", "getCameraNodeByIndex", "getCameraNodeByStartTime", "getCameraNum", "getCharacterByIndex", "getCharacterByStartTime", "getCharacterNum", "getCurrentTime", "getPatchNum", "getPlayCharacterByTime", "getPlaySoundByTime", "getSoundByIndex", "getSoundByStartTime", "getSoundNum", "getSpeed", "getTotalTime", "isEdit", "isPause", "isRecordPlaying", "isRecordStarted", "isRecordVideo", "setCameraPos", "setCharacter", "setCharacterByIndex", "setEdit", "setPause", "setPosToThisCamera", "setSound", "setSoundByIndex", "setSpeed", "testCamera"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_TaskContent: BindingModule = BindingModule {
    path: "TaskContent",
    base: None,
    methods: &[],
    vars: &["completednum", "id", "num", "type"],
    consts: &[],
    arrays: &[],
};

pub static M_TaskInfo: BindingModule = BindingModule {
    path: "TaskInfo",
    base: None,
    methods: &["getTaskContent", "getTaskContentNum"],
    vars: &["contents", "plotid", "state"],
    consts: &[],
    arrays: &[],
};

pub static M_ActorGiant: BindingModule = BindingModule {
    path: "ActorGiant",
    base: Some("ActorBoss"),
    methods: &["setAttackCombo", "setAttackLaser", "setAttackNormal", "setAttackRevengeroar", "setAttackRockwave", "setHP", "setSleep", "setStun", "setTotem", "setTransformState"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ActorHalfGiant: BindingModule = BindingModule {
    path: "ActorHalfGiant",
    base: Some("ActorBoss"),
    methods: &["setBeatGround", "setNormalState", "setSleep"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

/// Custom (imported) model library of 0.53.15 (`CustomModelMgr`): the Lua
/// side queries it for imported actors/blocks; this build has no such
/// library, so the members resolve to stubs (nil results) instead of
/// "attempt to call" errors. Names from the exported symbols of
/// `libAppPlayJNI.so`.
pub static M_CustomModelMgr: BindingModule = BindingModule {
    path: "CustomModelMgr",
    base: None,
    methods: &["addCustomActorBySync", "addCustomItemData", "addCustomModel", "addCustomModelByHostSync", "addDownLoadResArchive", "addModelClass", "addOneModelToClass", "addServerRecordResToLocal", "addToDownloadMapHashMap", "addToDownloadResHashMap", "addToMapLibHashMap", "addToPublicLibHashMap", "addWaitDelCustomItem", "afterLoadMapCustomModelData", "bindCustomAvatar", "checkDefByCustomItem", "checkExistRes", "checkFile", "checkMapCustomItemByClassInfo", "checkRemoveWaitDelCustomItem", "checkSyncCustomModelData", "clearCustomItemByLeaveWorld", "clearDownLoadResArchive", "clearMapLibHashMap", "clearPublicLibHashMap", "clientHasAvatarModel", "closeEditActorModel", "convertCMBySmallRoutine", "copyEquipCustomModel2StudioPath", "copyModelFileByMod", "copyModelFileByModDir", "createAndSaveActor", "createResourceImage", "createResourceImageByFileName", "delCustomAvatar", "delModelClass", "exportSTL", "findCustomActorModelData", "findDownloadHashMap", "findDownloadMapHashMap", "findDownloadResHashMap", "findFileNameMapLibHashMap", "findFileNamePublicLibHashMap", "findItemInfoByParams", "findResIdMapLibHashMap", "findResIdPublicLibHashMap", "findResMd5", "genActorTexture", "getActorBody", "getActorEntity", "getAvatarModel", "getCurEditActorModelType", "getCurEditActorSkinDisplay", "getCurEditActorTemplateInfo", "getCurMapLibDir", "getCustomActorModelData", "getCustomActorModelNum", "getCustomActorSubModelCostomModelNameByIndex", "getCustomActorSubModelCostomModelNum", "getCustomActorSubModelNum", "getCustomAvatarModelData", "getCustomItem", "getCustomItemID", "getCustomItemNum", "getCustomModel", "getCustomModelByIndex", "getCustomModelClassInfo", "getCustomModelClassName", "getCustomModelClassNum", "getCustomModelNum", "getFolderNameByResType", "getFreeId", "getItemInfoByFileName", "getItemInfoByResId", "getItemModel", "getModelIcon", "getOrCreateCurEditActorBody", "getResNameByResId", "getResNameByResIdEx", "getResourceId", "getResourceStatus", "hasAvatarModel", "hasCustomModel", "initFloderIndex", "initMapCustomModelClass", "initMapManifest", "isBlockCM", "isDownLoadResFile", "isDownloadCM", "isSecondaryCreationByEditActor", "isWaitDelCustomItem", "leaveWorld", "loadCustomActor", "loadCustomModelItem", "loadDownLoadResArchive", "loadDownloadSubCMs", "loadEditableCustomActorModel", "loadEquipCustomModel", "loadMapCustomModelData", "loadMapCustomModelDataImpl", "loadMapManifest", "loadOneMapCustomModel", "loadOneMapCustomModelDataImpl", "loadOneModCustomActorRes", "loadOneModCustomRes", "loadOneResCustomModel", "loadResCustomModel", "loadResManifest", "modifyModelClassName", "moveCustomItemClass", "moveModelClass", "onLoadCustomModel", "onSwitchAccountSucceed", "preLoadMapCustomModelData", "publicLibSynToMapLib", "publicLibSynToMapLibImpl", "reEncryptCustomActor", "reEncryptCustomModelData", "reEncryptDownloadModLibRes", "reEncryptDownloadModelRes", "removeActorModelByMod", "removeCustomModel", "removeFromMapLibHashMap", "removeFromPublicLibHashMap", "removeInvalidCustomItemData", "replaceCustomAvatar", "saveAllDownLoadResArchive", "saveCustomActor", "saveCustomModelItem", "saveDownLoadResArchive", "saveMapManifest", "saveMapManifestImpl", "saveOneCMByPacking", "saveResManifest", "setClassInfoByHost", "setCurEditActorModelData", "setCurEditActorOverlayColor", "setCurEditActorSkinDisplay", "setResourceId", "setResourceMd5", "setResourceStatus", "setResourceStatusEx", "syncClassInfoToClient", "syncCustomActorModelData", "syncCustomItemIDs", "syncCustomModelData", "syncCustomModelDataPre", "tick", "update", "updateSyncModelData"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static MODULES: &[&BindingModule] = &[&ROOT, &M_ScriptIntArray, &M_GEOpenContainer, &M_GENeedContainerPassword, &M_GECloseContainer, &M_GEEnchantResult, &M_GERepairResult, &M_GEBackpackChange, &M_GEHttpDownloadProgress, &M_GETraceRouteResult, &M_GEShortcutSelected, &M_GEPlayerAttrChange, &M_GEShowOxygen, &M_GEWorldListChange, &M_GEWorldChange, &M_GEAddBuddyNotify, &M_GEChatData, &M_GEBuddyChat, &M_GEEnterGame, &M_GERegAccount, &M_GELoadProgress, &M_GEAchievementChange, &M_GEAchievementReward, &M_GEAddBuddy, &M_GEUIHide, &M_GENetAnomaly, &M_GENetChange, &M_GEBlockPos, &M_GEMinimapData, &M_GEDownloadWorld, &M_GEInfoTips, &M_GERidingChange, &M_GEEnterLeaveWorld, &M_GEUpdateBossState, &M_GEMissionComplete, &M_GEGameDialogue, &M_GEBlockDialogue, &M_GEOWWatchResult, &M_GEAttentionOWWatchResult, &M_GEPlayersPos, &M_GECompassData, &M_GERoomData, &M_GEPintRoom, &M_GERSData, &M_GEPayData, &M_GELastPing, &M_GESetAccount, &M_GEUseStash, &M_GECustomGameStage, &M_GEGameNotice, &M_GEUpdateChestTree, &M_GEVisitBuddyChest, &M_GEOpenChest, &M_GEShareGiftInfo, &M_GEEventResult, &M_GEMapTransfer, &M_GESyncWorldList, &M_GETPLogin, &M_GETcpMessage, &M_GEWatchADResult, &M_GEMapLoadedResult, &M_GEGasTimerInfo, &M_GEPlayerInfo, &M_GEStatisticInfo, &M_OpenDialogueInfo, &M_sensorRotateInfo, &M_MeasureDistanceInfo, &M_GameEventBody, &M_GameEvent, &M_GameEventQue, &M_BackPackGrid, &M_BaseContainer, &M_PackContainer, &M_ClientWorldContainer, &M_WorldContainer, &M_WorldFurnace, &M_WorldFurnaceOxy, &M_WorldBlueprint, &M_WorldStorageBox, &M_WorldStorageBoxPassword, &M_WorldContainerMgr, &M_BackPack, &M_ActorBuff, &M_ActorAttrib, &M_LivingAttrib, &M_MobAttrib, &M_PlayerAttrib, &M_ActorBody, &M_ClientActor, &M_ActorLiving, &M_ClientPlayer, &M_InteractFuncDef, &M_ClientMob, &M_ActorTrainCar, &M_PlayerControl, &M_PlayerBriefInfo, &M_ClientGame, &M_SimpleLoadingStage, &M_MainMenuStage, &M_SurviveGame, &M_ClientManager, &M_WorldCreateData, &M_WorldDesc, &M_WorldList, &M_RoomDesc, &M_HotRoomDesc, &M_NetInfo, &M_OworldCommentInfo, &M_ClientAccountMgr, &M_BuddyDetail, &M_BuddyChatInfo, &M_BuddyAchievement, &M_BuddyAchievementInfo, &M_BuddyWorldDesc, &M_BuddyChatMsg, &M_NoReadBuddyMsg, &M_AlreadyCreditInfo, &M_NearbyPlayerInfo, &M_BuddyInfo, &M_ClientBuddyMgr, &M_WorldRenderer, &M_World, &M_GameMod, &M_ModDesc, &M_BiomeDef, &M_PlanetBiomeGeneDef, &M_BiomePlantTryDef, &M_OreDef, &M_DropItemDef, &M_ItemDef, &M_BlockDef, &M_ToolDef, &M_ProjectileDef, &M_GunDef, &M_CraftingDef, &M_MonsterDef, &M_MonsterDef_MonsterDef_InteractFuncDef, &M_MonsterDef_InteractFuncDef, &M_AnswerDef, &M_DialogueDef, &M_NpcPlotDef, &M_NpcPlotDef_NpcPlotDef_ConditionDef, &M_NpcPlotDef_ConditionDef, &M_NpcTaskDef, &M_NpcTaskDef_NpcTaskDef_TaskContentDef, &M_NpcTaskDef_TaskContentDef, &M_NpcTaskDef_NpcTaskDef_TaskRewardDef, &M_NpcTaskDef_TaskRewardDef, &M_HorseDef, &M_FoodDef, &M_BuffDef, &M_EnchantDef, &M_EnchantMentDef, &M_FurnaceDef, &M_AchievementDef, &M_RoleDef, &M_RoleSkinDef, &M_AvatarModelDef, &M_AvatarPartModelDef, &M_StorePropDef, &M_MiniCoinDef, &M_StoreHorseDef, &M_HorseAbilityDef, &M_NpcTradeDef, &M_SignInDef, &M_ExtremityScoreDef, &M_HeadIconDef, &M_ChestDef, &M_PlantDef, &M_FruitDef, &M_BookDef, &M_BookSeriesDef, &M_RecycleDef, &M_GameRuleDef, &M_RuleOptionDef, &M_FuncSwitchDef, &M_TaskDef, &M_PlotDef, &M_HotkeyDef, &M_KeyDef, &M_PlantTreesDef, &M_ItemSkillDef, &M_ItemSkillDef_ItemSkillDef_ItemSkillCostsDef, &M_ItemSkillDef_ItemSkillCostsDef, &M_ItemSkillDef_ItemSkillDef_SkillFuncionsDef, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Block_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Block_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Attack_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Attack_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Buff_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Buff_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Drift_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Drift_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Summon_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Summon_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Cure_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Cure_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Throw_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Throw_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_UnlockCraft_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_UnlockCraft_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Interact_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillFunctions_Interact_Def, &M_ItemSkillDef_SkillFuncionsDef_ItemSkillDef_SkillFuncionsDef_SkillFuncionsUnionDef, &M_ItemSkillDef_SkillFuncionsDef_SkillFuncionsUnionDef, &M_ItemSkillDef_SkillFuncionsDef, &M_FileToLoad, &M_ModsToLoad, &M_AntiCrack, &M_PlayActDef, &M_DefManager, &M_ClientActorMgr, &M_GameStatistics, &M_AchievementInfo, &M_AchievementManager, &M_MpGameSurvive, &M_StandaloneServer, &M_GameSurviveRecord, &M_MachineLocation, &M_PlatformSdkManager, &M_SnapshotMgr, &M_SnapshotForShare, &M_AccountItem, &M_UnlockHorse, &M_AccountData, &M_ActorContainerMob, &M_ActorTrader, &M_ActorBoat, &M_ActorRiverLantern, &M_ActorHorse, &M_ActorBall, &M_ActorRocket, &M_ChestInfo, &M_VisitInfo, &M_ChestTreeInfo, &M_ChestGiftItem, &M_ChestGiftInfo, &M_HomeChest, &M_VipInfo, &M_FansData, &M_HttpDownloadMgr, &M_HttpFileUpDownMgr, &M_DebugDataMgr, &M_CutScenesMgr, &M_PermitsManager, &M_UIActorBodyMgr, &M_SnapshotForPC, &M_ClientCSMgr, &M_UpDownWorldInfoPOD, &M_MapInfoHttp, &M_UpDownWorldInfo, &M_WorldBackupInfo, &M_ClientCSOWorld, &M_LuaWebSocket, &M_ModManager, &M_EditorEntryDef, &M_ModModelDef, &M_EditorItemInfo, &M_EditorBlockInfo, &M_EditorActorInfo, &M_ModEditorManager, &M_IdAllocateInfo, &M_IdAllocated, &M_GameModDesc, &M_ConstAtLua, &M_LuaInterface, &M_GVoiceManager, &M_TApmManager, &M_CameraConfig, &M_MapMarkingMgr, &M_BallConfig, &M_RocketConfig, &M_NpcConfig, &M_SurviveGameConfig, &M_WorldManager, &M_TerrainPrewView, &M_TerrainMonsterPreview, &M_CameraNodeLua, &M_PlayInfoSoundNode, &M_PlayInfoCharactorNode, &M_RecordPkgManager, &M_TaskContent, &M_TaskInfo, &M_ActorGiant, &M_ActorHalfGiant, &M_CustomModelMgr];

    /// Names registered with tolua_usertype.
    pub static USERTYPES: &[&str] = &["ACCOUNTWATCH", "AccountData", "AccountItem", "AchievementDef", "AchievementInfo", "AchievementManager", "ActorAttrib", "ActorBall", "ActorBoat", "ActorBody", "ActorBoss", "ActorBuff", "ActorContainerMob", "ActorGiant", "ActorHalfGiant", "ActorHorse", "ActorLiving", "ActorLocoMotion", "ActorRiverLantern", "ActorRocket", "ActorTrader", "ActorTrainCar", "ActorVision", "AlreadyCreditInfo", "AnswerDef", "AntiCrack", "AvatarModelDef", "AvatarPartModelDef", "BackPack", "BackPackGrid", "BallConfig", "BaseContainer", "BiomeDef", "BiomePlantTryDef", "BlockDef", "BookDef", "BookSeriesDef", "BuddyAchievement", "BuddyAchievementInfo", "BuddyChatInfo", "BuddyChatMsg", "BuddyDetail", "BuddyInfo", "BuddyWorldDesc", "BuffDef", "CONTROL_MODE", "CameraConfig", "CameraNodeLua", "ChestDef", "ChestGiftInfo", "ChestGiftItem", "ChestInfo", "ChestTreeInfo", "ChunkRandGen", "ClientAccountMgr", "ClientActor", "ClientActorMgr", "ClientBuddyMgr", "ClientCSMgr", "ClientCSOWorld", "ClientGame", "ClientManager", "ClientMob", "ClientPlayer", "ClientWorldContainer", "ConstAtLua", "ContactPerson", "CraftingDef", "CustomView", "CutScenesMgr", "DebugDataMgr", "DefManager", "DialogueDef", "DropItemDef", "EQUIP_SLOT_TYPE", "EditorActorInfo", "EditorBlockInfo", "EditorEntryDef", "EditorItemInfo", "EnchantDef", "EnchantMentDef", "ExtremityScoreDef", "FansData", "FileToLoad", "FoodDef", "FruitDef", "FuncSwitchDef", "FurnaceDef", "GEAchievementChange", "GEAchievementReward", "GEAddBuddy", "GEAddBuddyNotify", "GEAttentionOWWatchResult", "GEBackpackChange", "GEBlockDialogue", "GEBlockPos", "GEBuddyChat", "GEChatData", "GECloseContainer", "GECompassData", "GECustomGameStage", "GEDownloadWorld", "GEEnchantResult", "GEEnterGame", "GEEnterLeaveWorld", "GEEventResult", "GEGameDialogue", "GEGameNotice", "GEGasTimerInfo", "GEHttpDownloadProgress", "GEInfoTips", "GELastPing", "GELoadProgress", "GEMapLoadedResult", "GEMapTransfer", "GEMinimapData", "GEMissionComplete", "GENeedContainerPassword", "GENetAnomaly", "GENetChange", "GEOWWatchResult", "GEOpenChest", "GEOpenContainer", "GEPayData", "GEPintRoom", "GEPlayerAttrChange", "GEPlayerInfo", "GEPlayersPos", "GERSData", "GERegAccount", "GERepairResult", "GERidingChange", "GERoomData", "GESetAccount", "GEShareGiftInfo", "GEShortcutSelected", "GEShowOxygen", "GEStatisticInfo", "GESyncWorldList", "GETPLogin", "GETcpMessage", "GETraceRouteResult", "GEUIHide", "GEUpdateBossState", "GEUpdateChestTree", "GEUseStash", "GEVisitBuddyChest", "GEWatchADResult", "GEWorldChange", "GEWorldListChange", "GSOUND_TYPE", "GVoiceManager", "GameEvent", "GameEventBody", "GameEventQue", "GameMod", "GameModDesc", "GameRuleDef", "GameStatistics", "GameSurviveRecord", "GunDef", "HeadIconDef", "HomeChest", "HorseAbilityDef", "HorseDef", "HotRoomDesc", "HotkeyDef", "HttpDownloadMgr", "HttpFileUpDownMgr", "IdAllocateInfo", "IdAllocated", "InteractFuncDef", "ItemDef", "ItemSkillDef", "ItemSkillDef::ItemSkillCostsDef", "ItemSkillDef::SkillFuncionsDef", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Attack_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Block_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Buff_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Cure_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Drift_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Interact_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Summon_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_Throw_Def", "ItemSkillDef::SkillFuncionsDef::ItemSkillFunctions_UnlockCraft_Def", "ItemSkillDef::SkillFuncionsDef::SkillFuncionsUnionDef", "KeyDef", "LivingAttrib", "LoadStepCounter", "LuaInterface", "LuaWebSocket", "MODATTRIB_TYPE", "MachineLocation", "MainMenuStage", "MapInfoHttp", "MapMarkingMgr", "MeasureDistanceInfo", "MiniCoinDef", "MobAttrib", "ModDesc", "ModEditorManager", "ModManager", "ModModelDef", "ModelView", "ModsToLoad", "MonsterDef", "MonsterDef::InteractFuncDef", "MpGameSurvive", "NearbyPlayerInfo", "NetInfo", "NoReadBuddyMsg", "NpcConfig", "NpcPlotDef", "NpcPlotDef::ConditionDef", "NpcTaskDef", "NpcTaskDef::TaskContentDef", "NpcTaskDef::TaskRewardDef", "NpcTradeDef", "OWORLD", "OWWATCHRES", "Ogre::ColourValue", "Ogre::HUIRES", "Ogre::ISound", "Ogre::Singleton<CutScenesMgr>", "Ogre::Singleton<DebugDataMgr>", "Ogre::Singleton<ModEditorManager>", "Ogre::Singleton<ModManager>", "Ogre::String", "Ogre::TextureData", "Ogre::Vector3", "OpenDialogueInfo", "OreDef", "OworldCommentInfo", "PackContainer", "PermitsManager", "PlanetBiomeGeneDef", "PlantDef", "PlantTreesDef", "PlatformSdkManager", "PlayActDef", "PlayInfoCharactorNode", "PlayInfoSoundNode", "PlayerAttrib", "PlayerBriefInfo", "PlayerControl", "PlotDef", "ProjectileDef", "QQLOGININFO", "RecordPkgManager", "RecycleDef", "RocketConfig", "RoleDef", "RoleSkinDef", "RoomDesc", "RuleOptionDef", "STAMINA_METHOD", "ScriptIntArray", "SignInDef", "SimpleLoadingStage", "SnapshotForPC", "SnapshotForShare", "SnapshotMgr", "StandaloneServer", "StoreHorseDef", "StorePropDef", "SurviveGame", "SurviveGameConfig", "TApmManager", "TaskContent", "TaskDef", "TaskInfo", "TerrainMonsterPreview", "TerrainPrewView", "ToolDef", "UIActorBodyMgr", "UnlockHorse", "UpDownWorldInfo", "UpDownWorldInfoPOD", "VipInfo", "VisitInfo", "WATCHOWRES", "WCoord", "WORLD_ID", "World", "WorldBackupInfo", "WorldBlueprint", "WorldContainer", "WorldContainerMgr", "WorldCreateData", "WorldDesc", "WorldFurnace", "WorldFurnaceOxy", "WorldList", "WorldManager", "WorldProxy", "WorldRenderer", "WorldStorageBox", "WorldStorageBoxPassword", "sensorRotateInfo", "size_t", "std::map<_uint32,std::string>", "std::map<int,int>", "std::vector<AnswerDef>", "std::vector<BuddyAchievement>", "std::vector<BuddyWorldDesc>", "std::vector<ClientActor*>", "std::vector<DialogueDef>", "std::vector<ItemSkillDef::ItemSkillCostsDef>", "std::vector<ItemSkillDef::SkillFuncionsDef>", "std::vector<NpcPlotDef::ConditionDef>", "std::vector<NpcTaskDef::TaskContentDef>", "std::vector<NpcTaskDef::TaskRewardDef>", "std::vector<OWORLD>", "std::vector<TaskContent>", "std::vector<WCoord>", "std::vector<int>", "std::vector<std::string>", "tdr_ulonglong"];
}

pub mod ui {
    use super::*;
// Rebuilt from the binary's tolua++ registration function `tolua_UITolua_open`
pub static ROOT: BindingModule = BindingModule {
    path: "",
    base: None,
    methods: &["ChangeCursorState", "CopyToMemory", "CreateButton", "FindButton", "FindFontString", "FindTexture", "GetControlKeyCode", "GetCurrentCursor", "GetCurrentCursorLevel", "GetCurrentDialogFrame", "GetCursorPosX", "GetCursorPosY", "GetFontTextWidth", "GetScreenHeight", "GetScreenScaleX", "GetScreenScaleY", "GetScreenUIScale", "GetScreenUIScaleX", "GetScreenUIScaleY", "GetScreenWidth", "HideUIPanel", "IsAlpha", "IsAltPress", "IsCtrlPress", "IsDigit", "IsInExistence", "IsPrint", "IsShiftPress", "Log", "Ogre__CheckHasPermission", "Ogre__SendTextMessage", "SetCurrentCursor", "ShowUIPanel", "UIBeginDrag", "UIEndDrag", "UIIsInDragState", "addChangedFrames", "bitband", "closePopWin", "getRand", "isAlreadyExistFrame", "isFiliation", "isInVisibleArea", "isKeyPressed", "isPointInFrame", "isTwoFrameXConflict", "playUISound", "pushUnCloseWin", "replaceFaceString", "updateHeadBindingFrame", "SetTextColor", "SetFontType", "SetShadowColor"],
    vars: &["DEFAULT_UI_HEIGHT", "DEFAULT_UI_WIDTH"],
    consts: &[("DevicePermission_Camera", 0.0), ("DevicePermission_Contacts", 1.0), ("DevicePermission_Location", 2.0), ("EDIT_EVENT_CHAR", 0.0), ("EDIT_EVENT_KEY", 1.0)],
    arrays: &[],
};

pub static M_UIObject: BindingModule = BindingModule {
    path: "UIObject",
    base: None,
    methods: &["GetName", "SetName"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_tagRect_ToLua: BindingModule = BindingModule {
    path: "tagRect_ToLua",
    base: None,
    methods: &["empty", "getHeight", "getWidth", "new_local"],
    vars: &["m_nBottom", "m_nLeft", "m_nRight", "m_nTop"],
    consts: &[],
    arrays: &[],
};

pub static M_LayoutFrame: BindingModule = BindingModule {
    path: "LayoutFrame",
    base: Some("UIObject"),
    // `GetScale` / `SetScale` are used on frames by the shipped UI scripts
    // (`LoginFrame_OnUpdate`) although the registration trace only lists them
    // for `FontString`; they are provided here as well.
    // `clearLine` / `AddLine` / `AddStringToHistory` / `setDealMsg` / `resetOffsetPos`
    // are LineFrame / SlidingFrame members the scripts also call through the
    // `EmptyFrame` fallback or on plain frames (`AchievementLine:clearLine()`,
    // the works lists' `setDealMsg`)
    methods: &["Active", "AddLine", "AddRelFrame", "AddStringToHistory", "CalAbsRect", "clearLine", "getDealMsg", "GetAnchorOffsetX", "GetAnchorOffsetY", "GetBottom", "GetHeight", "GetLeft", "GetParent", "GetParentFrame", "GetRealBottom", "GetRealHeight", "GetRealLeft", "GetRealRight", "GetRealTop", "GetRealWidth", "GetRight", "GetScale", "GetSelfScale", "GetTextExtentHeight", "GetTextExtentWidth", "GetTop", "GetWidth", "Hide", "IsShown", "IsShownSelf", "SetAnchorOffset", "SetHeight", "SetHeightEx", "SetPoint", "SetScale", "SetSelfScale", "SetSize", "SetSizeNoRecal", "SetWidth", "SetWidthEx", "Show", "extendRect", "getAbsRect", "getRootFrameName", "removeRelFrames", "resetOffsetPos", "resizeRect", "setAbsRect", "setDealMsg", "setInputTransparent"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_FontInstance: BindingModule = BindingModule {
    path: "FontInstance",
    base: None,
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_FontString: BindingModule = BindingModule {
    path: "FontString",
    base: Some("LayoutFrame"),
    methods: &["GetBlendAlpha", "GetBuffStart", "GetBuffTotal", "GetRelHeight", "GetRelWidth", "GetScale", "GetText", "GetTextExtentHeight", "GetTextExtentWidth", "SetBlendAlpha", "SetBufferTimer", "SetScale", "SetScrollNumber", "SetScrollNumberWithUint", "SetShadowBlendAlpha", "SetShadowColor", "SetText", "SetTextColor"],
    vars: &["__FontInstance__"],
    consts: &[],
    arrays: &[],
};

/// Texture regions. The original client bound their methods on the C++
/// texture class (not in the `tolua_usertype` list); the port resolves a
/// texture handle through this module: `LayoutFrame` members plus the texture
/// `(root)` methods.
pub static M_Texture: BindingModule = BindingModule {
    path: "Texture",
    base: Some("LayoutFrame"),
    methods: &["ChangeTextureTemplate", "ChangeTexUVWidth", "GetAlpha", "GetAngle", "GetBlendAlpha", "GetRelHeight", "GetRelWidth", "GetTextureHuires", "IsGray", "MirrorHorizontally", "MirrorVertically", "SetAlpha", "SetAngle", "SetBlendAlpha", "SetFaceTexRelUV", "SetFaceTexture", "SetFaceTexture2", "SetFaceTexUV", "SetGray", "SetModAlpha", "SetTexRelUV", "SetTexture", "SetTextureHuires", "SetTextureHuiresXml", "SetTextureMainlandOrOverseas", "SetTextureTemplate", "SetTexUV"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

/// Hand-adjusted: `Setfilterstring` (sensitive-word filter flag of a label)
/// is called on frames and labels alike (`name:Setfilterstring(text)` in
/// `advancedset.lua`); the trace did not record it.
pub static M_UI_ROOT: BindingModule = BindingModule {
    path: "(root)",
    base: None,
    methods: &["Setfilterstring", "UpdateLayout", "UIEndDrag", "UIStartDrag", "AddText", "ChangeTexUVWidth", "ChangeTextureTemplate", "Clear", "GetAccurateViewLines", "GetAlpha", "GetAngle", "GetBlendAlpha", "GetDispPos", "GetDispPosX", "GetEndDispPos", "GetLineHeight", "GetLineWidth", "GetMaxValue", "GetMinValue", "GetStartDispPos", "GetTextExtentHeight", "GetTextExtentWidth", "GetTextLines", "GetTextureHuires", "GetTotalHeight", "GetValue1", "GetValue2", "GetViewLines", "IncrDispPos", "IsGray", "IsPlayAlphaAnim", "ReplacePartialText", "ScrollDown", "ScrollEnd", "ScrollFirst", "ScrollUp", "SetAlpha", "SetAngle", "SetAutoExtend", "SetBlendAlpha", "SetColor", "SetDispPos", "SetDispPosX", "SetFaceTexRelUV", "SetFaceTexUV", "SetFaceTexture", "SetFontType", "SetGray", "SetLinkTextColor", "SetMaskColor", "SetMaxValue", "SetMinValue", "SetOverlay", "SetShadowColor", "SetTexRelUV", "SetTexUV", "SetText", "SetTexture", "SetTextureHuires", "SetTextureHuiresXml", "SetTextureTemplate", "SetUVAnimation", "SetValue1", "SetValue2", "StartAlphaAmin", "StopAlphaAmin", "StopUVAnim", "addBackgroundEffect", "bindActorToAnchor", "clearHistory", "deleteBackgroundEffect", "getActorOnScreenPoint", "getActorPosX", "getActorPosY", "getActorbody", "getFaceHeight", "getFaceWidth", "getLineRealWidth", "getLineWidth", "getLinkTextRect", "getModelAngle", "getPointToScreen", "getRelHeight", "getRelWidth", "getRotateAngle", "playActorAnim", "playEffect", "resizeRect", "resizeRichHeight", "resizeRichWidth", "resizeText", "setAbsRect", "setActorCollide", "setActorPosition", "setActorScale", "setBackground", "setCameraFov", "setCameraLookAt", "setCameraWidthFov", "setCenterLine", "setCursorNormal", "setMask", "setModelAngle", "setRotateAngle", "setRotateSpeed", "setTwoFaceInterval", "setUvType", "stopEffect", "SetTextColor"],
    vars: &["agSwitch", "xAngle", "yAngle", "zAngle"],
    consts: &[],
    arrays: &[],
};

pub static M_CustomView: BindingModule = BindingModule {
    path: "CustomView",
    base: Some("LayoutFrame"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_Frame: BindingModule = BindingModule {
    path: "Frame",
    base: Some("LayoutFrame"),
    methods: &["AddLevelRecursive", "EndMoveFrame", "GetBackDropBlendAlpha", "GetClientID", "GetClientString", "GetClientUserData", "GetClientUserDataLL", "GetFrameLevel", "GetRealHeight2", "GetRealWidth2", "GetRelHeight", "GetRelWidth", "IsRehide", "IsReshow", "MoveFrame", "RegisterEvent", "SetBackDropAttr", "SetBackDropBlendAlpha", "SetBackDropBorderTex", "SetBackDropColor", "SetBackDropEdgeTex", "SetBlendAlpha", "SetClientID", "SetClientString", "SetClientUserData", "SetClientUserDataLL", "SetClipByParentState", "SetClipState", "setDisable", "SetFrameLevel", "SetFrameStrataInt", "setRenderInfoPhysx", "SetSelfScale", "setTipsTex", "setUpdateTime", "UnRegisterEvent"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_Button: BindingModule = BindingModule {
    path: "Button",
    base: Some("Frame"),
    methods: &["Checked", "ClearPushState", "CopyCooldownMembers", "DisChecked", "DisHighlight", "Disable", "Enable", "GetAngle", "GetCoolStart", "GetCoolTotal", "GetPushedState", "GetText", "Highlight", "IsChecked", "IsCooldown", "IsEnable", "IsHighlight", "OnMouseDown", "OnMouseUp", "SetAngle", "SetChecked", "SetCooldownTextureRect", "SetCooldownTimer", "SetPushedState", "SetText", "SetTextColor", "SwapCooldownMembers"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_EditBox: BindingModule = BindingModule {
    path: "EditBox",
    base: Some("Frame"),
    methods: &["AddStringToHistory", "AddText", "Clear", "GetCursorColor", "GetDefaultText", "GetText", "GetPassWord", "GetSelctTexLen", "GetTextExtentWidth", "IsAnyTextSelect", "ReplaceSelectText", "SelectAllText", "SetCursorColor", "SetDefaultText", "SetPassword", "SetText", "SetTextColor", "clearHistory", "enableEdit", "enableIME", "getCursorPos", "getSelBegin", "setCursorPos", "setMaxChar", "setSelBegin"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ScrollFrame: BindingModule = BindingModule {
    path: "ScrollFrame",
    base: Some("Frame"),
    methods: &["CalHorizonalScrollRange", "CalVerticalScrollRange", "GetHorizonalOffset", "GetHorizonalScrollRange", "GetValueStep", "GetVerticalOffset", "GetVerticalScrollRange", "IncreaseHorizonalScroll", "IncreaseScrollChildRect", "IncreaseVerticalScroll", "ResetChildAnchor", "SetHorizonalScroll", "SetHorizonalScrollRange", "SetScrollChildRect", "SetValueStep", "SetVerticalScroll", "SetVerticalScrollRange"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

/// Hand-adjusted: `SetValueStep` is also called on sliders
/// (`bar:SetValueStep(0.1)` in `camera.lua`); the trace only recorded it for
/// `ScrollFrame`.
pub static M_Slider: BindingModule = BindingModule {
    path: "Slider",
    base: Some("Frame"),
    methods: &["SetValueStep", "GetLastValue", "GetMaxValue", "GetMinValue", "GetValue", "GetValueStep", "SetMaxValue", "SetMinValue", "SetValue"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ListBox: BindingModule = BindingModule {
    path: "ListBox",
    base: Some("Frame"),
    methods: &["AddGroup", "GetItemFrame", "IsGroupOpen", "Resize", "SetFilterFunc", "SetGroupHeaderHeight", "SetItemHeight", "SetItemTemplate", "SetViewPos", "ToggleGroupOpen", "updatePos"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_DrawLineFrame: BindingModule = BindingModule {
    path: "DrawLineFrame",
    base: Some("LayoutFrame"),
    methods: &["AddPoint", "ClearDrawPointList", "SetDrawPointList"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

/// `ListViewFrame`: the table view of the 0.5x client (cells from the Lua
/// data source, recycled through `dequeueCell`).
pub static M_ListViewFrame: BindingModule = BindingModule {
    path: "ListViewFrame",
    base: Some("Frame"),
    methods: &["GetCurPageIndex", "GetDirection", "cellAtIndex", "dequeueCell", "getCurOffsetY", "getDirCellAtIndex", "getDirection", "initData", "insertCellAtIndex", "removeCellAtIndex", "scrollTo", "scrollToBottom", "scrollToTop", "setBounceable", "setCurOffsetY", "setDealMsg", "setDirection", "setPaddingY", "setTouchEnabled", "updateCellAtIndex"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

/// `SafeEditBox` / `SafeMultiEditBox` (input boxes with the text filter) are
/// EditBoxes with the same script API; everything resolves through the base.
pub static M_SafeEditBox: BindingModule = BindingModule {
    path: "SafeEditBox",
    base: Some("EditBox"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SafeMultiEditBox: BindingModule = BindingModule {
    path: "SafeMultiEditBox",
    base: Some("MultiEditBox"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_MultiEditBox: BindingModule = BindingModule {
    path: "MultiEditBox",
    base: Some("Frame"),
    methods: &["AddText", "Clear", "GetText", "SelectAllText", "SetDefaultText", "SetSliderValue", "SetText", "SetTextColor", "enableEdit", "enableIME", "getCursorPos", "getSelBegin", "getTextBegin", "getTextCount", "getTextEnd", "getTextIndexFromRichCharIndex", "setCursorPos", "setMaxWordCount", "setSelBegin"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_IconBar: BindingModule = BindingModule {
    path: "IconBar",
    base: Some("Frame"),
    methods: &["SetBackgroundIcon", "SetCurValue", "ShowSpecialIcon"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

/// Hand-adjusted: the scripts drive a progress bar with the `Slider` API
/// (`progressBar:SetValue(0)`, `SetMinValue`, `SetMaxValue`), so the bar is a
/// slider in the class tree (the trace only recorded it as a frame).
pub static M_ProgressBar: BindingModule = BindingModule {
    path: "ProgressBar",
    base: Some("Slider"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SlidingFrame: BindingModule = BindingModule {
    path: "SlidingFrame",
    base: Some("Frame"),
    methods: &["getCanMoveBottomDistance", "getCanMoveLeftDistance", "getCanMoveRightDistance", "getCanMoveTopDistance", "getCurOffsetX", "getCurOffsetY", "resetOffsetPos", "setCurOffsetX", "setCurOffsetY", "setDealMsg", "setMovestartX", "setMovestartY", "setSlidingPlaneSize", "setSlidingX", "setSlidingY"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_SlidingScaleFrame: BindingModule = BindingModule {
    path: "SlidingScaleFrame",
    base: Some("Frame"),
    methods: &[],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_LineFrame: BindingModule = BindingModule {
    path: "LineFrame",
    base: Some("Frame"),
    methods: &["AddLine", "clearLine"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_LineShape: BindingModule = BindingModule {
    path: "LineShape",
    base: Some("LayoutFrame"),
    methods: &["SetCircle", "SetColor", "SetDotted", "SetLine"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_HollowShade: BindingModule = BindingModule {
    path: "HollowShade",
    base: Some("Frame"),
    methods: &["SetShadeRect"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_FrameManager: BindingModule = BindingModule {
    path: "FrameManager",
    base: None,
    methods: &["BringFrameAboveFrame", "EnableAccelerator", "FindLayoutFrame", "ForceUpdateFramePos", "GetEditMode", "GetFrameByIndex", "GetFrameCount", "GetScreenScale", "GetScreenScaleX", "GetScreenScaleY", "SetLayoutFrameToGlobal", "frameHide", "frameShow", "getCurEditBox", "hideAllFrame", "setCurEditBox", "CreateFrameByTemplate"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_LuaColorRGBA: BindingModule = BindingModule {
    path: "LuaColorRGBA",
    base: None,
    methods: &["new", "new_local"],
    vars: &["a", "b", "g", "r"],
    consts: &[],
    arrays: &[],
};

pub static M_QRCode: BindingModule = BindingModule {
    path: "QRCode",
    base: None,
    methods: &["EncodeStringToPngFile"],
    vars: &[],
    consts: &[],
    arrays: &[],
};

pub static M_ContactPerson: BindingModule = BindingModule {
    path: "ContactPerson",
    base: None,
    methods: &["new", "new_local"],
    vars: &["name", "phone"],
    consts: &[],
    arrays: &[],
};

pub static MODULES: &[&BindingModule] = &[&ROOT, &M_UI_ROOT, &M_UIObject, &M_tagRect_ToLua, &M_LayoutFrame, &M_FontInstance, &M_FontString, &M_Texture, &M_CustomView, &M_Frame, &M_Button, &M_EditBox, &M_ScrollFrame, &M_Slider, &M_ListBox, &M_DrawLineFrame, &M_MultiEditBox, &M_SafeEditBox, &M_SafeMultiEditBox, &M_ListViewFrame, &M_IconBar, &M_ProgressBar, &M_SlidingFrame, &M_SlidingScaleFrame, &M_LineFrame, &M_LineShape, &M_HollowShade, &M_FrameManager, &M_LuaColorRGBA, &M_QRCode, &M_ContactPerson];

    /// Names registered with tolua_usertype.
    pub static USERTYPES: &[&str] = &["ActorBody", "Button", "ContactPerson", "CustomView", "DoubleSlider", "DrawLineFrame", "EditBox", "FontInstance", "FontString", "Frame", "FrameManager", "HollowShade", "IconBar", "LayoutFrame", "LineFrame", "LineShape", "ListBox", "LuaColorRGBA", "ModelAngle", "ModelView", "MultiEditBox", "Ogre::ColorQuad", "Ogre::HUIRES", "ProgressBar", "QRCode", "RichText", "SafeEditBox", "SafeMultiEditBox", "ListViewFrame", "ScrollFrame", "Slider", "SlidingFrame", "SlidingScaleFrame", "Texture", "UIObject", "std::deque<Ogre::Point2D>", "tagRect_ToLua"];
}

/// All modules of the game-layer binding (ClientToLuaM), including the root module.
pub static ALL_CLIENT: &[&BindingModule] = client::MODULES;
/// All modules of the UI binding (UITolua), including the root module.
pub static ALL_UI: &[&BindingModule] = ui::MODULES;
