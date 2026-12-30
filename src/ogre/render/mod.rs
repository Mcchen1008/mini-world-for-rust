//! Rendering abstractions and the software rasteriser.
//!
//! The original used OpenGL ES 2 (`Ogre::OGLRenderSystem`, `Ogre::UIRenderer`,
//! `Ogre::RenderTarget`). This port renders through a CPU canvas built on
//! `tiny-skia`: it exposes the same primitives the UI / world renderers need
//! (clear, clipped rectangles, scaled textures, lines, text) and hands a
//! final RGBA buffer to the host for presentation.
//!
//! * [`Canvas`]        — pixel buffer, clip stack, draw primitives
//! * [`RenderTarget`]  — what a window / offscreen surface provides
//! * [`font`]          — TTF loading and cached glyph rasterisation

pub mod actor;
pub mod font;
pub mod light;
pub mod model;
pub mod particles;
pub mod texture;
pub mod world;

use std::sync::Arc;

use crate::ogre::math::{Color, Vec2};
use texture::Tex;

pub use font::FontManager;

/// Integer rectangle in pixels (UI coordinate space, origin top-left).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct IntRect {
    pub x: i32,
    pub y: i32,
    pub w: i32,
    pub h: i32,
}

impl IntRect {
    pub const fn new(x: i32, y: i32, w: i32, h: i32) -> Self {
        IntRect { x, y, w, h }
    }
    pub fn right(&self) -> i32 {
        self.x + self.w
    }
    pub fn bottom(&self) -> i32 {
        self.y + self.h
    }
    pub fn is_empty(&self) -> bool {
        self.w <= 0 || self.h <= 0
    }
    pub fn contains(&self, x: i32, y: i32) -> bool {
        x >= self.x && y >= self.y && x < self.right() && y < self.bottom()
    }
    pub fn intersect(&self, o: &IntRect) -> IntRect {
        let x0 = self.x.max(o.x);
        let y0 = self.y.max(o.y);
        let x1 = self.right().min(o.right());
        let y1 = self.bottom().min(o.bottom());
        IntRect::new(x0, y0, (x1 - x0).max(0), (y1 - y0).max(0))
    }
    pub fn union(&self, o: &IntRect) -> IntRect {
        let x0 = self.x.min(o.x);
        let y0 = self.y.min(o.y);
        let x1 = self.right().max(o.right());
        let y1 = self.bottom().max(o.bottom());
        IntRect::new(x0, y0, x1 - x0, y1 - y0)
    }
    pub fn translated(&self, dx: i32, dy: i32) -> IntRect {
        IntRect::new(self.x + dx, self.y + dy, self.w, self.h)
    }
}

/// Sub-rectangle of a texture in texel units.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct UvRect {
    pub u0: f32,
    pub v0: f32,
    pub u1: f32,
    pub v1: f32,
}

impl UvRect {
    /// Normalised (0..1) rectangle as stored in UI atlases.
    pub const fn new(u0: f32, v0: f32, u1: f32, v1: f32) -> Self {
        UvRect { u0, v0, u1, v1 }
    }
    pub fn width(&self) -> f32 {
        self.u1 - self.u0
    }
    pub fn height(&self) -> f32 {
        self.v1 - self.v0
    }
}

/// What a host surface provides (`Ogre::RenderTarget` / `RenderWindow`).
pub trait RenderTarget {
    fn size(&self) -> (u32, u32);
    /// Present an RGBA8 (non-premultiplied) frame.
    fn present(&mut self, pixels: &[u8], width: u32, height: u32);
    /// Title / fullscreen hints for windowed hosts.
    fn set_title(&mut self, _title: &str) {}
    fn set_fullscreen(&mut self, _on: bool) -> bool {
        false
    }
}

/// In-memory target that keeps the last presented frame.
#[derive(Default)]
pub struct MemoryTarget {
    pub width: u32,
    pub height: u32,
    pub frame: Vec<u8>,
}

impl RenderTarget for MemoryTarget {
    fn size(&self) -> (u32, u32) {
        (self.width, self.height)
    }
    fn present(&mut self, pixels: &[u8], width: u32, height: u32) {
        self.width = width;
        self.height = height;
        self.frame.clear();
        self.frame.extend_from_slice(pixels);
    }
}

/// CPU pixel buffer with a clip stack. Public drawing API is integer-based
/// (UI space) and clipping is exact.
pub struct Canvas {
    /// Per-pixel view depth for the world pass (`None` for UI drawing).
    pub depth: Option<Vec<f32>>,
    pub width: u32,
    pub height: u32,
    pub pixels: Vec<u8>, // straight RGBA8
    clip: Vec<IntRect>,
    draw_calls: u32,
    /// Additive blending (`Texture alphamode="add"`): lit pixels are added
    /// to the background instead of replacing it.
    additive: bool,
}

impl Canvas {
    pub fn new(width: u32, height: u32) -> Canvas {
        let (w, h) = (width.max(1), height.max(1));
        Canvas { width: w, height: h, pixels: vec![0; (w * h * 4) as usize], depth: None, clip: vec![IntRect::new(0, 0, w as i32, h as i32)], draw_calls: 0, additive: false }
    }

    pub fn resize(&mut self, width: u32, height: u32) {
        if (width, height) != (self.width, self.height) {
            *self = Canvas::new(width.max(1), height.max(1));
        }
    }

    pub fn draw_calls(&self) -> u32 {
        self.draw_calls
    }

    pub fn clear(&mut self, color: Color) {
        let c = color.to_rgba8();
        for p in self.pixels.chunks_exact_mut(4) {
            p.copy_from_slice(&c);
        }
        self.draw_calls += 1;
    }

    pub fn clip(&self) -> IntRect {
        *self.clip.last().unwrap_or(&IntRect::new(0, 0, self.width as i32, self.height as i32))
    }

