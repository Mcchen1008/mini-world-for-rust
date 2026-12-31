//!
//! Utility modules shared by the engine core, the game layer and Lua bindings.
//!
//! Each of these replaces something the original engine either linked
//! statically (xxtea, md5, base64), implemented in `Ogre::StringUtil` /
//! `Ogre::CharacterCodingUtf8`, or got from the C runtime.

pub mod base64;
pub mod drand48;
pub mod gbk_table;
pub mod md5;
pub mod rng;
pub mod text;
pub mod xxtea;

pub use rng::RandomGenerator;
pub use text::{fnv1a, number_to_string, url_escape};
