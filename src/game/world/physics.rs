//! Voxel collision and block picking.
//!
//! The original used PhysX 3.4 (`Ogre::PhysXScene`, `Ogre::RigidDynamicActor`,
//! character controller, ray casts against triangle meshes). For block
//! interaction the semantics needed are simple and are implemented here:
//!
//! * axis-separated AABB sweeps against `MoveCollide` (0 air, 1 solid,
//!   2 liquid, 3/4 projectile-only, 5 no physics) from `blockdef.csv`
//! * DDA voxel ray casts for block targeting (`BlockInteract`, `BlockPunch`)
//! * placement / face-direction helpers for `DIR_*` constants of common.lua

use crate::game::def::DefManager;
use crate::game::world::{World, WORLD_HEIGHT};
use crate::ogre::math::{Aabb, Vec3};
use crate::ogre::math::IVec3;

pub const BLOCK_SIZE: f32 = 100.0;

/// `DIR_NEG_X..DIR_POS_Y` (common.lua): 0 -X, 1 +X, 2 -Z, 3 +Z, 4 -Y, 5 +Y.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Dir {
    NegX = 0,
    PosX = 1,
    NegZ = 2,
    PosZ = 3,
    NegY = 4,
    PosY = 5,
}

impl Dir {
    pub fn from_index(i: i32) -> Dir {
        match i {
            0 => Dir::NegX,
            1 => Dir::PosX,
            2 => Dir::NegZ,
            3 => Dir::PosZ,
            4 => Dir::NegY,
            _ => Dir::PosY,
        }
    }
    pub fn offset(&self) -> IVec3 {
        match self {
            Dir::NegX => IVec3::new(-1, 0, 0),
            Dir::PosX => IVec3::new(1, 0, 0),
            Dir::NegZ => IVec3::new(0, 0, -1),
            Dir::PosZ => IVec3::new(0, 0, 1),
            Dir::NegY => IVec3::new(0, -1, 0),
            Dir::PosY => IVec3::new(0, 1, 0),
        }
    }
    pub fn opposite(&self) -> Dir {
        Dir::from_index((*self as i32) ^ 1)
    }
    /// Face hit by a ray travelling along `v` (dominant axis).
    pub fn from_vector(v: Vec3) -> Dir {
        let a = v.abs();
        if a.x >= a.y && a.x >= a.z {
            if v.x > 0.0 { Dir::NegX } else { Dir::PosX }
        } else if a.y >= a.z {
            if v.y > 0.0 { Dir::NegY } else { Dir::PosY }
        } else if v.z > 0.0 { Dir::NegZ } else { Dir::PosZ }
    }
    /// Facing direction of an actor as seen from yaw (degrees).
    pub fn from_yaw(yaw_deg: f32) -> Dir {
        let v = Vec3::from_yaw_pitch(yaw_deg, 0.0);
        if v.x.abs() > v.z.abs() {
            if v.x > 0.0 { Dir::PosX } else { Dir::NegX }
        } else if v.z > 0.0 { Dir::PosZ } else { Dir::NegZ }
    }
}

/// Collision category of a block (blockdef `MoveCollide`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Collide {
    Air,
    Solid,
    Liquid,
    /// Blocks projectiles only.
    ProjectileOnly,
    /// Air that stops bullets (glass panes etc.).
    AirStopBullets,
    NoPhysics,
}

pub fn collide_of(id: i32, defs: &DefManager) -> Collide {
    match defs.move_collide(id) {
        1 => Collide::Solid,
        2 => Collide::Liquid,
        3 => Collide::ProjectileOnly,
        4 => Collide::AirStopBullets,
        5 => Collide::NoPhysics,
        _ => Collide::Air,
    }
}

pub fn is_solid(id: i32, defs: &DefManager) -> bool {
    matches!(collide_of(id, defs), Collide::Solid)
}
pub fn is_liquid(id: i32, defs: &DefManager) -> bool {
    matches!(collide_of(id, defs), Collide::Liquid)
}

fn solid_at(world: &mut World, x: i32, y: i32, z: i32, defs: &DefManager) -> bool {
    if y < 0 {
        return true; // the void floor
    }
    if y >= WORLD_HEIGHT {
        return false;
    }
    is_solid(world.get_block_id(x, y, z, defs), defs)
}

