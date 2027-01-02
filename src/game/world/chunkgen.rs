//! `ChunkGenNormal`: the terrain height field of the original engine
//! (`ChunkGenerator` / `ChunkGenNormal::initializeNoiseField` /
//! `noise2ChunkData`), ported bit-exact from the game's binary.
//!
//! The pipeline is the Minecraft-1.7 one:
//!
//! 1. five octave Perlin generators are created from one `ChunkRandGen`
//!    seeded with `(seed1 << 16) ^ seed2` (`ChunkGenerator::ChunkGenerator`);
//! 2. `initialize_noise_field` samples them on a 5×17×5 lattice (4 blocks in
//!    x/z, 8 in y), blends the `MinHeight`/`MaxHeight` of the biomes over a
//!    5×5 window and combines everything into a density per lattice point;
//! 3. `noise_to_blocks` interpolates the lattice trilinearly and writes stone
//!    where the density is positive, water below sea level (62) elsewhere.
//!
//! Biomes come from `crate::game::world::terrgen::TerrainIdGenerator`
//! (the 地形码 → biome map of the original); this module only turns a biome
//! grid into blocks. Caves, surface layers and decorations are applied later.

use crate::game::world::noise::NoiseGeneratorOctaves;
use crate::util::drand48::ChunkRandGen;

pub const STONE: u16 = 104;
pub const WATER: u16 = 3;
pub const SAND: u16 = 106;
pub const SANDSTONE: u16 = 108;
pub const ICE: u16 = 123;
pub const BEDROCK: u16 = 1;
/// Blocks at or below this level are flooded (`noise2ChunkData`).
pub const SEA_LEVEL: i32 = 62;

/// A biome as far as the height field is concerned: `biomedef.csv`
/// `MinHeight` / `MaxHeight` (`BiomeDef` +0x44 / +0x48).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct BiomeHeight {
    pub min: f32,
    pub max: f32,
}

/// A biome as far as the surface layers are concerned (`BiomeDef` +0x4c,
/// +0x54, +0x58, +0x5c): `Heat`, `FillBlock`, `FillDepth`, `TopBlock`.
#[derive(Clone, Copy, Debug, PartialEq, Default)]
pub struct BiomeSurface {
    pub heat: f32,
    pub fill: i32,
    pub depth: i32,
    pub top: i32,
}

#[derive(Clone)]
pub struct ChunkGenNormal {
    pub seed64: u64,
    /// 16 octaves, `+0x100` ("noiseGen1")
    noise1: NoiseGeneratorOctaves,
    /// 16 octaves, `+0x108` ("noiseGen2")
    noise2: NoiseGeneratorOctaves,
    /// 8 octaves, `+0x110` ("noiseGen3", the slow blend noise)
    noise3: NoiseGeneratorOctaves,
    /// 4 octaves, `+0x118` (not used by the height field)
    noise4: NoiseGeneratorOctaves,
    /// 16 octaves, `+0x120` (2-D "noiseGen5")
    noise5: NoiseGeneratorOctaves,
    /// `parabolicField[a][r] = 10 / sqrt(a² + r² + 0.2)`, a, r ∈ −2..=2
    parabolic: [f32; 25],
    /// the generator's `ChunkRandGen` after the five noise generators drew
    /// their seeds (`replaceEcosysBlocks` continues it — a fresh generator
    /// object is built per chunk, so this state is the same for every chunk)
    rand: ChunkRandGen,
}

impl ChunkGenNormal {
    /// `ChunkGenNormal(World*, seed1, seed2, cx, cz)` without the world:
    /// `seed64 = (seed1 << 16) ^ seed2`.
    pub fn new(seed1: u32, seed2: u32) -> ChunkGenNormal {
        let seed64 = ((seed1 as u64) << 16) ^ seed2 as u64;
        let mut rand = ChunkRandGen::new();
        rand.set_seed64(seed64);
        let noise1 = NoiseGeneratorOctaves::new(&mut rand, 16);
        let noise2 = NoiseGeneratorOctaves::new(&mut rand, 16);
        let noise3 = NoiseGeneratorOctaves::new(&mut rand, 8);
        let noise4 = NoiseGeneratorOctaves::new(&mut rand, 4);
        let noise5 = NoiseGeneratorOctaves::new(&mut rand, 16);
        let mut parabolic = [0.0f32; 25];
        for a in 0..5 {
            for r in 0..5 {
                let (da, dr) = (a as i32 - 2, r as i32 - 2);
                parabolic[a * 5 + r] = 10.0f32 / ((da * da + dr * dr) as f32 + 0.2f32).sqrt();
            }
        }
        ChunkGenNormal { seed64, noise1, noise2, noise3, noise4, noise5, parabolic, rand }
    }