    /// Push an additional clip (intersected with the current one).
    pub fn push_clip(&mut self, rect: IntRect) {
        let c = self.clip().intersect(&rect);
        self.clip.push(c);
    }
    pub fn pop_clip(&mut self) {
        if self.clip.len() > 1 {
            self.clip.pop();
        }
    }
    pub fn reset_clip(&mut self) {
        self.clip.truncate(1);
    }

    /// Switch additive blending on / off for the following draws.
    pub fn set_additive(&mut self, on: bool) {
        self.additive = on;
    }

    #[inline]
    fn blend_pixel(&mut self, i: usize, r: u32, g: u32, b: u32, a: u32) {
        if a == 0 {
            return;
        }
        let d = &mut self.pixels[i..i + 4];
        if self.additive {
            // add in premultiplied space (each channel clamped to the summed
            // alpha), then store straight alpha again
            let da = d[3] as u32;
            let pa = (a + da).min(255);
            let limit = pa * 255;
            let pr = (r * a + d[0] as u32 * da).min(limit);
            let pg = (g * a + d[1] as u32 * da).min(limit);
            let pb = (b * a + d[2] as u32 * da).min(limit);
            d[0] = (pr / pa) as u8;
            d[1] = (pg / pa) as u8;
            d[2] = (pb / pa) as u8;
            d[3] = pa as u8;
            return;
        }
        if a >= 255 {
            d[0] = r as u8;
            d[1] = g as u8;
            d[2] = b as u8;
            d[3] = 255;
            return;
        }
        let ia = 255 - a;
        d[0] = ((r * a + d[0] as u32 * ia + 127) / 255) as u8;
        d[1] = ((g * a + d[1] as u32 * ia + 127) / 255) as u8;
        d[2] = ((b * a + d[2] as u32 * ia + 127) / 255) as u8;
        d[3] = ((a * 255 + d[3] as u32 * ia + 127) / 255) as u8;
    }

    pub fn fill_rect(&mut self, rect: IntRect, color: Color) {
        self.fill_rect_alpha(rect, color, 1.0)
    }

    pub fn fill_rect_alpha(&mut self, rect: IntRect, color: Color, alpha: f32) {
        let a = ((color.a * alpha.clamp(0.0, 1.0)) * 255.0 + 0.5) as u32;
        let [r, g, b, _] = color.to_rgba8();
        let dst = rect.intersect(&self.clip());
        if dst.is_empty() || a == 0 {
            return;
        }
        let stride = self.width as usize * 4;
        if a >= 255 {
            // opaque: whole rows at once (the sky and the panel backgrounds
            // are large fills, a per-pixel blend dominated them)
            let px = [r as u8, g as u8, b as u8, 255];
            for y in dst.y..dst.bottom() {
                let row = (y as usize) * stride;
                let span = &mut self.pixels[row + dst.x as usize * 4..row + dst.right() as usize * 4];
                for p in span.chunks_exact_mut(4) {
                    p.copy_from_slice(&px);
                }
            }
            self.draw_calls += 1;
            return;
        }
        for y in dst.y..dst.bottom() {
            let row = (y as usize) * stride;
            for x in dst.x..dst.right() {
                self.blend_pixel(row + x as usize * 4, r as u32, g as u32, b as u32, a);
            }
        }
        self.draw_calls += 1;
    }

    /// 1px rectangle outline (UI borders).
    pub fn stroke_rect(&mut self, rect: IntRect, color: Color, thickness: i32) {
        let t = thickness.max(1);
        self.fill_rect(IntRect::new(rect.x, rect.y, rect.w, t), color);
        self.fill_rect(IntRect::new(rect.x, rect.bottom() - t, rect.w, t), color);
        self.fill_rect(IntRect::new(rect.x, rect.y + t, t, rect.h - 2 * t), color);
        self.fill_rect(IntRect::new(rect.right() - t, rect.y + t, t, rect.h - 2 * t), color);
    }

    /// Draw a line with a square pen (no anti-aliasing; matches the UI's
    /// `DrawLineFrame`).
    pub fn draw_line(&mut self, p0: Vec2, p1: Vec2, color: Color, width: i32) {
        let (mut x0, mut y0) = (p0.x, p0.y);
        let (x1, y1) = (p1.x, p1.y);
        let dx = (x1 - x0).abs();
        let dy = -(y1 - y0).abs();
        let (mut err, sx, sy) = (dx + dy, if x0 < x1 { 1.0 } else { -1.0 }, if y0 < y1 { 1.0 } else { -1.0 });
        let half = width.max(1) / 2;
        loop {
            let x = x0 as i32 - half;
            let y = y0 as i32 - half;
            self.fill_rect(IntRect::new(x, y, width.max(1), width.max(1)), color);
            if (x0 - x1).abs() < 0.5 && (y0 - y1).abs() < 0.5 {
                break;
            }
            let e2 = 2.0 * err;
            if e2 >= dy {
                err += dy;
                x0 += sx;
            }
            if e2 <= dx {
                err += dx;
                y0 += sy;
            }
        }
    }

    /// Blit an RGBA8 image. `src` is a texel rectangle (or the whole image),
    /// `dst` the destination rectangle; nearest-neighbour scaling.
    pub fn draw_image(&mut self, img: &crate::ogre::resource::Image, src: Option<IntRect>, dst: IntRect, alpha: f32) {
        self.draw_image_fx(img, src, dst, alpha, false, false);
    }

