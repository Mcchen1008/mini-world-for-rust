//! Software voxel world renderer — the original drew GLES2 chunk meshes; this
//! port rasterises the surface faces around the camera back-to-front into the
//! same canvas the UI layer draws onto.
//!
//! * **Block textures** come straight from the original resources:
//!   `blocks/<Texture1>.png`, or `<Texture1>_top.png` / `<Texture1>_side.png`
//!   when a block has separate faces (grass, logs); `Texture2` is the side and
//!   bottom texture of blocks such as farmland. Texture group `2` is cut out
//!   (leaves), plants (`TextureGroup 2` with no collision) are two diagonal
//!   cut-out quads instead of a cube.
//! * **Animated strips**: a texture taller than it is wide with an integral
//!   ratio (`water_still.png` is 64 x 2560 = 40 frames) is sampled one frame
//!   at a time, advancing with the game clock.
//! * **Water** is translucent and its surface sits at 14/16 of the block.
//! * **Sky**: gradient, a drifting blocky cloud layer and the sun, drawn
//!   before the world so terrain covers them.
//! * **Player**: still a block figure (the original's skinned mesh format is
//!   not ported), but every face samples the original skin atlas
//!   (`entity/player/player12/body.png` with the eyes of `face.png`), the
//!   torso and legs are tinted into a shirt and trousers, and arms and legs
//!   swing while walking, spread when airborne and the head follows the
//!   camera pitch.

use std::collections::HashMap;
use std::sync::Arc;

use crate::game::camera::{CameraBasis, CameraManager};
use crate::game::def::DefManager;
use crate::game::world::physics::{is_liquid, BLOCK_SIZE};
use crate::game::world::{World, WORLD_HEIGHT};
use crate::ogre::filesystem::FileSystem;
use crate::ogre::math::{IVec3, Vec2, Vec3};
use crate::ogre::render::actor::{push_actor, ActorDraw, ActorLight, ModelCache};
use crate::ogre::render::light::{self, LightGrid};
use crate::ogre::render::particles::ParticleSystem;
use crate::ogre::render::texture::Tex;
use crate::ogre::render::{Canvas, Color, IntRect};
use crate::ogre::resource::TextureCache;

/// Sky colour at the top of the screen and at the horizon.
const SKY_TOP: Color = Color::new(0.38, 0.64, 0.96, 1.0);
const SKY_HORIZON: Color = Color::new(0.80, 0.90, 0.99, 1.0);
/// Night sky.
const NIGHT_TOP: Color = Color::new(0.02, 0.03, 0.08, 1.0);
const NIGHT_HORIZON: Color = Color::new(0.05, 0.07, 0.14, 1.0);
/// Blocks within this radius (in chunks of 16) around the camera are drawn.
const CHUNK_RADIUS: i32 = 2;
/// Vertical window (in blocks) scanned around the camera each frame.
const Y_WINDOW: i32 = 28;
/// Safety cap on faces per frame.
const MAX_FACES: usize = 90_000;
/// Block ids below this are classified through per-frame tables.
const LIQUID_TABLE: usize = 4096;
/// Liquid surfaces sit at 14/16 of the block height, as in the original.
const LIQUID_HEIGHT: f32 = 0.875;
/// Opacity of a liquid face.
const LIQUID_ALPHA: f32 = 0.72;
/// Frames per second of animated texture strips (water).
const ANIM_FPS: f32 = 7.0;
/// Cloud layer: blocks above the eye, blocks per cloud cell, cells per tile.
const CLOUD_BLOCKS_ABOVE_EYE: f32 = 72.0;
const CLOUD_CELL_BLOCKS: f32 = 8.0;
const CLOUD_TILE: usize = 64;
/// Cloud drift in cells per second (8 blocks per cell).
const CLOUD_DRIFT: f32 = 0.12;
/// Direction of the sun in world space (normalised on first use).
const SUN_DIR: Vec3 = Vec3::new(0.62, 0.66, 0.42);
/// Opacity of a cloud cell.
const CLOUD_ALPHA: f32 = 0.80;

/// One drawable face: screen quad (or triangle) with per-corner view depth,
/// per-corner light colour (`shade` multiplies the texel) and an additive fog
/// colour.
pub struct Face {
    pub z: [f32; 4],
    pub quad: [Vec2; 4],
    /// Flat colour (palette fallback, carries the liquid alpha for blending).
    pub color: Color,
    /// Per-corner colour applied to the texels.
    pub shade: [[f32; 3]; 4],
    /// Additive colour (fog) per corner.
    pub add: [f32; 3],
    /// Only the first three corners are used.
    pub tri: bool,
    pub tex: Option<FaceTexture>,
}

impl Face {
    fn is_liquid(&self) -> bool {
        matches!(self.tex.as_ref().map(|t| t.mode), Some(FaceMode::Blend)) || self.color.a < 1.0
    }
}

/// Texture mapping of a face: mip chain, per-corner uv and how texels combine.
pub struct FaceTexture {
    pub tex: Arc<Tex>,
    pub uv: [[f32; 2]; 4],
    pub mode: FaceMode,
}

/// How a face's texels combine with what is behind them.
#[derive(Clone, Copy, PartialEq)]
pub enum FaceMode {
    Opaque,
    Cutout,
    Blend,
}

/// Rectangle in texture units (v = 0 is the top row).
#[derive(Clone, Copy)]
struct UvRect {
    u0: f32,
    v0: f32,
    u1: f32,
    v1: f32,
}

/// Textures of one block id, resolved once from its definition.
struct BlockTex {
    top: Option<Arc<Tex>>,
    side: Option<Arc<Tex>>,
    bottom: Option<Arc<Tex>>,
    /// Frames of a vertical animation strip (1 = still image).
    frames: u32,
    mode: FaceMode,
    /// Two diagonal cut-out quads (grass, flowers, crops).
    cross: bool,
}

/// Pose of the main player for the figure drawn in the world.
#[derive(Clone, Copy)]
pub struct PlayerPose {
    pub pos: Vec3,
    pub yaw: f32,
    /// Camera pitch in degrees (positive looks down).
    pub pitch: f32,
    pub moving: bool,
    pub airborne: bool,
}

/// Per-frame state of the world renderer: texture caches and the animation
/// clocks (walk phase) that persist between frames.
pub struct WorldRenderer {
    /// `blocks/<name>.png` → decoded mip chain (`None` = missing).
    tex: HashMap<String, Option<Arc<Tex>>>,
    /// Block id → textures (ids below `LIQUID_TABLE` index the vector).
    blocks: Vec<Option<Arc<BlockTex>>>,
    blocks_high: HashMap<i32, Option<Arc<BlockTex>>>,
    skin: Option<Arc<Tex>>,
    sun: Option<Arc<crate::ogre::resource::Image>>,
    cloud: Option<[bool; CLOUD_TILE * CLOUD_TILE]>,
    walk_phase: f32,
    last_time: Option<f64>,
    /// Per-chunk light grids with the chunk `dirty` flag they were computed for.
    lights: HashMap<(i32, i32), (bool, std::rc::Rc<LightGrid>)>,
    atten: HashMap<i32, u8>,
    /// face-covering mode per block id (0 never, 1 always, 2 same id only)
    cover: HashMap<i32, u8>,
    pub models: ModelCache,
    /// Seconds an actor has spent in its current movement state.
    anim_clocks: HashMap<u32, (u8, f32)>,
    stars: Option<Arc<crate::ogre::resource::Image>>,
    moon: Option<Arc<crate::ogre::resource::Image>>,
    /// Block fragments, torch flames, weather.
    pub effects: ParticleSystem,
    /// Extra fog density of `addGlobalEffect("particles/Fog.ent")` (0..1).
    pub fog_boost: f32,
}

impl Default for WorldRenderer {
    fn default() -> Self {
        Self::new()
    }
}

