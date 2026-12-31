//! Startup screen of the desktop host: a black window with the centred title
//! "Mini World for Rust" and a progress bar underneath. The window thread
//! draws it while the engine boots on its own thread ([`super::desktop`]), so
//! the game shows something within its first frames instead of a blank
//! window that does not answer the compositor.
//!
//! The font is a small subset of DejaVu Sans Bold embedded in the executable
//! (`splash_font.ttf`, Bitstream Vera licence in `splash_font_license.txt`),
//! so the screen does not depend on the game assets that are being loaded.
//! Everything is drawn straight into the softbuffer (`XRGB8888`).

use std::time::{Duration, Instant};

use crate::ogre::render::font::FontFace;

/// The title in the middle of the screen.
pub const TITLE: &str = "Mini World for Rust";
/// Text shown until the engine reports its first boot step.
pub const STARTING: &str = "Starting engine…";
const FONT: &[u8] = include_bytes!("splash_font.ttf");

const WHITE: [u8; 3] = [0xFF, 0xFF, 0xFF];
/// Track of the bar and the two ends of its fill gradient.
const TRACK: [u8; 3] = [0x2A, 0x2A, 0x2A];
const FILL_FROM: [u8; 3] = [0x26, 0x7F, 0xE0];
const FILL_TO: [u8; 3] = [0x40, 0xD9, 0xFF];
const STATUS: [u8; 3] = [0xB8, 0xB8, 0xB8];
const ERROR: [u8; 3] = [0xFF, 0x6B, 0x6B];

/// Title fade-in time.
const FADE: Duration = Duration::from_millis(400);
/// Time constant of the glide of the bar towards the reported progress.
const GLIDE: f32 = 0.12;
/// One sweep of the light band along the bar.
const SWEEP: Duration = Duration::from_millis(1600);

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
}

/// Where the parts of the screen go for a window of `w`×`h` pixels.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Layout {
    /// UI scale: 1 at 1280×720, following the smaller window edge.
    pub scale: f32,
    /// Title box (text extent, ascent to descent).
    pub title: Rect,
    pub title_px: f32,
    /// Progress bar track.
    pub bar: Rect,
    pub status_px: f32,
    /// Baseline of the status line under the bar.
    pub status_baseline: f32,
    /// Baseline of the first error line (under the status line).
    pub error_baseline: f32,
    /// Left margin of wrapped error messages.
    pub margin: f32,
}

/// Vertical centre of the title (a little above the middle; the bar and
/// the status line sit under it).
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
    let bar_w = (w * 0.45).min(480.0 * scale);
    let bar_h = (8.0 * scale).round().max(3.0);
    let bar = Rect::centered(w / 2.0, title.bottom() + bar_h / 2.0 + 28.0 * scale, bar_w, bar_h);
    let status_px = (14.0 * scale).round().max(9.0);
    let status_ascent = face.ascent / 100.0 * status_px;
    let status_baseline = bar.bottom() + 10.0 * scale + status_ascent;
    let error_baseline = status_baseline + face.line_height / 100.0 * status_px * 1.3;
    let margin = 16.0 * scale;
    Layout { scale, title, title_px, bar, status_px, status_baseline, error_baseline, margin }
}