    /// `draw_image` with optional mirroring (`Texture:MirrorVertically` /
    /// `MirrorHorizontally`); the sub-rectangle is mirrored in place.
    pub fn draw_image_fx(&mut self, img: &crate::ogre::resource::Image, src: Option<IntRect>, dst: IntRect, alpha: f32, flip_x: bool, flip_y: bool) {
        let clip = self.clip();
        let vis = dst.intersect(&clip);
        if vis.is_empty() || alpha <= 0.0 {
            return;
        }
        let (sw, sh) = (img.width as i32, img.height as i32);
        let s = src.unwrap_or(IntRect::new(0, 0, sw, sh));
        let s = s.intersect(&IntRect::new(0, 0, sw, sh));
        if s.is_empty() || dst.is_empty() {
            return;
        }
        let scale_x = s.w as f32 / dst.w as f32;
        let scale_y = s.h as f32 / dst.h as f32;
        let a8 = (alpha.clamp(0.0, 1.0) * 255.0) as u32;
        let stride = self.width as usize * 4;
        for y in vis.y..vis.bottom() {
            let mut sy = (s.y + ((y - dst.y) as f32 * scale_y) as i32).clamp(s.y, s.y + s.h - 1);
            if flip_y {
                sy = s.y + s.h - 1 - (sy - s.y);
            }
            let row = (y as usize) * stride;
            for x in vis.x..vis.right() {
                let mut sx = (s.x + ((x - dst.x) as f32 * scale_x) as i32).clamp(s.x, s.x + s.w - 1);
                if flip_x {
                    sx = s.x + s.w - 1 - (sx - s.x);
                }
                let si = ((sy * sw + sx) * 4) as usize;
                let p = &img.rgba[si..si + 4];
                let a = (p[3] as u32 * a8 + 127) / 255;
                self.blend_pixel(row + x as usize * 4, p[0] as u32, p[1] as u32, p[2] as u32, a);
            }
        }
        self.draw_calls += 1;
    }

    /// Draw the texel rectangle `src` of `img` into `dst` with the sprite
    /// transforms of the UI: mirroring (`flip_x` / `flip_y`), `rot90` quarter
    /// turns clockwise and a colour tint, sampled per destination pixel (no
    /// intermediate copy). The rectangle is transformed as a whole, so a
    /// turned sprite fills `dst` the same way the original engine's UV types
    /// do.
    pub fn draw_image_xf(&mut self, img: &crate::ogre::resource::Image, src: IntRect, dst: IntRect, alpha: f32, flip_x: bool, flip_y: bool, rot90: u8, tint: Option<Color>) {
        let clip = self.clip();
        let vis = dst.intersect(&clip);
        if vis.is_empty() || dst.is_empty() || alpha <= 0.0 {
            return;
        }
        let (sw, sh) = (img.width as i32, img.height as i32);
        let s = src.intersect(&IntRect::new(0, 0, sw, sh));
        if s.is_empty() {
            return;
        }
        if !flip_x && !flip_y && rot90 == 0 {
            match tint {
                None => return self.draw_image(img, Some(s), dst, alpha),
                Some(c) if c == Color::WHITE => return self.draw_image(img, Some(s), dst, alpha * c.a),
                _ => {}
            }
        }
        let [tr, tg, tb, ta] = tint.map(|c| c.to_rgba8()).unwrap_or([255, 255, 255, 255]);
        let a8 = (alpha.clamp(0.0, 1.0) * (ta as f32 / 255.0) * 255.0) as u32;
        let (fw, fh) = (s.w.max(1) as f32, s.h.max(1) as f32);
        let (dw, dh) = (dst.w.max(1) as f32, dst.h.max(1) as f32);
        let stride = self.width as usize * 4;
        for y in vis.y..vis.bottom() {
            let v = ((y - dst.y) as f32 + 0.5) / dh;
            let row = (y as usize) * stride;
            for x in vis.x..vis.right() {
                let u = ((x - dst.x) as f32 + 0.5) / dw;
                // inverse of: mirror the sprite, then turn it clockwise
                let (mut su, mut sv) = match rot90 & 3 {
                    0 => (u, v),
                    1 => (v, 1.0 - u),
                    2 => (1.0 - u, 1.0 - v),
                    _ => (1.0 - v, u),
                };
                if flip_x {
                    su = 1.0 - su;
                }
                if flip_y {
                    sv = 1.0 - sv;
                }
                let sx = (s.x as f32 + su * fw).clamp(s.x as f32, (s.right() - 1) as f32) as usize;
                let sy = (s.y as f32 + sv * fh).clamp(s.y as f32, (s.bottom() - 1) as f32) as usize;
                let p = &img.rgba[(sy * sw as usize + sx) * 4..][..4];
                let a = (p[3] as u32 * a8 + 127) / 255;
                let r = (p[0] as u32 * tr as u32 + 127) / 255;
                let g = (p[1] as u32 * tg as u32 + 127) / 255;
                let b = (p[2] as u32 * tb as u32 + 127) / 255;
                self.blend_pixel(row + x as usize * 4, r, g, b, a);
            }
        }
        self.draw_calls += 1;
    }

