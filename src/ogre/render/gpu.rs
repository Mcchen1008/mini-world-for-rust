//! GPU presenter — replays a [`DisplayList`] with wgpu and presents it to
//! the window.
//!
//! Runs on the window thread: it owns the surface, the pipelines, the
//! textures the engine uploaded and the terrain section buffers. Every frame
//! is rendered into an offscreen RGBA8 target (which also serves screenshots
//! and the equivalence tests) and blitted to the swap chain, so the engine's
//! canvas is scaled to the window exactly like the software path.
//!
//! The GPU does the per-pixel work of the software renderer — rasterisation,
//! perspective-correct interpolation, texturing, depth test, blending — and,
//! for the cached terrain, the projection, the light colour of the time of
//! day, the fog and the cloud layer.

use std::collections::HashMap;
use std::sync::Arc;

use wgpu::util::DeviceExt;

use super::display::{Blend, DisplayList, FrameUniforms, ListStats, Op, Pass, Range, SectionVertex, Vertex, CLOUD_TILE, WHITE};

const SHADER: &str = r"
struct FrameUniforms {
    viewport: vec4f,
    eye: vec4f,
    fwd: vec4f,
    right: vec4f,
    up: vec4f,
    fog: vec4f,
    ambient: vec4f,
    cloud0: vec4f,
    cloud1: vec4f,
};
@group(0) @binding(0) var<uniform> u: FrameUniforms;
@group(1) @binding(0) var tex: texture_2d<f32>;
@group(1) @binding(1) var samp: sampler;
@group(2) @binding(0) var cloud_tex: texture_2d<f32>;

struct VOut {
    @builtin(position) pos: vec4f,
    @location(0) uv: vec2f,
    @location(1) color: vec3f,
    @location(2) add: vec3f,
    @location(3) alpha: f32,
    @location(4) @interpolate(flat) aux: f32,
};

// screen-space draws (UI, actors, particles): world draws carry their view
// depth and write 1 / depth so that nearer is larger (`compare: greater`)
struct VIn {
    @location(0) pos: vec2f,
    @location(1) z: f32,
    @location(2) uv: vec2f,
    @location(3) color: vec4f,
    @location(4) add: vec3f,
};

@vertex
fn vs_dyn(in: VIn) -> VOut {
    let world = in.z > 0.0;
    let ndc = vec2f(in.pos.x / u.viewport.x * 2.0 - 1.0, 1.0 - in.pos.y / u.viewport.y * 2.0);
    var o: VOut;
    // clip space: w carries the view depth (so 1 / depth is what gets
    // interpolated and compared), the corners are already divided by it
    let w = select(1.0, in.z, world);
    o.pos = vec4f(ndc * w, select(0.0, 1.0, world), w);
    o.uv = in.uv;
    o.color = in.color.rgb;
    o.add = in.add;
    o.alpha = in.color.a;
    o.aux = 0.0;
    return o;
}

// terrain sections: world position, light levels, strip frame count and alpha
struct SIn {
    @location(0) pos: vec3f,
    @location(1) uv: vec2f,
    @location(2) sky: f32,
    @location(3) torch: f32,
    @location(4) tint: vec4f,
    @location(5) params: vec2f,
};

@vertex
fn vs_section(in: SIn) -> VOut {
    let d = in.pos - u.eye.xyz;
    let z = dot(d, u.fwd.xyz);
    // the engine's pinhole projection (`CameraBasis::project`)
    let nx = dot(d, u.right.xyz) / (z * u.eye.w);
    let ny = dot(d, u.up.xyz) / (z * u.fwd.w);
    var o: VOut;
    // wgpu's clip space has +y up like the engine's view (up vector), the
    // engine flips y only when it goes to pixels
    o.pos = vec4f(nx * z, ny * z, 1.0, z);
    // light colour: sky light follows the ambient of the time of day, torch
    // light is warm; both were averaged per corner when the mesh was built
    let col = u.ambient.rgb * in.sky + vec3f(1.0, 0.82, 0.55) * in.torch;
    let f = clamp((length(d) - u.up.w) / max(u.fog.x - u.up.w, 1.0), 0.0, 1.0);
    o.color = col * in.tint.rgb * (1.0 - f);
    o.add = u.fog.yzw * f;
    o.alpha = in.params.y;
    o.aux = in.params.x;
    o.uv = in.uv;
    return o;
}

fn sample_face(in: VOut) -> vec4f {
    var uv = in.uv;
    // animated strips: the frame of the game clock selects a band of the texture
    if in.aux > 1.5 {
        let frames = u32(in.aux + 0.5);
        let frame = u32(floor(u.right.w * u.ambient.w)) % frames;
        uv.y = (f32(frame) + uv.y) / f32(frames);
    }
    return textureSample(tex, samp, uv);
}

@fragment
fn fs_tex(in: VOut) -> @location(0) vec4f {
    let t = sample_face(in);
    let c = clamp(t.rgb * in.color + in.add, vec3f(0.0), vec3f(1.0));
    return vec4f(c, in.alpha * t.a);
}

@fragment
fn fs_cutout(in: VOut) -> @location(0) vec4f {
    let t = sample_face(in);
    if (t.a < 0.5) { discard; }
    let c = clamp(t.rgb * in.color + in.add, vec3f(0.0), vec3f(1.0));
    return vec4f(c, in.alpha);
}