    /// `initializeNoiseField(out, posX, posY, posZ, nx, ny, nz)`.
    ///
    /// `grid` is the flat biome grid the generator uses for the blur —
    /// `getGenEcosystems(4cx-2, 4cz-2, 9, 9)`, row-major with 9 columns —
    /// given as a function of the flat index (returning `None` where the
    /// original has a null ecosystem / biome definition). The lattice sample
    /// `(i, j)` is blurred over `grid[(j + a) * 9 + (i + r)]`, a, r ∈ 0..5.
    /// Returns `nx*ny*nz` densities indexed `(x*nz + z)*ny + y`.
    pub fn initialize_noise_field(&self, out: &mut Vec<f64>, grid: &dyn Fn(usize) -> Option<BiomeHeight>, grid_len: usize, pos_x: i32, pos_y: i32, pos_z: i32, nx: usize, ny: usize, nz: usize) {
        out.clear();
        out.resize(nx * ny * nz, 0.0);
        let mut noise5 = Vec::new();
        self.noise5.generate2d(&mut noise5, pos_x, pos_z, nx, nz, 200.0, 200.0);
        let mut noise3 = Vec::new();
        self.noise3.generate(&mut noise3, pos_x, pos_y, pos_z, nx, ny, nz, 684.412 / 80.0, 684.412 / 160.0, 684.412 / 80.0);
        let mut noise1 = Vec::new();
        self.noise1.generate(&mut noise1, pos_x, pos_y, pos_z, nx, ny, nz, 684.412, 684.412, 684.412);
        let mut noise2 = Vec::new();
        self.noise2.generate(&mut noise2, pos_x, pos_y, pos_z, nx, ny, nz, 684.412, 684.412, 684.412);
        if nx == 0 {
            return;
        }
        for i in 0..nx {
            for j in 0..nz {
                // ---- biome blur (single precision, like the original) ----
                let mut sum_min = 0.0f32;
                let mut sum_max = 0.0f32;
                let mut sum_w = 0.0f32;
                let center = grid((j + 2) * 9 + (i + 2));
                // accumulation order of the original: weight column first,
                // then the five unrolled cells (single precision rounds in order)
                for r in 0..5 {
                    for a in 0..5 {
                        let idx = (j + a) * 9 + (i + r);
                        if idx >= grid_len {
                            continue;
                        }
                        let Some(cell) = grid(idx) else { continue };
                        let mut w = self.parabolic[a * 5 + r] / (cell.min + 2.0);
                        if let Some(c) = center {
                            if c.min < cell.min {
                                w *= 0.5;
                            }
                        }
                        sum_min = w.mul_add(cell.min, sum_min);
                        sum_max = cell.max.mul_add(w, sum_max);
                        sum_w += w;
                    }
                }
                let avg_min = (sum_min / sum_w).mul_add(4.0, -1.0) * 0.125;
                let avg_max = (sum_max / sum_w).mul_add(0.9, 0.1);
                // ---- 2-D noise → surface factor ----
                let n = noise5[i * nz + j] / 8000.0;
                let n = if n < 0.0 { -(n * 0.3) } else { n };
                let n = n.mul_add(3.0, -2.0);
                // d7 < 0: d7/2, clamped to -1, / 1.4 / 2; else min(d7, 1) / 8
                let factor = if n < 0.0 {
                    let h = n * 0.5;
                    if h < -1.0 { -0.35714285714285715 } else { (h / 1.4) * 0.5 }
                } else if n > 1.0 {
                    0.125
                } else {
                    n * 0.125
                };
                let d1 = avg_min as f64;
                let d2 = avg_max as f64;
                let nyf = ny as f64;
                let base = factor.mul_add(0.2, d1) * nyf;
                let mid = (base * 0.0625) * 4.0;
                let mid = nyf.mul_add(0.5, mid);
                let mut idx3 = (i * nz + j) * ny;
                for y in 0..ny {
                    let mut falloff = 0.0f64;
                    if d2 != 0.0 {
                        let f = (((y as f64 - mid) * 12.0) * 128.0) * 0.0078125 / d2;
                        falloff = if f < 0.0 { f * 4.0 } else { f };
                    }
                    let a = noise1[idx3] * 0.001953125;
                    let t = (noise3[idx3] / 10.0 + 1.0) * 0.5;
                    let c = noise2[idx3] * 0.001953125;
                    let v = if t < 0.0 {
                        a
                    } else if t > 1.0 {
                        c
                    } else {
                        t.mul_add(c - a, a)
                    };
                    let mut val = v - falloff;
                    if y > ny - 4 {
                        let k = (y - (ny - 4)) as f64 / 3.0;
                        val = (1.0 - k).mul_add(val, -10.0 * k);
                    }
                    out[idx3] = val;
                    idx3 += 1;
                }
            }
        }
    }

