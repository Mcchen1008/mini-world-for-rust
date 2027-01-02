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
// `roleActions.csv`, "Avata … （默认）": 100100 stand, 100101 run (the only
// locomotion clip — walking uses it too), 100102 lie down, 100103 sit down,
// 100104 swim, 100105 attack, 100106 die, 100107 hurt. There is no jump clip:
// a jumping actor keeps the standing pose.
pub const ANIM_IDLE: u32 = 100_100;
pub const ANIM_WALK: u32 = 100_101;
pub const ANIM_RUN: u32 = 100_101;
pub const ANIM_JUMP: u32 = 100_100;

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
    /// Bind pose of every part (the overlays are drawn in it for bones the
    /// body does not have).
    pub bind_poses: Vec<Pose>,
    /// For every overlay part: the index of the body bone with the same name
    /// for each of its bones (`None` when the body has no such bone). The
    /// overlay `.omod` files ship their own copy of the skeleton, so they are
    /// posed by the body's animation instead of their embedded one.
    pub body_bone: Vec<Vec<Option<usize>>>,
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
    /// Full height of the actor box (the model is scaled to it); `pos` is
    /// the feet of the actor.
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
        let bind_poses: Vec<Pose> = parts.iter().map(|p| p.model.bind_pose()).collect();
        let body_bone: Vec<Vec<Option<usize>>> = parts
            .iter()
            .enumerate()
            .map(|(i, p)| {
                if i == 0 {
                    return Vec::new();
                }
                // bones are matched by name; the body's names are unique in
                // practice, so the first hit wins
                p.model.bones.iter().map(|b| parts[0].model.bones.iter().position(|bb| bb.name == b.name)).collect()
            })
            .collect();
        Some(Arc::new(DrawModel { parts, height, bind_poses, body_bone }))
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