// the cloud layer: the view ray of a sky pixel meets the cloud plane once,
// the cell it hits is looked up in the 64x64 coverage tile
@fragment
fn fs_clouds(@builtin(position) p: vec4f) -> @location(0) vec4f {
    let ndc_x = (p.x / u.viewport.x - 0.5) * 2.0;
    let ndc_y = (0.5 - p.y / u.viewport.y) * 2.0;
    let dir = u.fwd.xyz + u.right.xyz * (ndc_x * u.eye.w) + u.up.xyz * (ndc_y * u.fwd.w);
    if (dir.y <= 0.02) { discard; }
    let t = (u.cloud0.x - u.eye.y) / dir.y;
    let cx = floor(u.cloud1.x + dir.x * t / u.cloud0.y + u.cloud0.z);
    let cz = floor(u.cloud1.y + dir.z * t / u.cloud0.y);
    let gx = cx - 64.0 * floor(cx / 64.0);
    let gz = cz - 64.0 * floor(cz / 64.0);
    // the tile is stored row-major as `cx * 64 + cz`: column = cz, row = cx
    let cover = textureLoad(cloud_tex, vec2i(i32(gz), i32(gx)), 0).r;
    if (cover < 0.5) { discard; }
    // thin out towards the horizon where the cells get dense
    let fade = min((dir.y - 0.02) / 0.10, 1.0);
    return vec4f(vec3f(u.cloud1.w), u.cloud0.w * fade);
}

// final blit of the offscreen frame into the swap chain (nearest neighbour)
struct BOut {
    @builtin(position) pos: vec4f,
    @location(0) uv: vec2f,
};

@vertex
fn vs_blit(@builtin(vertex_index) i: u32) -> BOut {
    let xy = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    var o: BOut;
    o.pos = vec4f(xy * 2.0 - 1.0, 0.0, 1.0);
    o.uv = vec2f(xy.x, 1.0 - xy.y);
    return o;
}

@fragment
fn fs_blit(in: BOut) -> @location(0) vec4f {
    return textureSample(tex, samp, in.uv);
}
";

/// Pipelines over the screen-space vertices: `(depth test, blend, cut-out)`.
type DynKey = (bool, Blend, bool);

/// A texture: the image, its view and the bind group that samples it.
struct GpuTexture {
    _tex: wgpu::Texture,
    view: wgpu::TextureView,
    bind: wgpu::BindGroup,
}

/// A terrain section on the GPU.
struct GpuSection {
    buf: wgpu::Buffer,
    ranges: Vec<Range>,
}

pub struct Presenter {
    pub device: wgpu::Device,
    pub queue: wgpu::Queue,
    pub info: wgpu::AdapterInfo,
    /// `None` for an offscreen presenter (tests).
    surface: Option<wgpu::Surface<'static>>,
    config: Option<wgpu::SurfaceConfiguration>,
    /// Canvas size of the engine (the offscreen frame).
    size: (u32, u32),
    uniforms: wgpu::Buffer,
    uniform_bind: wgpu::BindGroup,
    tex_layout: wgpu::BindGroupLayout,
    cloud_layout: wgpu::BindGroupLayout,
    sampler: wgpu::Sampler,
    cloud_bind: wgpu::BindGroup,
    dyn_pipelines: HashMap<DynKey, wgpu::RenderPipeline>,
    section_blend: wgpu::RenderPipeline,
    section_cutout: wgpu::RenderPipeline,
    clouds: wgpu::RenderPipeline,
    blit: wgpu::RenderPipeline,
    /// The (empty) group 0 of the blit pipeline.
    empty_bind: wgpu::BindGroup,
    textures: HashMap<u32, GpuTexture>,
    sections: HashMap<u64, GpuSection>,
    vbuf: wgpu::Buffer,
    ibuf: wgpu::Buffer,
    vcap: u64,
    icap: u64,
    frame_tex: Option<wgpu::Texture>,
    depth_tex: Option<wgpu::Texture>,
    /// Swap chain size currently configured.
    swap_size: (u32, u32),
    /// Sample the mip chains (off: the finest level only, the software
    /// renderer's look — `MW_GPU_NO_MIPS=1`).
    mips: bool,
    pub last_stats: ListStats,
}

/// Swap chain size for a canvas: at least 1x1, at most 16384.
fn swap_size_of(size: &(u32, u32)) -> (u32, u32) {
    (size.0.clamp(1, 16384), size.1.clamp(1, 16384))
}

impl Presenter {
    /// Create the device for the window's surface and every pipeline.
    /// `allow_software` accepts a CPU adapter (lavapipe, WARP) when no
    /// hardware adapter works — for tests; the software renderer is faster.
    pub fn new(window: Arc<winit::window::Window>, size: (u32, u32), vsync: bool, allow_software: bool) -> Result<Presenter, String> {
        let mips = std::env::var_os("MW_GPU_NO_MIPS").is_none();
        let instance = wgpu::Instance::new(&wgpu::InstanceDescriptor::default());
        let surface = instance.create_surface(window).map_err(|e| format!("surface: {e}"))?;
        let mut adapters = instance.enumerate_adapters(wgpu::Backends::PRIMARY | wgpu::Backends::GL);
        // hardware first (discrete before integrated, native backends before
        // GL), a CPU adapter only when it was allowed
        let rank = |a: &wgpu::Adapter| {
            let i = a.get_info();
            let dev = match i.device_type {
                wgpu::DeviceType::DiscreteGpu => 0,
                wgpu::DeviceType::IntegratedGpu => 1,
                wgpu::DeviceType::Other | wgpu::DeviceType::VirtualGpu => 2,
                wgpu::DeviceType::Cpu => if allow_software { 3 } else { 9 },
            };
            let backend = match i.backend {
                wgpu::Backend::Vulkan | wgpu::Backend::Dx12 | wgpu::Backend::Metal => 0,
                wgpu::Backend::Gl => 1,
                _ => 2,
            };
            (dev, backend)
        };
        adapters.sort_by_key(rank);
        let mut errors = Vec::new();
        for adapter in &adapters {
            let info = adapter.get_info();
            if info.device_type == wgpu::DeviceType::Cpu && !allow_software {
                continue;
            }
            let limits = wgpu::Limits::downlevel_defaults().using_resolution(adapter.limits());
            let desc = wgpu::DeviceDescriptor { label: Some("miniworld"), required_features: wgpu::Features::empty(), required_limits: limits, memory_hints: wgpu::MemoryHints::Performance };
            match pollster::block_on(adapter.request_device(&desc, None)) {
                Ok((device, queue)) => return Self::with_device(Some(surface), adapter, info, device, queue, size, vsync, mips),
                Err(e) => errors.push(format!("{} ({}): {e}", info.name, info.backend)),
            }
        }
        Err(match errors.is_empty() {
            true => "no graphics adapter with a working driver".to_string(),
            false => errors.join("; "),
        })
    }