    /// Draw a sub-rectangle rotated about the centre of `dst`
    /// (`Texture:SetAngle`, degrees, clockwise). Nearest-neighbour inverse
    /// mapping over the rotated bounding box.
    pub fn draw_image_rotated(&mut self, img: &crate::ogre::resource::Image, src: Option<IntRect>, dst: IntRect, angle_deg: f32, alpha: f32) {
        let clip = self.clip();
        if dst.is_empty() || alpha <= 0.0 {
            return;
        }
        let (sw, sh) = (img.width as i32, img.height as i32);
        let s = src.unwrap_or(IntRect::new(0, 0, sw, sh)).intersect(&IntRect::new(0, 0, sw, sh));
        if s.is_empty() {
            return;
        }
        let (cx, cy) = (dst.x as f32 + dst.w as f32 * 0.5, dst.y as f32 + dst.h as f32 * 0.5);
        let (hw, hh) = (dst.w as f32 * 0.5, dst.h as f32 * 0.5);
        let theta = angle_deg.to_radians();
        let (sin, cos) = theta.sin_cos();
        // bounding box of the rotated rectangle
        let bw = (hw * cos.abs() + hh * sin.abs()).ceil() as i32;
        let bh = (hw * sin.abs() + hh * cos.abs()).ceil() as i32;
        let box_ = IntRect::new((cx - bw as f32).floor() as i32, (cy - bh as f32).floor() as i32, bw * 2, bh * 2);
        let vis = box_.intersect(&clip);
        if vis.is_empty() {
            return;
        }
        let a8 = (alpha.clamp(0.0, 1.0) * 255.0) as u32;
        let stride = self.width as usize * 4;
        for y in vis.y..vis.bottom() {
            let row = (y as usize) * stride;
            for x in vis.x..vis.right() {
                // inverse rotation of the destination pixel around the centre
                let (dx, dy) = (x as f32 + 0.5 - cx, y as f32 + 0.5 - cy);
                let ux = dx * cos + dy * sin;
                let uy = -dx * sin + dy * cos;
                if ux < -hw || ux >= hw || uy < -hh || uy >= hh {
                    continue;
                }
                let sx = (s.x + ((ux + hw) / dst.w.max(1) as f32 * s.w as f32) as i32).clamp(s.x, s.x + s.w - 1);
                let sy = (s.y + ((uy + hh) / dst.h.max(1) as f32 * s.h as f32) as i32).clamp(s.y, s.y + s.h - 1);
                let si = ((sy * sw + sx) * 4) as usize;
                let p = &img.rgba[si..si + 4];
                let a = (p[3] as u32 * a8 + 127) / 255;
                self.blend_pixel(row + x as usize * 4, p[0] as u32, p[1] as u32, p[2] as u32, a);
            }
        }
        self.draw_calls += 1;
    }

    /// Draw a tinted image (colour multiplied, alpha kept) — used for
    /// `Texture:SetColor` and greyed-out icons.
    pub fn draw_image_tinted(&mut self, img: &crate::ogre::resource::Image, dst: IntRect, tint: Color, alpha: f32) {
        // tint per pixel during the blend: a full-screen `img.clone()` per
        // call used to dominate the frame time
        let [tr, tg, tb, ta] = tint.to_rgba8();
        if (tr, tg, tb) == (255, 255, 255) {
            self.draw_image(img, None, dst, alpha * (ta as f32 / 255.0));
            return;
        }
        let clip = self.clip();
        let vis = dst.intersect(&clip);
        if vis.is_empty() || alpha <= 0.0 || ta == 0 {
            return;
        }
        let (sw, sh) = (img.width as i32, img.height as i32);
        let scale_x = sw as f32 / dst.w as f32;
        let scale_y = sh as f32 / dst.h as f32;
        let a8 = (alpha.clamp(0.0, 1.0) * 255.0) as u32;
        let stride = self.width as usize * 4;
        for y in vis.y..vis.bottom() {
            let sy = ((y - dst.y) as f32 * scale_y).clamp(0.0, (sh - 1) as f32) as usize;
            let row = y as usize * stride;
            for x in vis.x..vis.right() {
                let sx = ((x - dst.x) as f32 * scale_x).clamp(0.0, (sw - 1) as f32) as usize;
                let p = &img.rgba[(sy * sw as usize + sx as usize) * 4..][..4];
                let a = (p[3] as u32 * a8 + 127) / 255;
                let r = ((p[0] as u32 * tr as u32) / 255) as u32;
                let g = ((p[1] as u32 * tg as u32) / 255) as u32;
                let b = ((p[2] as u32 * tb as u32) / 255) as u32;
                self.blend_pixel(row + x as usize * 4, r, g, b, a);
            }
        }
        self.draw_calls += 1;
    }

    /// Draw a sub-rectangle given in normalised texture coordinates.
    pub fn draw_uv(&mut self, img: &crate::ogre::resource::Image, uv: UvRect, dst: IntRect, alpha: f32) {
        let src = IntRect::new(
            (uv.u0 * img.width as f32).round() as i32,
            (uv.v0 * img.height as f32).round() as i32,
            (uv.width() * img.width as f32).round() as i32,
            (uv.height() * img.height as f32).round() as i32,
        );
        self.draw_image(img, Some(src), dst, alpha);
    }

    /// Horizontal / vertical flip helper for `UVType="mirror"`.
    pub fn draw_image_flipped(&mut self, img: &crate::ogre::resource::Image, dst: IntRect, flip_x: bool, flip_y: bool, alpha: f32) {
        self.draw_image_fx(img, None, dst, alpha, flip_x, flip_y);
    }

    /// Enable the depth buffer for the world pass (cleared to +inf).
    pub fn begin_depth(&mut self, w: u32, h: u32) {
        let n = (w.max(1) * h.max(1)) as usize;
        match &mut self.depth {
            Some(buf) if buf.len() == n => buf.fill(f32::INFINITY),
            _ => self.depth = Some(vec![f32::INFINITY; n]),
        }
    }

    /// Drop the depth buffer before the UI pass.
    pub fn end_depth(&mut self) {
        self.depth = None;
    }

    /// Fill a convex quad with per-corner view depth (world pass): every
    /// pixel writes at most once, which removes all overdraw cost.
    pub fn fill_quad_d(&mut self, p: [Vec2; 4], z: [f32; 4], color: Color) {
        if self.depth.is_none() {
            self.fill_tri(p[0], p[1], p[2], color);
            self.fill_tri(p[0], p[2], p[3], color);
            return;
        }
        self.fill_tri_d(p[0], p[1], p[2], [z[0], z[1], z[2]], color);
        self.fill_tri_d(p[0], p[2], p[3], [z[0], z[2], z[3]], color);
    }

    /// Fill a convex quad (flat colour) as two triangles.
    pub fn fill_quad(&mut self, p: [Vec2; 4], color: Color) {
        self.fill_tri(p[0], p[1], p[2], color);
        self.fill_tri(p[0], p[2], p[3], color);
    }

