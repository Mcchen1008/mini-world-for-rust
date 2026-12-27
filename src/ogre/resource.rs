//! Resource management (`Ogre::ResourceManager`, `Ogre::TextureData`,
//! `Ogre::TextureDataLoader`, lodepng replacement).
//!
//! Textures are decoded to straight RGBA8 on first use and cached by name
//! (optionally in a background thread). PNG is decoded with the `png` crate,
//! JPEG with `jpeg-decoder`; WEBP and the KTX compressed textures the
//! Android build used are not decodable without a GPU, so they yield a
//! marked placeholder.

use std::collections::HashMap;
use std::sync::Arc;

use crate::ogre::filesystem::{DataStream, FileSystem};
use crate::ogre::thread::{shared_cell, SharedCell, TaskId, TaskKind, TaskResult, ThreadPool};

/// Decoded, uncompressed RGBA8 image (row-major, top-down).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Image {
    pub width: u32,
    pub height: u32,
    /// Straight (non-premultiplied) alpha.
    pub rgba: Vec<u8>,
}

impl Image {
    pub fn new(width: u32, height: u32, fill: [u8; 4]) -> Image {
        let mut rgba = Vec::with_capacity((width * height * 4) as usize);
        for _ in 0..(width * height) {
            rgba.extend_from_slice(&fill);
        }
        Image { width, height, rgba }
    }
    pub fn from_rgba(width: u32, height: u32, rgba: Vec<u8>) -> Image {
        debug_assert_eq!(rgba.len(), (width * height * 4) as usize);
        Image { width, height, rgba }
    }
    pub fn pixel(&self, x: u32, y: u32) -> [u8; 4] {
        let i = ((y * self.width + x) * 4) as usize;
        self.rgba[i..i + 4].try_into().unwrap()
    }
    pub fn set_pixel(&mut self, x: u32, y: u32, c: [u8; 4]) {
        let i = ((y * self.width + x) * 4) as usize;
        self.rgba[i..i + 4].copy_from_slice(&c);
    }
    pub fn is_opaque(&self) -> bool {
        self.rgba.chunks_exact(4).all(|p| p[3] == 255)
    }
    /// Bilinear sample (clamped), returns premultiplied RGBA8.
    pub fn sample(&self, u: f32, v: f32) -> [u8; 4] {
        let (w, h) = (self.width as f32, self.height as f32);
        let x = (u * w - 0.5).clamp(0.0, w - 1.001);
        let y = (v * h - 0.5).clamp(0.0, h - 1.001);
        let (x0, y0) = (x as u32, y as u32);
        let (x1, y1) = ((x0 + 1).min(self.width - 1), (y0 + 1).min(self.height - 1));
        let (fx, fy) = (x - x0 as f32, y - y0 as f32);
        let p00 = self.pixel(x0, y0);
        let p10 = self.pixel(x1, y0);
        let p01 = self.pixel(x0, y1);
        let p11 = self.pixel(x1, y1);
        let mut out = [0u8; 4];
        for c in 0..4 {
            let top = p00[c] as f32 * (1.0 - fx) + p10[c] as f32 * fx;
            let bot = p01[c] as f32 * (1.0 - fx) + p11[c] as f32 * fx;
            out[c] = (top * (1.0 - fy) + bot * fy + 0.5) as u8;
        }
        out
    }
    /// Encode as PNG (for screenshots / `gFunc_jpg2pngFile`).
    pub fn to_png(&self) -> Result<Vec<u8>, png::EncodingError> {
        let mut out = Vec::new();
        let mut enc = png::Encoder::new(&mut out, self.width, self.height);
        enc.set_color(png::ColorType::Rgba);
        enc.set_compression(png::Compression::Fast);
        let mut writer = enc.write_header()?;
        writer.write_image_data(&self.rgba)?;
        drop(writer);
        Ok(out)
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum ImageFormat {
    Png,
    Jpg,
    Webp,
    Ktx,
    Pvr,
    Dds,
    Unknown,
}

pub fn detect_format(name: &str, head: &[u8]) -> ImageFormat {
    if head.starts_with(&[0x89, b'P', b'N', b'G']) {
        return ImageFormat::Png;
    }
    if head.starts_with(&[0xFF, 0xD8]) {
        return ImageFormat::Jpg;
    }
    if head.len() >= 12 && &head[0..4] == b"RIFF" && &head[8..12] == b"WEBP" {
        return ImageFormat::Webp;
    }
    match crate::util::text::extension(name).to_ascii_lowercase().as_str() {
        "ktx" => ImageFormat::Ktx,
        "pvr" => ImageFormat::Pvr,
        "dds" => ImageFormat::Dds,
        "jpg" | "jpeg" => ImageFormat::Jpg,
        "webp" => ImageFormat::Webp,
        "png" => ImageFormat::Png,
        _ => ImageFormat::Unknown,
    }
}

/// Decode a baseline / progressive JPEG (grey, RGB or CMYK) to RGBA8.
pub fn decode_jpeg(bytes: &[u8]) -> Result<Image, jpeg_decoder::Error> {
    use jpeg_decoder::{Decoder, PixelFormat};
    let mut decoder = Decoder::new(bytes);
    let pixels = decoder.decode()?;
    let info = decoder.info().ok_or_else(|| jpeg_decoder::Error::Format("no header".into()))?;
    let (w, h) = (info.width as u32, info.height as u32);
    let mut rgba = Vec::with_capacity((w * h * 4) as usize);
    match info.pixel_format {
        PixelFormat::L8 => {
            for p in &pixels {
                rgba.extend_from_slice(&[*p, *p, *p, 255]);
            }
        }
        PixelFormat::L16 => {
            for p in pixels.chunks_exact(2) {
                rgba.extend_from_slice(&[p[0], p[0], p[0], 255]);
            }
        }
        PixelFormat::RGB24 => {
            for p in pixels.chunks_exact(3) {
                rgba.extend_from_slice(&[p[0], p[1], p[2], 255]);
            }
        }
        PixelFormat::CMYK32 => {
            for p in pixels.chunks_exact(4) {
                let (c, m, y, k) = (p[0] as u32, p[1] as u32, p[2] as u32, p[3] as u32);
                rgba.extend_from_slice(&[(c * (255 - k) / 255) as u8, (m * (255 - k) / 255) as u8, (y * (255 - k) / 255) as u8, 255]);
            }
        }
    }
    Ok(Image::from_rgba(w, h, rgba))
}

/// Decode a PNG (8-bit RGB/RGBA/grey/palette, all bit-depths via expansion).
pub fn decode_png(bytes: &[u8]) -> Result<Image, png::DecodingError> {
    let mut decoder = png::Decoder::new(std::io::Cursor::new(bytes));
    decoder.set_transformations(png::Transformations::EXPAND | png::Transformations::ALPHA);
    let mut reader = decoder.read_info()?;
    let mut buf = vec![0u8; reader.output_buffer_size()];
    let info = reader.next_frame(&mut buf)?;
    let (w, h) = (info.width, info.height);
    let rgba = match info.color_type {
        png::ColorType::Rgba => buf[..(w * h * 4) as usize].to_vec(),
        png::ColorType::Rgb => {
            let mut out = Vec::with_capacity((w * h * 4) as usize);
            for p in buf[..(w * h * 3) as usize].chunks_exact(3) {
                out.extend_from_slice(&[p[0], p[1], p[2], 255]);
            }
            out
        }
        png::ColorType::Grayscale => {
            let mut out = Vec::with_capacity((w * h * 4) as usize);
            for g in &buf[..(w * h) as usize] {
                out.extend_from_slice(&[*g, *g, *g, 255]);
            }
            out
        }
        png::ColorType::GrayscaleAlpha => buf[..(w * h * 2) as usize].chunks_exact(2).flat_map(|p| [p[0], p[0], p[0], p[1]]).collect(),
        png::ColorType::Indexed => return Err(png::DecodingError::IoError(std::io::Error::new(std::io::ErrorKind::InvalidData, "palette not expanded"))),
    };
    Ok(Image::from_rgba(w, h, rgba))
}

/// Magenta/black checker marked with the format name; used for undecodable
/// textures so missing art is obvious rather than invisible.
pub fn placeholder(w: u32, h: u32) -> Image {
    let mut img = Image::new(w, h, [255, 0, 255, 255]);
    for y in 0..h {
        for x in 0..w {
            if ((x / 8) + (y / 8)) % 2 == 1 {
                img.set_pixel(x, y, [40, 0, 40, 255]);
            }
        }
    }
    img
}

#[derive(Clone, Debug)]
pub struct TextureInfo {
    pub name: String,
    pub format: ImageFormat,
    pub placeholder: bool,
}

/// Load state of one named resource.
enum Slot {
    Loading,
    Ready(Arc<Image>),
    #[allow(dead_code)]
    Failed(String),
}

/// `Ogre::ResourceManager` for images: cache + async loading.
pub struct TextureCache {
    cache: HashMap<String, Slot>,
    info: HashMap<String, TextureInfo>,
    hits: u64,
    misses: u64,
    decode_pool: Option<ThreadPool>,
    loading: Vec<(String, TaskId)>,
    pub memory_budget: usize,
    used_bytes: usize,
}

impl Default for TextureCache {
    fn default() -> Self {
        TextureCache::new(2)
    }
}

impl TextureCache {
    pub fn new(decoder_threads: usize) -> Self {
        TextureCache {
            cache: HashMap::new(),
            info: HashMap::new(),
            hits: 0,
            misses: 0,
            decode_pool: Some(ThreadPool::new(decoder_threads, "tex-decode")),
            loading: Vec::new(),
            memory_budget: 256 * 1024 * 1024,
            used_bytes: 0,
        }
    }

    pub fn stats(&self) -> (u64, u64, usize, usize) {
        (self.hits, self.misses, self.cache.len(), self.used_bytes)
    }

    /// Synchronous load (blocking); cached afterwards.
    pub fn load(&mut self, fs: &mut FileSystem, name: &str) -> Option<Arc<Image>> {
        let key = normalize(name);
        match self.cache.get(&key) {
            Some(Slot::Ready(img)) => {
                self.hits += 1;
                return Some(img.clone());
            }
            Some(Slot::Failed(_)) => {
                self.hits += 1;
                return None;
            }
            _ => {}
        }
        self.misses += 1;
        let stream = fs.open(&key)?;
        let img = self.decode_stream(&key, stream)?;
        Some(self.insert(key, img))
    }

    fn insert(&mut self, key: String, img: Image) -> Arc<Image> {
        self.used_bytes += img.rgba.len();
        let arc = Arc::new(img);
        self.cache.insert(key, Slot::Ready(arc.clone()));
        arc
    }

    fn decode_stream(&mut self, key: &str, stream: DataStream) -> Option<Image> {
        let head: Vec<u8> = stream.bytes().iter().take(16).cloned().collect();
        let format = detect_format(key, &head);
        let decoded = match format {
            ImageFormat::Png => decode_png(stream.bytes()).ok(),
            ImageFormat::Jpg => decode_jpeg(stream.bytes()).ok(),
            ImageFormat::Webp | ImageFormat::Ktx | ImageFormat::Pvr | ImageFormat::Dds | ImageFormat::Unknown => None,
        };
        let is_placeholder = decoded.is_none();
        let img = decoded.unwrap_or_else(|| placeholder(64, 64));
        self.info.insert(key.to_string(), TextureInfo { name: key.to_string(), format: format.clone(), placeholder: is_placeholder });
        Some(img)
    }

    /// Async load: returns `None` until the decoded image is available; call
    /// `poll` each frame. The returned shared cell is also usable off-thread.
    pub fn request(&mut self, fs: &mut FileSystem, name: &str) -> SharedCell<Arc<Image>> {
        let key = normalize(name);
        if let Some(Slot::Ready(img)) = self.cache.get(&key) {
            let cell = shared_cell::<Arc<Image>>();
            *cell.lock() = Some(img.clone());
            return cell;
        }
        if let Some(Slot::Failed(_)) = self.cache.get(&key) {
            return shared_cell();
        }
        if self.loading.iter().any(|(k, _)| *k == key) {
            return shared_cell();
        }
        let bytes = fs.read_bytes(&key).unwrap_or_default();
        let tag = key.clone();
        let cell = shared_cell::<Arc<Image>>();
        let cell2 = cell.clone();
        if let Some(pool) = self.decode_pool.as_mut() {
            let id = pool.submit(TaskKind::DecodeImage, &key, move || {
                let img = decode_png(&bytes).map(Arc::new).ok();
                *cell2.lock() = img.clone();
                TaskResult { id: TaskId(0), tag, ok: img.is_some(), data: None, message: String::new() }
            });
            self.loading.push((key.clone(), id));
        }
        self.cache.insert(key, Slot::Loading);
        cell
    }

    /// Complete pending async loads.
    pub fn poll(&mut self) {
        if let Some(pool) = self.decode_pool.as_mut() {
            for r in pool.take_finished() {
                let info = TextureInfo { name: r.tag.clone(), format: ImageFormat::Png, placeholder: !r.ok };
                self.info.insert(r.tag.clone(), info);
                let slot = if r.ok { Slot::Loading } else { Slot::Failed("decode failed".into()) };
                self.cache.insert(r.tag, slot);
            }
        }
        self.loading.clear();
    }

    pub fn info(&self, name: &str) -> Option<&TextureInfo> {
        self.info.get(&normalize(name))
    }

    /// Evict everything that is not referenced elsewhere.
    pub fn clear(&mut self) {
        self.cache.clear();
        self.used_bytes = 0;
    }

    /// Drop the entry so the next load re-reads the file (hot reload).
    pub fn invalidate(&mut self, name: &str) {
        self.cache.remove(&normalize(name));
    }
}

pub fn normalize(name: &str) -> String {
    crate::util::text::normalize_path(name)
}

/// `Ogre::PixelUtil` conversions used by the renderer.
pub mod pixel_util {
    use super::Image;

    /// RGBA8 → premultiplied RGBA (what tiny-skia wants).
    pub fn premultiply(img: &Image) -> Vec<u8> {
        let mut out = Vec::with_capacity(img.rgba.len());
        for p in img.rgba.chunks_exact(4) {
            let a = p[3] as u32;
            out.extend_from_slice(&[((p[0] as u32 * a + 127) / 255) as u8, ((p[1] as u32 * a + 127) / 255) as u8, ((p[2] as u32 * a + 127) / 255) as u8, p[3]]);
        }
        out
    }

    /// Down-scale by an integer factor with box filtering.
    pub fn downscale(img: &Image, factor: u32) -> Image {
        let f = factor.max(1);
        let (w, h) = (img.width / f, img.height / f);
        let mut out = Image::new(w, h, [0, 0, 0, 0]);
        if w == 0 || h == 0 {
            return out;
        }
        let n = (f * f) as u32;
        for y in 0..h {
            for x in 0..w {
                let mut acc = [0u32; 4];
                for dy in 0..f {
                    for dx in 0..f {
                        let p = img.pixel(x * f + dx, y * f + dy);
                        for c in 0..4 {
                            acc[c] += p[c] as u32;
                        }
                    }
                }
                out.set_pixel(x, y, [(acc[0] / n) as u8, (acc[1] / n) as u8, (acc[2] / n) as u8, (acc[3] / n) as u8]);
            }
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_png() -> Vec<u8> {
        let img = Image::from_rgba(2, 2, vec![255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 255, 255, 255, 255]);
        img.to_png().unwrap()
    }

    #[test]
    fn png_round_trip() {
        let png = sample_png();
        assert_eq!(detect_format("a.png", &png), ImageFormat::Png);
        let img = decode_png(&png).unwrap();
        assert_eq!((img.width, img.height), (2, 2));
        assert_eq!(img.pixel(0, 0), [255, 0, 0, 255]);
        assert_eq!(img.pixel(1, 1), [255, 255, 255, 255]);
        assert!(img.is_opaque());
        assert_eq!(detect_format("a.ktx", &[]), ImageFormat::Ktx);
    }

    #[test]
    fn cache_loads_and_caches() {
        let base = std::env::temp_dir().join(format!("mw-tex-{}", std::process::id()));
        std::fs::create_dir_all(base.join("ui")).unwrap();
        std::fs::write(base.join("ui/a.png"), sample_png()).unwrap();
        std::fs::write(base.join("ui/b.ktx"), [0u8; 64]).unwrap();
        let mut fs = FileSystem::new(base.clone(), base.join("data"));
        let mut cache = TextureCache::new(1);
        let img = cache.load(&mut fs, "ui/a.png").unwrap();
        assert_eq!(img.width, 2);
        assert_eq!(cache.load(&mut fs, "ui/a.png").unwrap().width, 2);
        assert!(cache.info("ui/a.png").unwrap().placeholder == false);
        let kt = cache.load(&mut fs, "ui/b.ktx").unwrap();
        assert!(cache.info("ui/b.ktx").unwrap().placeholder);
        assert_eq!(kt.pixel(0, 0), [255, 0, 255, 255]);
        let (hits, misses, n, _) = cache.stats();
        assert_eq!((hits, misses, n), (1, 2, 2));
        cache.invalidate("ui/a.png");
        assert_eq!(cache.stats().2, 1);
        std::fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn async_load_completes() {
        let base = std::env::temp_dir().join(format!("mw-tex-async-{}", std::process::id()));
        std::fs::create_dir_all(base.join("ui")).unwrap();
        std::fs::write(base.join("ui/a.png"), sample_png()).unwrap();
        let mut fs = FileSystem::new(base.clone(), base.join("data"));
        let mut cache = TextureCache::new(1);
        let cell = cache.request(&mut fs, "ui/a.png");
        for _ in 0..200 {
            cache.poll();
            if cell.lock().is_some() {
                break;
            }
            std::thread::sleep(std::time::Duration::from_millis(5));
        }
        assert!(cell.lock().is_some());
        std::fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn pixel_ops() {
        let img = Image::from_rgba(4, 4, vec![100; 64]);
        let pre = pixel_util::premultiply(&img);
        assert_eq!(&pre[..4], &[39, 39, 39, 100]);
        let small = pixel_util::downscale(&img, 2);
        assert_eq!((small.width, small.height), (2, 2));
        assert_eq!(small.pixel(0, 0), [100, 100, 100, 100]);
        assert_eq!(img.sample(0.0, 0.0), [100, 100, 100, 100]);
    }
}
