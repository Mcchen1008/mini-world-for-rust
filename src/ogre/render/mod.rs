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

pub mod font;

use std::sync::Arc;

use crate::ogre::math::{Color, Vec2};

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
    pub width: u32,
    pub height: u32,
    pub pixels: Vec<u8>, // straight RGBA8
    clip: Vec<IntRect>,
    draw_calls: u32,
}

impl Canvas {
    pub fn new(width: u32, height: u32) -> Canvas {
        let (w, h) = (width.max(1), height.max(1));
        Canvas { width: w, height: h, pixels: vec![0; (w * h * 4) as usize], clip: vec![IntRect::new(0, 0, w as i32, h as i32)], draw_calls: 0 }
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

    #[inline]
    fn blend_pixel(&mut self, i: usize, r: u32, g: u32, b: u32, a: u32) {
        if a == 0 {
            return;
        }
        let d = &mut self.pixels[i..i + 4];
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
            let sy = (s.y + ((y - dst.y) as f32 * scale_y) as i32).clamp(s.y, s.y + s.h - 1);
            let row = (y as usize) * stride;
            for x in vis.x..vis.right() {
                let sx = (s.x + ((x - dst.x) as f32 * scale_x) as i32).clamp(s.x, s.x + s.w - 1);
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
        let [tr, tg, tb, ta] = tint.to_rgba8();
        let mut tinted = img.clone();
        for p in tinted.rgba.chunks_exact_mut(4) {
            p[0] = ((p[0] as u32 * tr as u32) / 255) as u8;
            p[1] = ((p[1] as u32 * tg as u32) / 255) as u8;
            p[2] = ((p[2] as u32 * tb as u32) / 255) as u8;
        }
        self.draw_image(&tinted, None, dst, alpha * (ta as f32 / 255.0));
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
        if !flip_x && !flip_y {
            self.draw_image(img, None, dst, alpha);
            return;
        }
        let mut flipped = img.clone();
        for y in 0..img.height {
            for x in 0..img.width {
                let sx = if flip_x { img.width - 1 - x } else { x };
                let sy = if flip_y { img.height - 1 - y } else { y };
                flipped.set_pixel(x, y, img.pixel(sx, sy));
            }
        }
        self.draw_image(&flipped, None, dst, alpha);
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