/// Solid blocks an AABB overlaps (only full cubes count).
pub fn aabb_intersects_block(world: &mut World, box_: &Aabb, defs: &DefManager) -> bool {
    let b0 = box_.min;
    let b1 = box_.max;
    let (x0, y0, z0) = ((b0.x / BLOCK_SIZE).floor() as i32, (b0.y / BLOCK_SIZE).floor() as i32, (b0.z / BLOCK_SIZE).floor() as i32);
    let (x1, y1, z1) = (((b1.x - 0.001) / BLOCK_SIZE).floor() as i32, ((b1.y - 0.001) / BLOCK_SIZE).floor() as i32, ((b1.z - 0.001) / BLOCK_SIZE).floor() as i32);
    for x in x0..=x1 {
        for y in y0.max(0)..=y1.min(WORLD_HEIGHT - 1) {
            for z in z0..=z1 {
                if solid_at(world, x, y, z, defs) {
                    let min = Vec3::new(x as f32 * BLOCK_SIZE, y as f32 * BLOCK_SIZE, z as f32 * BLOCK_SIZE);
                    let cell = Aabb::new(min, min + Vec3::splat(BLOCK_SIZE));
                    if cell.intersects(box_) {
                        return true;
                    }
                }
            }
        }
    }
    false
}

/// Result of a swept move.
#[derive(Clone, Debug, Default)]
pub struct MoveResult {
    pub position: Vec3,
    /// Component-wise flags: movement was blocked on this axis.
    pub blocked: [bool; 3],
    pub on_ground: bool,
    pub in_liquid: bool,
    pub head_in_liquid: bool,
}

/// Move an axis-aligned box of half-extents `half` by `delta`, sliding along
/// walls. `pos` is the bottom centre of the box — the actor's feet, which is
/// where the spawn points, the scripts' positions and the camera target put
/// an actor (centre it instead and a spawned actor stands half its height in
/// the ground and cannot move). `half` must be positive.
/// Gap kept between a moved box and the surface it runs into.
pub const CONTACT_GAP: f32 = 0.01;

pub fn sweep_aabb(world: &mut World, defs: &DefManager, pos: Vec3, half: Vec3, delta: Vec3) -> MoveResult {
    let mut p = pos;
    let mut res = MoveResult::default();
    // centred on `bottom` in x / z, standing on it in y
    let box_at = |bottom: Vec3| Aabb::new(bottom - Vec3::new(half.x, 0.0, half.z), bottom + Vec3::new(half.x, half.y * 2.0, half.z));
    // Y axis
    let mut dy = delta.y;
    while dy != 0.0 {
        let step = dy.signum() * dy.abs().min(5.0);
        let next = p + Vec3::new(0.0, step, 0.0);
        if aabb_intersects_block(world, &box_at(next), defs) {
            if step < 0.0 {
                res.on_ground = true;
                // stand a hair above the top of the block that was hit
                p.y = (next.y / BLOCK_SIZE).ceil() * BLOCK_SIZE + CONTACT_GAP;
            } else {
                p.y = ((next.y + half.y * 2.0) / BLOCK_SIZE).floor() * BLOCK_SIZE - half.y * 2.0 - CONTACT_GAP;
            }
            res.blocked[1] = true;
            break;
        }
        p = next;
        dy -= step;
    }
    // X axis
    let mut dx = delta.x;
    while dx != 0.0 {
        let step = dx.signum() * dx.abs().min(5.0);
        let next = p + Vec3::new(step, 0.0, 0.0);
        if aabb_intersects_block(world, &box_at(next), defs) {
            res.blocked[0] = true;
            // stop a hair short of the face that was hit (nudging from the
            // current position instead let a grounded actor creep upwards)
            p.x = if step > 0.0 { ((next.x + half.x) / BLOCK_SIZE).floor() * BLOCK_SIZE - half.x - CONTACT_GAP } else { ((next.x - half.x) / BLOCK_SIZE).ceil() * BLOCK_SIZE + half.x + CONTACT_GAP };
            break;
        }
        p = next;
        dx -= step;
    }
    // Z axis
    let mut dz = delta.z;
    while dz != 0.0 {
        let step = dz.signum() * dz.abs().min(5.0);
        let next = p + Vec3::new(0.0, 0.0, step);
        if aabb_intersects_block(world, &box_at(next), defs) {
            res.blocked[2] = true;
            p.z = if step > 0.0 { ((next.z + half.z) / BLOCK_SIZE).floor() * BLOCK_SIZE - half.z - CONTACT_GAP } else { ((next.z - half.z) / BLOCK_SIZE).ceil() * BLOCK_SIZE + half.z + CONTACT_GAP };
            break;
        }
        p = next;
        dz -= step;
    }
    res.position = p;
    let (bx, by, bz) = (p.x as i32 / 100, p.y as i32 / 100, p.z as i32 / 100);
    res.in_liquid = is_liquid(world.get_block_id(bx, by, bz, defs), defs) || is_liquid(world.get_block_id(bx, by - 1, bz, defs), defs);
    res.head_in_liquid = is_liquid(world.get_block_id(bx, (p.y + half.y * 1.6) as i32 / 100, bz, defs), defs);
    if !res.on_ground {
        res.on_ground = delta.y <= 0.0 && aabb_intersects_block(world, &box_at(p - Vec3::new(0.0, 2.0, 0.0)), defs);
    }
    res
}