/// Pose of an overlay part: the body's animated pose for every bone the two
/// skeletons share, the overlay's own bind pose for the rest.
pub fn overlay_pose(part_index: usize, dm: &DrawModel, body_pose: &Pose) -> Pose {
    let bind = &dm.bind_poses[part_index];
    let map = &dm.body_bone[part_index];
    map.iter().zip(bind.iter()).map(|(b, bind)| b.map(|j| body_pose[j]).unwrap_or(*bind)).collect()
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
        // `pos` is the actor's feet: the model stands on it
        Vec3::new(actor.pos.x + x * cy + z * sy, actor.pos.y + y, actor.pos.z - x * sy + z * cy)
    };
    // the body (first part) drives the skeleton; the overlay meshes of the
    // same folder (hair, clothes, face) are bound to copies of its bones and
    // follow the body's pose, so they stay glued to it while it animates
    let body_pose = dm.parts.first().map(|part| part_pose(part, actor));
    for (part_index, part) in dm.parts.iter().enumerate() {
        let owned;
        let pose: &Pose = match (&body_pose, part_index) {
            (Some(bp), 0) => bp,
            (Some(bp), _) => {
                owned = overlay_pose(part_index, dm, bp);
                &owned
            }
            _ => {
                owned = part_pose(part, actor);
                &owned
            }
        };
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

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ogre::render::model::mat_point;

    /// The hair / shirt / face overlays are bound to copies of the body's
    /// bones: with the body animating, the overlays have to take the body's
    /// pose for the shared bones instead of their own bind pose.
    /// Vertical extent of the skinned body (model units) for an idle and a
    /// walking actor: the feet have to stay at the box bottom the renderer
    /// places the model on (`pos.y - height / 2`).
    #[test]
    fn skinned_body_stands_on_the_ground() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        if !root.exists() {
            return;
        }
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-feet-test"));
        let mut textures = TextureCache::new(0);
        let dm = ModelCache::new().load(&mut fs, &mut textures, "player").expect("player model");
        let idle_top = body_extent(&dm, false, 0.0).1;
        for (moving, t) in [(false, 0.0), (true, 0.0), (true, 0.25), (true, 0.5), (true, 0.75)] {
            let actor = ActorDraw { id: 1, anim: None, pos: Vec3::new(0.0, 90.0, 0.0), yaw: 0.0, pitch: 0.0, height: 180.0, moving, running: false, airborne: false, model: "player".into(), state_time: t, tint: [1.0; 3] };
            let (lo, hi) = body_extent(&dm, moving, t);
            // the feet stay on the ground and the run clip is a run: the
            // body keeps its height (the lie-down clip, 100102, lies flat)
            assert!(lo > -15.0 && lo < 5.0, "moving {moving} t {t}: feet at {lo:.1}");
            assert!((hi - idle_top).abs() < 40.0 && hi > idle_top - 40.0, "moving {moving} t {t}: top at {hi:.1} (idle {idle_top:.1})");
        }
    }

    /// Lowest and highest skinned vertex of the body (model units) for an
    /// actor in the given movement state.
    fn body_extent(dm: &DrawModel, moving: bool, t: f32) -> (f32, f32) {
        let actor = ActorDraw { id: 1, anim: None, pos: Vec3::new(0.0, 0.0, 0.0), yaw: 0.0, pitch: 0.0, height: 180.0, moving, running: false, airborne: false, model: "player".into(), state_time: t, tint: [1.0; 3] };
        let pose = part_pose(&dm.parts[0], &actor);
        let (mut lo, mut hi) = (f32::MAX, f32::MIN);
        for mesh in &dm.parts[0].model.meshes {
            for sub in &mesh.subs {
                let (pos, _) = dm.parts[0].model.skin(sub, &pose);
                for p in &pos {
                    lo = lo.min(p.y);
                    hi = hi.max(p.y);
                }
            }
        }
        (lo, hi)
    }

    #[test]
    fn overlays_follow_the_body_pose() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        if !root.exists() {
            return;
        }
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-overlay-test"));
        let mut textures = TextureCache::new(0);
        let dm = ModelCache::new().load(&mut fs, &mut textures, "player").expect("player model");
        assert_eq!(dm.parts.len(), 4, "body + hair + shirt + face");
        let actor = ActorDraw {
            id: 1,
            anim: None,
            pos: Vec3::new(0.0, 90.0, 0.0),
            yaw: 0.0,
            pitch: 0.0,
            height: 180.0,
            moving: true,
            running: false,
            airborne: false,
            model: "player".to_string(),
            state_time: 0.3,
            tint: [1.0; 3],
        };
        let body = part_pose(&dm.parts[0], &actor);
        let body_head = dm.parts[0].model.bones.iter().position(|b| b.name == "Head").unwrap();
        let bind_head = mat_point(&dm.bind_poses[0][body_head], Vec3::ZERO);
        let moved = (mat_point(&body[body_head], Vec3::ZERO) - bind_head).length();
        assert!(moved > 1.0, "the walk pose barely moves the head ({moved})");
        for pi in 1..dm.parts.len() {
            let part = &dm.parts[pi];
            // most of the overlay skeleton is the body skeleton
            let shared = dm.body_bone[pi].iter().flatten().count();
            assert!(shared > 60, "part {pi}: only {shared} shared bones");
            let skin_bones: Vec<usize> = part.model.meshes.iter().flat_map(|m| m.subs.iter()).filter_map(|s| s.skin.as_ref()).flat_map(|s| s.bones.iter().copied()).collect();
            assert!(!skin_bones.is_empty() && skin_bones.iter().all(|&b| dm.body_bone[pi][b].is_some()), "part {pi}: skin bones missing from the body");
            let pose = overlay_pose(pi, &dm, &body);
            for b in &skin_bones {
                let body_bone = dm.body_bone[pi][*b].unwrap();
                for i in 0..4 {
                    for j in 0..4 {
                        assert!((pose[*b][i][j] - body[body_bone][i][j]).abs() < 1e-4, "part {pi} bone {} does not follow the body", part.model.bones[*b].name);
                    }
                }
            }
        }
    }
}
