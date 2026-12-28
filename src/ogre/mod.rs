//! Ogre core engine layer.
//!
//! Mirrors the `Ogre::` namespace of the original engine: math, logging,
//! timers, input, file/resource management, rendering, sound, scripting and
//! the `Root`/`Application` bootstrap. Modules that the original implemented
//! with third-party libraries are re-created here in pure Rust (TiXml →
//! [`xml`], lodepng → [`resource`], Ogre::CSVParser → [`csv`], …).

pub mod app;
pub mod csv;
pub mod engine;
pub mod filesystem;
pub mod input;
#[cfg(test)]
pub mod http_test_support;
pub mod log;
pub mod math;
pub mod net;
pub mod render;
pub mod resource;
pub mod root;
pub mod script_vm;
pub mod sound;
pub mod thread;
pub mod timer;
pub mod xml;

pub use root::Root;

/// Standard millisecond tick used by `Ogre::Timer` and all game timestamps.
pub type Ms = i64;
