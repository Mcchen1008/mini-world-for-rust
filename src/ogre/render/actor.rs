//! Drawing actor models (`.omod` + `.oanim`) into the world face list.

use std::collections::HashMap;
use std::sync::Arc;

use crate::game::camera::CameraBasis;
use crate::ogre::filesystem::FileSystem;
use crate::ogre::math::{Vec2, Vec3};
use crate::ogre::render::model::{Animation, Model, Pose};
use crate::ogre::render::texture::Tex;
use crate::ogre::render::world::{Face, FaceMode, FaceTexture};
use crate::ogre::resource::TextureCache;

/// Animation ids of `animmap.csv`.
pub const ANIM_IDLE: u32 = 100_100;
pub const ANIM_WALK: u32 = 100_101;
pub const ANIM_RUN: u32 = 100_102;
pub const ANIM_JUMP: u32 = 100_103;

/// One mesh file of a model with its textures and animations.
pub struct DrawPart {
    pub model: Arc<Model>,
    /// `None` where the diffuse texture is missing (flat colour).
    pub tex: Vec<Option<Arc<Tex>>>,
    /// Standalone animation files, then the animations embedded in the model.
    pub anims: Vec<Animation>,
}

/// A loaded model: the body and its overlay meshes (clothes, hair).
pub struct DrawModel {
    pub parts: Vec<DrawPart>,
    pub height: f32,
}

/// What the renderer needs to know about one actor.
pub struct ActorDraw {
    pub id: u32,
    /// Animation sequence requested by a script (`ModelView:playActorAnim`);
    /// `None` picks idle / walk / run / jump from the state.
    pub anim: Option<i32>,
    /// Centre of the actor box (engine units).
    pub pos: Vec3,
    pub yaw: f32,
    pub pitch: f32,
    /// Full height of the actor box (the model is scaled to it).
    pub height: f32,
    pub moving: bool,
    pub running: bool,
    pub airborne: bool,
    /// `player` or an entity directory name (`100001`).
    pub model: String,
    /// Seconds since the actor entered its current movement state.
    pub state_time: f32,
    pub tint: [f32; 3],
}

/// Lighting environment for actors (same values as the block faces).
#[derive(Clone, Copy)]
pub struct ActorLight {
    /// Ambient colour (sky light scaled by the time of day).
    pub ambient: [f32; 3],
    /// Torch light colour at the actor (already scaled).
    pub torch: [f32; 3],
    /// Direction towards the sun in world space.
    pub sun: Vec3,
    /// Fog colour and the distance (engine units) where it starts.
    pub fog_color: [f32; 3],
    pub fog_start: f32,
}

/// Model cache keyed by `player` or an entity id.
pub struct ModelCache {
    entries: HashMap<String, Option<Arc<DrawModel>>>,
}

impl Default for ModelCache {
    fn default() -> Self {
        Self::new()
    }
}

impl ModelCache {
    pub fn new() -> ModelCache {
        ModelCache { entries: HashMap::new() }
    }

    /// Load (and cache) a model; `None` is cached too so a missing model is
    /// only looked up once.
    pub fn load(&mut self, fs: &mut FileSystem, textures: &mut TextureCache, key: &str) -> Option<Arc<DrawModel>> {
        if let Some(e) = self.entries.get(key) {
            return e.clone();
        }
        let loaded = self.load_uncached(fs, textures, key);
        self.entries.insert(key.to_string(), loaded.clone());
        loaded
    }

    /// `res/entity/.../x.png` is shipped as `entity/.../x.png_` (a plain PNG
    /// with a suffix).
    fn texture(fs: &mut FileSystem, textures: &mut TextureCache, path: &str) -> Option<Arc<Tex>> {
        let p = path.strip_prefix("res/").or_else(|| path.strip_prefix("Res/")).unwrap_or(path);
        textures.load(fs, p).or_else(|| textures.load(fs, &format!("{p}_"))).map(|img| Arc::new(Tex::from_image(&img)))
    }

