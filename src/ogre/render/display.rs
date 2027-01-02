//! Display list — the GPU-side contract of a recorded frame.
//!
//! A [`super::Canvas`] in recording mode ([`super::Canvas::new_recording`])
//! does not touch pixels: every draw call becomes GPU-ready vertices and an
//! ordered operation in a [`Recorder`]. The engine thread hands the finished
//! [`DisplayList`] to the window thread, where `gpu::Presenter` replays it
//! with wgpu. The list is plain data (`Send`): the engine never needs a GPU
//! context, and the software renderer stays the fallback for hosts without
//! one (headless, `--render cpu`, no hardware adapter).
//!
//! * [`Vertex`]          — one vertex of a screen-space draw (UI, actors, particles)
//! * [`DrawState`]       — texture, blend mode, depth test and scissor of a draw
//! * [`SectionMesh`]     — cached terrain of one 16³ block section, world space
//! * [`FrameUniforms`]   — camera basis, light and fog of the frame
//! * [`DisplayList`]     — the frame: ordered [`Op`]s plus new textures / meshes

use std::cell::{Cell, Ref, RefCell};
use std::collections::HashMap;
use std::sync::{Arc, Weak};

use crate::ogre::math::{Color, Vec3};
use crate::ogre::render::font::GlyphBitmap;
use crate::ogre::render::texture::Tex;
use crate::ogre::render::IntRect;
use crate::ogre::resource::Image;

/// Handle of a texture on the GPU side (assigned by the engine's recorder).
pub type TexId = u32;
/// The 1x1 white texture: untextured draws.
pub const WHITE: TexId = 0;
/// The 64x64 cloud coverage tile of the sky.
pub const CLOUD_TILE: TexId = 1;

/// Vertex of a screen-space draw: `pos` in canvas pixels, `z` the view depth
/// of world draws (0 for UI draws, which skip the depth test), `color.rgb`
/// multiplies the texel and `color.a` the texel alpha, `add` is added to the
/// texel (fog).
#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, bytemuck::Pod, bytemuck::Zeroable)]
pub struct Vertex {
    pub pos: [f32; 2],
    pub z: f32,
    pub uv: [f32; 2],
    pub color: [f32; 4],
    pub add: [f32; 3],
}

impl Vertex {
    pub const SIZE: u64 = std::mem::size_of::<Vertex>() as u64;
    const ATTRS: [wgpu::VertexAttribute; 5] = wgpu::vertex_attr_array![0 => Float32x2, 1 => Float32, 2 => Float32x2, 3 => Float32x4, 4 => Float32x3];
    pub fn buffer_layout() -> wgpu::VertexBufferLayout<'static> {
        wgpu::VertexBufferLayout { array_stride: Self::SIZE, step_mode: wgpu::VertexStepMode::Vertex, attributes: &Self::ATTRS }
    }
}

/// How a draw combines with the framebuffer.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Blend {
    /// `dst = src * a + dst * (1 - a)` (straight alpha, like `Canvas::blend_pixel`).
    Normal,
    /// `dst = src * a + dst` (additive, `Canvas::set_additive`).
    Additive,
    /// Overwrite (frame clear).
    Replace,
}

/// State shared by the vertices of one draw.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct DrawState {
    pub tex: TexId,
    pub blend: Blend,
    /// Depth test against the world's depth buffer (1 / view depth).
    pub depth: bool,
    /// Cut-out: texels below half alpha are discarded and the texel alpha is
    /// not applied (`FaceMode::Cutout`).
    pub cutout: bool,
    /// Clip rectangle in pixels.
    pub scissor: IntRect,
}

/// Vertex of a terrain section mesh: world position, texture coordinates,
/// per-corner light (`sky` = mean of sky^1.4 and `torch` = mean of torch^1.6
/// over the corner's light samples, both already multiplied by the face
/// shade and the occlusion), the colour of untextured faces (white
/// otherwise), the frame count of animated texture strips (1 = still) and
/// the face alpha.
#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, bytemuck::Pod, bytemuck::Zeroable)]
pub struct SectionVertex {
    pub pos: [f32; 3],
    pub uv: [f32; 2],
    pub sky: f32,
    pub torch: f32,
    pub tint: [u8; 4],
    pub frames: f32,
    pub alpha: f32,
}