    #[allow(clippy::too_many_arguments)]
    fn with_device(surface: Option<wgpu::Surface<'static>>, adapter: &wgpu::Adapter, info: wgpu::AdapterInfo, device: wgpu::Device, queue: wgpu::Queue, size: (u32, u32), vsync: bool, mips: bool) -> Result<Presenter, String> {
        let swap_size = swap_size_of(&size);
        let caps = surface.as_ref().map(|s| s.get_capabilities(adapter));
        // an sRGB surface format would re-encode the engine's colours: use the
        // plain one of the pair
        let format = caps.as_ref().and_then(|c| c.formats.iter().copied().find(|f| !f.is_srgb()).or_else(|| c.formats.first().copied())).unwrap_or(wgpu::TextureFormat::Rgba8Unorm);
        let config = caps.map(|caps| {
            let alpha_mode = caps.alpha_modes.iter().copied().find(|m| *m == wgpu::CompositeAlphaMode::Opaque).unwrap_or(caps.alpha_modes[0]);
            // vsync: Fifo; uncapped: the first non-blocking mode the surface has
            let present_mode = if vsync {
                wgpu::PresentMode::Fifo
            } else {
                caps.present_modes.iter().copied().find(|m| *m != wgpu::PresentMode::Fifo).unwrap_or(wgpu::PresentMode::Fifo)
            };
            wgpu::SurfaceConfiguration { usage: wgpu::TextureUsages::RENDER_ATTACHMENT, format, width: swap_size.0, height: swap_size.1, present_mode, alpha_mode, view_formats: vec![], desired_maximum_frame_latency: 1 }
        });
        if let (Some(surface), Some(config)) = (surface.as_ref(), config.as_ref()) {
            surface.configure(&device, config);
        }

        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor { label: Some("miniworld.wgsl"), source: wgpu::ShaderSource::Wgsl(SHADER.into()) });
        let uniform_layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("uniforms"),
            entries: &[wgpu::BindGroupLayoutEntry { binding: 0, visibility: wgpu::ShaderStages::VERTEX_FRAGMENT, ty: wgpu::BindingType::Buffer { ty: wgpu::BufferBindingType::Uniform, has_dynamic_offset: false, min_binding_size: None }, count: None }],
        });
        let tex_layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("texture"),
            entries: &[
                wgpu::BindGroupLayoutEntry { binding: 0, visibility: wgpu::ShaderStages::FRAGMENT, ty: wgpu::BindingType::Texture { sample_type: wgpu::TextureSampleType::Float { filterable: true }, view_dimension: wgpu::TextureViewDimension::D2, multisampled: false }, count: None },
                wgpu::BindGroupLayoutEntry { binding: 1, visibility: wgpu::ShaderStages::FRAGMENT, ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering), count: None },
            ],
        });
        let cloud_layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("cloud tile"),
            entries: &[wgpu::BindGroupLayoutEntry { binding: 0, visibility: wgpu::ShaderStages::FRAGMENT, ty: wgpu::BindingType::Texture { sample_type: wgpu::TextureSampleType::Float { filterable: false }, view_dimension: wgpu::TextureViewDimension::D2, multisampled: false }, count: None }],
        });
        let layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor { label: Some("scene"), bind_group_layouts: &[&uniform_layout, &tex_layout, &cloud_layout], push_constant_ranges: &[] });
        // the blit entry points live in the same module: group 0 is empty there
        let empty_layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor { label: Some("empty"), entries: &[] });
        let empty_bind = device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("empty"), layout: &empty_layout, entries: &[] });
        let blit_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor { label: Some("blit"), bind_group_layouts: &[&empty_layout, &tex_layout], push_constant_ranges: &[] });

        let uniforms = device.create_buffer(&wgpu::BufferDescriptor { label: Some("frame uniforms"), size: std::mem::size_of::<FrameUniforms>() as u64, usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST, mapped_at_creation: false });
        let uniform_bind = device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("uniforms"), layout: &uniform_layout, entries: &[wgpu::BindGroupEntry { binding: 0, resource: uniforms.as_entire_binding() }] });
        // nearest neighbour with a mip chain, like the software sampler
        let sampler = device.create_sampler(&wgpu::SamplerDescriptor { label: Some("nearest"), mag_filter: wgpu::FilterMode::Nearest, min_filter: wgpu::FilterMode::Nearest, mipmap_filter: wgpu::FilterMode::Nearest, address_mode_u: wgpu::AddressMode::ClampToEdge, address_mode_v: wgpu::AddressMode::ClampToEdge, ..Default::default() });
        let white = Self::upload_texture(&device, &queue, &tex_layout, &sampler, mips, &[(1, 1, vec![255u8; 4])]);
        // the cloud tile starts empty (no clouds) until the engine uploads it
        let cloud = Self::upload_texture(&device, &queue, &tex_layout, &sampler, false, &[(64, 64, vec![0u8; 64 * 64 * 4])]);
        let cloud_bind = device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("cloud tile"), layout: &cloud_layout, entries: &[wgpu::BindGroupEntry { binding: 0, resource: wgpu::BindingResource::TextureView(&cloud.view) }] });
        queue.write_buffer(&uniforms, 0, bytemuck::bytes_of(&FrameUniforms::default()));

        // every pipeline of the scene pass declares the depth attachment: the
        // world draws test against it (1 / view depth, nearer is larger), the
        // UI draws ignore it
        let depth = |test: bool| wgpu::DepthStencilState { format: wgpu::TextureFormat::Depth32Float, depth_write_enabled: test, depth_compare: if test { wgpu::CompareFunction::Greater } else { wgpu::CompareFunction::Always }, stencil: wgpu::StencilState::default(), bias: wgpu::DepthBiasState::default() };
        let blend_of = |b: Blend| match b {
            Blend::Normal => Some(wgpu::BlendState::ALPHA_BLENDING),
            // additive over the (opaque) background: src * a + dst
            Blend::Additive => Some(wgpu::BlendState { color: wgpu::BlendComponent { src_factor: wgpu::BlendFactor::SrcAlpha, dst_factor: wgpu::BlendFactor::One, operation: wgpu::BlendOperation::Add }, alpha: wgpu::BlendComponent { src_factor: wgpu::BlendFactor::One, dst_factor: wgpu::BlendFactor::OneMinusSrcAlpha, operation: wgpu::BlendOperation::Add } }),
            Blend::Replace => None,
        };
        let target = wgpu::ColorTargetState { format: wgpu::TextureFormat::Rgba8Unorm, blend: None, write_mask: wgpu::ColorWrites::ALL };
        let primitive = wgpu::PrimitiveState { topology: wgpu::PrimitiveTopology::TriangleList, cull_mode: None, ..Default::default() };
        let dyn_pipeline = |depth_test: bool, blend: Blend, cutout: bool| -> wgpu::RenderPipeline {
            device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
                label: Some("dynamic"),
                layout: Some(&layout),
                vertex: wgpu::VertexState { module: &shader, entry_point: Some("vs_dyn"), compilation_options: Default::default(), buffers: &[Vertex::buffer_layout()] },
                fragment: Some(wgpu::FragmentState { module: &shader, entry_point: Some(if cutout { "fs_cutout" } else { "fs_tex" }), compilation_options: Default::default(), targets: &[Some(wgpu::ColorTargetState { blend: blend_of(blend), ..target })] }),
                primitive,
                depth_stencil: Some(depth(depth_test)),
                multisample: wgpu::MultisampleState::default(),
                multiview: None,
                cache: None,
            })
        };
        let section_pipeline = |cutout: bool| -> wgpu::RenderPipeline {
            device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
                label: Some("section"),
                layout: Some(&layout),
                vertex: wgpu::VertexState { module: &shader, entry_point: Some("vs_section"), compilation_options: Default::default(), buffers: &[SectionVertex::buffer_layout()] },
                fragment: Some(wgpu::FragmentState { module: &shader, entry_point: Some(if cutout { "fs_cutout" } else { "fs_tex" }), compilation_options: Default::default(), targets: &[Some(wgpu::ColorTargetState { blend: blend_of(Blend::Normal), ..target })] }),
                primitive,
                depth_stencil: Some(depth(true)),
                multisample: wgpu::MultisampleState::default(),
                multiview: None,
                cache: None,
            })
        };
        let clouds = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("clouds"),
            layout: Some(&layout),
            vertex: wgpu::VertexState { module: &shader, entry_point: Some("vs_blit"), compilation_options: Default::default(), buffers: &[] },
            fragment: Some(wgpu::FragmentState { module: &shader, entry_point: Some("fs_clouds"), compilation_options: Default::default(), targets: &[Some(wgpu::ColorTargetState { blend: blend_of(Blend::Normal), ..target })] }),
            primitive,
            depth_stencil: Some(depth(false)),
            multisample: wgpu::MultisampleState::default(),
            multiview: None,
            cache: None,
        });
        let blit = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("blit"),
            layout: Some(&blit_layout),
            vertex: wgpu::VertexState { module: &shader, entry_point: Some("vs_blit"), compilation_options: Default::default(), buffers: &[] },
            fragment: Some(wgpu::FragmentState { module: &shader, entry_point: Some("fs_blit"), compilation_options: Default::default(), targets: &[Some(wgpu::ColorTargetState { format, blend: None, write_mask: wgpu::ColorWrites::ALL })] }),
            primitive,
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview: None,
            cache: None,
        });
        let buf = |label: &str, usage: wgpu::BufferUsages| device.create_buffer(&wgpu::BufferDescriptor { label: Some(label), size: 1 << 16, usage: usage | wgpu::BufferUsages::COPY_DST, mapped_at_creation: false });
        let mut textures = HashMap::new();
        textures.insert(WHITE, white);
        textures.insert(CLOUD_TILE, cloud);
        let mut p = Presenter {
            device: device.clone(),
            queue,
            info,
            surface,
            config,
            size: (0, 0),
            uniforms,
            uniform_bind,
            tex_layout,
            cloud_layout,
            sampler,
            cloud_bind,
            dyn_pipelines: HashMap::new(),
            section_blend: section_pipeline(false),
            section_cutout: section_pipeline(true),
            clouds,
            blit,
            empty_bind,
            textures,
            sections: HashMap::new(),
            vbuf: buf("vertices", wgpu::BufferUsages::VERTEX),
            ibuf: buf("indices", wgpu::BufferUsages::INDEX),
            vcap: 1 << 16,
            icap: 1 << 16,
            frame_tex: None,
            depth_tex: None,
            swap_size,
            mips,
            last_stats: ListStats::default(),
        };
        for depth in [false, true] {
            for blend in [Blend::Normal, Blend::Additive, Blend::Replace] {
                for cutout in [false, true] {
                    if depth && blend != Blend::Normal {
                        continue;
                    }
                    p.dyn_pipelines.insert((depth, blend, cutout), dyn_pipeline(depth, blend, cutout));
                }
            }
        }
        p.ensure_targets(size.0, size.1);
        Ok(p)
    }

    /// A texture from RGBA8 mip levels (finest first) with its bind group.
    fn upload_texture(device: &wgpu::Device, queue: &wgpu::Queue, layout: &wgpu::BindGroupLayout, sampler: &wgpu::Sampler, mips: bool, levels: &[(u32, u32, Vec<u8>)]) -> GpuTexture {
        let (w, h) = (levels[0].0.max(1), levels[0].1.max(1));
        let tex = device.create_texture(&wgpu::TextureDescriptor {
            label: Some("texture"),
            size: wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
            mip_level_count: levels.len() as u32,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: wgpu::TextureFormat::Rgba8Unorm,
            usage: wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_DST,
            view_formats: &[],
        });
        for (i, (lw, lh, data)) in levels.iter().enumerate() {
            queue.write_texture(wgpu::TexelCopyTextureInfo { texture: &tex, mip_level: i as u32, origin: wgpu::Origin3d::ZERO, aspect: wgpu::TextureAspect::All }, data, wgpu::TexelCopyBufferLayout { offset: 0, bytes_per_row: Some(lw * 4), rows_per_image: Some(*lh) }, wgpu::Extent3d { width: *lw, height: *lh, depth_or_array_layers: 1 });
        }
        let view = tex.create_view(&wgpu::TextureViewDescriptor { mip_level_count: Some(if mips { levels.len() as u32 } else { 1 }), ..Default::default() });
        let bind = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("texture"),
            layout,
            entries: &[wgpu::BindGroupEntry { binding: 0, resource: wgpu::BindingResource::TextureView(&view) }, wgpu::BindGroupEntry { binding: 1, resource: wgpu::BindingResource::Sampler(sampler) }],
        });
        GpuTexture { _tex: tex, view, bind }
    }

    /// Offscreen frame and depth buffers of the engine's canvas size.
    fn ensure_targets(&mut self, w: u32, h: u32) {
        let (w, h) = (w.max(1), h.max(1));
        if self.size == (w, h) && self.frame_tex.is_some() {
            return;
        }
        self.size = (w, h);
        let frame = self.device.create_texture(&wgpu::TextureDescriptor {
            label: Some("frame"),
            size: wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
            mip_level_count: 1,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: wgpu::TextureFormat::Rgba8Unorm,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_SRC,
            view_formats: &[],
        });
        let depth = self.device.create_texture(&wgpu::TextureDescriptor {
            label: Some("depth"),
            size: wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
            mip_level_count: 1,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: wgpu::TextureFormat::Depth32Float,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT,
            view_formats: &[],
        });
        self.frame_tex = Some(frame);
        self.depth_tex = Some(depth);
    }
}