    fn load_part(fs: &mut FileSystem, textures: &mut TextureCache, omod: &str, oanims: &[String]) -> Option<DrawPart> {
        let data = fs.read_bytes(omod)?;
        let model = Arc::new(crate::ogre::render::model::parse_model(&data).map_err(|e| eprintln!("model {omod}: {e}")).ok()?);
        let mut tex = Vec::new();
        for mesh in &model.meshes {
            for sub in &mesh.subs {
                let t = if sub.texture.is_empty() { None } else { Self::texture(fs, textures, &sub.texture) };
                tex.push(t);
            }
        }
        let names: Vec<String> = model.bones.iter().map(|b| b.name.clone()).collect();
        let mut anims = Vec::new();
        for path in oanims {
            if let Some(data) = fs.read_bytes(path) {
                match crate::ogre::render::model::parse_animation_file(&data, &names) {
                    Ok(mut a) => {
                        model.fit_animation(&mut a);
                        anims.push(a);
                    }
                    Err(e) => eprintln!("animation {path}: {e}"),
                }
            }
        }
        anims.extend(model.anims.iter().cloned());
        Some(DrawPart { model, tex, anims })
    }

    fn load_uncached(&mut self, fs: &mut FileSystem, textures: &mut TextureCache, key: &str) -> Option<Arc<DrawModel>> {
        let (omods, oanim_dir): (Vec<String>, String) = if key == "player" {
            // the skin is the body plus the overlay meshes of the same folder
            let dir = "entity/player/player12";
            let mut omods = vec![format!("{dir}/body.omod")];
            for n in ["2", "3", "4"] {
                if fs.exists(&format!("{dir}/{n}.omod")) {
                    omods.push(format!("{dir}/{n}.omod"));
                }
            }
            (omods, "entity/player".to_string())
        } else {
            (vec![format!("entity/{key}/body.omod")], format!("entity/{key}"))
        };
        // standalone animations: the one whose bone translations fit the
        // skeleton's proportions is used (the player ships several for the
        // different body types)
        let mut candidates: Vec<String> = Vec::new();
        for name in ["body", "body01", "body02", "body03", "body04", "fbody", "fbody01"] {
            let p = format!("{oanim_dir}/{name}.oanim");
            if fs.exists(&p) {
                candidates.push(p);
            }
        }
        let mut parts = Vec::new();
        let mut height = 1.0f32;
        for (i, omod) in omods.iter().enumerate() {
            let mut part = Self::load_part(fs, textures, omod, if i == 0 { &candidates } else { &[] })?;
            if i == 0 {
                // keep the best fitting standalone animation (and the embedded one)
                let embedded = |a: &Animation| a.seqs.first().map(|s| s.id) == Some(0);
                let mut best: Option<usize> = None;
                let mut best_err = f32::MAX;
                for (k, a) in part.anims.iter().enumerate() {
                    if embedded(a) {
                        continue;
                    }
                    let err = part.model.fit_animation(&mut a.clone());
                    if err < best_err {
                        best_err = err;
                        best = Some(k);
                    }
                }
                part.anims = part.anims.into_iter().enumerate().filter(|(k, a)| Some(*k) == best || embedded(a)).map(|(_, a)| a).collect();
                height = (part.model.bbox_max.y - part.model.bbox_min.y).max(1.0);
            }
            parts.push(part);
        }
        Some(Arc::new(DrawModel { parts, height }))
    }
}

/// Pose of an actor for the current frame.
pub fn part_pose(part: &DrawPart, actor: &ActorDraw) -> Pose {
    if let Some(id) = actor.anim {
        for anim in &part.anims {
            if let Some(seq) = anim.sequence(id as u32) {
                return part.model.animate(Some(anim), seq, (actor.state_time * 1000.0) as i32);
            }
        }
    }
    let want = if actor.airborne { ANIM_JUMP } else if actor.running { ANIM_RUN } else if actor.moving { ANIM_WALK } else { ANIM_IDLE };
    for anim in &part.anims {
        if let Some(seq) = anim.sequence(want) {
            return part.model.animate(Some(anim), seq, (actor.state_time * 1000.0) as i32);
        }
    }
    match part.anims.first() {
        Some(a) if !a.seqs.is_empty() => part.model.animate(Some(a), 0, (actor.state_time * 1000.0) as i32),
        _ => part.model.bind_pose(),
    }
}

