//! `NoiseGeneratorPerlin` / `NoiseGeneratorOctaves` of the original engine
//! (the same noise Minecraft 1.7 used for its terrain), ported bit for bit:
//! the permutation shuffle, the fused multiply-adds of the fade / lerp steps,
//! the output layout `arr[(x * nz + z) * ny + y]` and two quirks of the
//! original (`ny == 1` ignores the y coordinate; corner gradients are cached
//! per integer y cell) all match the binary (see `tools/ref/noise.txt`).

use crate::util::drand48::ChunkRandGen;

#[derive(Clone, Debug)]
pub struct NoiseGeneratorPerlin {
    x: f64,
    y: f64,
    z: f64,
    /// `permutations[256]` followed by `permutations2[256]` (a copy)
    p: [i32; 512],
}

impl NoiseGeneratorPerlin {
    /// `NoiseGeneratorPerlin(ChunkRandGen&)`
    pub fn new(rand: &mut ChunkRandGen) -> NoiseGeneratorPerlin {
        let x = rand.next_double() * 256.0;
        let y = rand.next_double() * 256.0;
        let z = rand.next_double() * 256.0;
        let mut p = [0i32; 512];
        for (i, v) in p.iter_mut().enumerate().take(256) {
            *v = i as i32;
        }
        for i in 0..256usize {
            let j = rand.next_int((256 - i) as u32) as usize + i;
            let k = p[i];
            p[i] = p[j];
            p[j] = k;
        }
        let (lo, hi) = p.split_at_mut(256);
        hi.copy_from_slice(lo);
        NoiseGeneratorPerlin { x, y, z, p }
    }

    #[inline]
    fn grad(&self, h: i32, x: f64, y: f64, z: f64) -> f64 {
        let h = (h & 15) as u32;
        let u = if h < 8 { x } else { y };
        let v = if h < 4 { y } else if h == 12 || h == 14 { x } else { z };
        (if h & 1 == 0 { u } else { -u }) + (if h & 2 == 0 { v } else { -v })
    }

    #[inline]
    fn fade(t: f64) -> f64 {
        let inner = (6.0f64).mul_add(t, -15.0);
        (t * t * t) * inner.mul_add(t, 10.0)
    }