/// Result of a voxel ray cast.
#[derive(Clone, Debug)]
pub struct RayHit {
    pub block: IVec3,
    /// Block in front of the hit face (where an item would be placed).
    pub place: IVec3,
    pub face: Dir,
    pub hit_pos: Vec3,
    pub distance: f32,
    pub id: i32,
}

/// DDA ray cast against solid (and optionally liquid) blocks.
pub fn raycast_blocks(world: &mut World, defs: &DefManager, origin: Vec3, dir: Vec3, max_dist: f32, hit_liquid: bool) -> Option<RayHit> {
    raycast_with(world, defs, origin, dir, max_dist, |_, c| c == Collide::Solid || (hit_liquid && c == Collide::Liquid))
}

/// The ray cast of a click: solid blocks, and the blocks the mouse can pick
/// although the player walks through them (`ClickCollide`: wires, sensors,
/// torches, plants …).
pub fn raycast_click(world: &mut World, defs: &DefManager, origin: Vec3, dir: Vec3, max_dist: f32) -> Option<RayHit> {
    raycast_with(world, defs, origin, dir, max_dist, |id, c| id != 0 && (c == Collide::Solid || defs.block(id).is_some_and(|b| b.click_collide != 0)))
}

fn raycast_with(world: &mut World, defs: &DefManager, origin: Vec3, dir: Vec3, max_dist: f32, hit_test: impl Fn(i32, Collide) -> bool) -> Option<RayHit> {
    let dir = dir.normalize();
    let mut x = (origin.x / BLOCK_SIZE).floor() as i32;
    let mut y = (origin.y / BLOCK_SIZE).floor() as i32;
    let mut z = (origin.z / BLOCK_SIZE).floor() as i32;
    let step = |v: f32| if v > 0.0 { 1 } else if v < 0.0 { -1 } else { 0 };
    let (sx, sy, sz) = (step(dir.x), step(dir.y), step(dir.z));
    let t_delta = |v: f32| if v.abs() < 1e-6 { f32::INFINITY } else { (BLOCK_SIZE / v.abs()).max(0.0) };
    let (tdx, tdy, tdz) = (t_delta(dir.x), t_delta(dir.y), t_delta(dir.z));
    let boundary = |p: f32, s: i32| if s > 0 { ((p / BLOCK_SIZE).floor() + 1.0) * BLOCK_SIZE } else { (p / BLOCK_SIZE).floor() * BLOCK_SIZE };
    let t_max = |b: f32, o: f32, v: f32, td: f32| if td.is_infinite() || v == 0.0 { f32::INFINITY } else { ((b - o) / v).abs() };
    let (mut tx, mut ty, mut tz) = (
        t_max(boundary(origin.x, sx), origin.x, dir.x, tdx),
        t_max(boundary(origin.y, sy), origin.y, dir.y, tdy),
        t_max(boundary(origin.z, sz), origin.z, dir.z, tdz),
    );
    let mut prev = IVec3::new(x, y, z);
    let mut dist = 0.0f32;
    let mut face = Dir::PosY;
    let mut guard = 0;
    while dist <= max_dist && guard < 4096 {
        guard += 1;
        let id = if y < 0 || y >= WORLD_HEIGHT { 0 } else { world.get_block_id(x, y, z, defs) };
        let c = collide_of(id, defs);
        let hit = hit_test(id, c);
        if hit && dist > 0.0 || hit && (x, y, z) != (prev.x, prev.y, prev.z) {
            return Some(RayHit { block: IVec3::new(x, y, z), place: prev, face, hit_pos: origin + dir * dist, distance: dist, id });
        }
        prev = IVec3::new(x, y, z);
        if tx <= ty && tx <= tz {
            dist = tx;
            x += sx;
            tx += tdx;
            face = if sx > 0 { Dir::NegX } else { Dir::PosX };
        } else if ty <= tz {
            dist = ty;
            y += sy;
            ty += tdy;
            face = if sy > 0 { Dir::NegY } else { Dir::PosY };
        } else {
            dist = tz;
            z += sz;
            tz += tdz;
            face = if sz > 0 { Dir::NegZ } else { Dir::PosZ };
        }
        if tx.is_infinite() && ty.is_infinite() && tz.is_infinite() {
            break;
        }
    }
    None
}