impl Presenter {
    /// A presenter without a window: renders frames offscreen only (tests,
    /// `--headless --render gpu`). A software adapter (lavapipe) is accepted.
    pub fn offscreen(size: (u32, u32)) -> Result<Presenter, String> {
        Self::offscreen_with(size, true)
    }

    /// [`Presenter::offscreen`] without mipmaps (the software renderer's look).
    pub fn offscreen_no_mips(size: (u32, u32)) -> Result<Presenter, String> {
        Self::offscreen_with(size, false)
    }

    fn offscreen_with(size: (u32, u32), mips: bool) -> Result<Presenter, String> {
        let instance = wgpu::Instance::new(&wgpu::InstanceDescriptor::default());
        let mut adapters = instance.enumerate_adapters(wgpu::Backends::PRIMARY | wgpu::Backends::GL);
        adapters.sort_by_key(|a| if a.get_info().device_type == wgpu::DeviceType::Cpu { 1 } else { 0 });
        let mut errors = Vec::new();
        for adapter in &adapters {
            let info = adapter.get_info();
            let limits = wgpu::Limits::downlevel_defaults().using_resolution(adapter.limits());
            let desc = wgpu::DeviceDescriptor { label: Some("miniworld"), required_features: wgpu::Features::empty(), required_limits: limits, memory_hints: wgpu::MemoryHints::Performance };
            match pollster::block_on(adapter.request_device(&desc, None)) {
                Ok((device, queue)) => return Self::with_device(None, adapter, info, device, queue, size, true, mips),
                Err(e) => errors.push(format!("{} ({}): {e}", info.name, info.backend)),
            }
        }
        Err(errors.join("; "))
    }

