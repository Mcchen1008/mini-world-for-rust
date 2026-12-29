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
/// KTX1 container of the Android build (12-byte identifier, 13 × u32 header
/// in the endianness marker's order, key/value data, then per mip level a u32
/// `imageSize` and the payload padded to 4 bytes). Only the ETC1 RGB format
/// the game ships (`GL_ETC1_RGB8_OES`) is decoded; mip level 0 is used.
pub fn decode_ktx(bytes: &[u8]) -> Result<Image, String> {
    const MAGIC: &[u8; 12] = b"\xabKTX 11\xbb\r\n\x1a\n";
    if bytes.len() < 68 || bytes[0..12] != *MAGIC {
        return Err("not a KTX1 file".into());
    }
    let big = bytes[12..16] == [0x04, 0x03, 0x02, 0x01];
    let u32at = |off: usize| -> u32 {
        let b: [u8; 4] = bytes[off..off + 4].try_into().unwrap();
        if big { u32::from_be_bytes(b) } else { u32::from_le_bytes(b) }
    };
    let (gl_format, internal, w, h) = (u32at(24), u32at(28), u32at(36), u32at(40));
    let kv = u32at(60) as usize;
    let mut off = 64 + kv;
    let size = u32at(off) as usize;
    off += 4;
    let data = bytes.get(off..off + size).ok_or("KTX: truncated image data")?;
    const GL_ETC1_RGB8_OES: u32 = 0x8D64;
    if gl_format != 0 || internal != GL_ETC1_RGB8_OES {
        return Err(format!("KTX: unsupported format {internal:#x}"));
    }
    if w == 0 || h == 0 {
        return Err("KTX: empty image".into());
    }
    // non-multiple-of-4 sizes are padded to whole blocks (only mip 0 is used)
    if data.len() < ((w + 3) / 4 * ((h + 3) / 4) * 8) as usize {
        return Err(format!("KTX: {w}x{h} ETC1 needs more data than {}", data.len()));
    }
    Ok(decode_etc1(data, w, h))
}

/// ETC1 block decoding: 4×4 pixel blocks of 8 bytes. The layout below was
/// verified bit by bit against a reference decoder on the game's atlases
/// (the shipped blocks use the ETC2-style 4-bit "individual" colours):
///
/// ```text
/// bytes 0..2   : R, G, B — differential (bit 1 of byte 3): base1 = bits 3-7
///                (5 bits), delta = bits 0-2 (signed 3 bits); individual:
///                colour1 = high nibble, colour2 = low nibble (4 bits)
/// byte 3       : bit 0 flip, bit 1 diff, bits 2-4 table of subblock 2,
///                bits 5-7 table of subblock 1
/// bytes 4..7   : pixel indices as one big-endian u32: pixel (x, y) takes bit
///                4x+y of the upper half (bytes 4, 5) = high index bit and of
///                the lower half (bytes 6, 7) = low index bit; index
///                0/1/2/3 → +a, +b, -a, -b of the table
/// subblocks    : flip = 0 → left / right columns, flip = 1 → top / bottom rows
/// ```
///
/// The channel order is R, G, B (byte 0 = red). The reference decoder used to
/// derive the layout (`texture2ddecoder`) returns its pixels as BGR, which
/// was read as RGB: every UI atlas came out with red and blue exchanged
/// (yellow buttons cyan, the Weibo icon blue, the QQ icon orange) and the
/// whole UI had a blue cast. The shipped brand icons (`fx_wb`, `fx_qq`,
/// `fx_fb`, `fx_qqkj`) are checked against their real colours in the tests.
pub fn decode_etc1(data: &[u8], w: u32, h: u32) -> Image {
    const MODIFIERS: [[i32; 4]; 8] = [[2, 8, -2, -8], [5, 17, -5, -17], [9, 29, -9, -29], [13, 42, -13, -42], [18, 60, -18, -60], [24, 80, -24, -80], [33, 106, -33, -106], [47, 183, -47, -183]];
    let (bw, bh) = (((w + 3) / 4) as usize, ((h + 3) / 4) as usize);
    let mut rgba = vec![0u8; (w * h * 4) as usize];
    let expand5 = |x: i32| (x << 3) | (x >> 2);
    let signed3 = |v: i32| if v & 4 != 0 { v - 8 } else { v };
    for by in 0..bh {
        for bx in 0..bw {
            let Some(blk) = data.get((by * bw + bx) * 8..(by * bw + bx) * 8 + 8) else { break };
            let flags = blk[3];
            let flip = flags & 1 != 0;
            let diff = flags & 2 != 0;
            let (cw2, cw1) = ((flags >> 2) & 7, (flags >> 5) & 7);
            // colours of the two subblocks as [R, G, B]
            let (mut c1, mut c2): ([i32; 3], [i32; 3]) = ([0; 3], [0; 3]);
            if diff {
                let mut base1 = [0i32; 3];
                let mut base2 = [0i32; 3];
                for (ch, byte) in (0..3).zip([blk[0], blk[1], blk[2]]) {
                    let b1 = (byte >> 3) as i32;
                    base1[ch] = expand5(b1);
                    base2[ch] = expand5((b1 + signed3((byte & 7) as i32)).clamp(0, 31));
                }
                c1 = base1;
                c2 = base2;
            } else {
                for (ch, byte) in (0..3).zip([blk[0], blk[1], blk[2]]) {
                    c1[ch] = (byte >> 4) as i32 * 17;
                    c2[ch] = (byte & 15) as i32 * 17;
                }
            }
            let _ = (&mut c1, &mut c2);
            let indices = u32::from_be_bytes([blk[4], blk[5], blk[6], blk[7]]);
            for py in 0..4usize {
                for px in 0..4usize {
                    let i = 4 * px + py;
                    let index = ((((indices >> (16 + i)) & 1) << 1) | ((indices >> i) & 1)) as usize;
                    let sub1 = if flip { py < 2 } else { px < 2 };
                    let (base, table) = if sub1 { (c1, cw1) } else { (c2, cw2) };
                    let m = MODIFIERS[table as usize][index];
                    let (x, y) = ((bx * 4 + px) as u32, (by * 4 + py) as u32);
                    if x >= w || y >= h {
                        continue;
                    }
                    let o = ((y * w + x) * 4) as usize;
                    for ch in 0..3 {
                        rgba[o + ch] = (base[ch] + m).clamp(0, 255) as u8;
                    }
                    rgba[o + 3] = 255;
                }
            }
        }
    }
    Image::from_rgba(w, h, rgba)
}

