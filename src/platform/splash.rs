//! Startup screen of the desktop host: a black window with the centred title
//! and a thin loading bar near the bottom (in the style of the reference:
//! white outline, white fill inside it). The title cycles between
//! "Mini World for Rust" and "Mini World": one fades out, the other fades in,
//! over and over, while the bar follows the boot progress. The window thread
//! draws all of it while the engine boots on its own thread
//! ([`super::desktop`]), so the game shows something within its first frames
//! instead of a blank window that does not answer the compositor.
//!
//! The font is a small subset of DejaVu Sans Bold embedded in the executable
//! (`splash_font.ttf`, Bitstream Vera licence in `splash_font_license.txt`),
//! so the screen does not depend on the game assets that are being loaded.
//! Everything is drawn straight into the softbuffer (`XRGB8888`).

use std::time::Instant;

use crate::ogre::render::font::FontFace;

/// The long title of the cycle.
pub const TITLE: &str = "Mini World for Rust";
/// The short title the cycle swaps to.
pub const TITLE_SHORT: &str = "Mini World";
/// Text shown until the engine reports its first boot step.
pub const STARTING: &str = "Starting engine…";
const FONT: &[u8] = include_bytes!("splash_font.ttf");

const WHITE: [u8; 3] = [0xFF, 0xFF, 0xFF];
const STATUS: [u8; 3] = [0xB8, 0xB8, 0xB8];
const ERROR: [u8; 3] = [0xFF, 0x6B, 0x6B];

/// One full long → short → long cycle of the title, in seconds.
const CYCLE: f32 = 2.4;
/// Part of the cycle a fade takes (in and out; the holds take the rest).
const FADE_FRAC: f32 = 0.08;
/// Time constant of the glide of the bar towards the reported progress.
const GLIDE: f32 = 0.12;

/// An axis-aligned rectangle in window pixels.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Rect {
    pub x: f32,
    pub y: f32,
    pub w: f32,
    pub h: f32,
}

impl Rect {
    pub fn new(x: f32, y: f32, w: f32, h: f32) -> Rect {
        Rect { x, y, w, h }
    }
    pub fn center_x(&self) -> f32 {
        self.x + self.w / 2.0
    }
    pub fn center_y(&self) -> f32 {
        self.y + self.h / 2.0
    }
    pub fn right(&self) -> f32 {
        self.x + self.w
    }
    pub fn bottom(&self) -> f32 {
        self.y + self.h
    }
    /// Centre the rectangle on `(cx, cy)`.
    pub fn centered(cx: f32, cy: f32, w: f32, h: f32) -> Rect {
        Rect::new(cx - w / 2.0, cy - h / 2.0, w, h)
    }
    /// Shrink the rectangle by `d` on every side.
    pub fn inset(&self, d: f32) -> Rect {
        Rect::new(self.x + d, self.y + d, (self.w - 2.0 * d).max(0.0), (self.h - 2.0 * d).max(0.0))
    }
}

/// Where the parts of the screen go for a window of `w`×`h` pixels.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Layout {
    /// UI scale: 1 at 1280×720, following the smaller window edge.
    pub scale: f32,
    /// Title box of the long title (text extent, ascent to descent).
    pub title: Rect,
    pub title_px: f32,
    /// Loading bar (the outer rectangle, outline included).
    pub bar: Rect,
    /// Thickness of the white outline and the gap between it and the fill.
    pub bar_border: f32,
    pub bar_gap: f32,
    pub status_px: f32,
    /// Baseline of the status line just above the bar.
    pub status_baseline: f32,
    /// Baseline of the first error line (between the title and the bar).
    pub error_baseline: f32,
    /// Left margin of wrapped error messages.
    pub margin: f32,
}

/// Vertical centre of the title (a little above the middle).
fn title_center(h: f32) -> f32 {
    h * 0.42
}