/// The models are authored facing `-z`; this turns them onto the actor's
/// forward axis (`+z` at yaw 0).
const MODEL_YAW_OFFSET: f32 = std::f32::consts::PI;

/// Push the skinned triangles of `dm` for `actor` into `faces`.
#[allow(clippy::too_many_arguments)]
pub fn push_actor(faces: &mut Vec<Face>, dm: &DrawModel, actor: &ActorDraw, basis: &CameraBasis, w: u32, h: u32, light: &ActorLight, skin_override: Option<&Arc<Tex>>, max_faces: usize) {
    let scale = actor.height / dm.height;
    let yaw = actor.yaw.to_radians() + MODEL_YAW_OFFSET;
    let (sy, cy) = yaw.sin_cos();
    let to_world = |v: Vec3| -> Vec3 {
        let (x, y, z) = (v.x * scale, v.y * scale, v.z * scale);
        Vec3::new(actor.pos.x + x * cy + z * sy, actor.pos.y - actor.height * 0.5 + y, actor.pos.z - x * sy + z * cy)
    };
    for part in &dm.parts {
        let pose = part_pose(part, actor);
        let mut sub_index = 0usize;
        for mesh in &part.model.meshes {
            for sub in &mesh.subs {
                let tex = part.tex.get(sub_index).cloned().flatten().or_else(|| skin_override.cloned());
                sub_index += 1;
                let (pos, nor) = part.model.skin(sub, &pose);
                let index = &sub.indices;
                let mut i = 0;
                while i + 2 < index.len() && faces.len() < max_faces {
                    let (a, b, c) = (index[i] as usize, index[i + 1] as usize, index[i + 2] as usize);
                    i += 3;
                    if a >= pos.len() || b >= pos.len() || c >= pos.len() {
                        continue;
                    }
                    let (wa, wb, wc) = (to_world(pos[a]), to_world(pos[b]), to_world(pos[c]));
                    let center = (wa + wb + wc) * (1.0 / 3.0);
                    let geo = (wb - wa).cross(wc - wa);
                    let geo_len = geo.length();
                    if geo_len < 1e-9 {
                        continue;
                    }
                    let geo = geo * (1.0 / geo_len);
                    let view = center - basis.eye;
                    let view_len = view.length();
                    // back-face culling; two sided materials keep both sides
                    if !sub.double_side && geo.dot(view) >= 0.0 {
                        continue;
                    }
                    let mut quad = [Vec2::new(0.0, 0.0); 4];
                    let mut z = [0.0f32; 4];
                    let mut shade = [[0.0f32; 3]; 4];
                    let mut ok = true;
                    for (k, (wp, vn)) in [(wa, nor[a]), (wb, nor[b]), (wc, nor[c])].into_iter().enumerate() {
                        let (px, py, pz) = basis.project(wp, w, h);
                        if px.is_nan() {
                            ok = false;
                            break;
                        }
                        quad[k] = Vec2::new(px, py);
                        z[k] = pz;
                        let diffuse = 0.58 + 0.42 * vn.dot(light.sun).max(0.0);
                        for ch in 0..3 {
                            shade[k][ch] = (light.ambient[ch] + light.torch[ch]) * diffuse * actor.tint[ch];
                        }
                    }
                    if !ok {
                        continue;
                    }
                    let fog = ((view_len - light.fog_start) / 60.0).clamp(0.0, 1.0);
                    quad[3] = quad[2];
                    z[3] = z[2];
                    shade[3] = shade[2];
                    let add = [light.fog_color[0] * fog, light.fog_color[1] * fog, light.fog_color[2] * fog];
                    for s in shade.iter_mut() {
                        for ch in 0..3 {
                            s[ch] *= 1.0 - fog;
                        }
                    }
                    let uv = [sub.verts[a].uv, sub.verts[b].uv, sub.verts[c].uv, sub.verts[c].uv];
                    faces.push(Face { z, quad, color: crate::ogre::render::Color::new(1.0, 1.0, 1.0, 1.0), shade, add, tri: true, tex: tex.clone().map(|tex| FaceTexture { tex, uv, mode: FaceMode::Cutout }) });
                }
            }
        }
    }
}