/// Palette of the common original block ids (`BLOCK_*` constants of the
/// binding root); used when a block has no texture. Unknown ids hash to a
/// stable pastel.
fn block_color(id: i32) -> Color {
    let (r, g, b) = match id {
        1 => (0.35, 0.33, 0.31),          // bedrock
        3 | 4 => (0.28, 0.48, 0.85),      // water (flow / still)
        5 | 6 => (0.92, 0.42, 0.13),      // lava
        100 => (0.45, 0.72, 0.29),        // grass
        101 => (0.55, 0.40, 0.27),        // dirt
        102 | 103 => (0.50, 0.36, 0.24),  // farmland / buryland
        104 | 105 => (0.55, 0.55, 0.56),  // stone
        106 => (0.87, 0.82, 0.62),        // sand
        107 => (0.62, 0.60, 0.55),        // gravel
        112 => (0.24, 0.24, 0.28),        // obsidian
        114 => (0.68, 0.72, 0.78),        // clay
        116 => (0.48, 0.50, 0.52),        // plantspace stone
        122 => (0.94, 0.95, 0.97),        // snow
        123 => (0.72, 0.84, 0.94),        // ice
        124 | 125 => (0.78, 0.72, 0.58),  // sulphur / hot sand
        200..=203 | 254 => (0.63, 0.48, 0.29), // wood
        212..=215 | 218..=221 | 255 => (0.29, 0.56, 0.24), // leaves
        224 | 226 | 227 | 229 | 230 | 234 | 236 | 239..=242 => (0.55, 0.75, 0.33), // crops / plants
        251..=253 => (0.72, 0.74, 0.42),  // bamboo
        500 => (0.95, 0.78, 0.25),        // fire
        505 => (0.60, 0.60, 0.61),        // cobblestone
        534 | 535 | 538 | 548 | 549 | 569 => (0.66, 0.52, 0.33), // fences / walls
        600 => (0.82, 0.33, 0.33),        // wool (red)
        633..=648 => (0.75, 0.88, 0.92),  // glass
        800 => (0.71, 0.54, 0.35),        // crafting table
        801 | 730 | 734 | 845 | 846 | 1055 | 1056 => (0.72, 0.55, 0.28), // chests
        802 | 9000 => (0.48, 0.48, 0.50), // furnace
        812 | 814 => (0.62, 0.47, 0.30),  // doors
        817 | 1046 => (1.0, 0.85, 0.35),  // torch
        820 => (0.58, 0.44, 0.28),        // book shelf
        998 | 999 | 1035 => (0.85, 0.72, 0.30), // item boxes
        _ => {
            // stable pastel from the id (golden-angle hue walk)
            let h = (id as f32 * 0.618_034) % 1.0;
            let (r, g, b) = hue_rgb(h);
            (r * 0.6 + 0.25, g * 0.6 + 0.25, b * 0.6 + 0.25)
        }
    };
    Color::new(r, g, b, 1.0)
}

/// Cheap hue → rgb (approximate, fine for a fallback tint).
fn hue_rgb(h: f32) -> (f32, f32, f32) {
    let i = (h * 6.0) as u32 % 6;
    let f = h * 6.0 - i as f32;
    match i {
        0 => (1.0, f, 0.0),
        1 => (1.0 - f, 1.0, 0.0),
        2 => (0.0, 1.0, f),
        3 => (0.0, 1.0 - f, 1.0),
        4 => (f, 0.0, 1.0),
        _ => (1.0, 0.0, 1.0 - f),
    }
}

/// Per-face brightness: sun from above, slightly darker sides.
fn face_shade(dir: Dir) -> f32 {
    match dir {
        Dir::PosY => 1.0,
        Dir::NegY => 0.55,
        Dir::PosX | Dir::NegX => 0.80,
        Dir::PosZ | Dir::NegZ => 0.68,
    }
}

#[derive(Clone, Copy, PartialEq)]
enum Dir {
    PosX,
    NegX,
    PosY,
    NegY,
    PosZ,
    NegZ,
}