/// Compute the layout for a `w`×`h` window; `face` measures the title.
pub fn layout(w: u32, h: u32, face: &FontFace) -> Layout {
    let (w, h) = (w.max(1) as f32, h.max(1) as f32);
    let scale = (w.min(h) / 720.0).clamp(0.5, 2.5);
    let title_px = (44.0 * scale).round().max(8.0);
    let title_w = face.measure(TITLE, title_px);
    let title_h = face.line_height / 100.0 * title_px;
    let title = Rect::centered(w / 2.0, title_center(h), title_w, title_h);
    // the bar: wide, thin, near the bottom — white outline, white fill inside
    let bar = Rect::centered(w / 2.0, h * 0.845, w * 0.56, (23.0 * scale).round().max(6.0));
    let bar_border = (3.0 * scale).round().max(2.0);
    let bar_gap = (5.0 * scale).round().max(2.0);
    let status_px = (14.0 * scale).round().max(9.0);
    let status_baseline = bar.y - 12.0 * scale;
    let error_baseline = h * 0.53;
    let margin = 16.0 * scale;
    Layout { scale, title, title_px, bar, bar_border, bar_gap, status_px, status_baseline, error_baseline, margin }
}

/// Alpha (0..1) with soft ends, over `FADE_FRAC` of the cycle.
fn ramp(x: f32) -> f32 {
    let k = (x / FADE_FRAC).clamp(0.0, 1.0);
    k * k * (3.0 - 2.0 * k)
}

/// Alphas of the long and the short title at `phase` (0..1 of one cycle):
/// the long title fades in, holds, fades out; the short one follows; repeat.
/// The two never show at once, so the swap stays readable.
fn title_alphas(phase: f32) -> (f32, f32) {
    let p = phase.rem_euclid(1.0);
    let a = if p < 0.08 {
        ramp(p)
    } else if p < 0.42 {
        1.0
    } else if p < 0.50 {
        1.0 - ramp(p - 0.42)
    } else {
        0.0
    };
    let b = if p < 0.50 {
        0.0
    } else if p < 0.58 {
        ramp(p - 0.50)
    } else if p < 0.92 {
        1.0
    } else {
        1.0 - ramp(p - 0.92)
    };
    (a, b)
}

/// The splash screen: draws itself and animates title and bar over time.
pub struct Splash {
    face: FontFace,
    started: Instant,
    /// Progress currently shown (glides towards the reported one).
    shown: f32,
    last: Option<Instant>,
}

impl Splash {
    pub fn new() -> Result<Splash, String> {
        Ok(Splash { face: FontFace::load("splash", FONT.to_vec())?, started: Instant::now(), shown: 0.0, last: None })
    }

    /// Paint the screen into a softbuffer of `w`×`h` pixels.
    pub fn draw(&mut self, buf: &mut [u32], w: u32, h: u32, progress: f32, label: &str, error: Option<&str>) {
        self.draw_at(buf, w, h, progress, label, error, Instant::now());
    }

    /// [`Splash::draw`] at a given instant (deterministic in tests).
    pub fn draw_at(&mut self, buf: &mut [u32], w: u32, h: u32, progress: f32, label: &str, error: Option<&str>, now: Instant) {
        let (bw, bh) = (w.max(1) as usize, h.max(1) as usize);
        let n = (bw * bh).min(buf.len());
        let pixels = &mut buf[..n];
        pixels.fill(0);
        if pixels.len() < bw * bh {
            return;
        }
        // the bar glides towards the reported progress
        let target = progress.clamp(0.0, 1.0);
        // the first frame shows the reported progress without a jump
        let dt = self.last.map(|l| (now - l).as_secs_f32()).unwrap_or(0.0).clamp(0.0, 1.0);
        self.shown = if target < self.shown { target } else { self.shown + (target - self.shown) * (1.0 - (-dt / GLIDE).exp()) };
        if target - self.shown < 0.002 {
            self.shown = target;
        }
        self.last = Some(now);
        let t = (now - self.started).as_secs_f32();
        let lay = layout(w, h, &self.face);
        let baseline = lay.title.center_y() + (self.face.ascent + self.face.descent) / 100.0 * lay.title_px / 2.0;
        let (long_alpha, short_alpha) = title_alphas(t / CYCLE);
        if long_alpha > 0.0 {
            draw_text(pixels, bw, bh, &self.face, TITLE, lay.title.center_x(), baseline, lay.title_px, WHITE, long_alpha);
        }
        if short_alpha > 0.0 {
            draw_text(pixels, bw, bh, &self.face, TITLE_SHORT, lay.title.center_x(), baseline, lay.title_px, WHITE, short_alpha);
        }
        draw_bar(pixels, bw, bh, lay.bar, lay.bar_border, lay.bar_gap, self.shown);
        let status = if error.is_some() {
            "Startup failed — close the window to exit.".to_string()
        } else if progress <= 0.0 {
            STARTING.to_string()
        } else {
            format!("{:>3.0}%  {}", (self.shown * 100.0).round(), label)
        };
        draw_text(pixels, bw, bh, &self.face, &status, bw as f32 / 2.0, lay.status_baseline, lay.status_px, if error.is_some() { ERROR } else { STATUS }, 1.0);
        if let Some(error) = error {
            // a centred block of at most 900 UI pixels wide, between the
            // title and the bar
            let step = self.face.line_height / 100.0 * lay.status_px * 1.3;
            let block_w = (bw as f32 - 2.0 * lay.margin).min(900.0 * lay.scale);
            let x = (bw as f32 - block_w) / 2.0;
            let mut y = lay.error_baseline;
            for line in wrap(&self.face, error, lay.status_px, block_w) {
                draw_text_left(pixels, bw, bh, &self.face, &line, x, y, lay.status_px, ERROR, 1.0);
                y += step;
            }
        }
    }

