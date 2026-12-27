//! TTF rendering (`Ogre::RFontBase` / `Ogre::FontGlyphMapFreeType` /
//! `Ogre::FontCacheTexture`).
//!
//! Fonts are rasterised with `ab_glyph` into coverage bitmaps which are
//! cached per (font, character, pixel size). No shaping is done: text is
//! laid out glyph by glyph, which is what the original did for CJK/Latin.

use std::collections::HashMap;
use std::sync::Arc;

use ab_glyph::{Font, FontArc, PxScale, ScaleFont};
use parking_lot::Mutex as PMutex;

/// A rasterised glyph: 8-bit coverage, top-left bearing relative to the pen.
#[derive(Clone, Debug)]
pub struct GlyphBitmap {
    pub width: u32,
    pub height: u32,
    pub offset_x: i32,
    pub offset_y: i32,
    pub advance: f32,
    pub coverage: Vec<u8>,
}

pub type FontId = usize;

/// Loaded font face.
pub struct FontFace {
    pub name: String,
    font: FontArc,
    /// Units-per-em based ascent/descent for vertical metrics.
    pub ascent: f32,
    pub descent: f32,
    pub line_height: f32,
}

impl FontFace {
    pub fn load(name: &str, data: Vec<u8>) -> Result<FontFace, String> {
        let font = FontArc::try_from_vec(data).map_err(|e| format!("font '{}': {:?}", name, e))?;
        let scaled = font.as_scaled(Self::scale_of(&font, 100.0));
        let ascent = scaled.ascent();
        let descent = scaled.descent();
        Ok(FontFace { name: name.to_string(), font, ascent, descent, line_height: ascent - descent })
    }

    /// ab_glyph scale: font height in pixels (it divides by units-per-em itself).
    fn scale_of(_font: &FontArc, px: f32) -> PxScale {
        PxScale::from(px.max(1.0))
    }

    /// Horizontal advance of a character at `px` size.
    pub fn advance(&self, ch: char, px: f32) -> f32 {
        let scaled = self.font.as_scaled(Self::scale_of(&self.font, px));
        scaled.h_advance(scaled.glyph_id(ch))
    }

    /// Rasterise a glyph at `px` size.
    pub fn outline(&self, ch: char, px: f32) -> Option<GlyphBitmap> {
        let scaled = self.font.as_scaled(Self::scale_of(&self.font, px));
        let gid = scaled.glyph_id(ch);
        let advance = scaled.h_advance(gid);
        if ch == ' ' || ch == '\u{3000}' {
            return Some(GlyphBitmap { width: 0, height: 0, offset_x: 0, offset_y: 0, advance, coverage: Vec::new() });
        }
        let glyph = scaled.outline_glyph(gid.with_scale(scaled.scale()))?;
        let bounds = glyph.px_bounds();
        let (w, h) = ((bounds.max.x - bounds.min.x).ceil().max(0.0) as u32, (bounds.max.y - bounds.min.y).ceil().max(0.0) as u32);
        let mut coverage = vec![0u8; (w * h) as usize];
        glyph.draw(|x, y, c| {
            if x < w && y < h {
                coverage[(y * w + x) as usize] = (c * 255.0 + 0.5) as u8;
            }
        });
        Some(GlyphBitmap { width: w, height: h, offset_x: bounds.min.x.floor() as i32, offset_y: bounds.min.y.floor() as i32, advance, coverage })
    }

    /// Kerning-less width of a string at `px` size.
    pub fn measure(&self, text: &str, px: f32) -> f32 {
        let scaled = self.font.as_scaled(Self::scale_of(&self.font, px));
        text.chars().map(|c| scaled.h_advance(scaled.glyph_id(c))).sum()
    }
}

/// Manager holding fonts and a glyph bitmap cache.
pub struct FontManager {
    faces: Vec<Option<Arc<FontFace>>>,
    by_name: HashMap<String, FontId>,
    free: Vec<FontId>,
    cache: PMutex<HashMap<(FontId, char, u32), Arc<GlyphBitmap>>>,
    pub cache_cap: usize,
}

impl Default for FontManager {
    fn default() -> Self {
        FontManager::new()
    }
}

impl FontManager {
    pub fn new() -> Self {
        FontManager { faces: Vec::new(), by_name: HashMap::new(), free: Vec::new(), cache: PMutex::new(HashMap::new()), cache_cap: 8192 }
    }

