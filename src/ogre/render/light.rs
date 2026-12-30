//! Per-chunk block lighting: sky light (columns open to the sky, spreading
//! sideways) and torch light (emitting blocks flood-filled), both 0..15 and
//! cached per chunk until the chunk changes.
//!
//! Every chunk grid covers 18x18 columns (one block margin) and the full
//! height so that light crossing the chunk border is correct for sources
//! inside the margin; the renderer only reads the inner 16x16.

use std::collections::VecDeque;

use crate::game::def::DefManager;
use crate::game::world::chunk::{CHUNK_SIZE, WORLD_HEIGHT};
use crate::game::world::World;

pub const GRID: usize = CHUNK_SIZE as usize + 2;
const HEIGHT: usize = WORLD_HEIGHT as usize;

#[inline]
fn cell(x: usize, y: usize, z: usize) -> usize {
    (y * GRID + z) * GRID + x
}

pub struct LightGrid {
    pub sky: Vec<u8>,
    pub torch: Vec<u8>,
}

/// Light attenuation of a block: 15 blocks light completely (stone), 0 is
/// transparent (air, glass, plants); missing definitions are opaque.
fn atten(defs: &DefManager, id: i32) -> u8 {
    if id <= 0 {
        return 0;
    }
    match defs.block(id) {
        Some(b) => b.light_atten.clamp(0, 15) as u8,
        None => 15,
    }
}

fn emission(defs: &DefManager, id: i32) -> u8 {
    if id <= 0 {
        return 0;
    }
    defs.block(id).map(|b| b.light_src.clamp(0, 15) as u8).unwrap_or(0)
}

/// Flood `light` from the queued cells: every step into a neighbour costs
/// `max(1, attenuation)`; `down_keep` makes full sky light travel downwards
/// without loss.
fn flood(world: &World, defs: &DefManager, cx: i32, cz: i32, light: &mut [u8], queue: &mut VecDeque<(usize, u8)>, down_keep: bool) {
    let ids = |x: i32, y: i32, z: i32| -> i32 {
        if y < 0 || y >= WORLD_HEIGHT {
            return 0;
        }
        let (lx, lz) = (x - cx * CHUNK_SIZE, z - cz * CHUNK_SIZE);
        if (0..CHUNK_SIZE).contains(&lx) && (0..CHUNK_SIZE).contains(&lz) {
            world.chunk(cx, cz).map(|c| c.get(lx as usize, y as usize, lz as usize) as i32).unwrap_or(0)
        } else {
            block_at(world, x, y, z)
        }
    };
    while let Some((idx, l)) = queue.pop_front() {
        if l <= 1 || light[idx] != l {
            continue;
        }
        let y = idx / (GRID * GRID);
        let rem = idx % (GRID * GRID);
        let z = rem / GRID;
        let x = rem % GRID;
        for (dx, dy, dz) in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)] {
            let (nx, ny, nz) = (x as i32 + dx, y as i32 + dy, z as i32 + dz);
            if nx < 0 || nx >= GRID as i32 || nz < 0 || nz >= GRID as i32 || ny < 0 || ny >= WORLD_HEIGHT {
                continue;
            }
            let wx = cx * CHUNK_SIZE + nx - 1;
            let wz = cz * CHUNK_SIZE + nz - 1;
            let id = ids(wx, ny, wz);
            let a = atten(defs, id);
            if a >= 15 {
                continue;
            }
            // sky light falling straight down through transparent blocks
            let next = if down_keep && dy == -1 && l == 15 && a == 0 { 15 } else { l.saturating_sub(a.max(1)) };
            let n = cell(nx as usize, ny as usize, nz as usize);
            if next > light[n] {
                light[n] = next;
                queue.push_back((n, next));
            }
        }
    }
}

/// Immutable block read (0 when the chunk is not loaded).
#[inline]
fn block_at(world: &World, x: i32, y: i32, z: i32) -> i32 {
    if y < 0 || y >= WORLD_HEIGHT {
        return 0;
    }
    let (cx, cz) = (x.div_euclid(CHUNK_SIZE), z.div_euclid(CHUNK_SIZE));
    world.chunk(cx, cz).map(|c| c.get(x.rem_euclid(CHUNK_SIZE) as usize, y as usize, z.rem_euclid(CHUNK_SIZE) as usize) as i32).unwrap_or(0)
}

/// Compute the light of the chunk `(cx, cz)`.
pub fn compute(world: &World, defs: &DefManager, cx: i32, cz: i32) -> LightGrid {
    let mut sky = vec![0u8; GRID * GRID * HEIGHT];
    let mut torch = vec![0u8; GRID * GRID * HEIGHT];
    let mut queue = VecDeque::new();
    let x0 = cx * CHUNK_SIZE - 1;
    let z0 = cz * CHUNK_SIZE - 1;
    for lx in 0..GRID {
        for lz in 0..GRID {
            // walk down from the top: full light until the first opaque block
            let mut open = true;
            for y in (0..WORLD_HEIGHT).rev() {
                let id = block_at(world, x0 + lx as i32, y, z0 + lz as i32);
                let a = atten(defs, id);
                let e = emission(defs, id);
                let c = cell(lx, y as usize, lz);
                if e > 0 {
                    torch[c] = e;
                    queue.push_back((c, e));
                }
                if open && a == 0 {
                    sky[c] = 15;
                } else if open {
                    // partially transparent (water): light fades from here on
                    sky[c] = 15 - a;
                    open = false;
                } else {
                    open = false;
                }
            }
        }
    }
    // sky: every lit cell seeds the sideways spread
    let mut sky_queue: VecDeque<(usize, u8)> = (0..sky.len()).filter(|&i| sky[i] == 15).map(|i| (i, 15)).collect();
    flood(world, defs, cx, cz, &mut sky, &mut sky_queue, true);
    flood(world, defs, cx, cz, &mut torch, &mut queue, false);
    LightGrid { sky, torch }
}

impl LightGrid {
    /// Sky light at block-local coordinates (`lx`, `lz` in -1..=16).
    #[inline]
    pub fn sky_at(&self, lx: i32, y: i32, lz: i32) -> u8 {
        if y < 0 {
            return 15;
        }
        if y >= WORLD_HEIGHT || lx < -1 || lx > CHUNK_SIZE || lz < -1 || lz > CHUNK_SIZE {
            return 0;
        }
        self.sky[cell((lx + 1) as usize, y as usize, (lz + 1) as usize)]
    }

    #[inline]
    pub fn torch_at(&self, lx: i32, y: i32, lz: i32) -> u8 {
        if y < 0 || y >= WORLD_HEIGHT || lx < -1 || lx > CHUNK_SIZE || lz < -1 || lz > CHUNK_SIZE {
            return 0;
        }
        self.torch[cell((lx + 1) as usize, y as usize, (lz + 1) as usize)]
    }
}