    /// Perspective-correct textured quad with a depth test. `uv` is the
    /// texture coordinate of every corner (`v = 0` is the top row of the
    /// image), `shade` multiplies the texel colour and `alpha` the texel
    /// alpha. With `cutout` texels below half alpha are discarded (leaves,
    /// plants) and nothing is written for them; otherwise texels blend over
    /// what is already there (water). Falls back to a flat `shade` quad when
    /// no depth buffer is active.
    pub fn textured_quad_d(&mut self, p: [Vec2; 4], z: [f32; 4], uv: [[f32; 2]; 4], tex: &Tex, shade: Color, alpha: f32, cutout: bool) {
        if self.depth.is_none() {
            self.fill_quad(p, shade);
            return;
        }
        let shade = [shade.r, shade.g, shade.b];
        // each triangle picks its own mip level: on a floor quad seen at a
        // grazing angle the far half is much more minified than the near half
        self.textured_tri_impl(p[0], p[1], p[2], [z[0], z[1], z[2]], [uv[0], uv[1], uv[2]], tex, shade, alpha, cutout);
        self.textured_tri_impl(p[0], p[2], p[3], [z[0], z[2], z[3]], [uv[0], uv[2], uv[3]], tex, shade, alpha, cutout);
    }

    /// Textured triangle: the edge-function walk of `fill_tri_impl` with
    /// `1/z`, `u/z` and `v/z` interpolated alongside depth (they are linear
    /// in screen space, so the sampled `u`, `v` come out perspective-correct).
    #[allow(clippy::too_many_arguments)]
    fn textured_tri_impl(&mut self, a: Vec2, b: Vec2, c: Vec2, z: [f32; 3], uv: [[f32; 2]; 3], tex: &Tex, shade: [f32; 3], alpha: f32, cutout: bool) {
        if alpha <= 0.0 {
            return;
        }
        let lod = tex.lod_for(
            a.x.max(b.x).max(c.x) - a.x.min(b.x).min(c.x),
            a.y.max(b.y).max(c.y) - a.y.min(b.y).min(c.y),
            uv[0][0].max(uv[1][0]).max(uv[2][0]) - uv[0][0].min(uv[1][0]).min(uv[2][0]),
            uv[0][1].max(uv[1][1]).max(uv[2][1]) - uv[0][1].min(uv[1][1]).min(uv[2][1]),
        );
        let min_x = a.x.min(b.x).min(c.x).floor().max(0.0) as i32;
        let max_x = a.x.max(b.x).max(c.x).ceil().min(self.width as f32 - 1.0) as i32;
        let min_y = a.y.min(b.y).min(c.y).floor().max(0.0) as i32;
        let max_y = a.y.max(b.y).max(c.y).ceil().min(self.height as f32 - 1.0) as i32;
        if min_x > max_x || min_y > max_y {
            return;
        }
        let clip = self.clip();
        let (x0, y0) = (min_x.max(clip.x), min_y.max(clip.y));
        let (x1, y1) = (max_x.min(clip.right() - 1), max_y.min(clip.bottom() - 1));
        if x0 > x1 || y0 > y1 {
            return;
        }
        let edge = |px: f32, py: f32, u: Vec2, v: Vec2| (px - u.x) * (v.y - u.y) - (py - u.y) * (v.x - u.x);
        let area = edge(c.x, c.y, a, b);
        if area.abs() < 1e-6 {
            return;
        }
        let inv_area = 1.0 / area;
        // barycentric weights integrate to `area`, so multiplying each
        // attribute by inv_area here makes Σ w_i * attr_i the interpolated value.
        // The edge functions are in edge order (ab, bc, ca), which is the weight
        // of vertex (c, a, b): attributes are reordered to match.
        let mut iz = [0.0f32; 3];
        let mut uz = [0.0f32; 3];
        let mut vz = [0.0f32; 3];
        for (i, v) in [2usize, 0, 1].into_iter().enumerate() {
            iz[i] = inv_area / z[v].max(1e-4);
            uz[i] = uv[v][0] * iz[i];
            vz[i] = uv[v][1] * iz[i];
        }
        let (d0x, d1x, d2x) = (b.y - a.y, c.y - b.y, a.y - c.y);
        // per-pixel increments of the three attributes
        let (zi0, zi1, zi2) = (d0x * iz[0], d1x * iz[1], d2x * iz[2]);
        let (zu0, zu1, zu2) = (d0x * uz[0], d1x * uz[1], d2x * uz[2]);
        let (zv0, zv1, zv2) = (d0x * vz[0], d1x * vz[1], d2x * vz[2]);
        let a8 = alpha.clamp(0.0, 1.0);
        for y in y0..=y1 {
            let py = y as f32 + 0.5;
            let (mut w0, mut w1, mut w2) = (
                edge(x0 as f32 + 0.5, py, a, b),
                edge(x0 as f32 + 0.5, py, b, c),
                edge(x0 as f32 + 0.5, py, c, a),
            );
            let (mut iz0, mut iz1, mut iz2) = (w0 * iz[0], w1 * iz[1], w2 * iz[2]);
            let (mut u0, mut u1, mut u2) = (w0 * uz[0], w1 * uz[1], w2 * uz[2]);
            let (mut v0, mut v1, mut v2) = (w0 * vz[0], w1 * vz[1], w2 * vz[2]);
            for x in x0..=x1 {
                let inside = if area < 0.0 { w0 <= 0.0 && w1 <= 0.0 && w2 <= 0.0 } else { w0 >= 0.0 && w1 >= 0.0 && w2 >= 0.0 };
                if inside {
                    let inv_z = iz0 + iz1 + iz2;
                    let zp = 1.0 / inv_z;
                    let idx = y as usize * self.width as usize + x as usize;
                    if zp < self.depth.as_ref().unwrap()[idx] {
                        let t = tex.sample((u0 + u1 + u2) * zp, (v0 + v1 + v2) * zp, lod);
                        if !cutout || t[3] >= 128 {
                            let ta = if cutout { a8 } else { a8 * t[3] as f32 * (1.0 / 255.0) };
                            // torch light makes the shade exceed 1: clamp before the
                            // u8 store, otherwise a channel over 255 wraps around
                            self.blend_pixel(
                                idx * 4,
                                (t[0] as f32 * shade[0]).clamp(0.0, 255.0) as u32,
                                (t[1] as f32 * shade[1]).clamp(0.0, 255.0) as u32,
                                (t[2] as f32 * shade[2]).clamp(0.0, 255.0) as u32,
                                (ta * 255.0) as u32,
                            );
                            self.depth.as_mut().unwrap()[idx] = zp;
                        }
                    }
                }
                w0 += d0x;
                w1 += d1x;
                w2 += d2x;
                iz0 += zi0;
                iz1 += zi1;
                iz2 += zi2;
                u0 += zu0;
                u1 += zu1;
                u2 += zu2;
                v0 += zv0;
                v1 += zv1;
                v2 += zv2;
            }
        }
        self.draw_calls += 1;
    }