/// The splash screen: draws itself and animates the bar over time.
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
        // the title fades in while rising a few pixels
        let fade = (t / FADE.as_secs_f32()).min(1.0);
        let rise = (1.0 - fade) * 6.0 * lay.scale;
        let baseline = lay.title.center_y() + (self.face.ascent + self.face.descent) / 100.0 * lay.title_px / 2.0 + rise;
        draw_text(pixels, bw, bh, &self.face, TITLE, lay.title.center_x(), baseline, lay.title_px, WHITE, fade);
        draw_bar(pixels, bw, bh, lay.bar, self.shown, t);
        let status = if error.is_some() {
            "Startup failed — close the window to exit.".to_string()
        } else if progress <= 0.0 {
            STARTING.to_string()
        } else {
            format!("{:>3.0}%  {}", (self.shown * 100.0).round(), label)
        };
        draw_text(pixels, bw, bh, &self.face, &status, bw as f32 / 2.0, lay.status_baseline, lay.status_px, if error.is_some() { ERROR } else { STATUS }, 1.0);
        if let Some(error) = error {
            // a block of at most 900 UI pixels wide, centred under the status line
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

/// Track, gradient fill and the sweeping light band.
fn draw_bar(pixels: &mut [u32], bw: usize, bh: usize, bar: Rect, progress: f32, t: f32) {
    let radius = bar.h / 2.0;
    let fill_x = bar.x + bar.w * progress.clamp(0.0, 1.0);
    // the band travels across the bar every SWEEP
    let phase = (t / SWEEP.as_secs_f32()).fract();
    let band_w = 40.0 * (bar.h / 8.0).max(0.5);
    let band_x = bar.x - band_w + phase * (bar.w + 2.0 * band_w);
    let y0 = (bar.y.floor() as usize).saturating_sub(1);
    let y1 = ((bar.bottom().ceil() as usize) + 1).min(bh);
    let x0 = (bar.x.floor() as usize).saturating_sub(1);
    let x1 = ((bar.right().ceil() as usize) + 1).min(bw);
    for y in y0..y1 {
        for x in x0..x1 {
            let (px, py) = (x as f32 + 0.5, y as f32 + 0.5);
            let d = round_rect_distance(px, py, bar, radius);
            let track = coverage(d);
            if track <= 0.0 {
                continue;
            }
            // the fill is the track cut at the progress line
            let fill = coverage(d.max(px - fill_x));
            let k = ((px - bar.x) / bar.w).clamp(0.0, 1.0);
            let band = (1.0 - ((px - band_x) / band_w).abs()).clamp(0.0, 1.0);
            let shine = band * band * 0.45;
            let i = y * bw + x;
            pixels[i] = pack(
                (0..3).map(|c| {
                    let grad = FILL_FROM[c] as f32 + (FILL_TO[c] - FILL_FROM[c]) as f32 * k;
                    let base = TRACK[c] as f32 + (grad - TRACK[c] as f32) * fill;
                    base + (255.0 - base) * shine
                }),
                track,
            );
        }
    }
}

/// Signed distance to a rounded rectangle (negative inside).
fn round_rect_distance(px: f32, py: f32, r: Rect, radius: f32) -> f32 {
    let (qx, qy) = ((px - r.center_x()).abs() - (r.w / 2.0 - radius), (py - r.center_y()).abs() - (r.h / 2.0 - radius));
    let (ox, oy) = (qx.max(0.0), qy.max(0.0));
    (ox * ox + oy * oy).sqrt() + qx.max(qy).min(0.0) - radius
}

/// Anti-aliased coverage of a signed distance.
fn coverage(d: f32) -> f32 {
    (0.5 - d).clamp(0.0, 1.0)
}

/// XRGB8888 of a colour drawn with `alpha` over black.
fn pack(rgb: impl Iterator<Item = f32>, alpha: f32) -> u32 {
    let mut v = 0u32;
    for c in rgb.take(3) {
        v = (v << 8) | (c.clamp(0.0, 255.0) * alpha).round() as u32;
    }
    v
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
        assert!(l.bar.y >= l.title.bottom(), "bar under the title");
        assert!((l.bar.center_x() - 640.0).abs() < 0.5 && (l.bar.w - 480.0).abs() < 0.5);
        assert!(l.status_baseline > l.bar.bottom() && l.error_baseline > l.status_baseline);
        // smaller windows scale down, the bar never leaves the window
        let s = layout(640, 360, &f);
        assert_eq!(s.scale, 0.5);
        assert!(s.bar.x >= 0.0 && s.bar.right() <= 640.0);
        assert!(s.status_baseline < 360.0 && s.title_px < l.title_px);
        // the 0.5 floor keeps tiny windows readable
        let t = layout(100, 60, &f);
        assert_eq!(t.scale, 0.5);
        assert!(t.bar.w < 100.0);
    }

    #[test]
    fn draw_paints_screen() {
        let f = face();
        let l = layout(1280, 720, &f);
        let t0 = Instant::now();
        let mut s = Splash { face: f, started: t0, shown: 0.5, last: None };
        let mut buf = buffer(1280, 720);
        s.draw_at(&mut buf, 1280, 720, 0.5, "Loading scripts 10/328", None, t0 + Duration::from_secs(2));
        assert!((s.shown() - 0.5).abs() < 0.01, "bar at the reported progress: {}", s.shown());
        let px = |x: usize, y: usize| buf[y * 1280 + x];
        // black background
        for (x, y) in [(0, 0), (1279, 0), (0, 719), (1279, 719), (20, 360)] {
            assert_eq!(px(x, y), 0, "background at {x},{y}");
        }
        // title pixels above the bar are white
        let title_row = (l.title.center_y() - 4.0) as usize;
        assert!((100..1000).any(|x| px(x, title_row) > 0xE0E0E0), "title drawn");
        // the left half of the bar is filled (blue), the right end is the track
        let bar_row = l.bar.center_y() as usize;
        let left = px(l.bar.x as usize + 8, bar_row);
        let right = px(l.bar.right() as usize - 8, bar_row);
        let (r, g, b) = ((left >> 16) & 0xFF, (left >> 8) & 0xFF, left & 0xFF);
        assert!(b > 0xC0 && r < 0x60 && g > 0x70, "fill {left:#x}");
        assert_eq!((right >> 16) & 0xFF, right & 0xFF, "track is gray: {right:#x}");
        assert!(right > 0x101010 && right < 0x505050, "track tone {right:#x}");
        // nothing is drawn outside the bar
        assert_eq!(px(l.bar.x as usize - 1, bar_row), 0, "before the bar");
        assert_eq!(px(l.bar.right() as usize, bar_row), 0, "after the bar");
        assert_eq!(px(l.bar.center_x() as usize, l.bar.y as usize - 1), 0, "above the bar");
        // status line under the bar
        let status_row = l.status_baseline as usize - 4;
        assert!((300..980).any(|x| px(x, status_row) > 0x202020), "status line drawn");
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
        // count the lines of red text under the status line
        let (mut lines, mut last_row) = (0usize, None);
        for row in (l.error_baseline - l.status_px as f32) as usize..360 {
            let reds = (0..640).filter(|x| ((buf[row * 640 + x] >> 16) & 0xFF) > 0xC0 && (buf[row * 640 + x] & 0xFF) < 0x90).count();
            if reds > 4 {
                if last_row != Some(row - 1) {
                    lines += 1;
                }
                last_row = Some(row);
            }
        }
        assert!(lines >= 3, "red error text wrapped over several lines: {lines}");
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
        assert!(round_rect_distance(60.0, 14.0, r, 4.0) < -3.0, "centre is well inside");
        assert!(round_rect_distance(10.5, 14.0, r, 4.0) < 0.0, "left cap");
        assert_eq!(round_rect_distance(10.0, 14.0, r, 4.0), 0.0, "on the cap edge");
        assert!(round_rect_distance(9.0, 14.0, r, 4.0) > 0.0, "outside");
        assert!(round_rect_distance(12.0, 9.0, r, 4.0) > 0.0, "corner outside the cap");
        assert!((coverage(-0.5) - 1.0).abs() < 1e-6 && coverage(0.5) == 0.0 && (coverage(0.0) - 0.5).abs() < 1e-6);
        let f = face();
        assert_eq!(wrap(&f, "", 20.0, 100.0), vec![String::new()]);
        assert_eq!(wrap(&f, "one", 20.0, 1000.0), vec!["one".to_string()]);
        assert_eq!(wrap(&f, "a\nb", 20.0, 1000.0), vec!["a".to_string(), "b".to_string()]);
        let long = "abcdefghij".repeat(20);
        let lines = wrap(&f, &long, 20.0, 200.0);
        assert!(lines.len() > 1 && lines.iter().all(|l| f.measure(l, 20.0) <= 200.0 + 0.01), "oversized word cut: {:?}", lines.len());
        assert_eq!(pack([255.0, 128.0, 0.0].into_iter(), 1.0), 0xFF8000);
        assert_eq!(pack([255.0, 128.0, 0.0].into_iter(), 0.0), 0x000000, "alpha over black");
        assert_eq!(pack([255.0, 128.0, 0.0, 9.0].into_iter(), 0.5), 0x804000, "three channels only");
        assert_eq!(blend(0x000000, [255, 255, 255], 0.5), 0x808080);
        assert_eq!(blend(0x102030, [0, 0, 0], 0.5), 0x081018);
        assert_eq!(Rect::centered(10.0, 10.0, 4.0, 6.0), Rect::new(8.0, 7.0, 4.0, 6.0));
        assert_eq!(Rect::new(1.0, 2.0, 3.0, 4.0).right(), 4.0);
        assert_eq!(Rect::new(1.0, 2.0, 3.0, 4.0).bottom(), 6.0);
        assert_eq!(title_center(100.0), 42.0);
    }
}