impl SectionVertex {
    pub const SIZE: u64 = std::mem::size_of::<SectionVertex>() as u64;
    const ATTRS: [wgpu::VertexAttribute; 6] = wgpu::vertex_attr_array![0 => Float32x3, 1 => Float32x2, 2 => Float32, 3 => Float32, 4 => Unorm8x4, 5 => Float32x2];
    pub fn buffer_layout() -> wgpu::VertexBufferLayout<'static> {
        wgpu::VertexBufferLayout { array_stride: Self::SIZE, step_mode: wgpu::VertexStepMode::Vertex, attributes: &Self::ATTRS }
    }
}

/// Which pass a terrain face belongs to (the draw order of a frame).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Pass {
    /// Opaque and translucent block faces: depth test and write.
    Solid,
    /// Leaves and plants: texels below half alpha are discarded.
    Cutout,
    /// Liquids: drawn after everything solid, far to near.
    Liquid,
}

/// One face of a terrain section mesh, in world space.
pub struct MeshFace {
    pub corners: [Vec3; 4],
    /// Texture coordinates per corner; for an animated strip (`frames > 1`)
    /// the unit rectangle of one frame.
    pub uv: [[f32; 2]; 4],
    pub tex: Option<Arc<Tex>>,
    pub frames: u32,
    pub sky: [f32; 4],
    pub torch: [f32; 4],
    /// Base colour of untextured faces (carries the liquid alpha).
    pub color: Color,
    pub pass: Pass,
    /// Block column centre, for the fog.
    pub center: Vec3,
    /// Block y, for the vertical window of the camera.
    pub y: i32,
}

/// A draw range of a section's GPU buffer: consecutive triangles sharing a
/// texture and a pass.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Range {
    pub tex: TexId,
    pub pass: Pass,
    pub first: u32,
    pub count: u32,
}

/// Triangles of a section in the order the GPU draws them.
#[derive(Default)]
pub struct GpuMesh {
    pub id: u64,
    pub vertices: Vec<SectionVertex>,
    pub ranges: Vec<Range>,
}

/// Terrain of one 16x16x16 block section, built when its blocks or light
/// change and shared by every frame until then. The GPU triangles are
/// derived on first use.
pub struct SectionMesh {
    pub id: u64,
    /// Centre of the section (sort key of the frame's draw order).
    pub center: Vec3,
    pub faces: Vec<MeshFace>,
    gpu: RefCell<Option<Box<GpuMesh>>>,
    /// Set once the window thread received the triangles.
    pub uploaded: Cell<bool>,
}

impl SectionMesh {
    pub fn new(id: u64, center: Vec3, faces: Vec<MeshFace>) -> SectionMesh {
        SectionMesh { id, center, faces, gpu: RefCell::new(None), uploaded: Cell::new(false) }
    }

    /// The GPU triangles (two per face), built on first use and cached: the
    /// faces are sorted by pass and texture so that each run is one draw.
    /// `tex_of` resolves the GPU handle of a texture.
    pub fn gpu_mesh(&self, mut tex_of: impl FnMut(&Arc<Tex>) -> TexId) -> Ref<'_, GpuMesh> {
        if self.gpu.borrow().is_none() {
            let mut order: Vec<usize> = (0..self.faces.len()).collect();
            let mut ids: Vec<TexId> = Vec::with_capacity(self.faces.len());
            for f in &self.faces {
                ids.push(match &f.tex {
                    Some(t) => tex_of(t),
                    None => WHITE,
                });
            }
            // a stable sort keeps the faces of one block together
            order.sort_by_key(|&i| (self.faces[i].pass, ids[i]));
            let mut vertices = Vec::with_capacity(self.faces.len() * 6);
            let mut ranges: Vec<Range> = Vec::new();
            for i in order {
                let f = &self.faces[i];
                let tint = match &f.tex {
                    Some(_) => [255u8; 4],
                    None => f.color.to_rgba8(),
                };
                let first = vertices.len() as u32;
                for tri in [[0usize, 1, 2], [0, 2, 3]] {
                    for k in tri {
                        vertices.push(SectionVertex {
                            pos: [f.corners[k].x, f.corners[k].y, f.corners[k].z],
                            uv: f.uv[k],
                            sky: f.sky[k],
                            torch: f.torch[k],
                            tint,
                            frames: f.frames.max(1) as f32,
                            alpha: if f.pass == Pass::Liquid { f.color.a } else { 1.0 },
                        });
                    }
                }
                match ranges.last_mut() {
                    Some(r) if r.tex == ids[i] && r.pass == f.pass => r.count += 6,
                    _ => ranges.push(Range { tex: ids[i], pass: f.pass, first, count: 6 }),
                }
            }
            *self.gpu.borrow_mut() = Some(Box::new(GpuMesh { id: self.id, vertices, ranges }));
        }
        Ref::map(self.gpu.borrow(), |g| g.as_deref().expect("built above"))
    }
}

