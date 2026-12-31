//! `ChunkRandGen` — the 48-bit LCG the original engine uses for terrain
//! generation (`drand48`: X' = (0x5DEECE66D · X + 0xB) mod 2^48).
//!
//! Layout and semantics follow `libAppPlayJNI.so`:
//! * `ChunkRandGen()` — default seed `0x1234ABCD330E`
//! * `setSeed(u32)` (`srand48`): X = (seed << 16) | 0x330E
//! * `setSeed64(u64)`: X = seed & 0xFFFFFFFFFFFF
//! * `getDouble()` — X · 2⁻⁴⁸, `getFloat()` — (X & 0xFFFFFFFF) · 2⁻³² as f32
//! * the Perlin constructor draws `(X >> 16) as u32 % n` for its permutation shuffle

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ChunkRandGen {
    x: u64,
}

const A: u64 = 0x5DEE_CE66D;
const C: u64 = 0xB;
const MASK48: u64 = (1 << 48) - 1;

impl Default for ChunkRandGen {
    fn default() -> Self {
        ChunkRandGen { x: 0x1234_ABCD_330E }
    }
}

impl ChunkRandGen {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn from_seed(seed: u32) -> Self {
        let mut r = ChunkRandGen { x: 0 };
        r.set_seed(seed);
        r
    }

    pub fn from_seed64(seed: u64) -> Self {
        let mut r = ChunkRandGen { x: 0 };
        r.set_seed64(seed);
        r
    }

    /// `setSeed(unsigned int)`
    pub fn set_seed(&mut self, seed: u32) {
        self.x = (((seed as u64) << 16) | 0x330E) & MASK48;
    }

    /// `setSeed64(long)`
    pub fn set_seed64(&mut self, seed: u64) {
        self.x = seed & MASK48;
    }

    pub fn get_seed(&self) -> u64 {
        self.x
    }

    /// `_dorand48()`
    #[inline]
    pub fn step(&mut self) {
        self.x = self.x.wrapping_mul(A).wrapping_add(C) & MASK48;
    }

    /// `getDouble()`
    #[inline]
    pub fn next_double(&mut self) -> f64 {
        self.step();
        // ldexp(low, -48) + ldexp(mid, -32) + ldexp(high, -16), in that order
        let lo = (self.x & 0xFFFF) as f64;
        let mid = ((self.x >> 16) & 0xFFFF) as f64;
        let hi = (self.x >> 32) as f64;
        (lo * 2f64.powi(-48) + mid * 2f64.powi(-32)) + hi * 2f64.powi(-16)
    }

    /// `getFloat()`
    #[inline]
    pub fn next_float(&mut self) -> f32 {
        self.step();
        let mid = ((self.x >> 16) & 0xFFFF) as f64;
        let hi = (self.x >> 32) as f64;
        (mid * 2f64.powi(-32) + hi * 2f64.powi(-16)) as f32
    }

    /// The high 32 bits of the 48-bit state after a step (`ldrh [x+4] / ldrh [x+2]`
    /// in the binary); `ChunkIOMgr::getEncryptMd5` prints three of these per round.
    #[inline]
    pub fn next_high32(&mut self) -> u32 {
        self.step();
        (self.x >> 16) as u32
    }

    /// The permutation shuffle of `NoiseGeneratorPerlin`: step, then `(X >> 16) % n`.
    #[inline]
    pub fn next_int(&mut self, n: u32) -> u32 {
        self.step();
        ((self.x >> 16) as u32) % n
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn matches_the_binary() {
        // values produced by running the original functions under unicorn
        let mut r = ChunkRandGen::from_seed(12345);
        assert_eq!(r.get_seed(), 0x3039_330E);
        assert_eq!(r.next_double(), 0.22532851279629895);
        assert_eq!(r.get_seed(), 0x39AF_2121_5101);
        r.step();
        assert_eq!(r.get_seed(), 0xEB4F_94E2_6378);
        let d = ChunkRandGen::new();
        assert_eq!(d.get_seed(), 0x1234_ABCD_330E);
    }
}