    pub fn load(&mut self, name: &str, data: Vec<u8>) -> Result<FontId, String> {
        if let Some(&id) = self.by_name.get(name) {
            if self.faces[id as usize].is_some() {
                return Ok(id);
            }
        }
        let face = FontFace::load(name, data)?;
        let arc = Arc::new(face);
        let id = if let Some(id) = self.free.pop() {
            self.faces[id as usize] = Some(arc);
            id
        } else {
            let id = self.faces.len();
            self.faces.push(Some(arc));
            id
        };
        self.by_name.insert(name.to_string(), id);
        self.cache.lock().clear();
        Ok(id)
    }

    pub fn unload(&mut self, id: FontId) {
        if let Some(slot) = self.faces.get_mut(id) {
            if slot.take().is_some() {
                self.free.push(id);
                self.cache.lock().clear();
            }
        }
    }

    pub fn face(&self, id: FontId) -> Option<&Arc<FontFace>> {
        self.faces.get(id).and_then(|f| f.as_ref())
    }

    pub fn font_count(&self) -> usize {
        self.faces.iter().filter(|f| f.is_some()).count()
    }

    /// Cached glyph bitmap for (font, char, size).
    pub fn glyph(&self, id: FontId, ch: char, px: u32) -> Option<Arc<GlyphBitmap>> {
        if let Some(face) = self.face(id) {
            let key = (id, ch, px);
            if let Some(g) = self.cache.lock().get(&key) {
                return Some(g.clone());
            }
            let g = face.outline(ch, px as f32)?;
            let arc = Arc::new(g);
            let mut cache = self.cache.lock();
            if cache.len() >= self.cache_cap {
                cache.clear();
            }
            cache.insert(key, arc.clone());
            Some(arc)
        } else {
            None
        }
    }

    /// Text width in pixels (sum of advances).
    pub fn measure(&self, id: FontId, text: &str, px: u32) -> f32 {
        self.face(id).map(|f| f.measure(text, px as f32)).unwrap_or(0.0)
    }

    /// Where the next line starts (`GetTextExtentHeight`).
    pub fn line_height(&self, id: FontId, px: u32) -> f32 {
        self.face(id).map(|f| f.line_height / 100.0 * px as f32).unwrap_or(px as f32)
    }

    /// Baseline distance from the top of the em box (glyph bitmaps are
    /// positioned relative to the baseline).
    pub fn ascent(&self, id: FontId, px: u32) -> f32 {
        self.face(id).map(|f| f.ascent / 100.0 * px as f32).unwrap_or(px as f32)
    }

    pub fn cache_len(&self) -> usize {
        self.cache.lock().len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Two tests need a real TTF; ship none, so they skip gracefully when the
    /// game's fonts are not available (they run in the repo with assets/).
    fn game_font(name: &str) -> Option<Vec<u8>> {
        std::fs::read(format!("assets/ui/fonts/{}", name)).ok()
    }

    #[test]
    fn load_and_outline() {
        let Some(data) = game_font("heiti.ttf").or_else(|| game_font("arial.ttf")) else { return };
        let mut fm = FontManager::new();
        let id = fm.load("heiti.ttf", data).unwrap();
        assert!(fm.measure(id, "迷你世界", 24) > 10.0, "CJK width {}", fm.measure(id, "迷你世界", 24));
        assert!(fm.measure(id, "Hello", 24) > 0.0, "Latin width {}", fm.measure(id, "Hello", 24));
        let g = fm.glyph(id, '迷', 24).unwrap();
        assert!(g.width > 0 && g.height > 0 && g.coverage.iter().any(|c| *c > 0), "glyph {:?}", (g.width, g.height));
        let same = fm.glyph(id, '迷', 24).unwrap();
        assert_eq!(g.width, same.width);
        let latin = fm.glyph(id, 'A', 24).unwrap();
        let _ = latin;
        assert!(fm.line_height(id, 24) > 10.0);
        assert_eq!(fm.font_count(), 1);
    }

    #[test]
    fn missing_glyphs_are_handled() {
        let Some(data) = game_font("heiti.ttf").or_else(|| game_font("arial.ttf")) else { return };
        let mut fm = FontManager::new();
        let id = fm.load("f", data).unwrap();
        let space = fm.glyph(id, ' ', 12).unwrap();
        assert_eq!(space.width, 0);
        assert!(fm.measure(id, "ab", 12) > 0.0);
        assert!(fm.load("broken", vec![1, 2, 3]).is_err());
    }
}
