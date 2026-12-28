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
use crate::ogre::render::texture::Tex;
use crate::ogre::render::{Canvas, Color, IntRect};
use crate::ogre::resource::TextureCache;

/// Sky colour at the top of the screen and at the horizon.
const SKY_TOP: Color = Color::new(0.38, 0.64, 0.96, 1.0);
const SKY_HORIZON: Color = Color::new(0.80, 0.90, 0.99, 1.0);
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

/// One drawable face: screen quad with per-corner view depth.
struct Face {
    z: [f32; 4],
    quad: [Vec2; 4],
    /// Flat colour (palette fallback, carries the liquid alpha for blending).
    color: Color,
    /// Per-face brightness applied to a texture.
    shade: Color,
    tex: Option<FaceTexture>,
}

impl Face {
    fn is_liquid(&self) -> bool {
        matches!(self.tex.as_ref().map(|t| t.mode), Some(FaceMode::Blend)) || self.color.a < 1.0
    }
}

/// Texture mapping of a face: mip chain, per-corner uv and how texels combine.
struct FaceTexture {
    tex: Arc<Tex>,
    uv: [[f32; 2]; 4],
    mode: FaceMode,
}

/// How a face's texels combine with what is behind them.
#[derive(Clone, Copy, PartialEq)]
enum FaceMode {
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

