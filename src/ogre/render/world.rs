//! Software voxel world renderer — the original drew GLES2 chunk meshes; this
//! port rasterises the surface faces around the camera back-to-front into the
//! same canvas the UI layer draws onto.
//!
//! Colour, not texture: every block id maps to a palette colour with per-face
//! shading, which keeps the CPU rasteriser fast and still reads like the
//! original world (grass / dirt / stone / wood / water …).

use crate::game::camera::{CameraBasis, CameraManager};
use crate::game::def::DefManager;
use crate::game::world::physics::{is_liquid, BLOCK_SIZE};
use crate::game::world::{World, WORLD_HEIGHT};
use crate::ogre::math::{IVec3, Vec2, Vec3};
use crate::ogre::render::{Canvas, Color, IntRect};

/// Sky colour at the top of the screen and at the horizon.
const SKY_TOP: Color = Color::new(0.45, 0.68, 0.95, 1.0);
const SKY_HORIZON: Color = Color::new(0.76, 0.86, 0.96, 1.0);
/// Blocks within this radius (in chunks of 16) around the camera are drawn.
const CHUNK_RADIUS: i32 = 2;
/// Vertical window (in blocks) scanned around the camera each frame.
const Y_WINDOW: i32 = 28;
/// Safety cap on faces per frame.
const MAX_FACES: usize = 90_000;
/// Block ids below this are classified through a per-frame table.
const LIQUID_TABLE: usize = 4096;

/// One drawable face: screen quad with per-corner view depth.
struct Face {
    z: [f32; 4],
    quad: [Vec2; 4],
    color: Color,
}

/// Palette of the common original block ids (`BLOCK_*` constants of the
/// binding root); unknown ids hash to a stable pastel.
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
        Dir::PosX | Dir::NegX => 0.78,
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

