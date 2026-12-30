//! CPU textures for the world renderer: a mip chain over a decoded RGBA8
//! image and nearest-neighbour sampling. The voxel rasteriser samples once
//! per pixel, so the chain is what keeps distant block faces from shimmering.

use crate::ogre::resource::Image;

/// Straight (non-premultiplied) RGBA8 mip chain, level 0 = full size.
pub struct Tex {
    /// `(width, height, rgba)` per level, coarsest last.
    pub levels: Vec<(u32, u32, Vec<u8>)>,
}

impl Tex {
    /// Build the mip chain with 2x2 box filtering. The colour of a mip texel is
    /// the alpha-weighted average of its parents, so the colour stored under
    /// fully transparent pixels (the teal backdrop of the plant cut-outs) never
    /// bleeds into the edges of the blades; alpha is averaged plainly so cut-out
    /// edges keep their coverage.
    pub fn from_image(img: &Image) -> Tex {
        let mut levels = Vec::new();
        let (mut w, mut h) = (img.width.max(1), img.height.max(1));
        let mut data = img.rgba.clone();
        if data.len() != (w * h * 4) as usize {
            data.resize((w * h * 4) as usize, 0);
        }
        levels.push((w, h, data.clone()));
        while w > 2 && h > 2 {
            let (nw, nh) = ((w + 1) / 2, (h + 1) / 2);
            let mut nd = vec![0u8; (nw * nh * 4) as usize];
            for y in 0..nh {
                for x in 0..nw {
                    let mut acc = [0u32; 4];
                    let mut n = 0u32;
                    for dy in 0..2 {
                        for dx in 0..2 {
                            let (sx, sy) = (x * 2 + dx, y * 2 + dy);
                            if sx >= w || sy >= h {
                                continue;
                            }
                            let i = ((sy * w + sx) * 4) as usize;
                            let a = data[i + 3] as u32;
                            for c in 0..3 {
                                acc[c] += data[i + c] as u32 * a;
                            }
                            acc[3] += a;
                            n += 1;
                        }
                    }
                    let o = ((y * nw + x) * 4) as usize;
                    let wsum = acc[3].max(1);
                    for c in 0..3 {
                        nd[o + c] = (acc[c] / wsum) as u8;
                    }
                    nd[o + 3] = (acc[3] / n.max(1)) as u8;
                }
            }
            levels.push((nw, nh, nd.clone()));
            data = nd;
            w = nw;
            h = nh;
        }
        Tex { levels }
    }

    /// Nearest-neighbour sample with clamped wrap-free coordinates
    /// (`v = 0` is the top row of the image).
    #[inline]
    pub fn sample(&self, u: f32, v: f32, lod: u32) -> [u8; 4] {
        let (w, h, data) = &self.levels[(lod as usize).min(self.levels.len() - 1)];
        let x = (u.clamp(0.0, 0.999_999) * *w as f32) as usize;
        let y = (v.clamp(0.0, 0.999_999) * *h as f32) as usize;
        let i = ((y * *w as usize + x) * 4) as usize;
        [data[i], data[i + 1], data[i + 2], data[i + 3]]
    }

    /// Mip level for a quad covering `sw x sh` screen pixels while its uv
    /// rect spans `uw x uh` (in texture units) of this texture.
    pub fn lod_for(&self, sw: f32, sh: f32, uw: f32, uh: f32) -> u32 {
        let (w0, h0, _) = &self.levels[0];
        let texels_x = (uw * *w0 as f32).max(1.0);
        let texels_y = (uh * *h0 as f32).max(1.0);
        // screen pixels per texel: 1 → level 0, 2 → level 1, ...
        let r = (sw / texels_x).max(sh / texels_y);
        r.max(1.0).log2().round().max(0.0) as u32
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Mip averaging must not pull the colour under transparent pixels into
    /// the edges of a cut-out (the plant textures keep a teal backdrop there).
    #[test]
    fn mip_levels_ignore_the_colour_of_transparent_pixels() {
        let mut rgba = vec![0u8; 8 * 8 * 4];
        for y in 0..8 {
            for x in 0..8 {
                let i = (y * 8 + x) * 4;
                if (2..4).contains(&x) && y % 2 == 0 {
                    rgba[i] = 230;
                    rgba[i + 1] = 230;
                    rgba[i + 2] = 60;
                    rgba[i + 3] = 255;
                } else {
                    rgba[i] = 76;
                    rgba[i + 1] = 105;
                    rgba[i + 2] = 113;
                    rgba[i + 3] = 0;
                }
            }
        }
        let tex = Tex::from_image(&Image { width: 8, height: 8, rgba });
        let (w, h, data) = &tex.levels[1];
        assert_eq!((*w, *h), (4, 4));
        // the 2x2 blocks on the blade (x = 2..3) hold two opaque pixels (alpha
        // 255) and two transparent ones: coverage 50 % (127..128) and the blade's
        // colour; every other block stays fully transparent
        for y in 0..4 {
            for x in 0..4 {
                let i = (y * 4 + x) * 4;
                let t = &data[i..i + 4];
                if x == 1 {
                    assert!((120..=135).contains(&t[3]), "alpha {t:?}");
                    assert!(t[0] > 200 && t[2] < 90, "texel {t:?}");
                } else {
                    assert_eq!(t[3], 0, "texel {t:?}");
                }
            }
        }
    }
}