    /// Progress currently drawn (0..1).
    pub fn shown(&self) -> f32 {
        self.shown
    }
}

/// The loading bar in the style of the reference: a white outline with the
/// white fill inside it, on the black ground. `progress` 0..1 fills it from
/// the left.
fn draw_bar(pixels: &mut [u32], bw: usize, bh: usize, bar: Rect, border: f32, gap: f32, progress: f32) {
    let inner = bar.inset(border);
    let fill = inner.inset(gap);
    let fill = Rect::new(fill.x, fill.y, fill.w * progress.clamp(0.0, 1.0), fill.h);
    let y0 = (bar.y.floor() as usize).saturating_sub(1);
    let y1 = ((bar.bottom().ceil() as usize) + 1).min(bh);
    let x0 = (bar.x.floor() as usize).saturating_sub(1);
    let x1 = ((bar.right().ceil() as usize) + 1).min(bw);
    for y in y0..y1 {
        for x in x0..x1 {
            let (px, py) = (x as f32 + 0.5, y as f32 + 0.5);
            let outside = rect_distance(px, py, bar);
            if outside >= 0.5 {
                continue;
            }
            let d_inner = rect_distance(px, py, inner);
            let d_fill = rect_distance(px, py, fill);
            // two disjoint white sets: the outline is inside the outer
            // rectangle but outside the inner one; the fill is inside both
            // the inner one and the fill rectangle (cut at the progress line)
            let ring = outside.max(-d_inner);
            let solid = outside.max(d_inner).max(d_fill);
            let cov = coverage(ring.min(solid));
            if cov <= 0.0 {
                continue;
            }
            let i = y * bw + x;
            pixels[i] = blend(pixels[i], WHITE, cov);
        }
    }
}

/// Signed distance to an axis-aligned rectangle (negative inside; at the
/// corners it follows the nearer edge, which is enough for anti-aliasing).
fn rect_distance(px: f32, py: f32, r: Rect) -> f32 {
    let (qx, qy) = ((px - r.center_x()).abs() - r.w / 2.0, (py - r.center_y()).abs() - r.h / 2.0);
    let (ox, oy) = (qx.max(0.0), qy.max(0.0));
    ox.max(oy) + qx.max(qy).min(0.0)
}

/// Anti-aliased coverage of a signed distance.
fn coverage(d: f32) -> f32 {
    (0.5 - d).clamp(0.0, 1.0)
}

/// `color` over `dst` with alpha `a` (both XRGB8888).
fn blend(dst: u32, color: [u8; 3], a: f32) -> u32 {
    let mut v = 0u32;
    for k in 0..3 {
        let d = ((dst >> (16 - 8 * k)) & 0xFF) as f32;
        v = (v << 8) | (d + (color[k] as f32 - d) * a).clamp(0.0, 255.0).round() as u32;
    }
    v
}