/// Copy the red channel of `mask` into the alpha of `img` (`x_alpha.ktx`).
pub fn merge_alpha_mask(img: &mut Image, mask: &Image) {
    if img.width != mask.width || img.height != mask.height {
        return;
    }
    for (p, m) in img.rgba.chunks_exact_mut(4).zip(mask.rgba.chunks_exact(4)) {
        p[3] = m[0];
    }
}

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
        let stream = open_texture(fs, &key)?;
        let img_source = stream.name.clone();
        let mut img = self.decode_stream(&key, stream)?;
        // ETC1 has no alpha: the Android build stores it as a second ETC1
        // texture `x_alpha.ktx` (grey levels = alpha), merged here
        let lower = img_source.to_ascii_lowercase();
        if lower.ends_with(".ktx") && !lower.ends_with("_alpha.ktx") {
            let alpha_key = format!("{}_alpha.ktx", &img_source[..img_source.len() - 4]);
            if let Some(alpha) = fs.open(&alpha_key) {
                if let Ok(mask) = decode_ktx(alpha.bytes()) {
                    merge_alpha_mask(&mut img, &mask);
                }
            }
        }
        Some(self.insert(key, img))
    }

    fn insert(&mut self, key: String, img: Image) -> Arc<Image> {
        self.used_bytes += img.rgba.len();
        let arc = Arc::new(img);
        self.cache.insert(key, Slot::Ready(arc.clone()));
        arc
    }

    fn decode_stream(&mut self, key: &str, stream: DataStream) -> Option<Image> {
        // the format comes from the file actually read (may be the `.ktx` twin)
        let (format, decoded) = decode_image(&stream.name, stream.bytes());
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
        let bytes = open_texture(fs, &key).map(|s| s.read_all()).unwrap_or_default();
        let source = key.clone();
        let tag = key.clone();
        let cell = shared_cell::<Arc<Image>>();
        let cell2 = cell.clone();
        if let Some(pool) = self.decode_pool.as_mut() {
            let id = pool.submit(TaskKind::DecodeImage, &key, move || {
                let img = decode_image(&source, &bytes).1.map(Arc::new);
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

/// Open a texture for `key`; when the `.png` is absent but a sibling `.ktx`
/// exists, that one is read instead (0.53.15 ships the UI atlases as ETC1 KTX
/// while the XMLs still name the `.png`). The stream's `name` is the file
/// actually read.
fn open_texture(fs: &mut FileSystem, key: &str) -> Option<DataStream> {
    if let Some(stream) = fs.open(key) {
        return Some(stream);
    }
    if key.to_ascii_lowercase().ends_with(".png") {
        let ktx = format!("{}.ktx", &key[..key.len() - 4]);
        if let Some(stream) = fs.open(&ktx) {
            return Some(stream);
        }
    }
    None
}

/// Decode by content format (png / jpg / KTX-ETC1); `None` for anything else.
fn decode_image(name: &str, bytes: &[u8]) -> (ImageFormat, Option<Image>) {
    let head: Vec<u8> = bytes.iter().take(16).cloned().collect();
    let format = detect_format(name, &head);
    let decoded = match format {
        ImageFormat::Png => decode_png(bytes).ok(),
        ImageFormat::Jpg => decode_jpeg(bytes).ok(),
        ImageFormat::Ktx => decode_ktx(bytes).ok(),
        ImageFormat::Webp | ImageFormat::Pvr | ImageFormat::Dds | ImageFormat::Unknown => None,
    };
    (format, decoded)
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

    fn fnv1a(bytes: &[u8]) -> u64 {
        bytes.iter().fold(0xcbf29ce484222325u64, |h, b| (h ^ *b as u64).wrapping_mul(0x100000001b3))
    }

    /// One real block of `battlepass.ktx` (block 104, 1; individual colours,
    /// flip, tables 6 / 3) and the pixels the reference decoder produces for it
    /// (the reference prints BGR; the values here are RGB).
    #[test]
    fn etc1_block_matches_reference() {
        let blk = [0x8f, 0x49, 0x26, 0xcd, 0xdd, 0x91, 0x5d, 0x15];
        let img = decode_etc1(&blk, 4, 4);
        let expect = [
            [[30, 0, 0], [30, 0, 0], [30, 0, 0], [30, 0, 0]],
            [[169, 101, 67], [169, 101, 67], [169, 101, 67], [169, 101, 67]],
            [[255, 195, 144], [255, 166, 115], [213, 111, 60], [213, 111, 60]],
            [[255, 166, 115], [242, 140, 89], [213, 111, 60], [242, 140, 89]],
        ];
        for y in 0..4 {
            for x in 0..4 {
                let px = img.pixel(x as u32, y as u32);
                assert_eq!(&px[..3], &expect[y][x][..], "pixel ({x},{y})");
                assert_eq!(px[3], 255);
            }
        }
    }

    /// The share icons of `common.xml` are brand marks whose colours are
    /// known (and shipped as PNG in the 0.30.0 pack): Weibo red, QQ blue,
    /// WeChat green, QQ空间 orange. With the channels exchanged the whole UI
    /// turned blue (yellow buttons cyan), so these guard the channel order.
    #[test]
    fn etc1_brand_icons_keep_their_colours() {
        let mut fs = FileSystem::new(std::path::PathBuf::from("assets"), std::path::PathBuf::from("data"));
        let color = decode_ktx(&fs.open("ui/mobile/texture0/common.ktx").unwrap().read_all()).unwrap();
        let alpha = common_alpha(&mut fs);
        // mean RGB of the opaque pixels of a sprite rectangle
        let mean = |x0: u32, y0: u32, w: u32, h: u32| -> [u64; 3] {
            let (mut sum, mut n) = ([0u64; 3], 0u64);
            for y in y0..y0 + h {
                for x in x0..x0 + w {
                    if alpha.pixel(x, y)[0] > 200 {
                        let p = color.pixel(x, y);
                        for ch in 0..3 {
                            sum[ch] += p[ch] as u64;
                        }
                        n += 1;
                    }
                }
            }
            sum.iter_mut().for_each(|s| *s /= n.max(1));
            sum
        };
        let (r, g, b) = (0usize, 1usize, 2usize);
        let weibo = mean(222, 464, 76, 76);
        assert!(weibo[r] > weibo[b] + 60, "Weibo is red, got {weibo:?}");
        let qq = mean(295, 549, 76, 76);
        assert!(qq[b] > qq[r] + 40, "QQ is blue, got {qq:?}");
        let wechat = mean(945, 527, 76, 76);
        assert!(wechat[g] > wechat[r] + 40 && wechat[g] > wechat[b] + 20, "WeChat is green, got {wechat:?}");
        let qzone = mean(397, 534, 76, 76);
        assert!(qzone[r] > qzone[b] + 60, "QQ空间 is orange, got {qzone:?}");
    }

    fn common_alpha(fs: &mut FileSystem) -> Image {
        decode_ktx(&fs.open("ui/mobile/texture0/common_alpha.ktx").unwrap().read_all()).unwrap()
    }

    /// Whole shipped atlases (0.53.15: ETC1 KTX behind the `d8` obfuscation)
    /// decode to fixed images; the hashes are FNV-1a over the RGBA output.
    #[test]
    fn etc1_atlases_decode_stably() {
        let cases = [
            ("ui/mobile/texture0/battlepass.ktx", 512, 512, 0xdf56_8cd2_5bb6_3125_u64),
            ("ui/mobile/texture2/common.ktx", 1024, 1024, 0x11f7_4128_1351_8193_u64),
            ("ui/mobile/texture2/common_alpha.ktx", 1024, 1024, 0xaa26_6b40_9723_56d2u64),
        ];
        let mut fs = FileSystem::new(std::path::PathBuf::from("assets"), std::path::PathBuf::from("data"));
        for (name, w, h, hash) in cases {
            let data = fs.open(name).unwrap().read_all();
            let img = decode_ktx(&data).unwrap_or_else(|e| panic!("{name}: {e}"));
            assert_eq!((img.width, img.height), (w, h), "{name}");
            println!("{name}: {:#x}", fnv1a(&img.rgba));
            assert_eq!(fnv1a(&img.rgba), hash, "{name}");
        }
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