    /// Draw the world behind the UI: sky, then every surface face in range.
    pub fn draw(&mut self, world: &World, camera: &CameraManager, defs: &DefManager, canvas: &mut Canvas, fs: &mut FileSystem, textures: &mut TextureCache, time_secs: f64, player: Option<PlayerPose>) {
        let (w, h) = (canvas.width, canvas.height);
        let basis = camera.basis();
        let dt: f32 = match self.last_time {
            Some(t) => ((time_secs - t) as f32).clamp(0.0, 0.1),
            None => 0.0,
        };
        self.last_time = Some(time_secs);
        let time = time_secs as f32;
        self.draw_sky(canvas, w, h, camera, &basis, fs, textures, time);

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
        let (chunk_x, chunk_z) = ((target.x / BLOCK_SIZE / 16.0).floor() as i32, (target.z / BLOCK_SIZE / 16.0).floor() as i32);
        let eye_block_y = (eye.y / BLOCK_SIZE).floor() as i32;
        let y_min = (eye_block_y - Y_WINDOW).max(0);
        let y_max = (eye_block_y + Y_WINDOW).min(WORLD_HEIGHT - 1);
        let frame_of = |frames: u32| if frames <= 1 { 0 } else { ((time * ANIM_FPS) as u32) % frames };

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
        for chx in chunk_x - CHUNK_RADIUS..=chunk_x + CHUNK_RADIUS {
            for chz in chunk_z - CHUNK_RADIUS..=chunk_z + CHUNK_RADIUS {
                // chunks are prepared by the engine's terrain loader
                // (`Engine::pump_terrain`); the renderer never generates one
                // mid-frame, so a chunk that is not there yet is simply not drawn
                // the chunk storage is a flat array (y-major, then z, then x):
                // iterate it directly instead of going through the block lookup
                let Some(chunk) = world.chunk(chx, chz) else { continue };
                let ids = &chunk.ids;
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
                            let base = block_color(id);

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
                                    for d in diagonals {
                                        if faces.len() >= MAX_FACES {
                                            break;
                                        }
                                        let Some((quad, z)) = project(d) else { continue };
                                        faces.push(Face { z, quad, color: base, shade: Color::new(0.92, 0.92, 0.92, 1.0), tex: Some(FaceTexture { tex: tex.clone(), uv, mode: FaceMode::Cutout }) });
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
                                    let ny = y + n.y;
                                    if ny >= 0 && ny < WORLD_HEIGHT {
                                        ids[(ny as usize * 16 + (z_local + n.z as usize)) * 16 + (x_local + n.x as usize)] as i32
                                    } else {
                                        0
                                    }
                                } else {
                                    chunk_block(world, x + n.x, y + n.y, z + n.z)
                                };
                                // a face is visible when the neighbour does not
                                // cover it: air always, water shows through solids
                                let visible = if liquid { nid == 0 } else { nid == 0 || is_liq(nid) };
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
                                let Some((quad, z)) = project(corners) else { continue };
                                let s = face_shade(dir);
                                let mut color = base;
                                if liquid {
                                    color.a = LIQUID_ALPHA;
                                }
                                color.r *= s;
                                color.g *= s;
                                color.b *= s;
                                let shade = Color::new(s, s, s, 1.0);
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
                                faces.push(Face { z, quad, color, shade, tex });
                            }
                        }
                    }
                }
            }
        }

        if let Some(pose) = &player {
            if let Some(skin) = self.skin(fs, textures) {
                let moving = pose.moving;
                if moving {
                    self.walk_phase += dt * 9.5;
                } else {
                    // settle towards the rest pose instead of snapping
                    self.walk_phase += (self.walk_phase.round() * std::f32::consts::PI * 2.0 - self.walk_phase).min(dt * 12.0).max(-dt * 12.0);
                }
                push_player(&mut faces, pose, &basis, w, h, &skin, self.walk_phase, time);
            }
        }

        // Opaque and cut-out faces go in near-to-far order: a pixel covered by
        // something nearer fails the depth test before it is sampled, so the
        // overdraw of the painter's algorithm costs no texture reads. Liquids
        // are drawn afterwards far-to-near, blending over everything solid.
        let avg = |f: &Face| f.z.iter().sum::<f32>() / 4.0;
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
                    canvas.textured_quad_d(f.quad, f.z, ft.uv, &ft.tex, f.shade, alpha, cutout);
                }
                None => canvas.fill_quad_d(f.quad, f.z, f.color),
            }
        }
    }

    /// Vertical sky gradient towards the view horizon, with the sun and a
    /// drifting cloud layer above it.
    fn draw_sky(&mut self, canvas: &mut Canvas, w: u32, h: u32, camera: &CameraManager, basis: &CameraBasis, fs: &mut FileSystem, textures: &mut TextureCache, time: f32) {
        // the horizon rises when the camera looks down
        let pitch = camera.pitch.to_radians();
        let horizon = (h as f32 * (0.5 + pitch / std::f32::consts::FRAC_PI_2)).round() as i32;
        let split = horizon.clamp(8, h as i32 - 8);
        for y in 0..split {
            let t = y as f32 / split.max(1) as f32;
            // ease: keep the deep blue longer, brighten near the horizon
            let t = t * t * (3.0 - 2.0 * t);
            let c = Color::new(SKY_TOP.r + (SKY_HORIZON.r - SKY_TOP.r) * t, SKY_TOP.g + (SKY_HORIZON.g - SKY_TOP.g) * t, SKY_TOP.b + (SKY_HORIZON.b - SKY_TOP.b) * t, 1.0);
            canvas.fill_rect(IntRect::new(0, y, w as i32, 1), c);
        }
        // below the horizon (unseen ground) fades to dark
        if split < h as i32 {
            canvas.fill_rect(IntRect::new(0, split, w as i32, h as i32 - split), Color::new(0.16, 0.22, 0.16, 1.0));
        }

        // sun: projected from a fixed direction, halo first
        if let Some(sun) = self.sun.clone().or_else(|| textures.load(fs, "sky/sun.png")) {
            self.sun = Some(sun.clone());
            let (sx, sy, sz) = basis.project(basis.eye + SUN_DIR * 4000.0, w, h);
            if !sx.is_nan() && sz > 0.0 && sx > -300.0 && sx < w as f32 + 300.0 && sy > -300.0 && sy < h as f32 + 300.0 {
                let (halo, disc) = (300.0, 150.0);
                canvas.draw_image(&sun, None, IntRect::new((sx - halo / 2.0) as i32, (sy - halo / 2.0) as i32, halo as i32, halo as i32), 0.28);
                canvas.draw_image(&sun, None, IntRect::new((sx - disc / 2.0) as i32, (sy - disc / 2.0) as i32, disc as i32, disc as i32), 0.95);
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
                let a = (CLOUD_ALPHA * 255.0 * fade) as u32;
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
                        d[0] = ((255 * a + d[0] as u32 * ia + 127) / 255) as u8;
                        d[1] = ((255 * a + d[1] as u32 * ia + 127) / 255) as u8;
                        d[2] = ((255 * a + d[2] as u32 * ia + 127) / 255) as u8;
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
            let shade = Color::new(part.tint.r * s, part.tint.g * s, part.tint.b * s, 1.0);
            let uv = atlas_uv(part_rect(part.kind, dir), dir.unit_uv());
            faces.push(Face { z, quad, color: shade, shade, tex: Some(FaceTexture { tex: skin.clone(), uv, mode: FaceMode::Opaque }) });
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::world::worldgen::ChunkGenerator;
    use crate::ogre::filesystem::FileSystem;

    /// Sand floor with a pool in front of the player; renders the back view
    /// (walking) and the front view (idle) to `/tmp/render/world_scene_*.png`.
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
        std::fs::create_dir_all("/tmp/render").unwrap();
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
            let pose = PlayerPose { pos, yaw, pitch: 18.0, moving, airborne: false };
            let mut renderer = WorldRenderer::new();
            // a few frames so the walk phase advances; every frame gets a fresh
            // canvas and depth buffer like the engine's render pass
            let mut canvas = Canvas::new(1280, 720);
            for i in 0..6 {
                canvas = Canvas::new(1280, 720);
                canvas.begin_depth(1280, 720);
                renderer.draw(&world, &camera, &defs, &mut canvas, &mut fs, &mut textures, i as f64 * 0.05, Some(pose));
            }
            canvas.end_depth();
            std::fs::write(format!("/tmp/render/world_scene_{name}.png"), canvas.to_png().unwrap()).unwrap();
        }
    }
}