    /// `populateNoiseArray(arr, xOff, yOff, zOff, nx, ny, nz, xScale, yScale, zScale, noiseScale)`
    /// — adds `value / noiseScale` to every element (`arr[(x * nz + z) * ny + y]`).
    ///
    /// Two quirks of the original are reproduced on purpose: with `ny == 1` the y
    /// coordinate is ignored completely (hash row 0, `fy = 0`), and inside a column the
    /// eight corner gradients are only recomputed when the integer y cell changes.
    pub fn populate(&self, arr: &mut [f64], x_off: f64, y_off: f64, z_off: f64, nx: usize, ny: usize, nz: usize, xs: f64, ys: f64, zs: f64, noise_scale: f64) {
        let scale = 1.0 / noise_scale;
        let p = &self.p;
        let flat = ny == 1;
        // the 3-D floor: truncate towards zero, step down when the value is below it
        let split = |v: f64| -> (i32, f64) {
            let i = v as i32;
            let i = if v < i as f64 { i - 1 } else { i };
            (i & 255, v - i as f64)
        };
        for x in 0..nx {
            let (xi, fx) = split((x as f64).mul_add(xs, x_off) + self.x);
            let fadex = Self::fade(fx);
            for z in 0..nz {
                let (zi, fz) = split((z as f64).mul_add(zs, z_off) + self.z);
                let fadez = Self::fade(fz);
                let mut prev_yi = -1i32;
                let mut g = [0.0f64; 8];
                for y in 0..ny {
                    let (yi, fy) = if flat { (0, 0.0) } else { split((y as f64).mul_add(ys, y_off) + self.y) };
                    let fadey = Self::fade(fy);
                    if yi != prev_yi || y == 0 {
                        prev_yi = yi;
                        let h = |a: i32, b: i32, c: i32| p[(p[(p[a as usize & 255] + b) as usize & 511] + c) as usize & 511];
                        // the four corners of the xi / yi edge, then the zi + 1 ones
                        let gr = |a: i32, b: i32, c: i32, gx: f64, gy: f64, gz: f64| self.grad(h(a, b, c), gx, gy, gz);
                        g[0] = gr(xi, yi, zi, fx, fy, fz);
                        g[1] = gr(xi + 1, yi, zi, fx - 1.0, fy, fz);
                        g[2] = gr(xi, yi + 1, zi, fx, fy - 1.0, fz);
                        g[3] = gr(xi + 1, yi + 1, zi, fx - 1.0, fy - 1.0, fz);
                        g[4] = gr(xi, yi, zi + 1, fx, fy, fz - 1.0);
                        g[5] = gr(xi + 1, yi, zi + 1, fx - 1.0, fy, fz - 1.0);
                        g[6] = gr(xi, yi + 1, zi + 1, fx, fy - 1.0, fz - 1.0);
                        g[7] = gr(xi + 1, yi + 1, zi + 1, fx - 1.0, fy - 1.0, fz - 1.0);
                    }
                    let l1 = fadex.mul_add(g[1] - g[0], g[0]);
                    let l2 = fadex.mul_add(g[3] - g[2], g[2]);
                    let l3 = fadex.mul_add(g[5] - g[4], g[4]);
                    let l4 = fadex.mul_add(g[7] - g[6], g[6]);
                    let t1 = fadey.mul_add(l2 - l1, l1);
                    let t2 = fadey.mul_add(l4 - l3, l3);
                    let v = fadez.mul_add(t2 - t1, t1);
                    let idx = (x * nz + z) * ny + y;
                    arr[idx] = scale.mul_add(v, arr[idx]);
                }
            }
        }
    }
}

/// `NoiseGeneratorOctaves`: `levels` Perlin generators evaluated at doubling frequency.
#[derive(Clone, Debug)]
pub struct NoiseGeneratorOctaves {
    levels: Vec<NoiseGeneratorPerlin>,
}

impl NoiseGeneratorOctaves {
    /// `NoiseGeneratorOctaves(ChunkRandGen&, octaves)`
    pub fn new(rand: &mut ChunkRandGen, octaves: usize) -> NoiseGeneratorOctaves {
        NoiseGeneratorOctaves { levels: (0..octaves).map(|_| NoiseGeneratorPerlin::new(rand)).collect() }
    }

    /// `generateNoiseOctaves(arr, x, y, z, nx, ny, nz, xs, ys, zs)` — returns `nx*ny*nz` values.
    pub fn generate(&self, arr: &mut Vec<f64>, x: i32, y: i32, z: i32, nx: usize, ny: usize, nz: usize, xs: f64, ys: f64, zs: f64) {
        arr.clear();
        arr.resize(nx * ny * nz, 0.0);
        let mut d0 = 1.0;
        for level in &self.levels {
            let (xf, yf, zf) = (x as f64, y as f64, z as f64);
            level.populate(arr, (1.0 * xf * d0) * xs, (1.0 * yf * d0) * ys, (1.0 * zf * d0) * zs, nx, ny, nz, xs * d0, ys * d0, zs * d0, d0);
            d0 *= 0.5;
        }
    }