/// Centred text: `cx` is the middle of the line, `baseline` the baseline.
fn draw_text(pixels: &mut [u32], bw: usize, bh: usize, face: &FontFace, text: &str, cx: f32, baseline: f32, px: f32, color: [u8; 3], alpha: f32) {
    draw_text_left(pixels, bw, bh, face, text, cx - face.measure(text, px) / 2.0, baseline, px, color, alpha);
}

/// Left-aligned text: `x` is the pen position of the first glyph, `baseline`
/// the baseline.
fn draw_text_left(pixels: &mut [u32], bw: usize, bh: usize, face: &FontFace, text: &str, x: f32, baseline: f32, px: f32, color: [u8; 3], alpha: f32) {
    if text.is_empty() || alpha <= 0.0 {
        return;
    }
    let mut pen = x;
    for ch in text.chars() {
        let Some(g) = face.outline(ch, px) else { continue };
        let (gx, gy) = ((pen + g.offset_x as f32).round() as i32, (baseline + g.offset_y as f32).round() as i32);
        for yy in 0..g.height as i32 {
            let y = gy + yy;
            if y < 0 || y >= bh as i32 {
                continue;
            }
            for xx in 0..g.width as i32 {
                let x = gx + xx;
                if x < 0 || x >= bw as i32 {
                    continue;
                }
                let c = g.coverage[(yy * g.width as i32 + xx) as usize];
                if c == 0 {
                    continue;
                }
                let i = y as usize * bw + x as usize;
                pixels[i] = blend(pixels[i], color, c as f32 / 255.0 * alpha);
            }
        }
        pen += g.advance;
    }
}

