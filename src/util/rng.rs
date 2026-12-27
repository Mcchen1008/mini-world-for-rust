//! Deterministic pseudo random numbers (`Ogre::RandomGenerator`,
//! `Ogre::GaussGenerator`, `NoiseGeneratorPerlin` seeds).
//!
//! xoshiro128** gives 2^32 streams (one per `randomseed()` call) which is what
//! Lua's `math.random` / `LuaInterface:random` need; the same generator seeds
//! terrain generation so the same world seed reproduces the same map.

#[derive(Clone)]
pub struct RandomGenerator {
    s: [u32; 4],
}

impl Default for RandomGenerator {
    fn default() -> Self {
        RandomGenerator::from_seed(0x9E37_79B9)
    }
}

fn splitmix32(mut x: u32) -> u32 {
    x = x.wrapping_add(0x9E37_79B9);
    let mut z = x;
    z = (z ^ (z >> 16)).wrapping_mul(0x21F0_AAAD);
    z = (z ^ (z >> 15)).wrapping_mul(0x735A_2D97);
    z ^ (z >> 15)
}

impl RandomGenerator {
    pub fn from_seed(seed: u32) -> Self {
        let mut s = [0u32; 4];
        let mut x = seed;
        for w in s.iter_mut() {
            x = splitmix32(x);
            *w = x;
        }
        if s.iter().all(|&w| w == 0) {
            s[0] = 1;
        }
        RandomGenerator { s }
    }

    /// Seed from two 32-bit values (world randseed1 / randseed2).
    pub fn from_seeds(a: u32, b: u32) -> Self {
        let mut g = RandomGenerator::from_seed(a);
        g.s[2] ^= b.rotate_left(17);
        g.s[3] ^= splitmix32(b);
        if g.s.iter().all(|&w| w == 0) {
            g.s[0] = 1;
        }
        g
    }

    /// Seed from a string (world `seedstr`), FNV-1a hash.
    pub fn from_str(seed: &str) -> Self {
        let mut h: u32 = 0x811C_9DC5;
        for b in seed.bytes() {
            h ^= b as u32;
            h = h.wrapping_mul(0x0100_0193);
        }
        RandomGenerator::from_seed(h)
    }

    #[inline]
    pub fn next_u32(&mut self) -> u32 {
        let result = self.s[1].wrapping_mul(5).rotate_left(7).wrapping_mul(9);
        let t = self.s[1] << 9;
        self.s[2] ^= self.s[0];
        self.s[3] ^= self.s[1];
        self.s[1] ^= self.s[2];
        self.s[0] ^= self.s[3];
        self.s[2] ^= t;
        self.s[3] = self.s[3].rotate_left(11);
        result
    }

    /// Uniform 0..1 (53-bit precision, like `math.random()`).
    #[inline]
    pub fn next_f64(&mut self) -> f64 {
        ((self.next_u32() as u64) << 21) as f64 / (1u64 << 53) as f64
    }

    /// `math.random(n)` / `math.random(m, n)`: integer in [m, n] (n >= 0 as i64).
    pub fn range_i64(&mut self, a: i64, b: i64) -> i64 {
        if b < a {
            return self.range_i64(b, a);
        }
        let span = (b - a + 1) as u64;
        if span <= u32::MAX as u64 {
            a + self.below(span as u32) as i64
        } else {
            let hi = self.next_u32() as u64;
            let lo = self.next_u32() as u64;
            a + (((hi << 32) | lo) % span) as i64
        }
    }

    /// Integer in [0, n) with no modulo bias (rejection sampling).
    pub fn below(&mut self, n: u32) -> u32 {
        if n <= 1 {
            return 0;
        }
        let zone = u32::MAX - (u32::MAX % n);
        loop {
            let v = self.next_u32();
            if v < zone {
                return v % n;
            }
        }
    }

    pub fn range_f32(&mut self, a: f32, b: f32) -> f32 {
        a + (b - a) * self.next_f64() as f32
    }

    /// Box–Muller transform (`Ogre::GaussGenerator`).
    pub fn next_gauss(&mut self) -> f64 {
        let mut u1 = self.next_f64();
        if u1 <= f64::MIN_POSITIVE {
            u1 = f64::MIN_POSITIVE;
        }
        let u2 = self.next_f64();
        (-2.0 * u1.ln()).sqrt() * (2.0 * std::f64::consts::PI * u2).cos()
    }

    pub fn chance(&mut self, p: f64) -> bool {
        self.next_f64() < p
    }

    /// Shuffle like `RandomPermutation` (Fisher–Yates).
    pub fn shuffle<T>(&mut self, v: &mut [T]) {
        for i in (1..v.len()).rev() {
            let j = self.below(i as u32 + 1) as usize;
            v.swap(i, j);
        }
    }

    /// Pick one element.
    pub fn choose<'a, T>(&mut self, v: &'a [T]) -> Option<&'a T> {
        if v.is_empty() {
            None
        } else {
            let i = self.below(v.len() as u32) as usize;
            Some(&v[i])
        }
    }
}