/// Camera basis, light and fog of a frame (one uniform block).
#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, bytemuck::Pod, bytemuck::Zeroable)]
pub struct FrameUniforms {
    /// Canvas size in pixels.
    pub viewport: [f32; 2],
    pub _pad0: [f32; 2],
    /// Camera position; `tan_x_aspect` = tan(fov / 2) * aspect.
    pub eye: [f32; 3],
    pub tan_x_aspect: f32,
    /// Forward vector; `tan_y` = tan(fov / 2).
    pub fwd: [f32; 3],
    pub tan_y: f32,
    /// Right vector; `time` = seconds of the game clock (texture animation).
    pub right: [f32; 3],
    pub time: f32,
    /// Up vector; `fog_start` = distance where the fog begins.
    pub up: [f32; 3],
    pub fog_start: f32,
    /// Distance where the fog is complete.
    pub fog_end: f32,
    pub fog_color: [f32; 3],
    /// Ambient (sky) light colour of the time of day.
    pub ambient: [f32; 3],
    pub anim_fps: f32,
    /// Cloud layer: height, cell size, drift and opacity.
    pub cloud0: [f32; 4],
    /// Cloud layer: eye cell coordinates, the sky split row and the grey level.
    pub cloud1: [f32; 4],
}

impl Default for FrameUniforms {
    fn default() -> Self {
        FrameUniforms {
            viewport: [1.0, 1.0],
            _pad0: [0.0; 2],
            eye: [0.0; 3],
            tan_x_aspect: 1.0,
            fwd: [0.0, 0.0, 1.0],
            tan_y: 1.0,
            right: [1.0, 0.0, 0.0],
            time: 0.0,
            up: [0.0, 1.0, 0.0],
            fog_start: 1.0e9,
            fog_end: 1.0e9 + 1.0,
            fog_color: [0.0; 3],
            ambient: [1.0; 3],
            anim_fps: 7.0,
            cloud0: [0.0; 4],
            cloud1: [0.0; 4],
        }
    }
}

/// An ordered step of a frame.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Op {
    /// Draw `count` indices from `first` with `state` (a triangle list).
    Draw { state: DrawState, first: u32, count: u32 },
    /// The cloud layer over the sky rows (`0..split`).
    Clouds { split: u32 },
    /// Every terrain section's ranges of `pass`, in list order.
    Sections { pass: Pass },
}

/// A texture the window thread has not received yet (straight RGBA8, one
/// image or a mip chain).
pub struct TextureData {
    pub id: TexId,
    /// `(width, height, rgba)` per mip level, finest first.
    pub levels: Vec<(u32, u32, Vec<u8>)>,
}

/// The source an id was assigned for; kept weak so the id dies with it.
enum TexSource {
    Image(Weak<Image>),
    Tex(Weak<Tex>),
    Glyph(Weak<GlyphBitmap>),
}

impl TexSource {
    fn alive(&self) -> bool {
        match self {
            TexSource::Image(w) => w.strong_count() > 0,
            TexSource::Tex(w) => w.strong_count() > 0,
            TexSource::Glyph(w) => w.strong_count() > 0,
        }
    }
}