/// Centre of the face hit by a ray, in world units (crosshair position).
pub fn face_center(hit: &RayHit) -> Vec3 {
    let c = crate::ogre::math::block_center(hit.block);
    let o = hit.face.offset();
    c + Vec3::new(o.x as f32, o.y as f32, o.z as f32) * 50.0
}

/// Is the position inside a liquid (swimming)?
pub fn position_in_liquid(world: &mut World, defs: &DefManager, pos: Vec3) -> bool {
    let b = crate::ogre::math::coord_div_block(pos);
    is_liquid(world.get_block_id(b.x, b.y, b.z, defs), defs)
}

/// First free position of a 2-block-tall actor standing on the surface.
pub fn standing_position(world: &mut World, defs: &DefManager, x: i32, z: i32) -> Vec3 {
    let p = world.chunk_proper_spawn_pos(x, z, defs);
    crate::ogre::math::block_center(p) + Vec3::new(0.0, 50.0, 0.0)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::world::{ChunkGenerator, WorldDesc};

    fn setup() -> (World, DefManager) {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        if !root.exists() {
            return (World::new(WorldDesc::default(), ChunkGenerator::flat(1, 40)), DefManager::new());
        }
        let mut fs = crate::ogre::filesystem::FileSystem::new(root, std::env::temp_dir().join("mw-phys-data"));
        let mut d = DefManager::new();
        d.load_all(&mut fs);
        let w = World::new(WorldDesc::default(), ChunkGenerator::flat(1, 40));
        (w, d)
    }

    #[test]
    fn collide_classes() {
        let (w, d) = setup();
        if d.num("blockdef") == 0 {
            return;
        }
        let _ = w;
        assert_eq!(collide_of(0, &d), Collide::Air);
        assert_eq!(collide_of(104, &d), Collide::Solid);
        assert_eq!(collide_of(3, &d), Collide::Liquid);
        assert_eq!(collide_of(224, &d), Collide::Air);
        assert!(is_solid(1, &d));
        assert!(!is_solid(737, &d), "jars are not solid");
    }

    #[test]
    fn sweep_lands_on_ground_and_walls() {
        let (w, d) = setup();
        let mut w = w;
        if d.num("blockdef") == 0 {
            return;
        }
        let half = Vec3::new(30.0, 90.0, 30.0);
        // falling onto the flat platform (top of block 40 → y = 4100): the
        // feet rest on it, not the centre of the box
        let r = sweep_aabb(&mut w, &d, Vec3::new(50.0, 4400.0, 50.0), half, Vec3::new(0.0, -400.0, 0.0));
        assert!(r.on_ground && r.blocked[1]);
        assert!((r.position.y - 4100.0).abs() < 0.1, "resting y {}", r.position.y);
        // standing still does not creep: gravity keeps finding the ground at the same height
        let mut still = r.position;
        for _ in 0..100 {
            still = sweep_aabb(&mut w, &d, still, half, Vec3::new(0.0, -2.4, 0.0)).position;
        }
        assert!((still.y - r.position.y).abs() < 1e-3, "crept from {} to {}", r.position.y, still.y);
        // a box standing on the ground must be free to walk: the spawn points
        // put the feet on the surface
        let walk = sweep_aabb(&mut w, &d, Vec3::new(50.0, 4100.0, 50.0), half, Vec3::new(0.0, 0.0, 120.0));
        assert!(!walk.blocked[2] && (walk.position.z - 170.0).abs() < 0.01, "z {}", walk.position.z);
        // wall: build a column of stone at x = 3 and walk into it
        for y in 41..43 {
            w.set_block_all(3, y, 0, 104, 0, &d);
        }
        let r2 = sweep_aabb(&mut w, &d, Vec3::new(250.0, 4190.0, 50.0), half, Vec3::new(200.0, 0.0, 0.0));
        assert!(r2.blocked[0]);
        assert!(r2.position.x < 270.0, "stopped before the wall: {}", r2.position.x);
        let free = sweep_aabb(&mut w, &d, Vec3::new(250.0, 4190.0, 50.0), half, Vec3::new(0.0, 0.0, 150.0));
        assert!(!free.blocked[2] && (free.position.z - 200.0).abs() < 0.01);
        // stepping off the edge of the world (y<0 is solid)
        let far = sweep_aabb(&mut w, &d, Vec3::new(50.0, 10.0, 50.0), half, Vec3::new(0.0, -1000.0, 0.0));
        assert!(far.on_ground);
    }

    #[test]
    fn raycast_hits_block_face() {
        let (w, d) = setup();
        let mut w = w;
        if d.num("blockdef") == 0 {
            return;
        }
        // look straight down from above the platform
        let hit = raycast_blocks(&mut w, &d, Vec3::new(50.0, 5000.0, 50.0), Vec3::new(0.0, -1.0, 0.0), 5000.0, false).unwrap();
        assert_eq!(hit.block, IVec3::new(0, 40, 0));
        assert_eq!(hit.place, IVec3::new(0, 41, 0));
        assert_eq!(hit.face, Dir::PosY);
        assert!((hit.distance - 900.0).abs() < 1.0, "distance {}", hit.distance);
        // sideways into a wall
        for y in 45..47 {
            w.set_block_all(5, y, 5, 104, 0, &d);
        }
        let h2 = raycast_blocks(&mut w, &d, Vec3::new(50.0, 4550.0, 550.0), Vec3::new(1.0, 0.0, 0.0), 2000.0, false).unwrap();
        assert_eq!(h2.block, IVec3::new(5, 45, 5));
        assert_eq!(h2.face, Dir::NegX);
        assert_eq!(h2.place, IVec3::new(4, 45, 5));
        assert!((h2.distance - 450.0).abs() < 1.0);
        assert!(raycast_blocks(&mut w, &d, Vec3::new(50.0, 4550.0, 550.0), Vec3::new(-1.0, 0.0, 0.0), 100.0, false).is_none());
        // liquids are only hit when asked for
        for y in 60..63 {
            w.set_block_all(9, y, 9, 3, 0, &d);
        }
        let origin = Vec3::new(950.0, 6150.0, 550.0);
        assert!(raycast_blocks(&mut w, &d, origin, Vec3::new(0.0, 0.0, 1.0), 2000.0, false).is_none());
        let water = raycast_blocks(&mut w, &d, origin, Vec3::new(0.0, 0.0, 1.0), 2000.0, true).unwrap();
        assert_eq!(water.block, IVec3::new(9, 61, 9));
        let fc = face_center(&water);
        assert!((fc.z - 900.0).abs() < 0.01 && (fc.x - 950.0).abs() < 0.01, "{:?}", fc);
    }

    #[test]
    fn dirs() {
        assert_eq!(Dir::from_index(0).offset(), IVec3::new(-1, 0, 0));
        assert_eq!(Dir::from_index(5).offset(), IVec3::new(0, 1, 0));
        assert_eq!(Dir::NegY.opposite(), Dir::PosY);
        assert_eq!(Dir::from_vector(Vec3::new(0.0, -1.0, 0.2)), Dir::PosY);
        assert_eq!(Dir::from_vector(Vec3::new(0.0, 0.0, 3.0)), Dir::NegZ);
        assert_eq!(Dir::from_yaw(90.0), Dir::PosX);
        assert_eq!(Dir::from_yaw(0.0), Dir::PosZ);
        assert_eq!(Dir::from_yaw(180.0), Dir::NegZ);
        assert_eq!(Dir::from_yaw(270.0), Dir::NegX);
        assert_eq!(Dir::from_yaw(-90.0), Dir::NegX);
    }
}