    /// Textured triangle with per-vertex colour (`shade` multiplies the texel,
    /// `add` is added afterwards — fog). The colours are linear in screen
    /// space for a planar triangle, so they are interpolated like `1/z`
    /// without the perspective division. `flat` skips the colour walk.
    #[allow(clippy::too_many_arguments)]
    pub fn textured_tri_g(&mut self, a: Vec2, b: Vec2, c: Vec2, z: [f32; 3], uv: [[f32; 2]; 3], tex: &Tex, shade: [[f32; 3]; 3], add: [f32; 3], alpha: f32, cutout: bool, flat: bool) {
        if alpha <= 0.0 {
            return;
        }
        if self.depth.is_none() {
            let s = shade[0];
            self.textured_tri_impl(a, b, c, z, uv, tex, s, alpha, cutout);
            return;
        }
        if flat && add == [0.0; 3] {
            self.textured_tri_impl(a, b, c, z, uv, tex, shade[0], alpha, cutout);
            return;
        }
        let lod = tex.lod_for(
            a.x.max(b.x).max(c.x) - a.x.min(b.x).min(c.x),
            a.y.max(b.y).max(c.y) - a.y.min(b.y).min(c.y),
            uv[0][0].max(uv[1][0]).max(uv[2][0]) - uv[0][0].min(uv[1][0]).min(uv[2][0]),
            uv[0][1].max(uv[1][1]).max(uv[2][1]) - uv[0][1].min(uv[1][1]).min(uv[2][1]),
        );
        let min_x = a.x.min(b.x).min(c.x).floor().max(0.0) as i32;
        let max_x = a.x.max(b.x).max(c.x).ceil().min(self.width as f32 - 1.0) as i32;
        let min_y = a.y.min(b.y).min(c.y).floor().max(0.0) as i32;
        let max_y = a.y.max(b.y).max(c.y).ceil().min(self.height as f32 - 1.0) as i32;
        if min_x > max_x || min_y > max_y {
            return;
        }
        let clip = self.clip();
        let (x0, y0) = (min_x.max(clip.x), min_y.max(clip.y));
        let (x1, y1) = (max_x.min(clip.right() - 1), max_y.min(clip.bottom() - 1));
        if x0 > x1 || y0 > y1 {
            return;
        }
        let edge = |px: f32, py: f32, u: Vec2, v: Vec2| (px - u.x) * (v.y - u.y) - (py - u.y) * (v.x - u.x);
        let area = edge(c.x, c.y, a, b);
        if area.abs() < 1e-6 {
            return;
        }
        let inv_area = 1.0 / area;
        let mut iz = [0.0f32; 3];
        let mut uz = [0.0f32; 3];
        let mut vz = [0.0f32; 3];
        // vertex order (c, a, b) matches the edge functions (ab, bc, ca)
        let mut col = [[0.0f32; 3]; 3];
        for (i, v) in [2usize, 0, 1].into_iter().enumerate() {
            iz[i] = inv_area / z[v].max(1e-4);
            uz[i] = uv[v][0] * iz[i];
            vz[i] = uv[v][1] * iz[i];
            for c in 0..3 {
                col[i][c] = shade[v][c] * inv_area;
            }
        }
        let (d0x, d1x, d2x) = (b.y - a.y, c.y - b.y, a.y - c.y);
        let (zi0, zi1, zi2) = (d0x * iz[0], d1x * iz[1], d2x * iz[2]);
        let (zu0, zu1, zu2) = (d0x * uz[0], d1x * uz[1], d2x * uz[2]);
        let (zv0, zv1, zv2) = (d0x * vz[0], d1x * vz[1], d2x * vz[2]);
        let mut cg = [[0.0f32; 3]; 3];
        for v in 0..3 {
            for c in 0..3 {
                cg[v][c] = [d0x, d1x, d2x][v] * col[v][c];
            }
        }
        let a8 = alpha.clamp(0.0, 1.0);
        let add255 = [add[0] * 255.0, add[1] * 255.0, add[2] * 255.0];
        for y in y0..=y1 {
            let py = y as f32 + 0.5;
            let (mut w0, mut w1, mut w2) = (
                edge(x0 as f32 + 0.5, py, a, b),
                edge(x0 as f32 + 0.5, py, b, c),
                edge(x0 as f32 + 0.5, py, c, a),
            );
            let (mut iz0, mut iz1, mut iz2) = (w0 * iz[0], w1 * iz[1], w2 * iz[2]);
            let (mut u0, mut u1, mut u2) = (w0 * uz[0], w1 * uz[1], w2 * uz[2]);
            let (mut v0, mut v1, mut v2) = (w0 * vz[0], w1 * vz[1], w2 * vz[2]);
            let mut cr = [w0 * col[0][0], w1 * col[1][0], w2 * col[2][0]];
            let mut cgn = [w0 * col[0][1], w1 * col[1][1], w2 * col[2][1]];
            let mut cb = [w0 * col[0][2], w1 * col[1][2], w2 * col[2][2]];
            for x in x0..=x1 {
                let inside = if area < 0.0 { w0 <= 0.0 && w1 <= 0.0 && w2 <= 0.0 } else { w0 >= 0.0 && w1 >= 0.0 && w2 >= 0.0 };
                if inside {
                    let inv_z = iz0 + iz1 + iz2;
                    let zp = 1.0 / inv_z;
                    let idx = y as usize * self.width as usize + x as usize;
                    if zp < self.depth.as_ref().unwrap()[idx] {
                        let t = tex.sample((u0 + u1 + u2) * zp, (v0 + v1 + v2) * zp, lod);
                        if !cutout || t[3] >= 128 {
                            let ta = if cutout { a8 } else { a8 * t[3] as f32 * (1.0 / 255.0) };
                            self.blend_pixel(
                                idx * 4,
                                (t[0] as f32 * (cr[0] + cr[1] + cr[2]) + add255[0]).clamp(0.0, 255.0) as u32,
                                (t[1] as f32 * (cgn[0] + cgn[1] + cgn[2]) + add255[1]).clamp(0.0, 255.0) as u32,
                                (t[2] as f32 * (cb[0] + cb[1] + cb[2]) + add255[2]).clamp(0.0, 255.0) as u32,
                                (ta * 255.0) as u32,
                            );
                            self.depth.as_mut().unwrap()[idx] = zp;
                        }
                    }
                }
                w0 += d0x;
                w1 += d1x;
                w2 += d2x;
                iz0 += zi0;
                iz1 += zi1;
                iz2 += zi2;
                u0 += zu0;
                u1 += zu1;
                u2 += zu2;
                v0 += zv0;
                v1 += zv1;
                v2 += zv2;
                for v in 0..3 {
                    cr[v] += cg[v][0];
                    cgn[v] += cg[v][1];
                    cb[v] += cg[v][2];
                }
            }
        }
        self.draw_calls += 1;
    }

