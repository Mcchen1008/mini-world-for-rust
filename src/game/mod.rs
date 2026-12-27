//! Game layer — the classes that lived in the global namespace of the
//! original engine (`World`, `Chunk`, `Block`, `ClientActor`, `PlayerControl`,
//! `BackPack`, `DefManager`, `ClientManager`, `GameUI`, …).
//!
//! Modules:
//!
//! | module      | original classes                                           |
//! |-------------|------------------------------------------------------------|
//! | [`def`]     | `DefManager`, `*Def` tables loaded from `assets/csvdef`      |
//! | [`world`]   | `World`, `Chunk`, `ChunkGenerator`, `Ecosystem`, `Block`    |
//! | [`actor`]   | `ClientActorMgr`, `ClientActor`, `ActorLiving`, AI tasks     |
//! | [`player`]  | `PlayerControl` (Lua `CurMainPlayer`)                      |
//! | [`item`]    | `BackPack`, `BackPackGrid`, `BaseContainer`, `WorldContainer` |
//! | [`event`]   | `GameEvent`, `GameEventQue`, `GE_*` ids                     |
//! | [`game`]    | `ClientGame`, `SimpleLoadingStage`, `MainMenuStage`, `SurviveGame` |
//! | [`manager`] | `ClientManager` (Lua `ClientMgr`)                           |
//! | [`camera`]  | `CameraManager`, `GameCamera`, `CameraConfig`               |
//! | [`ui`]      | `GameUI`, `FrameManager`, `UIObject`, `Frame`, `Button`, …    |
//! | [`net`]     | `GameNetManager`, `ClientCSMgr`, `RoomClient`, `LuaWebSocket` |
//! | [`account`],[`permits`],[`record`],[`snapshot`] | account / buddy / permit managers |
//!
//! Physics: the original linked PhysX 3.4 (`Ogre::PhysXManager`,
//! `Ogre::PhysXScene`, character controller). The world here uses its own
//! voxel collision (see [`world::physics`]) with the same `MoveCollide`
//! semantics from `blockdef.csv`.

pub mod account;
pub mod actor;
pub mod camera;
pub mod def;
pub mod event;
pub mod game;
pub mod item;
pub mod manager;
pub mod net;
pub mod permits;
pub mod player;
pub mod record;
pub mod snapshot;
pub mod ui;
pub mod world;

/// Map ids as used by `World::getCurMapID()` (`MAPID_*` in common.lua).
pub mod map_id {
    pub const GROUND: i32 = 0;
    pub const EARTH_CORE: i32 = 1;
    pub const PLANET_SPACE: i32 = 2;
    pub const THE_AFTERMATH: i32 = 3;
}

/// Game mode names understood by `ClientMgr:gotoGame()`.
pub mod stage {
    pub const SIMPLE_LOADING: &str = "SimpleLoadingStage";
    pub const MAIN_MENU: &str = "MainMenuStage";
    pub const SURVIVE_GAME: &str = "SurviveGame";
    pub const NONE: &str = "none";
}