/// Stand-in for the player model (the original renders a skinned mesh, which
/// this port has no renderer for): head, torso, arms and legs as shaded boxes
/// in the actor's local frame (x right, y up, z forward; the actor box is
/// 60 x 180 x 60 units, `pos` is its centre).
fn push_player(faces: &mut Vec<Face>, pos: Vec3, yaw: f32, basis: &CameraBasis, w: u32, h: u32) {
    const SKIN: Color = Color::new(0.96, 0.8, 0.69, 1.0);
    const SHIRT: Color = Color::new(0.23, 0.55, 0.86, 1.0);
    const PANTS: Color = Color::new(0.25, 0.28, 0.55, 1.0);
    const HAIR: Color = Color::new(0.33, 0.2, 0.1, 1.0);
    // (low corner, high corner, colour, is head)
    const PARTS: [(Vec3, Vec3, Color, bool); 6] = [
        (Vec3::new(-25.0, -90.0, -12.0), Vec3::new(-5.0, -10.0, 12.0), PANTS, false),   // left leg
        (Vec3::new(5.0, -90.0, -12.0), Vec3::new(25.0, -10.0, 12.0), PANTS, false),     // right leg
        (Vec3::new(-27.0, -10.0, -15.0), Vec3::new(27.0, 50.0, 15.0), SHIRT, false),    // torso
        (Vec3::new(-45.0, -5.0, -10.0), Vec3::new(-29.0, 55.0, 10.0), SKIN, false),     // left arm
        (Vec3::new(29.0, -5.0, -10.0), Vec3::new(45.0, 55.0, 10.0), SKIN, false),       // right arm
        (Vec3::new(-17.0, 52.0, -17.0), Vec3::new(17.0, 88.0, 17.0), SKIN, true),       // head
    ];
    let (sy, cy) = yaw.to_radians().sin_cos();
    let fwd = Vec3::new(sy, 0.0, cy);
    let right = Vec3::new(cy, 0.0, -sy);
    for (lo, hi, color, head) in PARTS {
        for dir in ALL_DIRS {
            let quad_world = dir.corners_box(lo, hi);
            let mut quad = [Vec2::new(0.0, 0.0); 4];
            let mut z = [0.0f32; 4];
            let mut ok = true;
            for (i, c) in quad_world.into_iter().enumerate() {
                let world = pos + right * c.x + Vec3::new(0.0, c.y, 0.0) + fwd * c.z;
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
            // the top of the head is hair
            let base = if head && dir == Dir::PosY { HAIR } else { color };
            let s = face_shade(dir);
            faces.push(Face { z, quad, color: Color::new(base.r * s, base.g * s, base.b * s, 1.0) });
        }
    }
}

/// Draw the world behind the UI: sky, then every surface face in range.
/// `player` = (position, yaw) of the main player, drawn as a blocky figure.
pub fn draw(world: &mut World, camera: &CameraManager, defs: &DefManager, canvas: &mut Canvas, player: Option<(Vec3, f32)>) {
    let (w, h) = (canvas.width, canvas.height);
    draw_sky(canvas, w, h, camera);

    let target = camera.target;
    let eye = camera.eye;
    // one basis and one liquid table per frame: the face loop below asks
    // both for every block and every corner
    let basis = camera.basis();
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

    let mut faces: Vec<Face> = Vec::new();
    for chx in chunk_x - CHUNK_RADIUS..=chunk_x + CHUNK_RADIUS {
        for chz in chunk_z - CHUNK_RADIUS..=chunk_z + CHUNK_RADIUS {
            world.ensure_chunk(chx, chz, defs);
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
                            let visible = if liquid {
                                nid == 0
                            } else {
                                nid == 0 || is_liq(nid)
                            };
                            if !visible || faces.len() >= MAX_FACES {
                                continue;
                            }
                            let (wx, wy, wz) = (x as f32 * BLOCK_SIZE, y as f32 * BLOCK_SIZE, z as f32 * BLOCK_SIZE);
                            let mut quad = [Vec2::new(0.0, 0.0); 4];
                            let mut z = [0.0f32; 4];
                            let mut ok = true;
                            for (i, c) in dir.corners(wx, wy, wz).into_iter().enumerate() {
                                let (px, py, pz) = basis.project(c, w, h);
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
                            // frustum cull: all corners off one screen edge
                            let (mut l, mut r, mut t, mut b) = (true, true, true, true);
                            for q in &quad {
                                if q.x >= 0.0 { l = false; }
                                if q.x <= w as f32 { r = false; }
                                if q.y >= 0.0 { t = false; }
                                if q.y <= h as f32 { b = false; }
                            }
                            if l || r || t || b {
                                continue;
                            }
                            let mut color = block_color(id);
                            if liquid {
                                color.a = 0.62;
                            }
                            let s = face_shade(dir);
                            color.r *= s;
                            color.g *= s;
                            color.b *= s;
                            faces.push(Face { z, quad, color });
                        }
                    }
                }
            }
        }
    }

    if let Some((pos, yaw)) = player {
        push_player(&mut faces, pos, yaw, &basis, w, h);
    }

    // painter's algorithm: far faces first
    faces.sort_by(|a, b| {
        let avg = |f: &Face| f.z.iter().sum::<f32>() / 4.0;
        avg(b).partial_cmp(&avg(a)).unwrap_or(std::cmp::Ordering::Equal)
    });
    for f in faces {
        canvas.fill_quad_d(f.quad, f.z, f.color);
    }
}

/// Vertical sky gradient towards the view horizon.
fn draw_sky(canvas: &mut Canvas, w: u32, h: u32, camera: &CameraManager) {
    // the horizon rises when the camera looks down
    let pitch = camera.pitch.to_radians();
    let horizon = (h as f32 * (0.5 + pitch / std::f32::consts::FRAC_PI_2)).round() as i32;
    let split = horizon.clamp(8, h as i32 - 8);
    for y in 0..split {
        let t = y as f32 / split.max(1) as f32;
        let c = Color::new(SKY_TOP.r + (SKY_HORIZON.r - SKY_TOP.r) * t, SKY_TOP.g + (SKY_HORIZON.g - SKY_TOP.g) * t, SKY_TOP.b + (SKY_HORIZON.b - SKY_TOP.b) * t, 1.0);
        canvas.fill_rect(IntRect::new(0, y, w as i32, 1), c);
    }
    // below the horizon (unseen ground) fades to dark
    if split < h as i32 {
        canvas.fill_rect(IntRect::new(0, split, w as i32, h as i32 - split), Color::new(0.16, 0.22, 0.16, 1.0));
    }
}