    /// Upload the textures and section meshes the frame refers to and
    /// release the ones the engine dropped.
    fn sync_resources(&mut self, list: &DisplayList) {
        if std::env::var_os("MW_GPU_DEBUG").is_some() {
            let s = list.stats();
            eprintln!("[gpu] {}x{} ops {} draws {} vertices {} triangles {} sections {} uploads {} frees {}", list.width, list.height, s.ops, s.draws, s.vertices, s.triangles, s.sections, list.uploads.len(), list.frees.len());
        }
        for t in &list.uploads {
            let g = Self::upload_texture(&self.device, &self.queue, &self.tex_layout, &self.sampler, self.mips, &t.levels);
            if t.id == CLOUD_TILE {
                self.cloud_bind = self.device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("cloud tile"), layout: &self.cloud_layout, entries: &[wgpu::BindGroupEntry { binding: 0, resource: wgpu::BindingResource::TextureView(&g.view) }] });
            }
            self.textures.insert(t.id, g);
        }
        for id in &list.frees {
            self.textures.remove(id);
        }
        for m in &list.section_uploads {
            let buf = self.device.create_buffer_init(&wgpu::util::BufferInitDescriptor { label: Some("section"), contents: bytemuck::cast_slice(&m.vertices), usage: wgpu::BufferUsages::VERTEX });
            self.sections.insert(m.id, GpuSection { buf, ranges: m.ranges.clone() });
        }
        for id in &list.section_frees {
            self.sections.remove(id);
        }
    }

    /// Render the frame into the offscreen target (the presenter keeps it
    /// for the blit and readbacks).
    fn render(&mut self, list: &DisplayList) -> wgpu::CommandBuffer {
        self.sync_resources(list);
        self.ensure_targets(list.width, list.height);
        self.last_stats = list.stats();
        let vbytes = (list.vertices.len() * std::mem::size_of::<Vertex>()) as u64;
        if vbytes > self.vcap {
            self.vcap = vbytes.next_power_of_two();
            self.vbuf = self.device.create_buffer(&wgpu::BufferDescriptor { label: Some("vertices"), size: self.vcap, usage: wgpu::BufferUsages::VERTEX | wgpu::BufferUsages::COPY_DST, mapped_at_creation: false });
        }
        let ibytes = (list.indices.len() * 4) as u64;
        if ibytes > self.icap {
            self.icap = ibytes.next_power_of_two();
            self.ibuf = self.device.create_buffer(&wgpu::BufferDescriptor { label: Some("indices"), size: self.icap, usage: wgpu::BufferUsages::INDEX | wgpu::BufferUsages::COPY_DST, mapped_at_creation: false });
        }
        self.queue.write_buffer(&self.vbuf, 0, bytemuck::cast_slice(&list.vertices));
        self.queue.write_buffer(&self.ibuf, 0, bytemuck::cast_slice(&list.indices));
        self.queue.write_buffer(&self.uniforms, 0, bytemuck::bytes_of(&list.frame));
        let mut enc = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("frame") });
        {
            let (frame, depth) = (self.frame_view(), self.depth_view());
            let mut pass = enc.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("scene"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment { view: &frame, resolve_target: None, ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store } })],
                depth_stencil_attachment: Some(wgpu::RenderPassDepthStencilAttachment { view: &depth, depth_ops: Some(wgpu::Operations { load: wgpu::LoadOp::Clear(0.0), store: wgpu::StoreOp::Store }), stencil_ops: None }),
                timestamp_writes: None,
                occlusion_query_set: None,
            });
            pass.set_bind_group(0, &self.uniform_bind, &[]);
            // every scene pipeline expects the cloud tile at group 2 (only the
            // cloud pass samples it)
            pass.set_bind_group(2, &self.cloud_bind, &[]);
            pass.set_vertex_buffer(0, self.vbuf.slice(..));
            pass.set_index_buffer(self.ibuf.slice(..), wgpu::IndexFormat::Uint32);
            let (vw, vh) = (self.size.0, self.size.1);
            for op in &list.ops {
                match *op {
                    Op::Draw { state, first, count } => {
                        let sc = super::IntRect::new(0, 0, vw as i32, vh as i32).intersect(&state.scissor);
                        if sc.is_empty() {
                            continue;
                        }
                        let Some(tex) = self.textures.get(&state.tex) else { continue };
                        let Some(pipeline) = self.dyn_pipelines.get(&(state.depth, state.blend, state.cutout)) else { continue };
                        pass.set_scissor_rect(sc.x as u32, sc.y as u32, sc.w as u32, sc.h as u32);
                        pass.set_pipeline(pipeline);
                        pass.set_bind_group(1, &tex.bind, &[]);
                        pass.draw_indexed(first..first + count, 0, 0..1);
                    }
                    Op::Clouds { split } => {
                        let rows = split.min(vh);
                        if rows == 0 {
                            continue;
                        }
                        pass.set_scissor_rect(0, 0, vw, rows);
                        pass.set_pipeline(&self.clouds);
                        pass.set_bind_group(2, &self.cloud_bind, &[]);
                        pass.draw(0..3, 0..1);
                    }
                    Op::Sections { pass: kind } => {
                        let ids = match kind {
                            Pass::Liquid => &list.liquid_sections,
                            _ => &list.solid_sections,
                        };
                        let pipeline = match kind {
                            Pass::Cutout => &self.section_cutout,
                            _ => &self.section_blend,
                        };
                        pass.set_pipeline(pipeline);
                        pass.set_scissor_rect(0, 0, vw, vh);
                        for id in ids {
                            let Some(section) = self.sections.get(id) else { continue };
                            pass.set_vertex_buffer(0, section.buf.slice(..));
                            for r in &section.ranges {
                                if r.pass != kind {
                                    continue;
                                }
                                let Some(tex) = self.textures.get(&r.tex) else { continue };
                                pass.set_bind_group(1, &tex.bind, &[]);
                                pass.draw(r.first..r.first + r.count, 0..1);
                            }
                        }
                        // the screen-space draws bind their vertices again
                        pass.set_vertex_buffer(0, self.vbuf.slice(..));
                    }
                }
            }
        }
        enc.finish()
    }

    fn frame_view(&self) -> wgpu::TextureView {
        self.frame_tex.as_ref().expect("targets").create_view(&wgpu::TextureViewDescriptor::default())
    }

    fn depth_view(&self) -> wgpu::TextureView {
        self.depth_tex.as_ref().expect("targets").create_view(&wgpu::TextureViewDescriptor::default())
    }

    /// Render the frame and present it to the window. `false` when the swap
    /// chain could not be acquired (hidden, minimized): nothing was drawn.
    pub fn present(&mut self, list: &DisplayList) -> bool {
        let commands = self.render(list);
        self.queue.submit(Some(commands));
        let frame = match self.surface.as_ref().expect("window presenter").get_current_texture() {
            Ok(f) => f,
            Err(wgpu::SurfaceError::Lost | wgpu::SurfaceError::Outdated) => {
                // the window changed behind our back: configure again
                if let (Some(surface), Some(config)) = (self.surface.as_ref(), self.config.as_ref()) {
                    surface.configure(&self.device, config);
                }
                match self.surface.as_ref().expect("window presenter").get_current_texture() {
                    Ok(f) => f,
                    Err(_) => return false,
                }
            }
            Err(_) => return false,
        };
        let view = frame.texture.create_view(&wgpu::TextureViewDescriptor::default());
        let blit_bind = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("frame"),
            layout: &self.tex_layout,
            entries: &[wgpu::BindGroupEntry { binding: 0, resource: wgpu::BindingResource::TextureView(&self.frame_view()) }, wgpu::BindGroupEntry { binding: 1, resource: wgpu::BindingResource::Sampler(&self.sampler) }],
        });
        let mut enc = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("blit") });
        {
            let mut pass = enc.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("blit"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment { view: &view, resolve_target: None, ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store } })],
                depth_stencil_attachment: None,
                timestamp_writes: None,
                occlusion_query_set: None,
            });
            pass.set_pipeline(&self.blit);
            pass.set_bind_group(0, &self.empty_bind, &[]);
            pass.set_bind_group(1, &blit_bind, &[]);
            pass.draw(0..3, 0..1);
        }
        self.queue.submit(Some(enc.finish()));
        frame.present();
        true
    }

    /// Render a frame offscreen and return it as straight RGBA8 rows
    /// (`width * 4` bytes each) — screenshots and the equivalence tests.
    pub fn render_to_rgba(&mut self, list: &DisplayList) -> Result<Vec<u8>, String> {
        let commands = self.render(list);
        self.queue.submit(Some(commands));
        let (w, h) = self.size;
        let bytes_per_row = (w * 4 + 255) / 256 * 256;
        let buf = self.device.create_buffer(&wgpu::BufferDescriptor { label: Some("readback"), size: (bytes_per_row * h) as u64, usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ, mapped_at_creation: false });
        let mut enc = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("readback") });
        enc.copy_texture_to_buffer(
            wgpu::TexelCopyTextureInfo { texture: self.frame_tex.as_ref().expect("targets"), mip_level: 0, origin: wgpu::Origin3d::ZERO, aspect: wgpu::TextureAspect::All },
            wgpu::TexelCopyBufferInfo { buffer: &buf, layout: wgpu::TexelCopyBufferLayout { offset: 0, bytes_per_row: Some(bytes_per_row), rows_per_image: Some(h) } },
            wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
        );
        self.queue.submit(Some(enc.finish()));
        let slice = buf.slice(..);
        let (tx, rx) = std::sync::mpsc::channel();
        slice.map_async(wgpu::MapMode::Read, move |r| {
            let _ = tx.send(r);
        });
        self.device.poll(wgpu::Maintain::Wait);
        rx.try_recv().map_err(|e| format!("readback: {e}"))?.map_err(|e| format!("readback: {e}"))?;
        let data = slice.get_mapped_range();
        let mut out = Vec::with_capacity((w * h * 4) as usize);
        for y in 0..h {
            let row = y as usize * bytes_per_row as usize;
            out.extend_from_slice(&data[row..row + (w * 4) as usize]);
        }
        drop(data);
        buf.unmap();
        Ok(out)
    }

    /// Follow the window size: the swap chain is configured to it and the
    /// engine's canvas is scaled by the blit.
    pub fn resize(&mut self, w: u32, h: u32) {
        let Some(config) = self.config.as_mut() else { return };
        let s = swap_size_of(&(w, h));
        if s != self.swap_size {
            self.swap_size = s;
            config.width = s.0;
            config.height = s.1;
            let surface = self.surface.as_ref().expect("window presenter");
            surface.configure(&self.device, config);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ogre::render::{Canvas, Color, IntRect, Vec2};
    use crate::ogre::resource::Image;
    use std::sync::Arc;

    /// A scene exercising every recorded draw: fills with alpha, clipping,
    /// nearest-neighbour sprites (plain, mirrored / turned / tinted, rotated),
    /// additive blending and depth-tested world quads.
    fn scene(c: &mut Canvas, img: &Arc<Image>) {
        c.clear(Color::new(0.2, 0.4, 0.9, 1.0));
        c.fill_rect_alpha(IntRect::new(10, 10, 50, 30), Color::RED, 0.5);
        c.push_clip(IntRect::new(0, 0, 100, 40));
        c.fill_rect(IntRect::new(0, 0, 200, 20), Color::GREEN);
        c.pop_clip();
        c.stroke_rect(IntRect::new(120, 10, 40, 24), Color::WHITE, 2);
        c.draw_image(img, None, IntRect::new(60, 60, 64, 64), 1.0);
        c.draw_image_xf(img, IntRect::new(0, 0, 4, 4), IntRect::new(130, 60, 64, 64), 0.8, true, false, 1, Some(Color::new(1.0, 0.5, 0.5, 1.0)));
        c.draw_image_rotated(img, None, IntRect::new(200, 150, 40, 40), 45.0, 1.0);
        c.set_additive(true);
        c.fill_rect(IntRect::new(100, 100, 30, 30), Color::new(0.3, 0.3, 0.0, 0.5));
        c.set_additive(false);
        c.begin_depth(256, 192);
        let quad = |x0: i32, y0: i32, x1: i32, y1: i32| [Vec2::new(x0 as f32, y0 as f32), Vec2::new(x1 as f32, y0 as f32), Vec2::new(x1 as f32, y1 as f32), Vec2::new(x0 as f32, y1 as f32)];
        c.fill_quad_d(quad(40, 120, 80, 160), [300.0; 4], Color::BLUE);
        c.fill_quad_d(quad(50, 130, 90, 170), [200.0; 4], Color::new(1.0, 1.0, 0.0, 1.0));
        c.fill_quad_d(quad(60, 140, 100, 180), [250.0; 4], Color::new(1.0, 0.0, 1.0, 1.0));
        c.end_depth();
    }

    /// Mean absolute channel difference and the share of pixels whose
    /// channels differ by more than `tolerance`.
    fn compare(a: &[u8], b: &[u8], tolerance: u8) -> (f64, f64) {
        assert_eq!(a.len(), b.len());
        let (mut sum, mut far, mut n) = (0u64, 0u64, 0u64);
        for (p, q) in a.chunks_exact(4).zip(b.chunks_exact(4)) {
            let d = (0..3).map(|i| p[i].abs_diff(q[i])).max().unwrap();
            sum += d as u64;
            far += (d > tolerance) as u64;
            n += 1;
        }
        (sum as f64 / n as f64, far as f64 / n as f64)
    }

    /// The same draws through the software canvas and through the display
    /// list give the same pixels (a software Vulkan adapter such as lavapipe
    /// is enough; without any adapter the test passes without checking).
    #[test]
    #[ignore = "needs a graphics adapter (lavapipe: mesa-vulkan-drivers)"]
    fn recorded_frame_matches_software_canvas() {
        let Ok(mut gpu) = Presenter::offscreen((256, 192)) else { return };
        let mut rgba = Vec::new();
        for y in 0..4 {
            for x in 0..4 {
                rgba.extend_from_slice(&[if (x + y) % 2 == 0 { 255 } else { 0 }, if x < 2 { 200 } else { 40 }, if y < 2 { 90 } else { 230 }, 255]);
            }
        }
        let img = Arc::new(Image::from_rgba(4, 4, rgba));
        let mut cpu = Canvas::new(256, 192);
        scene(&mut cpu, &img);
        let mut rec = Canvas::new_recording(256, 192);
        scene(&mut rec, &img);
        let list = rec.finish();
        assert_eq!(list.uploads.len(), 1, "one image, uploaded once");
        if std::env::var_os("MW_GPU_DEBUG").is_some() {
            for op in &list.ops {
                eprintln!("[gpu] {op:?}");
            }
            for (i, v) in list.vertices.iter().enumerate().skip(list.vertices.len() - 12) {
                eprintln!("[gpu] v{i}: pos {:?} z {} uv {:?} color {:?}", v.pos, v.z, v.uv, v.color);
            }
            eprintln!("[gpu] indices tail {:?}", &list.indices[list.indices.len() - 18..]);
        }
        let out = gpu.render_to_rgba(&list).expect("readback");
        if std::env::var_os("MW_GPU_DEBUG").is_some() {
            let dump = |name: &str, rgba: &[u8]| std::fs::write(format!("/tmp/render/{name}.rgba"), rgba);
            let _ = dump("test_cpu", cpu.rgba8());
            let _ = dump("test_gpu", &out);
        }
        let (mean, far) = compare(cpu.rgba8(), &out, 8);
        eprintln!("gpu vs software: mean channel difference {mean:.3}, pixels off by more than 8: {:.3}%", far * 100.0);
        assert!(mean < 1.0, "mean channel difference {mean:.3}");
        assert!(far < 0.01, "{:.2}% of the pixels differ by more than 8", far * 100.0);
        // exact spots: the near quad hides the one behind it, the far one shows
        let px = |x: usize, y: usize| out[(y * 256 + x) * 4..][..3].to_vec();
        assert_eq!(px(70, 150), [255, 255, 0], "the nearest quad wins");
        assert_eq!(px(45, 125), [0, 0, 255], "the far quad shows where nothing covers it");
        assert_eq!(px(95, 175), [255, 0, 255], "the quad between shows beside the near one");
        assert_eq!(px(5, 30), [51, 102, 230], "the sky outside the clipped fill");
        assert_eq!(px(5, 10), [0, 255, 0], "the clipped fill");
        assert_eq!(px(15, 15), [0, 255, 0], "the clipped fill covers the translucent red");
    }

    /// The real world pass — cached terrain sections projected and lit on
    /// the GPU, clouds, fog — next to the software frame of the same scene
    /// (needs the assets and an adapter such as lavapipe; skips otherwise).
    #[test]
    #[ignore = "needs the assets and a graphics adapter (lavapipe: mesa-vulkan-drivers)"]
    fn world_frame_matches_software_canvas() {
        use crate::game::camera::CameraManager;
        use crate::game::def::DefManager;
        use crate::game::world::worldgen::ChunkGenerator;
        use crate::game::world::{World, WorldDesc};
        use crate::ogre::filesystem::FileSystem;
        use crate::ogre::math::Vec3;
        use crate::ogre::resource::TextureCache;
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        if !root.exists() {
            return;
        }
        let Ok(mut gpu) = Presenter::offscreen_no_mips((640, 360)) else { return };
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-render-data-gpu"));
        let mut defs = DefManager::new();
        defs.load_all(&mut fs);
        let mut textures = TextureCache::new(0);
        let terrgen = fs.read_bytes("terrgen.xml").unwrap_or_default();
        let gen = ChunkGenerator::for_map_id(&defs, crate::game::map_id::GROUND, 1, &terrgen);
        let mut world = World::new(WorldDesc::default(), gen);
        for x in -3i32..4 {
            for z in -3i32..4 {
                world.ensure_chunk(x, z, &defs);
            }
        }
        world.set_time_ticks(crate::game::world::DAY_TICKS / 2);
        let pos = Vec3::new(0.0, 7600.0, 0.0);
        let mut camera = CameraManager::default();
        camera.target = pos;
        camera.set_yaw(0.0);
        camera.set_pitch(18.0);
        camera.set_distance(650.0);
        camera.update();
        let mut renderer = crate::ogre::render::world::WorldRenderer::new();
        let actors: [crate::ogre::render::actor::ActorDraw; 0] = [];
        let mut cpu = Canvas::new(640, 360);
        cpu.begin_depth(640, 360);
        renderer.draw(&world, &camera, &defs, &mut cpu, &mut fs, &mut textures, 1.0, &actors);
        cpu.end_depth();
        let registry = std::rc::Rc::new(std::cell::RefCell::new(crate::ogre::render::TextureRegistry::new()));
        let mut rec = Canvas::new_recording_with(640, 360, registry.clone());
        rec.begin_depth(640, 360);
        renderer.draw(&world, &camera, &defs, &mut rec, &mut fs, &mut textures, 1.0, &actors);
        rec.end_depth();
        let list = rec.finish();
        let stats = list.stats();
        eprintln!("world frame: {} ops, {} draws, {} triangles, {} sections, {} texture uploads, {} section uploads", stats.ops, stats.draws, stats.triangles, stats.sections, list.uploads.len(), list.section_uploads.len());
        assert!(stats.sections > 10, "the terrain comes from cached sections");
        assert!(stats.draws < 10, "the terrain is a handful of section passes, not per-face draws");
        let out = gpu.render_to_rgba(&list).expect("readback");
        let (mean, far) = compare(cpu.rgba8(), &out, 16);
        eprintln!("world frame gpu vs software: mean channel difference {mean:.2}, pixels off by more than 16: {:.2}%", far * 100.0);
        assert!(mean < 6.0, "mean channel difference {mean:.2}");
        assert!(far < 0.08, "{:.2}% of the pixels differ by more than 16", far * 100.0);
        // the next frame reuses the cached terrain: no upload, the same draw count
        let mut rec = Canvas::new_recording_with(640, 360, registry);
        rec.begin_depth(640, 360);
        renderer.draw(&world, &camera, &defs, &mut rec, &mut fs, &mut textures, 1.05, &actors);
        rec.end_depth();
        let list = rec.finish();
        assert_eq!((list.uploads.len(), list.section_uploads.len()), (0, 0), "everything was uploaded with the first frame");
    }
}