    /// Perspective-correct textured quad with per-corner colour and a depth
    /// test; `quad[3]` is ignored when `tri` is set.
    #[allow(clippy::too_many_arguments)]
    pub fn textured_poly_g(&mut self, quad: [Vec2; 4], z: [f32; 4], uv: [[f32; 2]; 4], tex: &Tex, shade: [[f32; 3]; 4], add: [f32; 3], alpha: f32, cutout: bool, tri: bool) {
        let flat = !tri && shade[0] == shade[1] && shade[1] == shade[2] && shade[2] == shade[3];
        self.textured_tri_g(quad[0], quad[1], quad[2], [z[0], z[1], z[2]], [uv[0], uv[1], uv[2]], tex, [shade[0], shade[1], shade[2]], add, alpha, cutout, flat);
        if !tri {
            self.textured_tri_g(quad[0], quad[2], quad[3], [z[0], z[2], z[3]], [uv[0], uv[2], uv[3]], tex, [shade[0], shade[2], shade[3]], add, alpha, cutout, flat);
        }
    }

    /// Fill a triangle (flat colour, no anti-aliasing) clipped to the canvas.
    pub fn fill_tri(&mut self, a: Vec2, b: Vec2, c: Vec2, color: Color) {
        self.fill_tri_impl(a, b, c, [0.0; 3], color, false);
    }

    /// `fill_tri` with per-corner depth interpolation and a depth test.
    pub fn fill_tri_d(&mut self, a: Vec2, b: Vec2, c: Vec2, z: [f32; 3], color: Color) {
        self.fill_tri_impl(a, b, c, z, color, true);
    }

    fn fill_tri_impl(&mut self, a: Vec2, b: Vec2, c: Vec2, z: [f32; 3], color: Color, use_depth: bool) {
        let alpha = color.a.clamp(0.0, 1.0);
        if alpha <= 0.0 {
            return;
        }
        let min_x = a.x.min(b.x).min(c.x).floor().max(0.0) as i32;
        let max_x = a.x.max(b.x).max(c.x).ceil().min(self.width as f32 - 1.0) as i32;
        let min_y = a.y.min(b.y).min(c.y).floor().max(0.0) as i32;
        let max_y = a.y.max(b.y).max(c.y).ceil().min(self.height as f32 - 1.0) as i32;
        if min_x > max_x || min_y > max_y {
            return;
        }
        let clip = self.clip();
        let (x0, y0) = (min_x.max(clip.x), min_y.max(clip.y));
        let (x1, y1) = (max_x.min(clip.right() - 1), max_y.min(clip.bottom() - 1));
        if x0 > x1 || y0 > y1 {
            return;
        }
        // edge functions of the triangle
        let edge = |px: f32, py: f32, u: Vec2, v: Vec2| (px - u.x) * (v.y - u.y) - (py - u.y) * (v.x - u.x);
        let area = edge(c.x, c.y, a, b);
        if area.abs() < 1e-6 {
            return;
        }
        let [r8, g8, b8, _] = color.to_rgba8();
        let a8 = (alpha * 255.0) as u32;
        // edge functions with per-row / per-pixel increments (a per-pixel
        // re-evaluation of three edge functions was the rasteriser hot spot);
        // depth comes from the same edge values: z = (Σ z_i w_i) / area
        let (d0x, d1x, d2x) = (b.y - a.y, c.y - b.y, a.y - c.y);
        let inv_area = 1.0 / area;
        for y in y0..=y1 {
            let py = y as f32 + 0.5;
            let (mut w0, mut w1, mut w2) = (
                edge(x0 as f32 + 0.5, py, a, b),
                edge(x0 as f32 + 0.5, py, b, c),
                edge(x0 as f32 + 0.5, py, c, a),
            );
            for x in x0..=x1 {
                let inside = if area < 0.0 { w0 <= 0.0 && w1 <= 0.0 && w2 <= 0.0 } else { w0 >= 0.0 && w1 >= 0.0 && w2 >= 0.0 };
                if inside {
                    let idx = y as usize * self.width as usize + x as usize;
                    if use_depth {
                        // edge order (ab, bc, ca) is the weight of vertex (c, a, b)
                        let zpix = (z[2] * w0 + z[0] * w1 + z[1] * w2) * inv_area;
                        let buf = self.depth.as_mut().unwrap();
                        if zpix >= buf[idx] {
                            w0 += d0x;
                            w1 += d1x;
                            w2 += d2x;
                            continue;
                        }
                        buf[idx] = zpix;
                    }
                    self.blend_pixel(idx * 4, r8 as u32, g8 as u32, b8 as u32, a8);
                }
                w0 += d0x;
                w1 += d1x;
                w2 += d2x;
            }
        }
        self.draw_calls += 1;
    }