    /// `noise2ChunkData(blocks, nx, ny, nz, noise)`: trilinear interpolation of
    /// the lattice into a 16×16×256 chunk (`blocks[(y*16 + z)*16 + x]`), stone
    /// where the density is positive, water up to sea level elsewhere.
    /// Returns the block array (row `y`, then `z`, then `x`).
    pub fn noise_to_blocks(&self, noise: &[f64], nx: usize, ny: usize, nz: usize) -> Vec<u16> {
        let mut blocks = vec![0u16; 16 * 16 * 256];
        if nx < 2 || nz < 2 || ny < 2 {
            return blocks;
        }
        let x_step = 16 / (nx - 1);
        let z_step = 16 / (nz - 1);
        let y_step = 128 / (ny - 1);
        let idx = |x: usize, z: usize, y: usize| (x * nz + z) * ny + y;
        for k in 0..nx - 1 {
            for l in 0..nz - 1 {
                for c in 0..ny - 1 {
                    // corners of the lattice cell at (k..k+1, l..l+1, c..c+1)
                    let mut n00 = noise[idx(k, l, c)];
                    let mut n01 = noise[idx(k, l + 1, c)];
                    let mut n10 = noise[idx(k + 1, l, c)];
                    let mut n11 = noise[idx(k + 1, l + 1, c)];
                    let d00 = (noise[idx(k, l, c + 1)] - n00) * 0.125;
                    let d01 = (noise[idx(k, l + 1, c + 1)] - n01) * 0.125;
                    let d10 = (noise[idx(k + 1, l, c + 1)] - n10) * 0.125;
                    let d11 = (noise[idx(k + 1, l + 1, c + 1)] - n11) * 0.125;
                    for jb in 0..y_step {
                        let y = c * y_step + jb;
                        let dz0 = (n01 - n00) * 0.25;
                        let dz1 = (n11 - n10) * 0.25;
                        // the original walks the cell with running sums; keep
                        // the same additions so the result is bit-identical
                        let (mut v00, mut v10) = (n00, n10);
                        for m in 0..z_step {
                            let z = l * z_step + m;
                            let dx = (v10 - v00) * 0.25;
                            let mut v = v00;
                            for i in 0..x_step {
                                let id = if v > 0.0 { STONE } else if y <= SEA_LEVEL as usize { WATER } else { 0 };
                                blocks[(y * 16 + z) * 16 + (k * x_step + i)] = id;
                                v += dx;
                            }
                            v00 += dz0;
                            v10 += dz1;
                        }
                        n00 += d00;
                        n01 += d01;
                        n10 += d10;
                        n11 += d11;
                    }
                }
            }
        }
        blocks
    }