impl Dir {
    fn offset(self) -> IVec3 {
        match self {
            Dir::PosX => IVec3::new(1, 0, 0),
            Dir::NegX => IVec3::new(-1, 0, 0),
            Dir::PosY => IVec3::new(0, 1, 0),
            Dir::NegY => IVec3::new(0, -1, 0),
            Dir::PosZ => IVec3::new(0, 0, 1),
            Dir::NegZ => IVec3::new(0, 0, -1),
        }
    }
    /// The 4 corners of this face (counter-clockwise seen from outside).
    fn corners(self, x: f32, y: f32, z: f32) -> [Vec3; 4] {
        self.corners_box(Vec3::new(x, y, z), Vec3::new(x + BLOCK_SIZE, y + BLOCK_SIZE, z + BLOCK_SIZE))
    }
    /// The 4 corners of a face of an arbitrary axis-aligned box.
    fn corners_box(self, lo: Vec3, hi: Vec3) -> [Vec3; 4] {
        let (x, y, z, x1, y1, z1) = (lo.x, lo.y, lo.z, hi.x, hi.y, hi.z);
        match self {
            Dir::PosX => [Vec3::new(x1, y, z), Vec3::new(x1, y, z1), Vec3::new(x1, y1, z1), Vec3::new(x1, y1, z)],
            Dir::NegX => [Vec3::new(x, y, z1), Vec3::new(x, y, z), Vec3::new(x, y1, z), Vec3::new(x, y1, z1)],
            Dir::PosY => [Vec3::new(x, y1, z), Vec3::new(x1, y1, z), Vec3::new(x1, y1, z1), Vec3::new(x, y1, z1)],
            Dir::NegY => [Vec3::new(x, y, z1), Vec3::new(x1, y, z1), Vec3::new(x1, y, z), Vec3::new(x, y, z)],
            Dir::PosZ => [Vec3::new(x1, y, z1), Vec3::new(x, y, z1), Vec3::new(x, y1, z1), Vec3::new(x1, y1, z1)],
            Dir::NegZ => [Vec3::new(x, y, z), Vec3::new(x1, y, z), Vec3::new(x1, y1, z), Vec3::new(x, y1, z)],
        }
    }
    /// Unit-square uv of each corner of `corners_box` (same order), following
    /// the `cube` model of `blockgeom.xml` so textures are not mirrored.
    fn unit_uv(self) -> [[f32; 2]; 4] {
        match self {
            Dir::PosX => [[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
            Dir::NegX => [[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
            Dir::PosY => [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]],
            Dir::NegY => [[1.0, 1.0], [0.0, 1.0], [0.0, 0.0], [1.0, 0.0]],
            Dir::PosZ => [[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
            Dir::NegZ => [[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]],
        }
    }
}

const ALL_DIRS: [Dir; 6] = [Dir::PosY, Dir::NegY, Dir::PosX, Dir::NegX, Dir::PosZ, Dir::NegZ];

/// Block read for the light sampling (0 outside the loaded chunks).
fn sample_block(world: &World, x: i32, y: i32, z: i32) -> i32 {
    chunk_block(world, x, y, z)
}

/// Immutable block read for the renderer (chunks in range are ensured first).
fn chunk_block(world: &World, x: i32, y: i32, z: i32) -> i32 {
    if y < 0 || y >= WORLD_HEIGHT {
        return 0;
    }
    let (ccx, ccz) = (x.div_euclid(16), z.div_euclid(16));
    world.chunk(ccx, ccz).map(|c| c.get(x.rem_euclid(16) as usize, y as usize, z.rem_euclid(16) as usize) as i32).unwrap_or(0)
}

/// Frames of a vertical animation strip: a texture `n` times taller than wide
/// is `n` frames stacked top to bottom.
fn strip_frames(tex: &Tex) -> u32 {
    let (w, h) = (tex.levels[0].0, tex.levels[0].1);
    if w > 0 && h % w == 0 {
        let n = h / w;
        if (2..=64).contains(&n) {
            return n;
        }
    }
    1
}

/// The uv rectangle of frame `frame` of a strip with `frames` frames.
fn strip_rect(frames: u32, frame: u32) -> UvRect {
    if frames <= 1 {
        return UvRect { u0: 0.0, v0: 0.0, u1: 1.0, v1: 1.0 };
    }
    let v0 = frame as f32 / frames as f32;
    UvRect { u0: 0.0, v0, u1: 1.0, v1: v0 + 1.0 / frames as f32 }
}

/// Direction towards the sun for an hour of the day: rises at 6 h in the
/// east (+x), culminates at noon, sets at 18 h in the west.
pub fn sun_direction(hour: f32) -> Vec3 {
    let t = ((hour - 6.0) / 12.0).clamp(0.0, 1.0);
    let ang = t * std::f32::consts::PI;
    Vec3::new(ang.cos(), ang.sin().max(-0.3), 0.35).normalize()
}

impl WorldRenderer {
    pub fn new() -> WorldRenderer {
        WorldRenderer {
            tex: HashMap::new(),
            blocks: vec![None; LIQUID_TABLE],
            blocks_high: HashMap::new(),
            skin: None,
            sun: None,
            cloud: None,
            walk_phase: 0.0,
            last_time: None,
            lights: HashMap::new(),
            atten: HashMap::new(),
            cover: HashMap::new(),
            models: ModelCache::new(),
            anim_clocks: HashMap::new(),
            stars: None,
            moon: None,
            effects: ParticleSystem::new(),
            fog_boost: 0.0,
        }
    }

    /// Load `blocks/<name>.png` as a mip chain (cached, missing = `None`).
    fn block_texture(&mut self, fs: &mut FileSystem, textures: &mut TextureCache, name: &str) -> Option<Arc<Tex>> {
        if name.is_empty() {
            return None;
        }
        let key = format!("blocks/{name}.png");
        if let Some(t) = self.tex.get(&key) {
            return t.clone();
        }
        let t = textures.load(fs, &key).map(|img| Arc::new(Tex::from_image(&img)));
        self.tex.insert(key, t.clone());
        t
    }

    /// Resolve the textures of block `id` from its definition (cached).
    fn block_tex(&mut self, id: i32, defs: &DefManager, fs: &mut FileSystem, textures: &mut TextureCache) -> Option<Arc<BlockTex>> {
        if id <= 0 {
            return None;
        }
        if (id as usize) < LIQUID_TABLE {
            if let Some(b) = &self.blocks[id as usize] {
                return Some(b.clone());
            }
        } else if let Some(b) = self.blocks_high.get(&id) {
            return b.clone();
        }
        let resolved = self.resolve_block(id, defs, fs, textures).map(Arc::new);
        if (id as usize) < LIQUID_TABLE {
            self.blocks[id as usize] = resolved.clone();
        } else {
            self.blocks_high.insert(id, resolved.clone());
        }
        resolved
    }

    fn resolve_block(&mut self, id: i32, defs: &DefManager, fs: &mut FileSystem, textures: &mut TextureCache) -> Option<BlockTex> {
        let bd = defs.block(id)?;
        let t1 = bd.texture1.trim().to_string();
        let t2 = bd.texture2.trim().to_string();
        let group = bd.texture_group.trim().to_string();
        if t1.is_empty() {
            return None;
        }
        let liquid = defs.move_collide(id) == 2 || is_liquid(id, defs);
        let full = self.block_texture(fs, textures, &t1);
        let top = self.block_texture(fs, textures, &format!("{t1}_top")).or_else(|| full.clone());
        let side = self.block_texture(fs, textures, &format!("{t1}_side")).or_else(|| full.clone());
        let side = match side {
            Some(s) => Some(s),
            None => {
                if t2.is_empty() || t2 == t1 {
                    None
                } else {
                    self.block_texture(fs, textures, &t2)
                }
            }
        };
        let mut bottom = self.block_texture(fs, textures, &format!("{t1}_bottom")).or_else(|| full.clone());
        // grass: the underside is dirt (the `grass` set has no full texture)
        if bottom.is_none() && (top.is_some() || side.is_some()) {
            bottom = if id == 100 { self.block_texture(fs, textures, "dirt") } else { side.clone() };
        }
        if top.is_none() && side.is_none() && bottom.is_none() {
            return None;
        }
        let reference = top.as_ref().or(side.as_ref()).or(bottom.as_ref()).expect("checked above");
        let frames = strip_frames(reference);
        let mode = if liquid { FaceMode::Blend } else if group == "2" { FaceMode::Cutout } else { FaceMode::Opaque };
        // cut-out blocks that do not block movement are plants: two diagonals
        let cross = !liquid && group == "2" && bd.move_collide == 0 && bd.height <= 1;
        Some(BlockTex { top, side, bottom, frames, mode, cross })
    }

    /// The main player's skin atlas: `body.png` with the facial features of
    /// `face.png` stamped in (its background is not transparent, so only the
    /// dark pixels — eyes, brows, mouth — are taken).
    fn skin(&mut self, fs: &mut FileSystem, textures: &mut TextureCache) -> Option<Arc<Tex>> {
        if let Some(s) = &self.skin {
            return Some(s.clone());
        }
        let body = textures.load(fs, "entity/player/player12/body.png")?;
        let mut img = (*body).clone();
        if let Some(face) = textures.load(fs, "entity/player/player12/face.png") {
            if face.width == img.width && face.height == img.height {
                for (b, f) in img.rgba.chunks_exact_mut(4).zip(face.rgba.chunks_exact(4)) {
                    let luma = f[0] as u32 * 299 + f[1] as u32 * 587 + f[2] as u32 * 114;
                    // skin and the atlas background are above 150 (scaled by
                    // 1000); features fade in below that
                    let k = ((150_000_i64 - luma as i64) as f32 / 40_000.0).clamp(0.0, 1.0);
                    if k > 0.0 {
                        for c in 0..3 {
                            b[c] = (b[c] as f32 * (1.0 - k) + f[c] as f32 * k + 0.5) as u8;
                        }
                    }
                }
            }
        }
        let tex = Arc::new(Tex::from_image(&img));
        self.skin = Some(tex.clone());
        Some(tex)
    }

    /// Deterministic blocky cloud tile (value noise over a wrapping lattice).
    fn cloud_tile(&mut self) -> [bool; CLOUD_TILE * CLOUD_TILE] {
        if let Some(t) = self.cloud {
            return t;
        }
        fn hash(x: i32, z: i32) -> f32 {
            let h = (x as u32).wrapping_mul(374_761_393) ^ (z as u32).wrapping_mul(668_265_263);
            (h % 10_000) as f32 / 10_000.0
        }
        fn noise(x: f32, z: f32, period: i32) -> f32 {
            let (x0, z0) = (x.floor(), z.floor());
            let (fx, fz) = (x - x0, z - z0);
            let (fx, fz) = (fx * fx * (3.0 - 2.0 * fx), fz * fz * (3.0 - 2.0 * fz));
            let l = |ix: f32, iz: f32| hash((ix as i32).rem_euclid(period), (iz as i32).rem_euclid(period));
            let (a, b) = (l(x0, z0), l(x0 + 1.0, z0));
            let (c, d) = (l(x0, z0 + 1.0), l(x0 + 1.0, z0 + 1.0));
            (a * (1.0 - fx) + b * fx) * (1.0 - fz) + (c * (1.0 - fx) + d * fx) * fz
        }
        let mut tile = [false; CLOUD_TILE * CLOUD_TILE];
        for cx in 0..CLOUD_TILE {
            for cz in 0..CLOUD_TILE {
                let (x, z) = (cx as f32, cz as f32);
                let v = 0.58 * noise(x / 8.0, z / 8.0, 8) + 0.28 * noise(x / 4.0, z / 4.0, 16) + 0.14 * noise(x / 2.0, z / 2.0, 32);
                tile[cx * CLOUD_TILE + cz] = v > 0.56;
            }
        }
        self.cloud = Some(tile);
        tile
    }

    /// Sky brightness for a time of day (`0..1` hours of the day): full at
    /// 7..18 h, night from 20 h to 5 h, dawn and dusk in between.
    pub fn day_factor(hour: f32) -> f32 {
        let (dawn, dusk) = (5.0..=7.0, 18.0..=20.0);
        if (7.0..18.0).contains(&hour) {
            1.0
        } else if dawn.contains(&hour) {
            let t = (hour - 5.0) / 2.0;
            t * t * (3.0 - 2.0 * t)
        } else if dusk.contains(&hour) {
            let t = (20.0 - hour) / 2.0;
            t * t * (3.0 - 2.0 * t)
        } else {
            0.0
        }
    }

    /// Whether a block hides the faces of its neighbours (`CoverNeighbor`),
    /// cached per id: 0 never, 1 always, 2 only faces of the same block.
    fn cover_mode(cache: &mut HashMap<i32, u8>, id: i32, defs: &DefManager) -> u8 {
        if let Some(c) = cache.get(&id) {
            return *c;
        }
        let c = match defs.block(id) {
            Some(b) => match b.cover_neighbor {
                1 => 1,
                // "by thickness": a full solid cube covers, slabs and carpets do not
                2 => {
                    if b.move_collide == 1 && b.texture_group.trim() != "2" {
                        1
                    } else {
                        0
                    }
                }
                3 | 4 => 2,
                _ => 0,
            },
            None => 1,
        };
        cache.insert(id, c);
        c
    }

    /// Light attenuation (0..15) of a block id, cached per id.
    fn atten(cache: &mut HashMap<i32, u8>, id: i32, defs: &DefManager) -> u8 {
        if id <= 0 {
            return 0;
        }
        if let Some(a) = cache.get(&id) {
            return *a;
        }
        let a = match defs.block(id) {
            Some(b) => b.light_atten.clamp(0, 15) as u8,
            None => 15,
        };
        if cache.len() < 8192 {
            cache.insert(id, a);
        }
        a
    }

    /// Light grid of a chunk, recomputed when the chunk changed.
    fn light_of(&mut self, world: &World, defs: &DefManager, cx: i32, cz: i32) -> Option<std::rc::Rc<LightGrid>> {
        let dirty = world.chunk(cx, cz).map(|c| c.dirty).unwrap_or(false);
        if let Some((d, g)) = self.lights.get(&(cx, cz)) {
            if *d == dirty {
                return Some(g.clone());
            }
        }
        let grid = std::rc::Rc::new(light::compute(world, defs, cx, cz));
        self.lights.insert((cx, cz), (dirty, grid.clone()));
        Some(grid)
    }

    /// Colour of a light sample: sky light times the ambient colour plus the
    /// warm torch light, both with a gamma so that low levels stay visible.
    #[inline]
    fn light_color(sky: u8, torch: u8, ambient: [f32; 3]) -> [f32; 3] {
        let s = (sky as f32 / 15.0).powf(1.4);
        let t = (torch as f32 / 15.0).powf(1.6);
        [ambient[0] * s + 1.0 * t, ambient[1] * s + 0.82 * t, ambient[2] * s + 0.55 * t]
    }

    /// Draw the world behind the UI: sky, then every surface face in range.
    pub fn draw(&mut self, world: &World, camera: &CameraManager, defs: &DefManager, canvas: &mut Canvas, fs: &mut FileSystem, textures: &mut TextureCache, time_secs: f64, actors: &[ActorDraw]) {
        let (w, h) = (canvas.width, canvas.height);
        let basis = camera.basis();
        let dt: f32 = match self.last_time {
            Some(t) => ((time_secs - t) as f32).clamp(0.0, 0.1),
            None => 0.0,
        };
        self.last_time = Some(time_secs);
        let time = time_secs as f32;

        // time of day drives the ambient light, the sky and the fog
        let ticks = world.time_in_day();
        let hour = ticks as f32 * 24.0 / crate::game::world::DAY_TICKS as f32;
        let day = Self::day_factor(hour);
        let dusk_tint = if (4.5..=7.5).contains(&hour) || (17.5..=20.5).contains(&hour) { 1.0 - (Self::day_factor(hour + 0.75) - day).abs().min(1.0) } else { 0.0 };
        let ambient = [0.22_f32 + 0.78 * day, 0.20 + 0.80 * day, 0.26 + 0.74 * day];
        // the sky brightens before the ground does (scattering), so it follows a
        // flatter curve than the block light; stars and the moon fade with it
        let sky_day = day.powf(0.6);
        let sky_top = Color::new(SKY_TOP.r * sky_day + NIGHT_TOP.r * (1.0 - sky_day), SKY_TOP.g * sky_day + NIGHT_TOP.g * (1.0 - sky_day), SKY_TOP.b * sky_day + NIGHT_TOP.b * (1.0 - sky_day), 1.0);
        let mut horizon = Color::new(SKY_HORIZON.r * sky_day + NIGHT_HORIZON.r * (1.0 - sky_day), SKY_HORIZON.g * sky_day + NIGHT_HORIZON.g * (1.0 - sky_day), SKY_HORIZON.b * sky_day + NIGHT_HORIZON.b * (1.0 - sky_day), 1.0);
        horizon.r += 0.25 * dusk_tint * day.max(0.2);
        horizon.g -= 0.08 * dusk_tint;
        horizon.b -= 0.12 * dusk_tint;
        self.draw_sky(canvas, w, h, camera, &basis, fs, textures, time, day, sky_day, sky_top, horizon, hour);
        // fog: the far faces fade into the horizon colour
        let fog_color = [horizon.r, horizon.g, horizon.b];
        let fog_reach = (CHUNK_RADIUS as f32 * 16.0 + 8.0) * BLOCK_SIZE * (1.0 - 0.6 * self.fog_boost.clamp(0.0, 1.0));
        let fog_start = fog_reach * 0.7;
        let fog_end = fog_reach;

        let target = camera.target;
        let eye = camera.eye;
        // one liquid table per frame: the face loop below asks it for every
        // block and every neighbour
        let mut liquid_id = vec![false; LIQUID_TABLE];
        for (id, l) in liquid_id.iter_mut().enumerate() {
            *l = defs.move_collide(id as i32) == 2;
        }
        let is_liq = |id: i32| match usize::try_from(id) {
            Ok(i) if i < LIQUID_TABLE => liquid_id[i],
            _ => is_liquid(id, defs),
        };
        // a neighbouring block hides a face only when it covers it (`cover_mode`):
        // plants, torches, leaves and partial blocks never cover, so the ground
        // under a plant stays visible
        let mut cover_cache = std::mem::take(&mut self.cover);
        let (chunk_x, chunk_z) = ((target.x / BLOCK_SIZE / 16.0).floor() as i32, (target.z / BLOCK_SIZE / 16.0).floor() as i32);
        let eye_block_y = (eye.y / BLOCK_SIZE).floor() as i32;
        let y_min = (eye_block_y - Y_WINDOW).max(0);
        let y_max = (eye_block_y + Y_WINDOW).min(WORLD_HEIGHT - 1);
        let frame_of = |frames: u32| if frames <= 1 { 0 } else { ((time * ANIM_FPS) as u32) % frames };
        let sun_dir = SUN_DIR.normalize();

        // projected quad helper: corners → screen quad + depth, `None` when a
        // corner is behind the camera or the quad is fully off screen
        let project = |corners: [Vec3; 4]| -> Option<([Vec2; 4], [f32; 4])> {
            let mut quad = [Vec2::new(0.0, 0.0); 4];
            let mut z = [0.0f32; 4];
            for (i, c) in corners.into_iter().enumerate() {
                let (px, py, pz) = basis.project(c, w, h);
                if px.is_nan() {
                    return None;
                }
                quad[i] = Vec2::new(px, py);
                z[i] = pz;
            }
            let (mut l, mut r, mut t, mut b) = (true, true, true, true);
            for q in &quad {
                if q.x >= 0.0 {
                    l = false;
                }
                if q.x <= w as f32 {
                    r = false;
                }
                if q.y >= 0.0 {
                    t = false;
                }
                if q.y <= h as f32 {
                    b = false;
                }
            }
            if l || r || t || b {
                return None;
            }
            Some((quad, z))
        };

        let mut faces: Vec<Face> = Vec::new();
        // light grids of the visible chunks and their neighbours (reference
        // counted: the inner loops must not borrow the renderer)
        let mut grids: HashMap<(i32, i32), std::rc::Rc<LightGrid>> = HashMap::new();
        for gx in chunk_x - CHUNK_RADIUS - 1..=chunk_x + CHUNK_RADIUS + 1 {
            for gz in chunk_z - CHUNK_RADIUS - 1..=chunk_z + CHUNK_RADIUS + 1 {
                if let Some(g) = self.light_of(world, defs, gx, gz) {
                    grids.insert((gx, gz), g);
                }
            }
        }
        let mut atten_cache = std::mem::take(&mut self.atten);
        for chx in chunk_x - CHUNK_RADIUS..=chunk_x + CHUNK_RADIUS {
            for chz in chunk_z - CHUNK_RADIUS..=chunk_z + CHUNK_RADIUS {
                // chunks are prepared by the engine's terrain loader
                // (`Engine::pump_terrain`); the renderer never generates one
                // mid-frame, so a chunk that is not there yet is simply not drawn
                let Some(chunk) = world.chunk(chx, chz) else { continue };
                let ids = &chunk.ids;
                // the light grid of a chunk covers 18x18 columns with a one
                // block margin; cells outside are looked up in the neighbour
                // grids through `sample_light`
                let sample_light = |wx: i32, wy: i32, wz: i32, which: u8| -> u8 {
                    let (cx, cz) = (wx.div_euclid(16), wz.div_euclid(16));
                    let Some(g) = grids.get(&(cx, cz)) else { return 0 };
                    let (lx, lz) = (wx - cx * 16, wz - cz * 16);
                    if which == 0 { g.sky_at(lx, wy, lz) } else { g.torch_at(lx, wy, lz) }
                };
                for ly in y_min..=y_max {
                    let y = ly;
                    let y_base = (y as usize * 16) * 16;
                    for lz in 0..16i32 {
                        let z = chz * 16 + lz;
                        let z_local = lz as usize;
                        // whole rows of air are common: skip them with one scan
                        let row = &ids[y_base + z_local * 16..y_base + z_local * 16 + 16];
                        if row.iter().all(|&v| v == 0) {
                            continue;
                        }
                        for lx in 0..16i32 {
                            let x = chx * 16 + lx;
                            let x_local = lx as usize;
                            let id = ids[y_base + z_local * 16 + x_local] as i32;
                            if id == 0 {
                                continue;
                            }
                            let liquid = is_liq(id);
                            let bt = self.block_tex(id, defs, fs, textures);
                            let (wx, wy, wz) = (x as f32 * BLOCK_SIZE, y as f32 * BLOCK_SIZE, z as f32 * BLOCK_SIZE);
                            // a piston arm in motion slides from the base to the cell in
                            // front (`Circuit::arm_offset`); while it is still inside
                            // the base it is not drawn
                            let (wx, wy, wz) = match world.circuit.arm_offset(IVec3::new(x, y, z)) {
                                Some((facing, t)) if t > -0.999 => {
                                    let d = crate::game::world::circuit::dir_vec(facing);
                                    (wx + d.x as f32 * t * BLOCK_SIZE, wy + d.y as f32 * t * BLOCK_SIZE, wz + d.z as f32 * t * BLOCK_SIZE)
                                }
                                Some(_) => continue,
                                None => (wx, wy, wz),
                            };
                            let base = block_color(id);
                            // light of the block cell itself for plants and liquids
                            let cell_light = Self::light_color(sample_light(x, y, z, 0), sample_light(x, y, z, 1), ambient);
                            // light sources get a flame / spark emitter
                            if !liquid || id == 5 || id == 6 {
                                let src = defs.block(id).map(|b| b.light_src).unwrap_or(0);
                                if src >= 10 && defs.block(id).map(|b| b.move_collide != 1).unwrap_or(false) {
                                    self.effects.source(x, y, z, if liquid { 1 } else if id == 500 { 2 } else { 0 }, time_secs);
                                }
                            }

                            // plants: two diagonal cut-out quads
                            if let Some(bt) = &bt {
                                if bt.cross {
                                    let Some(tex) = bt.side.as_ref().or(bt.top.as_ref()) else { continue };
                                    let rect = strip_rect(bt.frames, frame_of(bt.frames));
                                    let uv = Dir::NegZ.unit_uv().map(|[fu, fv]| [rect.u0 + fu * (rect.u1 - rect.u0), rect.v0 + fv * (rect.v1 - rect.v0)]);
                                    let s = BLOCK_SIZE;
                                    let diagonals: [[Vec3; 4]; 2] = [
                                        [Vec3::new(wx, wy, wz), Vec3::new(wx + s, wy, wz + s), Vec3::new(wx + s, wy + s, wz + s), Vec3::new(wx, wy + s, wz)],
                                        [Vec3::new(wx + s, wy, wz), Vec3::new(wx, wy, wz + s), Vec3::new(wx, wy + s, wz + s), Vec3::new(wx + s, wy + s, wz)],
                                    ];
                                    let d = ((eye - Vec3::new(wx + s / 2.0, wy + s / 2.0, wz + s / 2.0)).length() - fog_start) / (fog_end - fog_start);
                                    let f = d.clamp(0.0, 1.0);
                                    let shade = [cell_light[0] * 0.95 * (1.0 - f), cell_light[1] * 0.95 * (1.0 - f), cell_light[2] * 0.95 * (1.0 - f)];
                                    for d in diagonals {
                                        if faces.len() >= MAX_FACES {
                                            break;
                                        }
                                        let Some((quad, z)) = project(d) else { continue };
                                        faces.push(Face { z, quad, color: base, shade: [shade; 4], add: [fog_color[0] * f, fog_color[1] * f, fog_color[2] * f], tri: false, tex: Some(FaceTexture { tex: tex.clone(), uv, mode: FaceMode::Cutout }) });
                                    }
                                    continue;
                                }
                            }

                            for dir in ALL_DIRS {
                                let n = dir.offset();
                                // neighbours inside the chunk are array reads (the
                                // chunk stores its full column, so vertical
                                // neighbours included); only chunk borders fall
                                // back to the world lookup
                                let nid = if (0..16).contains(&(lx + n.x)) && (0..16).contains(&(lz + n.z)) {
                                    // the neighbour is inside this chunk: index the
                                    // column array directly (i32 arithmetic — a plain
                                    // `x_local + n.x as usize` overflows in debug builds)
                                    let ny = y + n.y;
                                    if ny >= 0 && ny < WORLD_HEIGHT {
                                        let ux = (lx + n.x) as usize;
                                        let uz = (lz + n.z) as usize;
                                        ids[(ny as usize * 16 + uz) * 16 + ux] as i32
                                    } else {
                                        0
                                    }
                                } else {
                                    chunk_block(world, x + n.x, y + n.y, z + n.z)
                                };
                                // a face is visible when the neighbour does not
                                // cover it: air, liquids seen from solids, and
                                // every block that is not a full opaque cube
                                let covers = match Self::cover_mode(&mut cover_cache, nid, defs) {
                                    1 => true,
                                    2 => nid == id,
                                    _ => false,
                                };
                                let visible = if liquid { nid == 0 || (!is_liq(nid) && !covers) } else { nid == 0 || is_liq(nid) || !covers };
                                if !visible || faces.len() >= MAX_FACES {
                                    continue;
                                }
                                let mut corners = dir.corners(wx, wy, wz);
                                if liquid {
                                    // the surface of a liquid sits below the top of its block
                                    for c in &mut corners {
                                        if (c.y - (wy + BLOCK_SIZE)).abs() < 1e-3 {
                                            c.y = wy + BLOCK_SIZE * LIQUID_HEIGHT;
                                        }
                                    }
                                }
                                let Some((quad, depth)) = project(corners) else { continue };
                                let s = face_shade(dir);
                                // smooth lighting: every corner averages the light
                                // of the four cells that meet there (the cell in
                                // front of the face, its two side neighbours and
                                // the diagonal); solid cells darken the corner
                                let mut shade = [[0.0f32; 3]; 4];
                                let (fx, fy, fz) = (x + n.x, y + n.y, z + n.z);
                                let center = Vec3::new(wx + BLOCK_SIZE / 2.0, wy + BLOCK_SIZE / 2.0, wz + BLOCK_SIZE / 2.0);
                                for (k, c) in corners.iter().enumerate() {
                                    let (mut dx, mut dy, mut dz) = (0, 0, 0);
                                    // which side of the block the corner is on, per axis
                                    if n.x == 0 {
                                        dx = if c.x > center.x { 1 } else { -1 };
                                    }
                                    if n.y == 0 {
                                        dy = if c.y > center.y { 1 } else { -1 };
                                    }
                                    if n.z == 0 {
                                        dz = if c.z > center.z { 1 } else { -1 };
                                    }
                                    let mut acc = [0.0f32; 3];
                                    let mut count = 0.0f32;
                                    let mut solid = 0;
                                    for (ux, uy, uz) in [(0, 0, 0), (dx, 0, 0), (0, dy, 0), (0, 0, dz), (dx, dy, dz)] {
                                        let (bx, by, bz) = (fx + ux, fy + uy, fz + uz);
                                        let bid = if ux == 0 && uy == 0 && uz == 0 { nid } else { sample_block(world, bx, by, bz) };
                                        let a = Self::atten(&mut atten_cache, bid, defs);
                                        if a >= 15 {
                                            solid += 1;
                                            continue;
                                        }
                                        let c = Self::light_color(sample_light(bx, by, bz, 0), sample_light(bx, by, bz, 1), ambient);
                                        acc[0] += c[0];
                                        acc[1] += c[1];
                                        acc[2] += c[2];
                                        count += 1.0;
                                    }
                                    let ao = 1.0 - 0.16 * (solid.min(3) as f32);
                                    if count > 0.0 {
                                        for ch in 0..3 {
                                            shade[k][ch] = acc[ch] / count * ao * s;
                                        }
                                    } else {
                                        for ch in 0..3 {
                                            shade[k][ch] = ambient[ch] * 0.4 * s;
                                        }
                                    }
                                }
                                // liquids are lit by the cell in front of the surface only
                                if liquid {
                                    let c = Self::light_color(sample_light(fx, fy, fz, 0), sample_light(fx, fy, fz, 1), ambient);
                                    for k in 0..4 {
                                        for ch in 0..3 {
                                            shade[k][ch] = c[ch] * s;
                                        }
                                    }
                                }
                                // fog
                                let dist = (Vec3::new(wx + BLOCK_SIZE / 2.0, wy + BLOCK_SIZE / 2.0, wz + BLOCK_SIZE / 2.0) - eye).length();
                                let f = ((dist - fog_start) / (fog_end - fog_start)).clamp(0.0, 1.0);
                                for sh in shade.iter_mut() {
                                    for ch in 0..3 {
                                        sh[ch] *= 1.0 - f;
                                    }
                                }
                                let add = [fog_color[0] * f, fog_color[1] * f, fog_color[2] * f];
                                let mut color = base;
                                if liquid {
                                    color.a = LIQUID_ALPHA;
                                }
                                // texture: top / side / bottom of the block, one frame of an animated strip
                                let tex = bt.as_ref().and_then(|bt| {
                                    let t = match dir {
                                        Dir::PosY => bt.top.as_ref().or(bt.side.as_ref()),
                                        Dir::NegY => bt.bottom.as_ref().or(bt.side.as_ref()),
                                        _ => bt.side.as_ref().or(bt.top.as_ref()),
                                    }?;
                                    let rect = strip_rect(bt.frames, frame_of(bt.frames));
                                    let unit = dir.unit_uv();
                                    let uv = unit.map(|[fu, fv]| [rect.u0 + fu * (rect.u1 - rect.u0), rect.v0 + fv * (rect.v1 - rect.v0)]);
                                    Some(FaceTexture { tex: t.clone(), uv, mode: bt.mode })
                                });
                                if tex.is_none() {
                                    for sh in shade.iter_mut() {
                                        for ch in 0..3 {
                                            sh[ch] *= [color.r, color.g, color.b][ch];
                                        }
                                    }
                                }
                                faces.push(Face { z: depth, quad, color, shade, add, tri: false, tex });
                            }
                        }
                    }
                }
            }
        }
        self.atten = atten_cache;
        self.cover = cover_cache;

        // actors: the real models (fallback: a shaded box)
        for actor in actors {
            let alit = ActorLight {
                ambient,
                torch: {
                    let (bx, by, bz) = ((actor.pos.x / BLOCK_SIZE).floor() as i32, (actor.pos.y / BLOCK_SIZE).floor() as i32, (actor.pos.z / BLOCK_SIZE).floor() as i32);
                    let t = self.torch_at(world, defs, bx, by, bz);
                    let t = (t as f32 / 15.0).powf(1.6);
                    [t, 0.82 * t, 0.55 * t]
                },
                fog_color,
                fog_start,
                sun: sun_dir,
            };
            let state = (actor.moving as u8) | ((actor.running as u8) << 1) | ((actor.airborne as u8) << 2);
            let state_time = {
                let clock = self.anim_clocks.entry(actor.id).or_insert((0u8, 0.0f32));
                if clock.0 != state {
                    clock.0 = state;
                    clock.1 = 0.0;
                } else {
                    clock.1 += dt;
                }
                clock.1
            };
            let a = ActorDraw { id: actor.id, anim: None, pos: actor.pos, yaw: actor.yaw, pitch: actor.pitch, height: actor.height, moving: actor.moving, running: actor.running, airborne: actor.airborne, model: actor.model.clone(), state_time, tint: actor.tint };
            let skin = if a.model == "player" { self.skin(fs, textures) } else { None };
            let key = a.model.clone();
            if self.models.load(fs, textures, &key).is_some() {
                let dm = self.models.load(fs, textures, &key).unwrap();
                push_actor(&mut faces, &dm, &a, &basis, w, h, &alit, skin.as_ref(), MAX_FACES + 20_000);
                continue;
            }
            if a.model == "player" {
                if let Some(skin) = skin {
                    let pose = PlayerPose { pos: a.pos, yaw: a.yaw, pitch: a.pitch, moving: a.moving, airborne: a.airborne };
                    if a.moving {
                        self.walk_phase += dt * 9.5;
                    } else {
                        // settle towards the rest pose instead of snapping
                        self.walk_phase += (self.walk_phase.round() * std::f32::consts::PI * 2.0 - self.walk_phase).min(dt * 12.0).max(-dt * 12.0);
                    }
                    push_player(&mut faces, &pose, &basis, w, h, &skin, self.walk_phase, time);
                }
            } else {
                // no model for this entity: a shaded box
                push_entity_box(&mut faces, &a, &basis, w, h, &alit);
            }
        }

        // Opaque and cut-out faces go in near-to-far order: a pixel covered by
        // something nearer fails the depth test before it is sampled, so the
        // overdraw of the painter's algorithm costs no texture reads. Liquids
        // are drawn afterwards far-to-near, blending over everything solid.
        let avg = |f: &Face| f.z.iter().sum::<f32>() / if f.tri { 3.0 } else { 4.0 };
        faces.sort_by(|a, b| {
            let (la, lb) = (a.is_liquid(), b.is_liquid());
            let ord = la.partial_cmp(&lb).unwrap_or(std::cmp::Ordering::Equal);
            if ord != std::cmp::Ordering::Equal {
                return ord;
            }
            let cmp = avg(a).partial_cmp(&avg(b)).unwrap_or(std::cmp::Ordering::Equal);
            if la {
                cmp.reverse()
            } else {
                cmp
            }
        });
        for f in faces {
            match &f.tex {
                Some(ft) => {
                    let cutout = ft.mode == FaceMode::Cutout;
                    // liquids blend with the face's liquid alpha, the rest use the texels' own alpha
                    let alpha = if ft.mode == FaceMode::Blend { f.color.a } else { 1.0 };
                    canvas.textured_poly_g(f.quad, f.z, ft.uv, &ft.tex, f.shade, f.add, alpha, cutout, f.tri);
                }
                None => {
                    let c = f.shade[0];
                    canvas.fill_quad_d(f.quad, f.z, Color::new(c[0] + f.add[0], c[1] + f.add[1], c[2] + f.add[2], f.color.a));
                }
            }
        }
        // particles last: they blend over everything and only test the depth
        self.effects.update(dt, time_secs, eye);
        self.effects.draw(canvas, &basis, w, h, ambient);
    }

    /// Fragment burst for a broken block at `(x, y, z)` (block coordinates).
    pub fn block_break_effect(&mut self, x: i32, y: i32, z: i32, id: i32, defs: &DefManager, fs: &mut FileSystem, textures: &mut TextureCache) {
        let bt = self.block_tex(id, defs, fs, textures);
        let tex = bt.as_ref().and_then(|b| b.side.as_ref().or(b.top.as_ref()).cloned());
        let c = block_color(id);
        let pos = Vec3::new(x as f32 * BLOCK_SIZE + BLOCK_SIZE / 2.0, y as f32 * BLOCK_SIZE + BLOCK_SIZE / 2.0, z as f32 * BLOCK_SIZE + BLOCK_SIZE / 2.0);
        self.effects.block_break(pos, tex, [c.r, c.g, c.b], 18);
    }

    /// Chip burst for a hit block face; `normal` points away from the block.
    pub fn block_hit_effect(&mut self, x: i32, y: i32, z: i32, id: i32, normal: IVec3, defs: &DefManager, fs: &mut FileSystem, textures: &mut TextureCache) {
        let bt = self.block_tex(id, defs, fs, textures);
        let tex = bt.as_ref().and_then(|b| b.side.as_ref().or(b.top.as_ref()).cloned());
        let c = block_color(id);
        let n = Vec3::new(normal.x as f32, normal.y as f32, normal.z as f32);
        let pos = Vec3::new(x as f32 * BLOCK_SIZE + BLOCK_SIZE / 2.0, y as f32 * BLOCK_SIZE + BLOCK_SIZE / 2.0, z as f32 * BLOCK_SIZE + BLOCK_SIZE / 2.0) + n * (BLOCK_SIZE / 2.0);
        self.effects.block_hit(pos, tex, [c.r, c.g, c.b], n);
    }

    /// Sky and torch light (0..15) of a block, for the script API.
    pub fn block_light(&mut self, world: &World, defs: &DefManager, x: i32, y: i32, z: i32) -> (u8, u8) {
        let (cx, cz) = (x.div_euclid(16), z.div_euclid(16));
        match self.light_of(world, defs, cx, cz) {
            Some(g) => (g.sky_at(x - cx * 16, y, z - cz * 16), g.torch_at(x - cx * 16, y, z - cz * 16)),
            None => (0, 0),
        }
    }

    fn torch_at(&mut self, world: &World, defs: &DefManager, x: i32, y: i32, z: i32) -> u8 {
        let (cx, cz) = (x.div_euclid(16), z.div_euclid(16));
        self.light_of(world, defs, cx, cz).map(|g| g.torch_at(x - cx * 16, y, z - cz * 16)).unwrap_or(0)
    }

    /// Vertical sky gradient towards the view horizon, with the sun and a
    /// drifting cloud layer above it.
    #[allow(clippy::too_many_arguments)]
    fn draw_sky(&mut self, canvas: &mut Canvas, w: u32, h: u32, camera: &CameraManager, basis: &CameraBasis, fs: &mut FileSystem, textures: &mut TextureCache, time: f32, day: f32, sky_day: f32, sky_top: Color, horizon: Color, hour: f32) {
        // the horizon rises when the camera looks down
        let pitch = camera.pitch.to_radians();
        let horizon_y = (h as f32 * (0.5 + pitch / std::f32::consts::FRAC_PI_2)).round() as i32;
        let split = horizon_y.clamp(8, h as i32 - 8);
        for y in 0..split {
            let t = y as f32 / split.max(1) as f32;
            // ease: keep the deep blue longer, brighten near the horizon
            let t = t * t * (3.0 - 2.0 * t);
            let c = Color::new(sky_top.r + (horizon.r - sky_top.r) * t, sky_top.g + (horizon.g - sky_top.g) * t, sky_top.b + (horizon.b - sky_top.b) * t, 1.0);
            canvas.fill_rect(IntRect::new(0, y, w as i32, 1), c);
        }
        // below the horizon (unseen ground) fades to dark
        if split < h as i32 {
            let g = 0.16 + 0.06 * day;
            canvas.fill_rect(IntRect::new(0, split, w as i32, h as i32 - split), Color::new(g * 0.7, g * 1.0, g * 0.7, 1.0));
        }

        // stars at night: the star field scrolls slowly across the sky
        let night = 1.0 - sky_day;
        if night > 0.35 {
            if let Some(stars) = self.stars.clone().or_else(|| textures.load(fs, "sky/starfield.png")) {
                self.stars = Some(stars.clone());
                let (tw, th) = (stars.width.max(1) as f32, stars.height.max(1) as f32);
                let scale = 2.0;
                let off = (time * 6.0) % (tw * scale);
                let mut x = -off;
                while x < w as f32 {
                    let mut y = 0.0;
                    while y < split as f32 {
                        let dw = (tw * scale).min(w as f32 - x);
                        let dh = (th * scale).min(split as f32 - y);
                        if dw > 0.0 && dh > 0.0 {
                            let src = IntRect::new(0, 0, (dw / scale) as i32, (dh / scale) as i32);
                            canvas.draw_image(&stars, Some(src), IntRect::new(x as i32, y as i32, dw as i32, dh as i32), ((night - 0.35) / 0.65).powi(2) * 0.9);
                        }
                        y += th * scale;
                    }
                    x += tw * scale;
                }
            }
        }

        // sun by day: it travels east to west with the hours (6 h rise, 18 h set)
        if day > 0.02 {
            if let Some(sun) = self.sun.clone().or_else(|| textures.load(fs, "sky/sun.png")) {
                self.sun = Some(sun.clone());
                let sun_pos = sun_direction(hour);
                let (sx, sy, sz) = basis.project(basis.eye + sun_pos * 4000.0, w, h);
                if !sx.is_nan() && sz > 0.0 && sx > -300.0 && sx < w as f32 + 300.0 && sy > -300.0 && sy < h as f32 + 300.0 {
                    let (halo, disc) = (300.0, 150.0);
                    let low = (sun_pos.y.max(0.0) / 0.5).min(1.0);
                    canvas.draw_image(&sun, None, IntRect::new((sx - halo / 2.0) as i32, (sy - halo / 2.0) as i32, halo as i32, halo as i32), 0.28 * low + 0.08);
                    canvas.draw_image(&sun, None, IntRect::new((sx - disc / 2.0) as i32, (sy - disc / 2.0) as i32, disc as i32, disc as i32), 0.95);
                }
            }
        }
        // moon at night, opposite the sun
        if night > 0.5 {
            if let Some(moon) = self.moon.clone().or_else(|| textures.load(fs, "sky/moon_phases0.png")) {
                self.moon = Some(moon.clone());
                let moon_pos = -sun_direction(hour);
                let (mx, my, mz) = basis.project(basis.eye + moon_pos * 4000.0, w, h);
                if !mx.is_nan() && mz > 0.0 && mx > -200.0 && mx < w as f32 + 200.0 && my > -200.0 && my < h as f32 + 200.0 {
                    // the sheet holds 8 phases side by side; the first quarter is used
                    let sw = moon.width / 8;
                    let src = IntRect::new(sw as i32 * 6, 0, sw as i32, moon.height as i32);
                    let disc = 110.0;
                    canvas.draw_image(&moon, Some(src), IntRect::new((mx - disc / 2.0) as i32, (my - disc / 2.0) as i32, disc as i32, disc as i32), ((night - 0.5) * 2.0).clamp(0.0, 1.0));
                }
            }
        }

        // cloud layer: every sky pixel's view ray meets the cloud plane once
        let tile = self.cloud_tile();
        let cloud_y = basis.eye.y + CLOUD_BLOCKS_ABOVE_EYE * BLOCK_SIZE;
        let cell = CLOUD_CELL_BLOCKS * BLOCK_SIZE;
        let drift = time * CLOUD_DRIFT;
        let (eye_x, eye_z) = (basis.eye.x / cell, basis.eye.z / cell);
        let pixels = &mut canvas.pixels;
        let stride = canvas.width as usize * 4;
        // one sample per 2x2 pixel block: a cloud cell covers tens of pixels
        for y in (0..split).step_by(2) {
            let py = y as f32 + 1.0;
            for x in (0..w as i32).step_by(2) {
                let dir = basis.dir_at(x as f32 + 1.0, py, w, h);
                if dir.y <= 0.02 {
                    continue;
                }
                let t = (cloud_y - basis.eye.y) / dir.y;
                let cx = (eye_x + dir.x * t / cell + drift).floor() as i64;
                let cz = (eye_z + dir.z * t / cell).floor() as i64;
                if !tile[(cx.rem_euclid(CLOUD_TILE as i64) * CLOUD_TILE as i64 + cz.rem_euclid(CLOUD_TILE as i64)) as usize] {
                    continue;
                }
                // thin out towards the horizon where the cells get dense
                let fade = ((dir.y - 0.02) / 0.10).min(1.0);
                let a = (CLOUD_ALPHA * 255.0 * fade * (0.25 + 0.75 * day)) as u32;
                let cloud_rgb = (255.0 * (0.35 + 0.65 * day)) as u32;
                let ia = 255 - a;
                for yy in 0..2 {
                    let row = (y + yy) as usize;
                    if row >= canvas.height as usize {
                        break;
                    }
                    for xx in 0..2 {
                        let px = x as usize + xx;
                        if px >= canvas.width as usize {
                            break;
                        }
                        let i = row * stride + px * 4;
                        let d = &mut pixels[i..i + 4];
                        d[0] = ((cloud_rgb * a + d[0] as u32 * ia + 127) / 255) as u8;
                        d[1] = ((cloud_rgb * a + d[1] as u32 * ia + 127) / 255) as u8;
                        d[2] = ((cloud_rgb * a + d[2] as u32 * ia + 127) / 255) as u8;
                    }
                }
            }
        }
    }
}

/// Rectangle of the 512x512 skin atlas, in pixels.
type AtlasRect = (f32, f32, f32, f32);

/// The player figure: head, torso, arms and legs as boxes in the actor's
/// local frame (x right, y up, z forward; the actor box is 60 x 180 x 60
/// units, `pos` is its centre). Every part turns around its joint (`pivot`)
/// with the walk / air / look animation, then samples the skin atlas.
struct Part {
    lo: Vec3,
    hi: Vec3,
    pivot: Vec3,
    kind: PartKind,
    /// Multiplies the atlas colour (shirt / trousers over bare skin).
    tint: Color,
}

#[derive(Clone, Copy, PartialEq)]
enum PartKind {
    Head,
    Torso,
    ArmL,
    ArmR,
    LegL,
    LegR,
}

/// Atlas regions (pixels of the 512x512 player atlas).
const HEAD_TOP: AtlasRect = (80.0, 6.0, 180.0, 86.0);
const HEAD_FRONT: AtlasRect = (84.0, 90.0, 180.0, 190.0);
const HEAD_LEFT: AtlasRect = (3.0, 90.0, 82.0, 190.0);
const HEAD_RIGHT: AtlasRect = (182.0, 90.0, 260.0, 190.0);
const HEAD_BACK: AtlasRect = (262.0, 90.0, 362.0, 190.0);
const HEAD_BOTTOM: AtlasRect = (84.0, 195.0, 180.0, 278.0);
const TORSO_FRONT: AtlasRect = (84.0, 305.0, 184.0, 400.0);
const TORSO_BACK: AtlasRect = (330.0, 305.0, 430.0, 400.0);
const ARM: AtlasRect = (7.0, 305.0, 82.0, 360.0);
const LEG_L: AtlasRect = (86.0, 365.0, 132.0, 494.0);
const LEG_R: AtlasRect = (136.0, 365.0, 182.0, 494.0);

fn atlas_uv(rect: AtlasRect, unit: [[f32; 2]; 4]) -> [[f32; 2]; 4] {
    let (x0, y0, x1, y1) = rect;
    unit.map(|[fu, fv]| [(x0 + fu * (x1 - x0)) / 512.0, (y0 + fv * (y1 - y0)) / 512.0])
}

fn part_rect(kind: PartKind, dir: Dir) -> AtlasRect {
    match kind {
        PartKind::Head => match dir {
            Dir::PosY => HEAD_TOP,
            Dir::NegY => HEAD_BOTTOM,
            Dir::PosZ => HEAD_FRONT,
            Dir::NegZ => HEAD_BACK,
            Dir::PosX => HEAD_RIGHT,
            Dir::NegX => HEAD_LEFT,
        },
        PartKind::Torso => match dir {
            Dir::NegZ => TORSO_BACK,
            // the sides and caps of the torso are narrow: a slice of the front
            _ => TORSO_FRONT,
        },
        PartKind::ArmL | PartKind::ArmR => ARM,
        PartKind::LegL => LEG_L,
        PartKind::LegR => LEG_R,
    }
}

/// Turn `p` around the x axis through `pivot` by `ang` radians (positive
/// swings a hanging limb backwards).
fn rot_x(p: Vec3, pivot: Vec3, ang: f32) -> Vec3 {
    let d = p - pivot;
    let (s, c) = ang.sin_cos();
    pivot + Vec3::new(d.x, d.y * c - d.z * s, d.y * s + d.z * c)
}

fn push_player(faces: &mut Vec<Face>, pose: &PlayerPose, basis: &CameraBasis, w: u32, h: u32, skin: &Arc<Tex>, phase: f32, time: f32) {
    const SKIN: Color = Color::new(1.0, 1.0, 1.0, 1.0);
    const SHIRT: Color = Color::new(0.36, 0.62, 0.95, 1.0);
    const TROUSERS: Color = Color::new(0.30, 0.34, 0.62, 1.0);
    let parts: [Part; 6] = [
        Part { lo: Vec3::new(-18.0, 50.0, -18.0), hi: Vec3::new(18.0, 86.0, 18.0), pivot: Vec3::new(0.0, 50.0, 0.0), kind: PartKind::Head, tint: SKIN },
        Part { lo: Vec3::new(-24.0, -12.0, -13.0), hi: Vec3::new(24.0, 50.0, 13.0), pivot: Vec3::new(0.0, -12.0, 0.0), kind: PartKind::Torso, tint: SHIRT },
        Part { lo: Vec3::new(-42.0, -12.0, -9.0), hi: Vec3::new(-26.0, 50.0, 9.0), pivot: Vec3::new(-34.0, 46.0, 0.0), kind: PartKind::ArmL, tint: SKIN },
        Part { lo: Vec3::new(26.0, -12.0, -9.0), hi: Vec3::new(42.0, 50.0, 9.0), pivot: Vec3::new(34.0, 46.0, 0.0), kind: PartKind::ArmR, tint: SKIN },
        Part { lo: Vec3::new(-22.0, -90.0, -11.0), hi: Vec3::new(-2.0, -12.0, 11.0), pivot: Vec3::new(-12.0, -12.0, 0.0), kind: PartKind::LegL, tint: TROUSERS },
        Part { lo: Vec3::new(2.0, -90.0, -11.0), hi: Vec3::new(22.0, -12.0, 11.0), pivot: Vec3::new(12.0, -12.0, 0.0), kind: PartKind::LegR, tint: TROUSERS },
    ];

    // animation: walk swings, airborne spread, idle breathing, head look
    let s = phase.sin();
    let swing = if pose.airborne { 0.0 } else { s };
    let idle_sway = if pose.moving || pose.airborne { 0.0 } else { (time * 1.8).sin() * 0.045 };
    let airborne = if pose.airborne { 2.75 } else { 0.0 };
    let angle = |kind: PartKind| -> f32 {
        match kind {
            PartKind::Head => pose.pitch.to_radians() * 0.55,
            PartKind::Torso => 0.0,
            PartKind::ArmL => -swing * 0.85 + idle_sway + airborne,
            PartKind::ArmR => swing * 0.85 - idle_sway + airborne,
            PartKind::LegL => swing * 0.7 - if pose.airborne { 0.25 } else { 0.0 },
            PartKind::LegR => -swing * 0.7 - if pose.airborne { 0.25 } else { 0.0 },
        }
    };
    // the body rises a little on each step
    let bob = if pose.moving && !pose.airborne { s.abs() * 2.0 } else { 0.0 };

    let (sy, cy) = pose.yaw.to_radians().sin_cos();
    let fwd = Vec3::new(sy, 0.0, cy);
    let right = Vec3::new(cy, 0.0, -sy);
    for part in &parts {
        let ang = angle(part.kind);
        for dir in ALL_DIRS {
            let mut quad = [Vec2::new(0.0, 0.0); 4];
            let mut z = [0.0f32; 4];
            let mut ok = true;
            for (i, corner) in dir.corners_box(part.lo, part.hi).into_iter().enumerate() {
                let local = rot_x(corner, part.pivot, ang) + Vec3::new(0.0, bob, 0.0);
                let world = pose.pos + right * local.x + Vec3::new(0.0, local.y, 0.0) + fwd * local.z;
                let (px, py, pz) = basis.project(world, w, h);
                if px.is_nan() {
                    ok = false;
                    break;
                }
                quad[i] = Vec2::new(px, py);
                z[i] = pz;
            }
            if !ok {
                continue;
            }
            let (mut l, mut r, mut t, mut b) = (true, true, true, true);
            for q in &quad {
                if q.x >= 0.0 {
                    l = false;
                }
                if q.x <= w as f32 {
                    r = false;
                }
                if q.y >= 0.0 {
                    t = false;
                }
                if q.y <= h as f32 {
                    b = false;
                }
            }
            if l || r || t || b {
                continue;
            }
            let s = face_shade(dir);
            let shade = [part.tint.r * s, part.tint.g * s, part.tint.b * s];
            let uv = atlas_uv(part_rect(part.kind, dir), dir.unit_uv());
            faces.push(Face { z, quad, color: Color::new(shade[0], shade[1], shade[2], 1.0), shade: [shade; 4], add: [0.0; 3], tri: false, tex: Some(FaceTexture { tex: skin.clone(), uv, mode: FaceMode::Opaque }) });
        }
    }
}


/// Fallback for entities without a model: a shaded box the size of the actor
/// box, coloured by the tint, with a darker "face" side towards the front.
fn push_entity_box(faces: &mut Vec<Face>, a: &ActorDraw, basis: &CameraBasis, w: u32, h: u32, light: &ActorLight) {
    let (half_w, half_h) = (a.height * 0.3, a.height * 0.5);
    let lo = a.pos + Vec3::new(-half_w, -half_h, -half_w);
    let hi = a.pos + Vec3::new(half_w, half_h, half_w);
    for dir in ALL_DIRS {
        let mut quad = [Vec2::new(0.0, 0.0); 4];
        let mut z = [0.0f32; 4];
        let mut ok = true;
        for (i, corner) in dir.corners_box(lo, hi).into_iter().enumerate() {
            let (px, py, pz) = basis.project(corner, w, h);
            if px.is_nan() {
                ok = false;
                break;
            }
            quad[i] = Vec2::new(px, py);
            z[i] = pz;
        }
        if !ok {
            continue;
        }
        let s = face_shade(dir);
        let l = [light.ambient[0] + light.torch[0], light.ambient[1] + light.torch[1], light.ambient[2] + light.torch[2]];
        let c = [a.tint[0] * s * l[0], a.tint[1] * s * l[1], a.tint[2] * s * l[2]];
        let dist = (Vec3::new((lo.x + hi.x) / 2.0, (lo.y + hi.y) / 2.0, (lo.z + hi.z) / 2.0) - basis.eye).dot(basis.fwd);
        let f = ((dist - light.fog_start) / 60.0).clamp(0.0, 1.0);
        faces.push(Face { z, quad, color: Color::new(c[0], c[1], c[2], 1.0), shade: [c; 4], add: [light.fog_color[0] * f, light.fog_color[1] * f, light.fog_color[2] * f], tri: false, tex: None });
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::world::worldgen::ChunkGenerator;
    use crate::ogre::filesystem::FileSystem;

    /// Sand floor with a pool in front of the player; renders the back view
    /// (walking) and the front view (idle) to
    /// `<temp>/render/world_scene_*.png`.
    #[test]
    #[ignore = "writes /tmp/render/world_scene_*.png for visual inspection"]
    fn offscreen_scene() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        if !root.exists() {
            return;
        }
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-render-data"));
        let mut defs = DefManager::new();
        defs.load_all(&mut fs);
        let mut textures = TextureCache::new(0);
        let terrgen = fs.read_bytes("terrgen.xml").unwrap_or_default();
        let gen = ChunkGenerator::for_map_id(&defs, crate::game::map_id::GROUND, 1, &terrgen);
        let mut world = World::new(crate::game::world::WorldDesc::default(), gen);
        const FLOOR: i32 = 68;
        for x in -20i32..21 {
            for z in -20i32..41 {
                // a round pool ahead of the player, sand around it, grass beyond
                let in_pool = z >= 4 && x * x + (z - 14) * (z - 14) < 144;
                let id = if in_pool { 3 } else if (2..=26).contains(&z) { 106 } else { 100 };
                world.ensure_chunk(x.div_euclid(16), z.div_euclid(16), &defs);
                // solid floor well above the generated terrain, cleared above
                for y in FLOOR - 3..=96 {
                    world.set_block_all(x, y, z, if y <= FLOOR { if in_pool && y == FLOOR { 3 } else { 106 } } else { 0 }, 0, &defs);
                }
                if !in_pool {
                    world.set_block_all(x, FLOOR, z, id, 0, &defs);
                }
            }
        }
        let output = std::env::temp_dir().join("render");
        std::fs::create_dir_all(&output).unwrap();
        world.set_time_ticks(crate::game::world::DAY_TICKS / 2);
        for (name, yaw, moving) in [("back", 0.0, true), ("front", 180.0, false)] {
            // the actor box is 180 units tall and centred 90 above the feet,
            // which rest on top of the floor block
            let pos = Vec3::new(0.0, (FLOOR * 100 + 190) as f32, 0.0);
            let mut camera = CameraManager::default();
            camera.target = pos;
            camera.set_yaw(0.0);
            camera.set_pitch(18.0);
            camera.set_distance(650.0);
            camera.update();
            let actors = [ActorDraw {
                id: 1,
                anim: None,
                pos,
                yaw,
                pitch: 18.0,
                height: 180.0,
                moving,
                running: false,
                airborne: false,
                model: "player".to_string(),
                state_time: 0.0,
                tint: [1.0, 1.0, 1.0],
            }];
            let mut renderer = WorldRenderer::new();
            // a few frames so the walk phase advances; every frame gets a fresh
            // canvas and depth buffer like the engine's render pass
            let mut canvas = Canvas::new(1280, 720);
            for i in 0..6 {
                canvas = Canvas::new(1280, 720);
                canvas.begin_depth(1280, 720);
                renderer.draw(&world, &camera, &defs, &mut canvas, &mut fs, &mut textures, i as f64 * 0.05, &actors);
            }
            canvas.end_depth();
            std::fs::write(output.join(format!("world_scene_{name}.png")), canvas.to_png().unwrap()).unwrap();
        }
        // the walk cycle of the side view, one strip
        let pos = Vec3::new(0.0, (FLOOR * 100 + 190) as f32, 0.0);
        let mut camera = CameraManager::default();
        camera.target = pos;
        camera.set_yaw(0.0);
        camera.set_pitch(10.0);
        camera.set_distance(500.0);
        camera.update();
        let actors = [ActorDraw { id: 1, anim: None, pos, yaw: 90.0, pitch: 10.0, height: 180.0, moving: true, running: false, airborne: false, model: "player".to_string(), state_time: 0.0, tint: [1.0, 1.0, 1.0] }];
        let mut renderer = WorldRenderer::new();
        let mut strip = Canvas::new(8 * 300, 300);
        for i in 0..16 {
            let mut canvas = Canvas::new(1280, 720);
            canvas.begin_depth(1280, 720);
            renderer.draw(&world, &camera, &defs, &mut canvas, &mut fs, &mut textures, i as f64 * 0.05, &actors);
            canvas.end_depth();
            if i % 2 == 1 {
                let img = crate::ogre::resource::Image::from_rgba(1280, 720, canvas.rgba8().to_vec());
                strip.draw_image(&img, Some(IntRect::new(490, 170, 300, 300)), IntRect::new((i / 2) * 300, 0, 300, 300), 1.0);
            }
        }
        std::fs::write(output.join("world_scene_walk_strip.png"), strip.to_png().unwrap()).unwrap();
    }
}