    /// Glyph bitmap: coverage (0..255) + bearing.
    pub fn draw_glyph(&mut self, bitmap: &font::GlyphBitmap, x: i32, y: i32, color: Color, alpha: f32) {
        let dst = IntRect::new(x + bitmap.offset_x, y + bitmap.offset_y, bitmap.width as i32, bitmap.height as i32);
        let vis = dst.intersect(&self.clip());
        if vis.is_empty() {
            return;
        }
        let [r, g, b, _] = color.to_rgba8();
        let base = (color.a * alpha.clamp(0.0, 1.0) * 255.0) as u32;
        let stride = self.width as usize * 4;
        for yy in vis.y..vis.bottom() {
            let gy = (yy - dst.y) as usize;
            let row = (yy as usize) * stride;
            for xx in vis.x..vis.right() {
                let gx = (xx - dst.x) as usize;
                let cov = bitmap.coverage[gy * bitmap.width as usize + gx] as u32;
                let a = cov * base / 255;
                self.blend_pixel(row + xx as usize * 4, r as u32, g as u32, b as u32, a);
            }
        }
    }

    /// Straight RGBA8 buffer for presentation.
    pub fn rgba8(&self) -> &[u8] {
        &self.pixels
    }

    pub fn to_image(&self) -> crate::ogre::resource::Image {
        crate::ogre::resource::Image::from_rgba(self.width, self.height, self.pixels.clone())
    }

    /// Encode the current frame as PNG (screenshots, `SnapshotMgr`).
    pub fn to_png(&self) -> Result<Vec<u8>, png::EncodingError> {
        self.to_image().to_png()
    }
}

/// Cache of scaled/decoded surfaces shared between frames.
#[derive(Default)]
pub struct SurfaceCache {
    items: std::collections::HashMap<String, Arc<crate::ogre::resource::Image>>,
}

impl SurfaceCache {
    pub fn get_or_insert_with(&mut self, key: &str, make: impl FnOnce() -> Arc<crate::ogre::resource::Image>) -> Arc<crate::ogre::resource::Image> {
        if let Some(v) = self.items.get(key) {
            return v.clone();
        }
        let v = make();
        self.items.insert(key.to_string(), v.clone());
        v
    }
    pub fn clear(&mut self) {
        self.items.clear();
    }
    pub fn len(&self) -> usize {
        self.items.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn px(c: &Canvas, x: u32, y: u32) -> [u8; 4] {
        let i = ((y * c.width + x) * 4) as usize;
        c.pixels[i..i + 4].try_into().unwrap()
    }

    #[test]
    fn fill_and_clip() {
        let mut c = Canvas::new(10, 10);
        c.clear(Color::BLACK);
        c.fill_rect(IntRect::new(2, 2, 4, 4), Color::RED);
        assert_eq!(px(&c, 3, 3), [255, 0, 0, 255]);
        assert_eq!(px(&c, 1, 3), [0, 0, 0, 255]);
        c.push_clip(IntRect::new(0, 0, 10, 5));
        c.fill_rect(IntRect::new(0, 0, 10, 10), Color::GREEN);
        assert_eq!(px(&c, 8, 4), [0, 255, 0, 255]);
        assert_eq!(px(&c, 8, 6), [0, 0, 0, 255]);
        c.pop_clip();
        assert_eq!(c.clip(), IntRect::new(0, 0, 10, 10));
    }

    #[test]
    fn alpha_blend() {
        let mut c = Canvas::new(2, 2);
        c.clear(Color::BLACK);
        c.fill_rect(IntRect::new(0, 0, 1, 1), Color::new(1.0, 0.0, 0.0, 0.5));
        let p = px(&c, 0, 0);
        assert_eq!(&p[..3], &[128, 0, 0]);
        assert_eq!(p[3], 255);
    }

    #[test]
    fn image_blit_and_flip() {
        use crate::ogre::resource::Image;
        let img = Image::from_rgba(2, 1, vec![255, 0, 0, 255, 0, 0, 255, 255]);
        let mut c = Canvas::new(4, 2);
        c.draw_image(&img, None, IntRect::new(0, 0, 4, 2), 1.0); // 2x upscale
        assert_eq!(px(&c, 1, 1), [255, 0, 0, 255]);
        assert_eq!(px(&c, 2, 1), [0, 0, 255, 255]);
        c.draw_image_flipped(&img, IntRect::new(0, 0, 2, 1), true, false, 1.0);
        assert_eq!(px(&c, 0, 0), [0, 0, 255, 255]);
        c.fill_rect(IntRect::new(0, 0, 4, 2), Color::BLACK);
        c.draw_uv(&img, UvRect::new(0.5, 0.0, 1.0, 1.0), IntRect::new(0, 0, 2, 1), 1.0);
        assert_eq!(px(&c, 1, 0), [0, 0, 255, 255]);
    }

    #[test]
    fn rect_math() {
        let a = IntRect::new(0, 0, 10, 10);
        let b = IntRect::new(5, 5, 10, 10);
        assert_eq!(a.intersect(&b), IntRect::new(5, 5, 5, 5));
        assert_eq!(a.union(&b), IntRect::new(0, 0, 15, 15));
        assert!(a.contains(9, 9) && !a.contains(10, 9));
        assert_eq!(a.translated(3, -1), IntRect::new(3, -1, 10, 10));
    }
}