    /// `replaceEcosysBlocks(cx, cz, blocks, ecos)` — the surface layers.
    ///
    /// `ecos[z * 16 + x]` is the chunk's biome grid (as `getGenEcosystems`
    /// fills it, `None` where the original has no ecosystem). Per column the
    /// first stone from the top becomes the biome's `TopBlock` (above y 62,
    /// the `FillBlock` below it down to `FillDepth` layers, eroded to air
    /// when the depth roll is ≤ 0), the ground under water gets the fill
    /// block, sand fillers turn into sandstone for 0..3 more layers and the
    /// bottom becomes bedrock (`rand % 5 >= y`), all as in the binary.
    pub fn replace_ecosys_blocks(&self, blocks: &mut [u16], ecos: &[Option<BiomeSurface>], cx: i32, cz: i32) {
        let mut rand = self.rand.clone();
        let mut noise = Vec::new();
        self.noise4.generate(&mut noise, cx * 16, cz * 16, 0, 16, 16, 1, 0.0625, 0.0625, 0.0625);
        for i in 0..16 {
            for j in 0..16 {
                let Some(biome) = ecos[i * 16 + j] else { continue };
                let n = noise[i + 16 * j] / 3.0 + biome.depth as f64 + rand.next_double() * 0.25;
                let k = n as i32;
                let mut fill = biome.fill as u16;
                let mut top = biome.top as u16;
                let mut remaining: i32 = -1;
                let mut y: i32 = 127;
                loop {
                    let idx = ((j as i32) | ((i as i32) << 4) | (y << 8)) as usize;
                    if rand.next_int(5) >= y as u32 {
                        blocks[idx] = BEDROCK;
                    } else {
                        match blocks[idx] {
                            0 => remaining = -1,
                            STONE => {
                                if remaining == -1 {
                                    if k <= 0 {
                                        fill = STONE;
                                        top = 0;
                                    }
                                    if top == 0 && y <= 62 {
                                        top = if biome.heat < 0.15 { ICE } else { WATER };
                                    }
                                    blocks[idx] = if y <= 61 { fill } else { top };
                                    remaining = k;
                                } else if remaining > 0 {
                                    blocks[idx] = fill;
                                    remaining -= 1;
                                    if remaining == 0 && fill == SAND {
                                        // below the sand: 0..3 layers of sandstone
                                        y -= 1;
                                        fill = SANDSTONE;
                                        rand.step();
                                        remaining = ((rand.get_seed() >> 16) as u32 & 3) as i32;
                                        if y < 0 {
                                            break;
                                        }
                                        continue;
                                    }
                                }
                            }
                            _ => {}
                        }
                    }
                    y -= 1;
                    if y < 0 {
                        break;
                    }
                }
            }
        }
    }