/// GPU handles of the engine's textures, stable for the engine's life: a
/// texture gets its id on first use, the window thread receives its pixels
/// with that frame, and the id is released once the CPU-side image is gone
/// (texture cache eviction, glyph cache clear). Shared by every frame's
/// [`Recorder`] so that cached meshes can keep their ids.
#[derive(Default)]
pub struct TextureRegistry {
    /// Address of the source `Arc` → (id, weak source).
    textures: HashMap<usize, (TexId, TexSource)>,
    next_tex: TexId,
    cloud_uploaded: bool,
    uploads: Vec<TextureData>,
    frees: Vec<TexId>,
}

impl TextureRegistry {
    pub fn new() -> TextureRegistry {
        TextureRegistry { textures: HashMap::new(), next_tex: CLOUD_TILE + 1, cloud_uploaded: false, uploads: Vec::new(), frees: Vec::new() }
    }

    fn resolve(&mut self, ptr: usize, source: impl FnOnce() -> TexSource, data: impl FnOnce() -> Vec<(u32, u32, Vec<u8>)>) -> TexId {
        if let Some((id, src)) = self.textures.get(&ptr) {
            if src.alive() {
                return *id;
            }
            // the address was reused by a new allocation: the old id is dead
            let id = *id;
            self.textures.remove(&ptr);
            self.frees.push(id);
        }
        let id = self.next_tex;
        self.next_tex += 1;
        self.uploads.push(TextureData { id, levels: data() });
        self.textures.insert(ptr, (id, source()));
        id
    }

    /// Id of an image, uploading it with the frame on first use.
    pub fn image(&mut self, img: &Arc<Image>) -> TexId {
        let ptr = Arc::as_ptr(img) as usize;
        self.resolve(ptr, || TexSource::Image(Arc::downgrade(img)), || vec![(img.width.max(1), img.height.max(1), img.rgba.clone())])
    }

    /// Id of a mip chain, uploading every level with the frame on first use.
    pub fn tex(&mut self, tex: &Arc<Tex>) -> TexId {
        let ptr = Arc::as_ptr(tex) as usize;
        self.resolve(ptr, || TexSource::Tex(Arc::downgrade(tex)), || tex.levels.iter().map(|(w, h, d)| (*w, *h, d.clone())).collect())
    }

    /// Id of a glyph bitmap, uploaded as white RGB with the coverage as alpha.
    pub fn glyph(&mut self, g: &Arc<GlyphBitmap>) -> TexId {
        let ptr = Arc::as_ptr(g) as usize;
        self.resolve(ptr, || TexSource::Glyph(Arc::downgrade(g)), || {
            let mut rgba = Vec::with_capacity((g.width * g.height * 4) as usize);
            for &c in &g.coverage {
                rgba.extend_from_slice(&[255, 255, 255, c]);
            }
            vec![(g.width.max(1), g.height.max(1), rgba)]
        })
    }

    /// Upload the cloud coverage tile once (red = cloud).
    pub fn upload_cloud_tile(&mut self, tile: &[bool]) {
        if self.cloud_uploaded {
            return;
        }
        self.cloud_uploaded = true;
        let mut rgba = Vec::with_capacity(tile.len() * 4);
        for &c in tile {
            rgba.extend_from_slice(&[if c { 255 } else { 0 }, 0, 0, 255]);
        }
        let side = (tile.len() as f32).sqrt() as u32;
        self.uploads.push(TextureData { id: CLOUD_TILE, levels: vec![(side.max(1), side.max(1), rgba)] });
    }

    /// Release the ids of textures whose source was dropped since the last
    /// frame (texture cache eviction, glyph cache clear).
    fn purge_dead(&mut self) {
        let dead: Vec<usize> = self.textures.iter().filter(|(_, (_, s))| !s.alive()).map(|(k, _)| *k).collect();
        for k in dead {
            let (id, _) = self.textures.remove(&k).expect("key from the map");
            self.frees.push(id);
        }
    }

    /// The uploads and releases queued so far (the frame's display list
    /// carries them); also releases dead textures.
    pub fn take_updates(&mut self) -> (Vec<TextureData>, Vec<TexId>) {
        self.purge_dead();
        (std::mem::take(&mut self.uploads), std::mem::take(&mut self.frees))
    }
}