/// Word-wrap `text` so every line measures at most `width` at `px`; words
/// longer than a line are cut. Line breaks of the input are kept.
fn wrap(face: &FontFace, text: &str, px: f32, width: f32) -> Vec<String> {
    let width = width.max(1.0);
    let mut lines = Vec::new();
    for para in text.split('\n') {
        let mut line = String::new();
        for word in para.split(' ').filter(|w| !w.is_empty()) {
            let mut rest = word;
            while face.measure(rest, px) > width {
                // longest prefix that fits
                let mut end = rest.len();
                while end > 0 && !(rest.is_char_boundary(end) && face.measure(&rest[..end], px) <= width) {
                    end -= 1;
                }
                if end == 0 {
                    break;
                }
                lines.push(rest[..end].to_string());
                rest = &rest[end..];
            }
            if line.is_empty() {
                line = rest.to_string();
            } else if face.measure(&format!("{line} {rest}"), px) <= width {
                line.push(' ');
                line.push_str(rest);
            } else {
                lines.push(std::mem::take(&mut line));
                line = rest.to_string();
            }
        }
        lines.push(line);
    }
    lines
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::Duration;

    fn face() -> FontFace {
        FontFace::load("splash", FONT.to_vec()).unwrap()
    }

    fn buffer(w: usize, h: usize) -> Vec<u32> {
        vec![0x123456; w * h]
    }

    #[test]
    fn layout_centres_everything() {
        let f = face();
        let l = layout(1280, 720, &f);
        assert_eq!(l.scale, 1.0);
        assert!((l.title.center_x() - 640.0).abs() < 0.5, "title centre {}", l.title.center_x());
        assert!((l.title.w - f.measure(TITLE, l.title_px)).abs() < 0.5);
        // the bar: wide and thin, near the bottom, clear of the title
        assert!((l.bar.center_x() - 640.0).abs() < 0.5);
        assert!((l.bar.w - 1280.0 * 0.56).abs() < 0.6, "bar width {}", l.bar.w);
        assert!(l.bar.h < 30.0 && l.bar.h >= 6.0, "thin bar {}", l.bar.h);
        assert!((l.bar.center_y() - 720.0 * 0.845).abs() < 0.6, "bar near the bottom");
        assert!(l.bar.y > l.title.bottom() + 100.0, "the bar sits well under the title");
        // the status line sits just above the bar, the errors between title and bar
        assert!(l.status_baseline < l.bar.y && l.bar.y - l.status_baseline < 30.0);
        assert!(l.error_baseline > l.title.bottom() && l.error_baseline < l.bar.y - 40.0);
        // smaller windows scale down, the bar never leaves the window
        let s = layout(640, 360, &f);
        assert_eq!(s.scale, 0.5);
        assert!(s.bar.x >= 0.0 && s.bar.right() <= 640.0);
        assert!(s.status_baseline < 360.0 && s.title_px < l.title_px);
        // the 0.5 floor keeps tiny windows readable
        let t = layout(100, 60, &f);
        assert_eq!(t.scale, 0.5);
        assert!(t.bar.w < 100.0 && t.bar_border >= 2.0 && t.bar.inset(t.bar_border).h > 0.0);
    }

    #[test]
    fn title_alphas_swap_smoothly() {
        // the long title: in, hold, out
        assert_eq!(title_alphas(0.0).0, 0.0, "starts invisible");
        let half = |v: f32| (v - 0.5).abs() < 1e-4;
        assert!(half(title_alphas(0.04).0), "half of the first fade");
        assert_eq!(title_alphas(0.20).0, 1.0, "held");
        assert!(half(title_alphas(0.46).0), "half of the fade out");
        assert!(title_alphas(0.499).0 < 0.01, "almost gone before the short one");
        assert_eq!(title_alphas(0.50).0, 0.0, "gone before the short one");
        // the short title follows
        assert_eq!(title_alphas(0.30).1, 0.0);
        assert!(half(title_alphas(0.54).1));
        assert_eq!(title_alphas(0.70).1, 1.0, "held");
        assert!(half(title_alphas(0.96).1), "fading out at the end");
        assert!(title_alphas(0.999).1 < 0.01, "almost gone before the wrap");
        assert_eq!(title_alphas(1.0).1, 0.0, "gone at the wrap");
        // the loop wraps and the two never show together
        assert_eq!(title_alphas(1.25), title_alphas(0.25), "periodic");
        for i in 0..100 {
            let (a, b) = title_alphas(i as f32 / 99.0);
            assert!((0.0..=1.0).contains(&a) && (0.0..=1.0).contains(&b));
            assert!(a < 1.0 || b < 0.01, "never both fully visible at {i}");
        }
    }

    #[test]
    fn draw_paints_screen() {
        let f = face();
        let l = layout(1280, 720, &f);
        let t0 = Instant::now();
        let mut s = Splash { face: f, started: t0, shown: 0.5, last: None };
        let mut buf = buffer(1280, 720);
        // t = 1 s: phase 0.42 of the cycle — the long title is fully shown
        s.draw_at(&mut buf, 1280, 720, 0.5, "Loading scripts 10/328", None, t0 + Duration::from_secs(1));
        assert!((s.shown() - 0.5).abs() < 0.01, "bar at the reported progress: {}", s.shown());
        let px = |x: usize, y: usize| buf[y * 1280 + x];
        // black background
        for (x, y) in [(0, 0), (1279, 0), (0, 719), (1279, 719), (20, 360)] {
            assert_eq!(px(x, y), 0, "background at {x},{y}");
        }
        // title pixels in the middle of the screen are white
        let title_row = (l.title.center_y() - 4.0) as usize;
        assert!((100..1000).any(|x| px(x, title_row) > 0xE0E0E0), "title drawn");
        // the bar: white outline, white fill on the left half, black elsewhere
        let bar_row = l.bar.center_y() as usize;
        let outline_left = px(l.bar.x as usize + l.bar_border as usize / 2, bar_row);
        assert!(outline_left > 0xE0E0E0, "white outline {outline_left:#x}");
        let fill = px(l.bar.x as usize + l.bar_border as usize + l.bar_gap as usize + 6, bar_row);
        assert!(fill > 0xE0E0E0, "white fill {fill:#x}");
        let empty = px(l.bar.right() as usize - l.bar_border as usize - l.bar_gap as usize - 6, bar_row);
        assert_eq!(empty, 0, "the right part of the bar is empty: {empty:#x}");
        let gap_pixel = px(l.bar.x as usize + l.bar_border as usize + l.bar_gap as usize / 2, bar_row);
        assert_eq!(gap_pixel, 0, "a gap between the outline and the fill: {gap_pixel:#x}");
        // nothing outside the bar
        assert_eq!(px(l.bar.x as usize - 1, bar_row), 0, "before the bar");
        assert_eq!(px(l.bar.right() as usize + 1, bar_row), 0, "after the bar");
        assert_eq!(px(l.bar.center_x() as usize, l.bar.y as usize - 1), 0, "above the bar");
        // status line just above the bar
        let status_row = l.status_baseline as usize - 4;
        assert!((300..980).any(|x| px(x, status_row) > 0x202020), "status line drawn");
    }

    #[test]
    fn title_swaps_between_the_two_names() {
        let f = face();
        let l = layout(1280, 720, &f);
        let t0 = Instant::now();
        let mut s = Splash { face: f, started: t0, shown: 0.0, last: None };
        let mut buf = buffer(1280, 720);
        // the extent of the bright pixels of the title row tells the two apart
        let extent = |buf: &Vec<u32>, row: usize| {
            let xs: Vec<usize> = (0..1280).filter(|x| buf[row * 1280 + x] > 0xB0B0B0).collect();
            (xs.first().copied(), xs.last().copied())
        };
        let row = (l.title.center_y() + 6.0) as usize;
        s.draw_at(&mut buf, 1280, 720, 0.0, "", None, t0 + Duration::from_secs(1));
        let (long_first, long_last) = extent(&buf, row);
        assert!(long_first.is_some(), "the long title is drawn at t = 1 s");
        let long_w = long_last.unwrap() - long_first.unwrap();
        s.draw_at(&mut buf, 1280, 720, 0.0, "", None, t0 + Duration::from_millis(1700));
        let (short_first, short_last) = extent(&buf, row);
        assert!(short_first.is_some(), "the short title is drawn at t = 1.7 s");
        let short_w = short_last.unwrap() - short_first.unwrap();
        assert!(short_w < long_w - 100, "the short title is much narrower: {long_w} vs {short_w}");
        let mid = |e: (Option<usize>, Option<usize>)| (e.0.unwrap() + e.1.unwrap()) / 2;
        // the glyph extent sits a little off the advance-based centre
        // (side bearings), a few pixels are fine
        assert!((mid((long_first, long_last)) as i32 - 640).abs() <= 4, "the long title is centred");
        assert!((mid((short_first, short_last)) as i32 - 640).abs() <= 4, "the short title is centred");
        // halfway through the swap neither is visible
        s.draw_at(&mut buf, 1280, 720, 0.0, "", None, t0 + Duration::from_millis(1200));
        assert!(extent(&buf, row).0.is_none(), "empty between the two names");
    }

    #[test]
    fn bar_glides_and_never_goes_back() {
        let f = face();
        let t0 = Instant::now();
        let mut s = Splash { face: f, started: t0, shown: 0.0, last: None };
        let mut buf = buffer(320, 180);
        s.draw_at(&mut buf, 320, 180, 1.0, "", None, t0);
        let mut previous = s.shown();
        assert_eq!(previous, 0.0, "the first frame does not jump");
        for i in 1..60 {
            s.draw_at(&mut buf, 320, 180, 1.0, "", None, t0 + Duration::from_millis(16 * i));
            assert!(s.shown() >= previous, "never goes back");
            previous = s.shown();
        }
        assert!((s.shown() - 1.0).abs() < 0.002, "reached the target: {}", s.shown());
        s.draw_at(&mut buf, 320, 180, 0.2, "", None, t0 + Duration::from_secs(2));
        assert_eq!(s.shown(), 0.2, "a lower target is followed at once");
    }

    #[test]
    fn error_is_wrapped_and_red() {
        let f = face();
        let l = layout(640, 360, &f);
        let mut s = Splash { face: f, started: Instant::now(), shown: 0.3, last: None };
        let mut buf = buffer(640, 360);
        let message = "toc not found: luascript/script.toc, check the assets directory; ".repeat(6);
        s.draw_at(&mut buf, 640, 360, 0.3, "x", Some(&message), Instant::now());
        // count the lines of red text between the title and the bar
        let (mut lines, mut last_row) = (0usize, None);
        for row in (l.error_baseline - l.status_px as f32) as usize..l.bar.y as usize {
            let reds = (0..640).filter(|x| ((buf[row * 640 + x] >> 16) & 0xFF) > 0xC0 && (buf[row * 640 + x] & 0xFF) < 0x90).count();
            if reds > 4 {
                if last_row != Some(row - 1) {
                    lines += 1;
                }
                last_row = Some(row);
            }
        }
        assert!(lines >= 3, "red error text wrapped over several lines: {lines}");
        assert!(last_row.unwrap() < l.bar.y as usize, "the message ends above the bar");
        // the block is centred: at most 900 UI pixels wide (450 at scale 0.5)
        let block_x = ((640.0 - (640.0 - 2.0 * l.margin).min(900.0 * l.scale)) / 2.0) as usize;
        let rows = (l.error_baseline - l.status_px as f32) as usize..(l.error_baseline + 2.0) as usize;
        let red_at = |x: usize| rows.clone().any(|row| ((buf[row * 640 + x] >> 16) & 0xFF) > 0x40 && (buf[row * 640 + x] & 0xFF) < 0x60);
        assert!((block_x..block_x + 6).any(red_at), "the lines start at the block edge {block_x}");
        assert!(l.margin as usize + 10 < block_x, "the block is not at the margin");
        assert_eq!(wrap(&face(), "aaa bbb ccc ddd", 20.0, 120.0).len(), 2, "wrapped onto two lines");
    }

    #[test]
    fn buffer_too_small_is_ignored() {
        let f = face();
        let mut s = Splash { face: f, started: Instant::now(), shown: 0.0, last: None };
        let mut buf = buffer(10, 10);
        s.draw_at(&mut buf, 1280, 720, 0.5, "", None, Instant::now());
        assert!(buf.iter().all(|p| *p == 0), "only cleared");
    }

    #[test]
    fn distances_and_wrap_edge_cases() {
        let r = Rect::new(10.0, 10.0, 100.0, 8.0);
        assert!(rect_distance(60.0, 14.0, r) < -3.0, "centre is well inside");
        assert_eq!(rect_distance(10.0, 14.0, r), 0.0, "on the left edge");
        assert_eq!(rect_distance(60.0, 10.0, r), 0.0, "on the top edge");
        assert!(rect_distance(9.0, 14.0, r) > 0.0, "outside");
        assert!(rect_distance(60.0, 9.0, r) > 0.0, "above");
        assert!((rect_distance(112.0, 9.0, r) - 2.0).abs() < 1e-6, "corner: the nearer axis wins");
        assert!(rect_distance(112.0, 20.0, r) == 2.0, "corner from the side");
        let inner = r.inset(3.0);
        assert_eq!(inner, Rect::new(13.0, 13.0, 94.0, 2.0));
        assert_eq!(r.inset(100.0).w, 0.0, "inset never goes negative");
        assert!((coverage(-0.5) - 1.0).abs() < 1e-6 && coverage(0.5) == 0.0 && (coverage(0.0) - 0.5).abs() < 1e-6);
        let f = face();
        assert_eq!(wrap(&f, "", 20.0, 100.0), vec![String::new()]);
        assert_eq!(wrap(&f, "one", 20.0, 1000.0), vec!["one".to_string()]);
        assert_eq!(wrap(&f, "a\nb", 20.0, 1000.0), vec!["a".to_string(), "b".to_string()]);
        let long = "abcdefghij".repeat(20);
        let lines = wrap(&f, &long, 20.0, 200.0);
        assert!(lines.len() > 1 && lines.iter().all(|l| f.measure(l, 20.0) <= 200.0 + 0.01), "oversized word cut: {:?}", lines.len());
        assert_eq!(blend(0x000000, [255, 255, 255], 0.5), 0x808080);
        assert_eq!(blend(0x102030, [0, 0, 0], 0.5), 0x081018);
        assert_eq!(Rect::centered(10.0, 10.0, 4.0, 6.0), Rect::new(8.0, 7.0, 4.0, 6.0));
        assert_eq!(Rect::new(1.0, 2.0, 3.0, 4.0).right(), 4.0);
        assert_eq!(Rect::new(1.0, 2.0, 3.0, 4.0).bottom(), 6.0);
        assert_eq!(title_center(100.0), 42.0);
        assert_eq!(TITLE, "Mini World for Rust");
        assert!(TITLE_SHORT.starts_with("Mini World") && TITLE.starts_with(TITLE_SHORT));
        assert!((0.0..1.0).contains(&FADE_FRAC) && CYCLE > 1.0);
    }
}
