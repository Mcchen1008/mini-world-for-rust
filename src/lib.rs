//! MiniWorld engine — a Rust re-implementation of the `AppPlay` engine that
//! powers the original MiniWorld 0.30.0 client.
//!
//! The original client is a native C++ engine (`libAppPlayJNI.so`, core
//! namespace `Ogre`, game classes in the global namespace) driven by roughly
//! 263k lines of game-play Lua. This crate re-creates the same architecture:
//!
//! | original (C++)                      | this crate                      |
//! |--------------------------------------|---------------------------------|
//! | `Ogre::*` core (Root, Timer, Input…)  | [`ogre`]                        |
//! | global-namespace game classes         | [`game`]                        |
//! | tolua++ `ClientToLuaM` / `UITolua`    | [`lua_bindings`]                |
//! | `Java_*` JNI host (AppPlayBaseActivity)| [`platform`] + [`ogre::app`]    |
//! | FMOD / RakNet / PhysX / lodepng / TiXml | replaced (see module docs)   |
//!
//! Scripts keep working unchanged: the Lua VM is LuaJIT (Lua 5.1 semantics,
//! like the original "Lua 5.1+rvm"), and every native Lua name that existed
//! in the original binding is registered from a catalog recovered from the
//! original binary (see [`lua_bindings::catalog`]).

pub mod game;
pub mod lua_bindings;
pub mod ogre;
pub mod platform;
pub mod util;

pub const ENGINE_NAME: &str = "AppPlay";
pub const ENGINE_VERSION: &str = "0.30.0-rs";
pub const CLIENT_VERSION: i32 = 7680;

pub use ogre::app::App;
pub use ogre::engine::{Engine, Object};
pub use ogre::script_vm::ScriptVm;