/// Records a frame for the GPU (used by `Canvas` in recording mode).
pub struct Recorder {
    pub width: u32,
    pub height: u32,
    pub vertices: Vec<Vertex>,
    pub indices: Vec<u32>,
    pub ops: Vec<Op>,
    pub frame: FrameUniforms,
    /// The engine's texture handles (shared between frames).
    registry: std::rc::Rc<std::cell::RefCell<TextureRegistry>>,
    /// Terrain sections of the frame in draw order (near to far for the solid passes).
    pub solid_sections: Vec<u64>,
    pub liquid_sections: Vec<u64>,
    section_uploads: Vec<Box<GpuMesh>>,
    section_frees: Vec<u64>,
}

impl Recorder {
    pub fn new(width: u32, height: u32, registry: std::rc::Rc<std::cell::RefCell<TextureRegistry>>) -> Recorder {
        Recorder {
            width: width.max(1),
            height: height.max(1),
            vertices: Vec::with_capacity(4096),
            indices: Vec::with_capacity(8192),
            ops: Vec::new(),
            // the canvas size is all the UI draws need from the frame
            frame: FrameUniforms { viewport: [width.max(1) as f32, height.max(1) as f32], ..FrameUniforms::default() },
            registry,
            solid_sections: Vec::new(),
            liquid_sections: Vec::new(),
            section_uploads: Vec::new(),
            section_frees: Vec::new(),
        }
    }

    /// GPU handle of an image (uploaded with the frame on first use).
    pub fn image(&mut self, img: &Arc<Image>) -> TexId {
        self.registry.borrow_mut().image(img)
    }
    /// GPU handle of a mip chain.
    pub fn tex(&mut self, tex: &Arc<Tex>) -> TexId {
        self.registry.borrow_mut().tex(tex)
    }
    /// GPU handle of a glyph bitmap.
    pub fn glyph(&mut self, g: &Arc<GlyphBitmap>) -> TexId {
        self.registry.borrow_mut().glyph(g)
    }
    /// Upload the cloud coverage tile once.
    pub fn upload_cloud_tile(&mut self, tile: &[bool]) {
        self.registry.borrow_mut().upload_cloud_tile(tile);
    }

    /// Queue the triangles of a section mesh for the window thread.
    pub fn queue_section(&mut self, id: u64, vertices: Vec<SectionVertex>, ranges: Vec<Range>) {
        self.section_uploads.push(Box::new(GpuMesh { id, vertices, ranges }));
    }

    pub fn push_section_free(&mut self, id: u64) {
        self.section_frees.push(id);
    }

    /// Close the recording: the frame with everything the GPU side needs.
    pub fn finish(self) -> DisplayList {
        let (uploads, frees) = self.registry.borrow_mut().take_updates();
        DisplayList {
            width: self.width,
            height: self.height,
            vertices: self.vertices,
            indices: self.indices,
            ops: self.ops,
            frame: self.frame,
            uploads,
            frees,
            solid_sections: self.solid_sections,
            liquid_sections: self.liquid_sections,
            section_uploads: self.section_uploads,
            section_frees: self.section_frees,
        }
    }
}

/// One frame, ready for the GPU.
#[derive(Default)]
pub struct DisplayList {
    pub width: u32,
    pub height: u32,
    pub vertices: Vec<Vertex>,
    pub indices: Vec<u32>,
    pub ops: Vec<Op>,
    pub frame: FrameUniforms,
    /// New textures (data) and released ids since the previous frame.
    pub uploads: Vec<TextureData>,
    pub frees: Vec<TexId>,
    /// Terrain sections in draw order and the meshes the GPU side lacks.
    pub solid_sections: Vec<u64>,
    pub liquid_sections: Vec<u64>,
    pub section_uploads: Vec<Box<GpuMesh>>,
    pub section_frees: Vec<u64>,
}

/// Counts of a recorded frame (tests, the window title).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct ListStats {
    pub ops: usize,
    pub draws: usize,
    pub vertices: usize,
    pub triangles: usize,
    pub sections: usize,
}