    /// The 2-D form used for the height field:
    /// `generateNoiseOctaves(arr, x, z, nx, nz, xs, zs)` calls the 3-D form with `y = 10`, `ySize = 1`.
    pub fn generate2d(&self, arr: &mut Vec<f64>, x: i32, z: i32, nx: usize, nz: usize, xs: f64, zs: f64) {
        self.generate(arr, x, 10, z, nx, 1, nz, xs, 1.0, zs);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn bits(v: f64) -> u64 {
        v.to_bits()
    }

    fn from_bits(v: u64) -> f64 {
        f64::from_bits(v)
    }

    /// Every line of `tools/ref/noise.txt` was produced by running the original
    /// `libAppPlayJNI.so` under an emulator; the port has to reproduce it bit for bit.
    #[test]
    fn matches_the_binary() {
        let path = concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/noise.txt");
        let text = std::fs::read_to_string(path).expect("reference file missing");
        let mut checked = 0;
        for line in text.lines() {
            let f: Vec<&str> = line.split_whitespace().collect();
            let seed = u64::from_str_radix(f[1], 16).unwrap();
            let mut rand = ChunkRandGen::default();
            rand.set_seed64(seed);
            match f[0] {

                "ctor" => {
                    let p = NoiseGeneratorPerlin::new(&mut rand);
                    let xyz: Vec<u64> = f[2..5].iter().map(|v| u64::from_str_radix(v, 16).unwrap()).collect();
                    assert_eq!(bits(p.x), xyz[0], "perlin x seed {seed:#x}");
                    assert_eq!(bits(p.y), xyz[1], "perlin y seed {seed:#x}");
                    assert_eq!(bits(p.z), xyz[2], "perlin z seed {seed:#x}");
                    let perm: Vec<i32> = f[5..].iter().map(|v| v.parse().unwrap()).collect();
                    assert_eq!(&p.p[..256], &perm[..], "perlin permutation seed {seed:#x}");
                    for i in 0..256 {
                        assert_eq!(p.p[256 + i], p.p[i]);
                    }
                    checked += 1;
                }
                "gen" => {
                    let oc: usize = f[2].parse().unwrap();
                    let (x, y, z) = (f[3].parse().unwrap(), f[4].parse().unwrap(), f[5].parse().unwrap());
                    let (nx, ny, nz) = (f[6].parse().unwrap(), f[7].parse().unwrap(), f[8].parse().unwrap());
                    let (xs, ys, zs) = (f[9].parse().unwrap(), f[10].parse().unwrap(), f[11].parse().unwrap());
                    let want: Vec<f64> = f[12..].iter().map(|v| from_bits(u64::from_str_radix(v, 16).unwrap())).collect();
                    let oct = NoiseGeneratorOctaves::new(&mut rand, oc);
                    let mut got = Vec::new();
                    oct.generate(&mut got, x, y, z, nx, ny, nz, xs, ys, zs);
                    assert_eq!(got.len(), want.len(), "seed {seed:#x} oc {oc}");
                    for (i, (g, w)) in got.iter().zip(want.iter()).enumerate() {
                        assert_eq!(bits(*g), bits(*w), "seed {seed:#x} octaves {oc} ({x},{y},{z}) {nx}x{ny}x{nz} value {i}: got {g} want {w}");
                    }
                    checked += 1;
                }
                "gen2" => {
                    let oc: usize = f[2].parse().unwrap();
                    let (x, z) = (f[3].parse().unwrap(), f[4].parse().unwrap());
                    let (nx, nz) = (f[5].parse().unwrap(), f[6].parse().unwrap());
                    let (xs, zs) = (f[7].parse().unwrap(), f[8].parse().unwrap());
                    let want: Vec<f64> = f[9..].iter().map(|v| from_bits(u64::from_str_radix(v, 16).unwrap())).collect();
                    let oct = NoiseGeneratorOctaves::new(&mut rand, oc);
                    let mut got = Vec::new();
                    oct.generate2d(&mut got, x, z, nx, nz, xs, zs);
                    assert_eq!(got.len(), want.len(), "seed {seed:#x} oc {oc}");
                    for (i, (g, w)) in got.iter().zip(want.iter()).enumerate() {
                        assert_eq!(bits(*g), bits(*w), "seed {seed:#x} octaves {oc} 2d ({x},{z}) {nx}x{nz} value {i}: got {g} want {w}");
                    }
                    checked += 1;
                }
                _ => {}
            }
        }
        assert!(checked >= 27, "only {checked} reference cases");
    }
}