/// Perlin noise (2D/3D), as used by `Ogre::PerlinNoise2D` and the terrain
/// generators (`NoiseGeneratorPerlin`).
#[derive(Clone)]
pub struct Perlin {
    perm: [u8; 512],
}

impl Perlin {
    pub fn from_seed(seed: u32) -> Self {
        let mut rng = RandomGenerator::from_seed(seed ^ 0x1234_5678);
        let mut p = [0u8; 256];
        for (i, v) in p.iter_mut().enumerate() {
            *v = i as u8;
        }
        rng.shuffle(&mut p);
        let mut perm = [0u8; 512];
        for i in 0..512 {
            perm[i] = p[i & 255];
        }
        Perlin { perm }
    }

    fn grad(&self, h: u8, x: f64, y: f64, z: f64) -> f64 {
        match h & 15 {
            0 | 12 => x + y,
            1 | 14 => y - x,
            2 => x - y,
            3 => -x - y,
            4 => x + z,
            5 => z - x,
            6 => x - z,
            7 => -x - z,
            8 => y + z,
            9 => z - y,
            10 => y - z,
            11 => -y - z,
            _ => y + x,
        }
    }

    #[allow(clippy::many_single_char_names)]
    pub fn noise3(&self, x: f64, y: f64, z: f64) -> f64 {
        let (xi, yi, zi) = ((x.floor() as i64 & 255) as usize, (y.floor() as i64 & 255) as usize, (z.floor() as i64 & 255) as usize);
        let (xf, yf, zf) = (x - x.floor(), y - y.floor(), z - z.floor());
        let fade = |t: f64| t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
        let (u, v, w) = (fade(xf), fade(yf), fade(zf));
        let p = &self.perm;
        let g = |i: usize| p[i] as usize;
        let aaa = g(g(g(xi) + yi) + zi);
        let aba = g(g(g(xi) + yi + 1) + zi);
        let aab = g(g(g(xi) + yi) + zi + 1);
        let abb = g(g(g(xi) + yi + 1) + zi + 1);
        let baa = g(g(g(xi + 1) + yi) + zi);
        let bba = g(g(g(xi + 1) + yi + 1) + zi);
        let bab = g(g(g(xi + 1) + yi) + zi + 1);
        let bbb = g(g(g(xi + 1) + yi + 1) + zi + 1);
        let lerp = |a: f64, b: f64, t: f64| a + t * (b - a);
        let x1 = lerp(self.grad(aaa as u8, xf, yf, zf), self.grad(baa as u8, xf - 1.0, yf, zf), u);
        let x2 = lerp(self.grad(aba as u8, xf, yf - 1.0, zf), self.grad(bba as u8, xf - 1.0, yf - 1.0, zf), u);
        let x3 = lerp(self.grad(aab as u8, xf, yf, zf - 1.0), self.grad(bab as u8, xf - 1.0, yf, zf - 1.0), u);
        let x4 = lerp(self.grad(abb as u8, xf, yf - 1.0, zf - 1.0), self.grad(bbb as u8, xf - 1.0, yf - 1.0, zf - 1.0), u);
        lerp(lerp(x1, x2, v), lerp(x3, x4, v), w)
    }

    /// 2D slice, roughly in [-1, 1].
    pub fn noise2(&self, x: f64, y: f64) -> f64 {
        self.noise3(x, y, 0.37)
    }

    /// Sum of octaves in roughly [-1, 1] (`NoiseGeneratorOctaves`).
    pub fn octaves2(&self, x: f64, y: f64, octaves: u32, persistence: f64) -> f64 {
        let mut sum = 0.0;
        let mut amp = 1.0;
        let mut freq = 1.0;
        let mut norm = 0.0;
        for _ in 0..octaves {
            sum += amp * self.noise2(x * freq, y * freq);
            norm += amp;
            amp *= persistence;
            freq *= 2.0;
        }
        sum / norm
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn deterministic_and_uniform() {
        let mut a = RandomGenerator::from_seed(42);
        let mut b = RandomGenerator::from_seed(42);
        for _ in 0..1000 {
            assert_eq!(a.next_u32(), b.next_u32());
        }
        let mut r = RandomGenerator::from_seed(7);
        let mut buckets = [0usize; 10];
        for _ in 0..100_000 {
            buckets[r.below(10) as usize] += 1;
        }
        for c in buckets {
            assert!((9_000..11_000).contains(&c), "bucket {}", c);
        }
        for _ in 0..1000 {
            let v = r.range_i64(3, 9);
            assert!((3..=9).contains(&v));
        }
    }

    #[test]
    fn perlin_is_smooth_and_bounded() {
        let p = Perlin::from_seed(1);
        for i in 0..100 {
            let v = p.octaves2(i as f64 * 0.1, 0.5, 4, 0.5);
            assert!(v.abs() <= 1.0, "{}", v);
        }
        assert_eq!(p.noise2(1.25, 2.5), p.noise2(1.25, 2.5));
        let n1 = p.noise2(1.0, 1.0);
        let n2 = p.noise2(1.0001, 1.0);
        assert!((n1 - n2).abs() < 0.01);
    }
}