impl DisplayList {
    pub fn stats(&self) -> ListStats {
        let mut s = ListStats { ops: self.ops.len(), sections: self.solid_sections.len() + self.liquid_sections.len(), ..Default::default() };
        for op in &self.ops {
            if let Op::Draw { count, .. } = op {
                s.draws += 1;
                s.triangles += (count / 3) as usize;
            }
        }
        s.vertices = self.vertices.len();
        s
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tex() -> Arc<Tex> {
        Arc::new(Tex::from_image(&Image::from_rgba(4, 4, vec![255; 64])))
    }

    /// Two faces of different textures group into two ranges, sorted by
    /// texture; untextured faces take the white texture and their colour.
    #[test]
    fn section_mesh_groups_by_texture() {
        let t1 = tex();
        let t2 = tex();
        let corners = [Vec3::new(0.0, 0.0, 0.0), Vec3::new(1.0, 0.0, 0.0), Vec3::new(1.0, 1.0, 0.0), Vec3::new(0.0, 1.0, 0.0)];
        let face = |t: Option<Arc<Tex>>| MeshFace { corners, uv: [[0.0, 0.0]; 4], tex: t, frames: 1, sky: [1.0; 4], torch: [0.0; 4], color: Color::new(0.5, 0.25, 1.0, 0.72), pass: Pass::Solid, center: Vec3::new(0.0, 0.0, 0.0), y: 0 };
        let mesh = SectionMesh::new(7, Vec3::new(0.0, 0.0, 0.0), vec![face(Some(t2.clone())), face(None), face(Some(t1.clone())), face(Some(t2.clone()))]);
        let ids = [(Arc::as_ptr(&t1) as usize, 9u32), (Arc::as_ptr(&t2) as usize, 5u32)];
        let gpu = mesh.gpu_mesh(|t| ids.iter().find(|(p, _)| *p == Arc::as_ptr(t) as usize).map(|(_, id)| *id).unwrap_or(2));
        assert_eq!(gpu.id, 7);
        assert_eq!(gpu.vertices.len(), 24, "two triangles per face");
        assert_eq!(gpu.ranges.len(), 3, "white, texture 5, texture 9");
        assert_eq!((gpu.ranges[0].tex, gpu.ranges[0].count), (WHITE, 6));
        assert_eq!((gpu.ranges[1].tex, gpu.ranges[1].count), (5, 12));
        assert_eq!((gpu.ranges[2].tex, gpu.ranges[2].count), (9, 6));
        // the untextured face carries its colour, the liquid alpha is kept for liquid faces only
        let v = &gpu.vertices[gpu.ranges[0].first as usize];
        assert_eq!(v.tint, [128, 64, 255, 184]);
        assert_eq!(v.alpha, 1.0);
        let liquid = SectionMesh::new(8, Vec3::new(0.0, 0.0, 0.0), vec![MeshFace { pass: Pass::Liquid, ..face(None) }]);
        assert_eq!(liquid.gpu_mesh(|_| 3).vertices[0].alpha, 0.72);
    }

    /// Texture ids are stable while the source lives and released once it is
    /// dropped; a recycled address gets a fresh id.
    #[test]
    fn texture_ids_follow_their_source() {
        let mut r = TextureRegistry::new();
        let img = Arc::new(Image::from_rgba(2, 2, vec![255; 16]));
        let id = r.image(&img);
        assert_eq!(r.image(&img), id);
        let (up, frees) = r.take_updates();
        assert_eq!((up.len(), frees.len()), (1, 0));
        drop(img);
        let (up, frees) = r.take_updates();
        assert_eq!((up.len(), frees.len()), (0, 1));
        assert_eq!(frees, vec![id]);
        let again = Arc::new(Image::from_rgba(2, 2, vec![0; 16]));
        let id2 = r.image(&again);
        assert_ne!(id2, id);
        let g = Arc::new(GlyphBitmap { width: 2, height: 1, offset_x: 0, offset_y: 0, advance: 2.0, coverage: vec![0, 255] });
        let gid = r.glyph(&g);
        let (up, _) = r.take_updates();
        assert_eq!(up.len(), 2);
        let glyph = up.iter().find(|t| t.id == gid).expect("glyph upload");
        assert_eq!(glyph.levels[0].2, vec![255, 255, 255, 0, 255, 255, 255, 255], "coverage becomes alpha");
    }
}