    /// The whole `generateTerrain` for a chunk: lattice at `(4cx, 0, 4cz)`.
    pub fn generate_terrain(&self, grid: &dyn Fn(usize) -> Option<BiomeHeight>, grid_len: usize, cx: i32, cz: i32) -> Vec<u16> {
        let mut noise = Vec::new();
        self.initialize_noise_field(&mut noise, grid, grid_len, cx * 4, 0, cz * 4, 5, 17, 5);
        self.noise_to_blocks(&noise, 5, 17, 5)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::HashMap;

    #[test]
    fn matches_the_binary() {
        let path = concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/chunknoise.txt");
        let text = std::fs::read_to_string(path).expect("tools/ref/chunknoise.txt");
        let mut cases = Vec::new();
        let mut lines = text.lines();
        while let Some(line) = lines.next() {
            let p: Vec<&str> = line.split_whitespace().collect();
            assert_eq!(p[0], "case");
            let (s1, s2, cx, cz): (u32, u32, i32, i32) = (p[1].parse().unwrap(), p[2].parse().unwrap(), p[3].parse().unwrap(), p[4].parse().unwrap());
            let mut grid = Vec::new();
            let mut minmax = HashMap::new();
            let mut arrays: HashMap<String, Vec<f64>> = HashMap::new();
            let mut height = Vec::new();
            let mut hash = 0u64;
            for _ in 0..9 {
                let l = lines.next().unwrap();
                let (k, v) = l.split_once(' ').unwrap();
                let words: Vec<&str> = v.split_whitespace().collect();
                match k {
                    "grid" => grid = words.iter().map(|w| w.parse().unwrap()).collect(),
                    "minmax" => {
                        for w in &words {
                            let q: Vec<&str> = w.split(':').collect();
                            minmax.insert(q[0].parse::<i32>().unwrap(), BiomeHeight { min: q[1].parse().unwrap(), max: q[2].parse().unwrap() });
                        }
                    }
                    "height" => height = words.iter().map(|w| w.parse().unwrap()).collect(),
                    "hash" => hash = u64::from_str_radix(words[0], 16).unwrap(),
                    _ => {
                        arrays.insert(k.to_string(), words.iter().map(|w| f64::from_bits(u64::from_str_radix(w, 16).unwrap())).collect());
                    }
                }
            }
            cases.push((s1, s2, cx, cz, grid, minmax, arrays, height, hash));
        }
        assert!(cases.len() >= 5);
        let mut checked = 0;
        for (s1, s2, cx, cz, grid, minmax, arrays, height, hash) in &cases {
            let g = ChunkGenNormal::new(*s1, *s2);
            let heights: Vec<Option<BiomeHeight>> = grid.iter().map(|id| minmax.get(id).copied()).collect();
            let get = |i: usize| heights[i];
            // the raw octave arrays first (generator order / seeding)
            let mut v = Vec::new();
            g.noise5.generate2d(&mut v, cx * 4, cz * 4, 5, 5, 200.0, 200.0);
            let bad = v.iter().zip(&arrays["n188"]).filter(|(a, b)| a.to_bits() != b.to_bits()).count();
            assert_eq!(bad, 0, "n188 {} differ seed {} {} chunk {} {}", bad, s1, s2, cx, cz);
            g.noise3.generate(&mut v, cx * 4, 0, cz * 4, 5, 17, 5, 684.412 / 80.0, 684.412 / 160.0, 684.412 / 80.0);
            let bad = v.iter().zip(&arrays["n170"]).filter(|(a, b)| a.to_bits() != b.to_bits()).count();
            assert_eq!(bad, 0, "n170 {} differ seed {} {} chunk {} {}", bad, s1, s2, cx, cz);
            g.noise1.generate(&mut v, cx * 4, 0, cz * 4, 5, 17, 5, 684.412, 684.412, 684.412);
            let bad = v.iter().zip(&arrays["n140"]).filter(|(a, b)| a.to_bits() != b.to_bits()).count();
            assert_eq!(bad, 0, "n140 {} differ seed {} {} chunk {} {}", bad, s1, s2, cx, cz);
            g.noise2.generate(&mut v, cx * 4, 0, cz * 4, 5, 17, 5, 684.412, 684.412, 684.412);
            let bad = v.iter().zip(&arrays["n158"]).filter(|(a, b)| a.to_bits() != b.to_bits()).count();
            assert_eq!(bad, 0, "n158 {} differ seed {} {} chunk {} {}", bad, s1, s2, cx, cz);
            // the complete field
            let mut field = Vec::new();
            g.initialize_noise_field(&mut field, &get, 81, cx * 4, 0, cz * 4, 5, 17, 5);
            let bad = field.iter().zip(&arrays["noise"]).filter(|(a, b)| a.to_bits() != b.to_bits()).count();
            if bad != 0 {
                for smp in 0..25 {
                    let d: Vec<usize> = (0..17).filter(|y| field[smp * 17 + y].to_bits() != arrays["noise"][smp * 17 + y].to_bits()).collect();
                    if !d.is_empty() {
                        eprintln!("sample {} (i{} j{}): differing y {:?}; mine {:?} ref {:?}", smp, smp / 5, smp % 5, d, field[smp * 17..smp * 17 + 4].to_vec(), &arrays["noise"][smp * 17..smp * 17 + 4].to_vec());
                    }
                }
            }
            assert_eq!(bad, 0, "noise field seed {} {} chunk {} {}: {} of {} differ", s1, s2, cx, cz, bad, field.len());
            // and the blocks
            let blocks = g.noise_to_blocks(&field, 5, 17, 5);
            let mut h = 0xcbf29ce484222325u64;
            for b in &blocks {
                h ^= *b as u64;
                h = h.wrapping_mul(0x100000001b3);
            }
            assert_eq!(h, *hash, "blocks seed {} {} chunk {} {}", s1, s2, cx, cz);
            for x in 0..16 {
                for z in 0..16 {
                    let mut top = -1;
                    for y in 0..128 {
                        if blocks[(y * 16 + z) * 16 + x] != 0 {
                            top = y as i32;
                        }
                    }
                    assert_eq!(top, height[x * 16 + z], "height x{} z{} seed {} {} chunk {} {}", x, z, s1, s2, cx, cz);
                }
            }
            checked += 1;
        }
        assert_eq!(checked, cases.len());
    }

    /// `replaceEcosysBlocks` against the binary (`oracle_surface.py`); the
    /// biome values come from `assets/csvdef/biomedef.csv`, keyed by the
    /// canonical biome id (the order `loadBiomeCSV` assigns to `TypeName`).
    #[test]
    fn surface_matches_the_binary() {
        use crate::game::def::DefTable;
        use crate::game::world::terrgen::BIOME_NAMES;
        let root = env!("CARGO_MANIFEST_DIR");
        let text = std::fs::read_to_string(format!("{}/tools/ref/chunksurface.txt", root)).expect("tools/ref/chunksurface.txt");
        let csv = DefTable::load("biomedef", "biomedef", &std::fs::read(format!("{}/assets/csvdef/biomedef.csv", root)).unwrap());
        let mut by_name: HashMap<&str, BiomeSurface> = HashMap::new();
        let mut height_by_name: HashMap<&str, BiomeHeight> = HashMap::new();
        for row in 0..csv.len() {
            let name = csv.row_get(row, "TypeName").trim();
            if name.is_empty() || !BIOME_NAMES.contains(&name) {
                continue;
            }
            by_name.insert(name, BiomeSurface { heat: csv.row_f64(row, "Heat") as f32, fill: csv.row_i32(row, "FillBlock"), depth: csv.row_i32(row, "FillDepth"), top: csv.row_i32(row, "TopBlock") });
            height_by_name.insert(name, BiomeHeight { min: csv.row_f64(row, "MinHeight") as f32, max: csv.row_f64(row, "MaxHeight") as f32 });
        }
        let mut lines = text.lines();
        let mut checked = 0;
        while let Some(line) = lines.next() {
            let p: Vec<&str> = line.split_whitespace().collect();
            assert_eq!(p[0], "surface");
            let (s1, s2, cx, cz): (u32, u32, i32, i32) = (p[1].parse().unwrap(), p[2].parse().unwrap(), p[3].parse().unwrap(), p[4].parse().unwrap());
            let height: Vec<i32> = lines.next().unwrap().split_whitespace().skip(1).map(|w| w.parse().unwrap()).collect();
            let hash = u64::from_str_radix(lines.next().unwrap().split_whitespace().nth(1).unwrap(), 16).unwrap();
            let first: Vec<u16> = lines.next().unwrap().split_whitespace().skip(1).map(|w| w.parse().unwrap()).collect();
            // the 9x9 grid of the matching noise case gives the biome map via the TerrainIDGenerator
            let g = ChunkGenNormal::new(s1, s2);
            let seed64 = ((s1 as u64) << 16) ^ s2 as u64;
            let tid = crate::game::world::terrgen::TerrainIdGenerator::new(seed64, 1);
            let surf = |ids: &[i32]| -> Vec<Option<BiomeSurface>> { ids.iter().map(|id| BIOME_NAMES.get(*id as usize).and_then(|n| by_name.get(n).copied())).collect() };
            let heights = |ids: &[i32]| -> Vec<Option<BiomeHeight>> { ids.iter().map(|id| BIOME_NAMES.get(*id as usize).and_then(|n| height_by_name.get(n).copied())).collect() };
            let grid9 = tid.gen_ids_coarse(cx * 4 - 2, cz * 4 - 2, 9, 9);
            let h9 = heights(&grid9);
            let mut blocks = g.generate_terrain(&|i| h9[i], 81, cx, cz);
            let map16 = tid.gen_ids_coarse(cx * 16, cz * 16, 16, 16);
            let ecos = surf(&map16);
            g.replace_ecosys_blocks(&mut blocks, &ecos, cx, cz);
            let mut h = 0xcbf29ce484222325u64;
            for b in &blocks {
                h ^= *b as u64;
                h = h.wrapping_mul(0x100000001b3);
            }
            assert_eq!(h, hash, "surface blocks seed {} {} chunk {} {}", s1, s2, cx, cz);
            for x in 0..16 {
                for z in 0..16 {
                    let mut top = -1;
                    for y in 0..128 {
                        if blocks[(y * 16 + z) * 16 + x] != 0 {
                            top = y as i32;
                        }
                    }
                    assert_eq!(top, height[x * 16 + z], "surface height x{} z{} seed {} {} chunk {} {}", x, z, s1, s2, cx, cz);
                }
            }
            assert_eq!(&blocks[..first.len()], &first[..]);
            checked += 1;
        }
        assert_eq!(checked, 5);
    }
}
