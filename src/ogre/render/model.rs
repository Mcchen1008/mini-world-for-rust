//! `.omod` / `.oanim` actor models (the Ogre reflection serialization of the
//! original engine) and CPU skinning.
//!
//! Layout (decoded from `libAppPlayJNI.so`, see `tools/omod_dump.py`):
//! * container: magic `89 67 45 23`, `u16` version, `u16`, `u32` mode, then
//!   `readObject` records: `u16` class tag, `u8` name length, name.
//! * `ModelData`: `u32` mesh count, `MeshData`*, `SkeletonData`, `u32`
//!   animation count, `AnimationData`*, `u32`, `u16`, bbox min / max, `u8`,
//!   `u32` pair count, pairs.
//! * `MeshData`: name (the bone a rigid mesh is bound to), `u32` sub mesh
//!   count, `SubMeshData`*, two `Vector3`, `f32`, `u32`, `u8`.
//! * `SubMeshData`: `u32` x2, `IndexData` (inline), `VertexData` (inline),
//!   `Material`, `u32` extra count, `SkinPatch`*.
//! * `VertexData`: `VertexFormat` (`u32` count + packed `u32` elements), two
//!   `Vector3`, `u32` byte count, bytes.
//! * `Material`: name, template, `u32` param count, params (`u32` type, name,
//!   value; type 5 is a resource path).
//! * `SkinPatch`: `u32` x4, `u32` + `u16` bone list, `u32` + inverse bind
//!   matrices (row-major, row vectors: `v' = v * M`).
//! * `BoneData`: name, parent name, `u32` parent index, local `Matrix4`.
//! * `AnimationData`: trigger list, sequence list (`id, start ms, end ms,
//!   loop`), `BoneTrack`* (bone name, `u32`, three key frame arrays: position,
//!   rotation, scale). A key frame array is `u32` key count, keys
//!   `{control point count, start}`, control points (`Vector3`/`Quaternion`
//!   followed by `i32` frame in ms), `u32` sequence count, `{first, last}`.

use std::collections::HashMap;

use crate::ogre::math::Vec3;

/// Row-major 4x4 matrix for row vectors (`v' = v * m`, translation in row 3).
pub type Mat4 = [[f32; 4]; 4];

pub fn mat_identity() -> Mat4 {
    let mut m = [[0.0; 4]; 4];
    for i in 0..4 {
        m[i][i] = 1.0;
    }
    m
}

/// Row-vector product `a * b` (apply `a` first, then `b`).
pub fn mat_mul(a: &Mat4, b: &Mat4) -> Mat4 {
    let mut r = [[0.0; 4]; 4];
    for i in 0..4 {
        for j in 0..4 {
            r[i][j] = a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j];
        }
    }
    r
}

/// General 4x4 inverse (Gauss-Jordan with partial pivoting); the identity
/// when the matrix is singular.
pub fn mat_inverse(m: &Mat4) -> Mat4 {
    let mut a = *m;
    let mut inv = mat_identity();
    for col in 0..4 {
        // pivot
        let mut best = col;
        for r in col + 1..4 {
            if a[r][col].abs() > a[best][col].abs() {
                best = r;
            }
        }
        if a[best][col].abs() < 1e-9 {
            return mat_identity();
        }
        a.swap(col, best);
        inv.swap(col, best);
        let d = 1.0 / a[col][col];
        for j in 0..4 {
            a[col][j] *= d;
            inv[col][j] *= d;
        }
        for r in 0..4 {
            if r == col {
                continue;
            }
            let f = a[r][col];
            if f == 0.0 {
                continue;
            }
            for j in 0..4 {
                a[r][j] -= f * a[col][j];
                inv[r][j] -= f * inv[col][j];
            }
        }
    }
    inv
}

/// Transform a point (`w = 1`).
pub fn mat_point(m: &Mat4, v: Vec3) -> Vec3 {
    let x = [v.x, v.y, v.z, 1.0];
    let mut o = [0.0f32; 4];
    for j in 0..4 {
        o[j] = x[0] * m[0][j] + x[1] * m[1][j] + x[2] * m[2][j] + m[3][j];
    }
    Vec3::new(o[0], o[1], o[2])
}

/// Transform a direction (`w = 0`).
pub fn mat_dir(m: &Mat4, v: Vec3) -> Vec3 {
    let x = [v.x, v.y, v.z];
    let mut o = [0.0f32; 4];
    for j in 0..4 {
        o[j] = x[0] * m[0][j] + x[1] * m[1][j] + x[2] * m[2][j];
    }
    Vec3::new(o[0], o[1], o[2])
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Quat {
    pub x: f32,
    pub y: f32,
    pub z: f32,
    pub w: f32,
}

impl Default for Quat {
    fn default() -> Quat {
        Quat::IDENTITY
    }
}

impl Quat {
    pub const IDENTITY: Quat = Quat { x: 0.0, y: 0.0, z: 0.0, w: 1.0 };

    /// Normalised linear interpolation on the shorter arc.
    pub fn nlerp(a: Quat, b: Quat, t: f32) -> Quat {
        let mut b = b;
        if a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0.0 {
            b.x = -b.x;
            b.y = -b.y;
            b.z = -b.z;
            b.w = -b.w;
        }
        let q = Quat { x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t, w: a.w + (b.w - a.w) * t };
        let n = (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w).sqrt();
        if n < 1e-6 {
            return a;
        }
        Quat { x: q.x / n, y: q.y / n, z: q.z / n, w: q.w / n }
    }

    /// Rotation matrix for row vectors (the transposed column convention).
    pub fn matrix(&self) -> Mat4 {
        let (x, y, z, w) = (self.x, self.y, self.z, self.w);
        let mut m = mat_identity();
        m[0][0] = 1.0 - 2.0 * (y * y + z * z);
        m[1][0] = 2.0 * (x * y - z * w);
        m[2][0] = 2.0 * (x * z + y * w);
        m[0][1] = 2.0 * (x * y + z * w);
        m[1][1] = 1.0 - 2.0 * (x * x + z * z);
        m[2][1] = 2.0 * (y * z - x * w);
        m[0][2] = 2.0 * (x * z - y * w);
        m[1][2] = 2.0 * (y * z + x * w);
        m[2][2] = 1.0 - 2.0 * (x * x + y * y);
        m
    }
}

/// Scale, rotate, translate (row-vector order).
pub fn compose(pos: Vec3, rot: Quat, scale: Vec3) -> Mat4 {
    let r = rot.matrix();
    let mut m = r;
    for i in 0..3 {
        for j in 0..3 {
            m[i][j] = r[i][j] * match i {
                0 => scale.x,
                1 => scale.y,
                _ => scale.z,
            };
        }
    }
    m[3] = [pos.x, pos.y, pos.z, 1.0];
    m
}

#[derive(Clone, Copy, Debug)]
pub struct ModelVertex {
    pub pos: Vec3,
    pub normal: Vec3,
    pub uv: [f32; 2],
    /// Blend weights (0..255) and the indices into the skin patch bone list.
    pub weights: [u8; 4],
    pub bones: [u8; 4],
}

#[derive(Clone, Debug)]
pub struct SkinPatch {
    /// Skeleton indices used by the sub mesh, in patch order.
    pub bones: Vec<usize>,
    /// Inverse bind matrix per patch bone.
    pub inv_bind: Vec<Mat4>,
}

#[derive(Clone, Debug)]
pub struct SubMesh {
    pub verts: Vec<ModelVertex>,
    pub indices: Vec<u16>,
    /// Resource path of the diffuse texture (`/` separators), may be missing.
    pub texture: String,
    pub double_side: bool,
    pub skin: Option<SkinPatch>,
}

#[derive(Clone, Debug)]
pub struct Mesh {
    pub name: String,
    pub subs: Vec<SubMesh>,
}

#[derive(Clone, Debug)]
pub struct Bone {
    pub name: String,
    pub parent: i32,
    pub local: Mat4,
}

/// One key frame array: control points sorted by frame.
#[derive(Clone, Debug, Default)]
pub struct Track<T> {
    pub cps: Vec<(i32, T)>,
}

impl<T: Copy> Track<T> {
    pub fn is_empty(&self) -> bool {
        self.cps.is_empty()
    }

    /// Interpolated value at `frame` (linear for vectors, nlerp for quaternions).
    pub fn sample(&self, frame: i32, lerp: impl Fn(T, T, f32) -> T) -> Option<T> {
        let n = self.cps.len();
        if n == 0 {
            return None;
        }
        let (a, b) = if n == 1 || frame <= self.cps[0].0 {
            (self.cps[0], self.cps[0])
        } else if frame >= self.cps[n - 1].0 {
            (self.cps[n - 1], self.cps[n - 1])
        } else {
            let mut i = 0;
            while i + 1 < n && self.cps[i + 1].0 <= frame {
                i += 1;
            }
            (self.cps[i], self.cps[i + 1])
        };
        let span = b.0 - a.0;
        let t = if span <= 0 { 0.0 } else { (frame - a.0) as f32 / span as f32 };
        Some(lerp(a.1, b.1, t.clamp(0.0, 1.0)))
    }
}

fn lerp_vec3(a: Vec3, b: Vec3, t: f32) -> Vec3 {
    a + (b - a) * t
}

/// Position / rotation / scale tracks of one bone.
#[derive(Clone, Debug, Default)]
pub struct BoneTrack {
    pub pos: Track<Vec3>,
    pub rot: Track<Quat>,
    pub scale: Track<Vec3>,
}

impl BoneTrack {
    /// Local transform at `frame` (`None` when the bone has no keys at all).
    /// With `positions` off the animation only drives the rotations and the
    /// bone keeps its bind translation and scale (used for animation files
    /// that were authored for a differently proportioned skeleton).
    pub fn local(&self, frame: i32, bind: &Mat4, positions: bool) -> Option<Mat4> {
        if self.pos.is_empty() && self.rot.is_empty() && self.scale.is_empty() {
            return None;
        }
        let (bind_pos, bind_scale) = (Vec3::new(bind[3][0], bind[3][1], bind[3][2]), bind[0].row_len(&bind[1], &bind[2]));
        let pos = if positions { self.pos.sample(frame, lerp_vec3).unwrap_or(bind_pos) } else { bind_pos };
        let scale = if positions { self.scale.sample(frame, lerp_vec3).unwrap_or(Vec3::new(1.0, 1.0, 1.0)) } else { bind_scale };
        let rot = self.rot.sample(frame, Quat::nlerp).unwrap_or(Quat::IDENTITY);
        Some(compose(pos, rot, scale))
    }
}

trait RowLength {
    fn row_len(&self, b: &Self, c: &Self) -> Vec3;
}

impl RowLength for [f32; 4] {
    fn row_len(&self, b: &[f32; 4], c: &[f32; 4]) -> Vec3 {
        Vec3::new(
            (self[0] * self[0] + self[1] * self[1] + self[2] * self[2]).sqrt(),
            (b[0] * b[0] + b[1] * b[1] + b[2] * b[2]).sqrt(),
            (c[0] * c[0] + c[1] * c[1] + c[2] * c[2]).sqrt(),
        )
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Sequence {
    pub id: u32,
    pub start: i32,
    pub end: i32,
    pub looped: bool,
}

impl Sequence {
    /// Duration in ms (at least one).
    pub fn len_ms(&self) -> i32 {
        (self.end - self.start).max(1)
    }
}

#[derive(Clone, Debug, Default)]
pub struct Animation {
    pub seqs: Vec<Sequence>,
    /// Indexed by skeleton bone index.
    pub tracks: Vec<Option<BoneTrack>>,
    /// Whether the position / scale tracks match the skeleton's proportions.
    pub positions: bool,
}

impl Animation {
    /// The sequence with `id` (exact match first, then the one whose id
    /// differs only in the leading digit group).
    pub fn sequence(&self, id: u32) -> Option<usize> {
        self.seqs.iter().position(|s| s.id == id).or_else(|| self.seqs.iter().position(|s| s.id % 100_000 == id % 100_000))
    }
}

#[derive(Clone, Debug)]
pub struct Model {
    pub bones: Vec<Bone>,
    pub meshes: Vec<Mesh>,
    pub anims: Vec<Animation>,
    pub bbox_min: Vec3,
    pub bbox_max: Vec3,
    /// Inverse of every bone's bind global matrix (the vertices are authored
    /// in this pose, so a vertex is skinned as `v * bind_inverse * global(t)`).
    pub bind_inv: Vec<Mat4>,
}

/// Global (model space) bone matrices of a pose.
pub type Pose = Vec<Mat4>;

impl Model {
    /// Bind pose: the locals chained down the hierarchy.
    pub fn bind_pose(&self) -> Pose {
        let mut pose = vec![mat_identity(); self.bones.len()];
        for (i, b) in self.bones.iter().enumerate() {
            pose[i] = if b.parent >= 0 && (b.parent as usize) < i && self.bones[b.parent as usize].parent != i as i32 {
                mat_mul(&b.local, &pose[b.parent as usize])
            } else {
                b.local
            };
        }
        pose
    }

    /// Mean relative error between the animation's first control points and
    /// the bind translations (0 = same proportions). `positions` is switched
    /// off when this is large.
    pub fn fit_animation(&self, anim: &mut Animation) -> f32 {
        let mut err = 0.0f32;
        let mut n = 0;
        for (i, t) in anim.tracks.iter().enumerate() {
            let Some(t) = t else { continue };
            let Some(&(frame, p)) = t.pos.cps.first() else { continue };
            let bind = Vec3::new(self.bones[i].local[3][0], self.bones[i].local[3][1], self.bones[i].local[3][2]);
            let bind_len = bind.length().max(1.0);
            err += (p - bind).length() / bind_len;
            let _ = frame;
            n += 1;
        }
        let e = if n > 0 { err / n as f32 } else { 0.0 };
        anim.positions = e < 0.25;
        e
    }

    /// Pose of `anim` at `time` ms into sequence `seq` (bind locals for bones
    /// without tracks). Returns the bind pose when the animation is missing.
    pub fn animate(&self, anim: Option<&Animation>, seq: usize, time_ms: i32) -> Pose {
        let mut pose = vec![mat_identity(); self.bones.len()];
        let Some(anim) = anim.filter(|a| seq < a.seqs.len()) else { return self.bind_pose() };
        let s = &anim.seqs[seq];
        let frame = if s.looped { s.start + time_ms.rem_euclid(s.len_ms()) } else { s.start + time_ms.min(s.len_ms()) };
        for (i, b) in self.bones.iter().enumerate() {
            let local = anim.tracks.get(i).and_then(|t| t.as_ref()).and_then(|t| t.local(frame, &b.local, anim.positions)).unwrap_or(b.local);
            pose[i] = if b.parent >= 0 && (b.parent as usize) < i && self.bones[b.parent as usize].parent != i as i32 {
                mat_mul(&local, &pose[b.parent as usize])
            } else {
                local
            };
        }
        pose
    }

    /// Skin matrices per patch bone of a sub mesh. Row vectors apply the
    /// inverse bind matrix first (back into the bone's frame) and then the
    /// animated global matrix: `v' = v * bind_inverse * global(t)`. The two
    /// only commute in the bind pose, where the result is the identity either
    /// way, so a swapped order passes the bind-pose check and still scatters
    /// the vertices as soon as a bone moves. The patch's own inverse bind
    /// matrices differ from `bind_inverse` by one constant model transform
    /// (the mesh was exported in the skeleton's root frame), which cancels out
    /// in the relative form.
    pub fn skin_matrices(&self, skin: &SkinPatch, pose: &Pose) -> Vec<Mat4> {
        (0..skin.bones.len().min(skin.inv_bind.len()))
            .map(|k| {
                let b = skin.bones[k];
                let g = pose.get(b).copied().unwrap_or_else(mat_identity);
                let inv = self.bind_inv.get(b).copied().unwrap_or_else(mat_identity);
                mat_mul(&inv, &g)
            })
            .collect()
    }

    /// Skinned model-space positions and normals of a sub mesh.
    pub fn skin(&self, sub: &SubMesh, pose: &Pose) -> (Vec<Vec3>, Vec<Vec3>) {
        let mats = sub.skin.as_ref().map(|s| self.skin_matrices(s, pose));
        let mut pos = Vec::with_capacity(sub.verts.len());
        let mut nor = Vec::with_capacity(sub.verts.len());
        for v in &sub.verts {
            match &mats {
                None => {
                    pos.push(v.pos);
                    nor.push(v.normal);
                }
                Some(mats) => {
                    let mut p = Vec3::new(0.0, 0.0, 0.0);
                    let mut n = Vec3::new(0.0, 0.0, 0.0);
                    let mut total = 0.0f32;
                    for k in 0..4 {
                        let w = v.weights[k] as f32;
                        if w <= 0.0 {
                            continue;
                        }
                        let Some(m) = mats.get(v.bones[k] as usize) else { continue };
                        p = p + mat_point(m, v.pos) * w;
                        n = n + mat_dir(m, v.normal) * w;
                        total += w;
                    }
                    if total <= 0.0 {
                        pos.push(v.pos);
                        nor.push(v.normal);
                    } else {
                        let inv = 1.0 / total;
                        pos.push(p * inv);
                        let nn = n * inv;
                        let l = nn.length();
                        nor.push(if l > 1e-6 { nn * (1.0 / l) } else { v.normal });
                    }
                }
            }
        }
        (pos, nor)
    }
}

struct Reader<'a> {
    d: &'a [u8],
    p: usize,
}

impl<'a> Reader<'a> {
    fn take(&mut self, n: usize) -> Result<&'a [u8], String> {
        if n > self.d.len() - self.p.min(self.d.len()) {
            return Err(format!("omod: unexpected end at {:#x} (+{})", self.p, n));
        }
        let s = &self.d[self.p..self.p + n];
        self.p += n;
        Ok(s)
    }
    fn u8(&mut self) -> Result<u8, String> {
        Ok(self.take(1)?[0])
    }
    fn u16(&mut self) -> Result<u16, String> {
        let b = self.take(2)?;
        Ok(u16::from_le_bytes([b[0], b[1]]))
    }
    fn u32(&mut self) -> Result<u32, String> {
        let b = self.take(4)?;
        Ok(u32::from_le_bytes([b[0], b[1], b[2], b[3]]))
    }
    fn f32(&mut self) -> Result<f32, String> {
        Ok(f32::from_bits(self.u32()?))
    }
    fn vec3(&mut self) -> Result<Vec3, String> {
        let (x, y, z) = (self.f32()?, self.f32()?, self.f32()?);
        Ok(Vec3::new(x, y, z))
    }
    fn mat4(&mut self) -> Result<Mat4, String> {
        let mut m = [[0.0; 4]; 4];
        for row in m.iter_mut() {
            for v in row.iter_mut() {
                *v = self.f32()?;
            }
        }
        Ok(m)
    }
    fn fixed_string(&mut self) -> Result<String, String> {
        let n = self.u16()? as usize;
        let b = self.take(n)?;
        Ok(String::from_utf8_lossy(b).into_owned())
    }
    /// `readObject` record: returns the class name.
    fn object(&mut self) -> Result<String, String> {
        let _tag = self.u16()?;
        let n = self.u8()? as usize;
        let b = self.take(n)?;
        Ok(String::from_utf8_lossy(b).into_owned())
    }
    fn count(&mut self, max: usize) -> Result<usize, String> {
        let n = self.u32()? as usize;
        if n > max {
            return Err(format!("omod: implausible count {} at {:#x}", n, self.p - 4));
        }
        Ok(n)
    }
}

/// Byte sizes of the vertex element types (`VertexElement::getTypeSize`).
const VERTEX_TYPE_SIZE: [usize; 10] = [4, 8, 12, 16, 4, 2, 4, 6, 8, 4];
/// Byte sizes of the material parameter types (`MaterialParam::getValueSize`).
const PARAM_TYPE_SIZE: [usize; 9] = [4, 8, 12, 16, 0, 0, 16, 64, 4];

/// (byte offset, type, semantic) of every vertex element.
fn parse_vertex_format(r: &mut Reader) -> Result<Vec<(usize, u8, u8)>, String> {
    let n = r.count(32)?;
    let mut elems = Vec::with_capacity(n);
    for _ in 0..n {
        let e = r.u32()?;
        let ty = ((e >> 12) & 0xff) as u8;
        let offset = ((e >> 4) & 0xff) as usize;
        let semantic = ((e >> 20) & 0xff) as u8;
        elems.push((offset, ty, semantic));
    }
    Ok(elems)
}

fn vertex_stride(elems: &[(usize, u8, u8)]) -> usize {
    elems.iter().map(|(_, ty, _)| VERTEX_TYPE_SIZE.get(*ty as usize).copied().unwrap_or(4)).sum()
}

fn parse_vertex_data(r: &mut Reader) -> Result<Vec<ModelVertex>, String> {
    let elems = parse_vertex_format(r)?;
    let _bbox_min = r.vec3()?;
    let _bbox_max = r.vec3()?;
    let bytes = r.count(64 << 20)?;
    let data = r.take(bytes)?;
    let stride = vertex_stride(&elems).max(1);
    let n = bytes / stride;
    let f32_at = |i: usize| f32::from_le_bytes([data[i], data[i + 1], data[i + 2], data[i + 3]]);
    let mut verts = Vec::with_capacity(n);
    for v in 0..n {
        let base = v * stride;
        let mut out = ModelVertex { pos: Vec3::new(0.0, 0.0, 0.0), normal: Vec3::new(0.0, 0.0, 0.0), uv: [0.0, 0.0], weights: [255, 0, 0, 0], bones: [0, 0, 0, 0] };
        for &(offset, ty, semantic) in &elems {
            let size = VERTEX_TYPE_SIZE.get(ty as usize).copied().unwrap_or(4);
            let i = base + offset;
            if i + size > data.len() {
                break;
            }
            match (semantic, ty) {
                (1, _) => out.pos = Vec3::new(f32_at(i), f32_at(i + 4), f32_at(i + 8)),
                (4, _) => out.normal = Vec3::new(f32_at(i), f32_at(i + 4), f32_at(i + 8)),
                (7, _) if size >= 8 => out.uv = [f32_at(i), f32_at(i + 4)],
                (2, _) if size >= 4 => out.weights = [data[i], data[i + 1], data[i + 2], data[i + 3]],
                (3, _) if size >= 4 => out.bones = [data[i], data[i + 1], data[i + 2], data[i + 3]],
                _ => {}
            }
        }
        verts.push(out);
    }
    Ok(verts)
}

fn parse_material(r: &mut Reader) -> Result<(String, bool), String> {
    let name = r.object()?;
    if name != "Material" {
        return Err(format!("omod: expected Material, got {}", name));
    }
    let _name = r.fixed_string()?;
    let _template = r.fixed_string()?;
    let n = r.count(256)?;
    let mut texture = String::new();
    let mut double_side = false;
    for _ in 0..n {
        let ty = r.u32()? as usize;
        let pname = r.fixed_string()?;
        if ty == 5 {
            let path = r.fixed_string()?;
            if pname == "g_DiffuseTex" {
                texture = path.replace('\\', "/");
            }
        } else {
            let size = PARAM_TYPE_SIZE.get(ty).copied().unwrap_or(0);
            let value = r.take(size)?;
            if pname == "DOUBLE_SIDE" && value.first().copied().unwrap_or(0) != 0 {
                double_side = true;
            }
        }
    }
    Ok((texture, double_side))
}

fn parse_skin_patch(r: &mut Reader) -> Result<SkinPatch, String> {
    let _a = r.u32()?;
    let _b = r.u32()?;
    let _c = r.u32()?;
    let _d = r.u32()?;
    let nb = r.count(4096)?;
    let mut bones = Vec::with_capacity(nb);
    for _ in 0..nb {
        bones.push(r.u16()? as usize);
    }
    let nm = r.count(4096)?;
    let mut inv_bind = Vec::with_capacity(nm);
    for _ in 0..nm {
        inv_bind.push(r.mat4()?);
    }
    Ok(SkinPatch { bones, inv_bind })
}

fn parse_sub_mesh(r: &mut Reader) -> Result<SubMesh, String> {
    let name = r.object()?;
    if name != "SubMeshData" {
        return Err(format!("omod: expected SubMeshData, got {}", name));
    }
    let _a = r.u32()?;
    let _b = r.u32()?;
    // IndexData (inline)
    let ni = r.count(1 << 22)?;
    let mut indices = Vec::with_capacity(ni);
    for _ in 0..ni {
        indices.push(r.u16()?);
    }
    let _i1 = r.u32()?;
    let _i2 = r.u32()?;
    let verts = parse_vertex_data(r)?;
    let (texture, double_side) = parse_material(r)?;
    let extra = r.count(16)?;
    let mut skin = None;
    for _ in 0..extra {
        let kind = r.object()?;
        if kind == "SkinPatch" {
            skin = Some(parse_skin_patch(r)?);
        } else {
            return Err(format!("omod: unknown sub mesh object {}", kind));
        }
    }
    Ok(SubMesh { verts, indices, texture, double_side, skin })
}

fn parse_mesh(r: &mut Reader) -> Result<Mesh, String> {
    let name = r.object()?;
    if name != "MeshData" {
        return Err(format!("omod: expected MeshData, got {}", name));
    }
    let mesh_name = r.fixed_string()?;
    let n = r.count(256)?;
    let mut subs = Vec::with_capacity(n);
    for _ in 0..n {
        subs.push(parse_sub_mesh(r)?);
    }
    let _min = r.vec3()?;
    let _max = r.vec3()?;
    let _f = r.f32()?;
    let _u = r.u32()?;
    let _b = r.u8()?;
    Ok(Mesh { name: mesh_name, subs })
}

fn parse_key_array<T>(r: &mut Reader, mut elem: impl FnMut(&mut Reader) -> Result<T, String>) -> Result<Track<T>, String> {
    let nk = r.count(65536)?;
    let mut cp_count = 0usize;
    for k in 0..nk {
        let a = r.u32()? as usize;
        let _start = r.u32()?;
        if k == 0 {
            cp_count = a;
        }
    }
    if cp_count > 1 << 20 {
        return Err(format!("omod: implausible key count {} at {:#x}", cp_count, r.p));
    }
    let mut cps = Vec::with_capacity(cp_count);
    for _ in 0..cp_count {
        let value = elem(r)?;
        let frame = r.u32()? as i32;
        // the closing control point carries frame 0 and repeats the last pose
        if frame > 0 {
            cps.push((frame, value));
        }
    }
    cps.sort_by_key(|c| c.0);
    let nseq = r.count(65536)?;
    for _ in 0..nseq {
        r.u32()?;
        r.u32()?;
    }
    Ok(Track { cps })
}

/// Animation with tracks keyed by bone name (before the skeleton is known).
struct RawAnimation {
    seqs: Vec<Sequence>,
    tracks: Vec<(String, BoneTrack)>,
}

fn parse_animation_raw(r: &mut Reader) -> Result<RawAnimation, String> {
    let name = r.object()?;
    if name != "AnimationData" {
        return Err(format!("omod: expected AnimationData, got {}", name));
    }
    let ntrig = r.count(65536)?;
    r.take(8 * ntrig)?;
    let nseq = r.count(65536)?;
    let mut seqs = Vec::with_capacity(nseq);
    for _ in 0..nseq {
        let id = r.u32()?;
        let start = r.u32()? as i32;
        let end = r.u32()? as i32;
        let looped = r.u32()? != 0;
        seqs.push(Sequence { id, start, end, looped });
    }
    let ntracks = r.count(4096)?;
    let mut tracks = Vec::with_capacity(ntracks);
    for _ in 0..ntracks {
        let kind = r.object()?;
        if kind != "BoneTrack" {
            return Err(format!("omod: expected BoneTrack, got {}", kind));
        }
        let bone = r.fixed_string()?;
        let _flags = r.u32()?;
        let pos = parse_key_array(r, |r| r.vec3())?;
        let rot = parse_key_array(r, |r| {
            let (x, y, z, w) = (r.f32()?, r.f32()?, r.f32()?, r.f32()?);
            Ok(Quat { x, y, z, w })
        })?;
        let scale = parse_key_array(r, |r| r.vec3())?;
        tracks.push((bone, BoneTrack { pos, rot, scale }));
    }
    Ok(RawAnimation { seqs, tracks })
}

impl RawAnimation {
    fn into_indexed(self, bone_count: usize, index: &HashMap<String, usize>) -> Animation {
        let mut tracks: Vec<Option<BoneTrack>> = vec![None; bone_count];
        for (name, t) in self.tracks {
            if let Some(&i) = index.get(&name) {
                tracks[i] = Some(t);
            }
        }
        Animation { seqs: self.seqs, tracks, positions: true }
    }
}

/// Parse an `.oanim` file (a bare `AnimationData` after the container header).
pub fn parse_animation_file(data: &[u8], bone_names: &[String]) -> Result<Animation, String> {
    let mut r = Reader { d: data, p: 0 };
    if r.take(4)? != [0x89, 0x67, 0x45, 0x23] {
        return Err("oanim: bad magic".into());
    }
    let _version = r.u16()?;
    let _zero = r.u16()?;
    let _mode = r.u32()?;
    let raw = parse_animation_raw(&mut r)?;
    let index: HashMap<String, usize> = bone_names.iter().enumerate().map(|(i, n)| (n.clone(), i)).collect();
    Ok(raw.into_indexed(bone_names.len(), &index))
}

/// Parse an `.omod` model file.
pub fn parse_model(data: &[u8]) -> Result<Model, String> {
    let mut r = Reader { d: data, p: 0 };
    if r.take(4)? != [0x89, 0x67, 0x45, 0x23] {
        return Err("omod: bad magic".into());
    }
    let _version = r.u16()?;
    let _zero = r.u16()?;
    let _mode = r.u32()?;
    let root = r.object()?;
    if root != "ModelData" {
        return Err(format!("omod: unexpected root object {}", root));
    }
    let nmesh = r.count(256)?;
    let mut meshes = Vec::with_capacity(nmesh);
    for _ in 0..nmesh {
        meshes.push(parse_mesh(&mut r)?);
    }
    let name = r.object()?;
    if name != "SkeletonData" {
        return Err(format!("omod: expected SkeletonData, got {}", name));
    }
    let n = r.count(4096)?;
    let mut bones = Vec::with_capacity(n);
    for _ in 0..n {
        let kind = r.object()?;
        if kind != "BoneData" {
            return Err(format!("omod: expected BoneData, got {}", kind));
        }
        let bname = r.fixed_string()?;
        let _parent_name = r.fixed_string()?;
        let parent = r.u32()? as i32;
        let local = r.mat4()?;
        bones.push(Bone { name: bname, parent, local });
    }
    let nanim = r.count(64)?;
    let mut raw_anims = Vec::with_capacity(nanim);
    for _ in 0..nanim {
        raw_anims.push(parse_animation_raw(&mut r)?);
    }
    let index: HashMap<String, usize> = bones.iter().enumerate().map(|(i, b)| (b.name.clone(), i)).collect();
    let anims = raw_anims.into_iter().map(|a| a.into_indexed(bones.len(), &index)).collect();
    let _x = r.u32()?;
    let _y = r.u16()?;
    let bbox_min = r.vec3()?;
    let bbox_max = r.vec3()?;
    let _flag = r.u8()?;
    let npairs = r.count(4096)?;
    for _ in 0..npairs {
        r.u32()?;
        r.u32()?;
    }
    let bind_inv = Vec::with_capacity(bones.len());
    let mut model = Model { bones, meshes, anims, bbox_min, bbox_max, bind_inv };
    model.bind_inv = model.bind_pose().iter().map(mat_inverse).collect();
    Ok(model)
}

/// Diffuse textures referenced by a model, in mesh order.
pub fn model_textures(model: &Model) -> Vec<String> {
    let mut out = Vec::new();
    for mesh in &model.meshes {
        for sub in &mesh.subs {
            out.push(sub.texture.clone());
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn assets() -> Option<std::path::PathBuf> {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        root.exists().then_some(root)
    }

    fn near(a: Vec3, b: Vec3, eps: f32) -> bool {
        (a.x - b.x).abs() < eps && (a.y - b.y).abs() < eps && (a.z - b.z).abs() < eps
    }

    #[test]
    fn player_model_binds_to_its_skeleton() {
        let Some(root) = assets() else { return };
        let data = std::fs::read(root.join("entity/player/player12/body.omod")).unwrap();
        let model = parse_model(&data).expect("player model");
        assert_eq!(model.meshes.len(), 2);
        assert_eq!(model.bones.len(), 194);
        assert_eq!(model.anims.len(), 1);
        let body = model.meshes.iter().find(|m| m.subs.iter().any(|s| s.skin.is_some())).expect("skinned mesh");
        let sub = &body.subs[0];
        let skin = sub.skin.as_ref().unwrap();
        assert_eq!(sub.verts.len(), 895);
        assert_eq!(skin.bones.len(), 19);
        let pose = model.bind_pose();
        for m in model.skin_matrices(skin, &pose) {
            for i in 0..4 {
                for j in 0..4 {
                    let e = if i == j { 1.0 } else { 0.0 };
                    assert!((m[i][j] - e).abs() < 2e-3, "skin matrix not identity: {:?}", m);
                }
            }
        }
        // for the player the patch stores the plain inverse bind matrices
        for k in 0..skin.bones.len() {
            let inv = &model.bind_inv[skin.bones[k]];
            for i in 0..4 {
                for j in 0..4 {
                    assert!((inv[i][j] - skin.inv_bind[k][i][j]).abs() < 2e-2, "patch matrix {} differs", k);
                }
            }
        }
        // the embedded default animation reproduces the bind pose
        let anim = model.animate(model.anims.first(), 0, 1033);
        let pelvis = model.bones.iter().position(|b| b.name == "Bip01 Pelvis").unwrap();
        assert!(near(mat_point(&anim[pelvis], Vec3::new(0.0, 0.0, 0.0)), mat_point(&pose[pelvis], Vec3::new(0.0, 0.0, 0.0)), 1.0));
        let head = model.bones.iter().position(|b| b.name == "Head").unwrap();
        assert!(near(mat_point(&anim[head], Vec3::new(0.0, 0.0, 0.0)), mat_point(&pose[head], Vec3::new(0.0, 0.0, 0.0)), 1.5));
        // skinning in the bind pose leaves the vertices where they are
        let (pos, _) = model.skin(sub, &pose);
        assert!(near(pos[0], sub.verts[0].pos, 0.05));
        assert!(pos.iter().zip(&sub.verts).all(|(a, b)| near(*a, b.pos, 0.05)));
    }

    /// In the bind pose both multiplication orders give the identity, so the
    /// bind-pose test cannot tell them apart: with an animated pose a vertex
    /// bound to one bone has to stay at its bind-pose distance from that bone.
    #[test]
    fn skinning_keeps_rigid_bones_rigid() {
        let Some(root) = assets() else { return };
        let model = parse_model(&std::fs::read(root.join("entity/player/player12/body.omod")).unwrap()).expect("player model");
        let data = std::fs::read(root.join("entity/player/body.oanim")).unwrap();
        let names = model.bones.iter().map(|b| b.name.clone()).collect::<Vec<_>>();
        let mut anim = parse_animation_file(&data, &names).expect("oanim");
        model.fit_animation(&mut anim);
        let seq = anim.sequence(crate::ogre::render::actor::ANIM_WALK).expect("walk sequence");
        let origin = Vec3::new(0.0, 0.0, 0.0);
        let bind = model.bind_pose();
        for time_ms in [0, 300] {
            let pose = model.animate(Some(&anim), seq, time_ms);
            let sub = model.meshes.iter().flat_map(|m| m.subs.iter()).find(|s| s.skin.is_some()).expect("skinned mesh");
            let skin = sub.skin.as_ref().unwrap();
            let (pos, _) = model.skin(sub, &pose);
            // the pose has to differ from the bind pose for the check to mean anything
            let hand = model.bones.iter().position(|b| b.name == "Bip01 L Hand").unwrap();
            let moved = (mat_point(&pose[hand], origin) - mat_point(&bind[hand], origin)).length();
            assert!(moved > 5.0, "hand only moved {moved}");
            let mut checked = 0;
            for (v, p) in sub.verts.iter().zip(&pos) {
                let Some(k) = (0..4).find(|&k| v.weights[k] == 255) else { continue };
                let b = skin.bones[v.bones[k] as usize];
                let r_bind = (v.pos - mat_point(&bind[b], origin)).length();
                let r_anim = (*p - mat_point(&pose[b], origin)).length();
                assert!((r_bind - r_anim).abs() < 0.05, "{}: vertex drifted from {} to {}", model.bones[b].name, r_bind, r_anim);
                checked += 1;
            }
            assert!(checked > 400, "only {checked} rigid vertices");
        }
    }

    #[test]
    fn mob_models_parse() {
        let Some(root) = assets() else { return };
        for id in ["100001", "100003", "100007", "100008"] {
            let path = root.join(format!("entity/{id}/body.omod"));
            let Ok(data) = std::fs::read(&path) else { continue };
            let model = parse_model(&data).unwrap_or_else(|e| panic!("{id}: {e}"));
            assert!(!model.bones.is_empty(), "{id} has no bones");
            assert!(model.meshes.iter().flat_map(|m| m.subs.iter()).all(|s| !s.indices.is_empty()), "{id} has empty sub meshes");
            let pose = model.bind_pose();
            for mesh in &model.meshes {
                for sub in &mesh.subs {
                    if let Some(skin) = &sub.skin {
                        // the relative skin matrix is the identity in the bind pose
                        for m in model.skin_matrices(skin, &pose) {
                            for i in 0..4 {
                                for j in 0..4 {
                                    let e = if i == j { 1.0 } else { 0.0 };
                                    // f32 inverses of long bone chains (the dragon's tail tip
                                    // sits ~100 units out) drift by a thousandth
                                    assert!((m[i][j] - e).abs() < 5e-3, "{id}: skin matrix not identity");
                                }
                            }
                        }
                        // every patch bone must be a valid skeleton index
                        assert!(skin.bones.iter().all(|&b| b < model.bones.len()), "{id}: patch bone out of range");
                    }
                }
            }
        }
    }

    #[test]
    fn player_animation_file_parses() {
        let Some(root) = assets() else { return };
        let model = parse_model(&std::fs::read(root.join("entity/player/player12/body.omod")).unwrap()).unwrap();
        let data = std::fs::read(root.join("entity/player/body.oanim")).unwrap();
        let anim = parse_animation_file(&data, &model.bones.iter().map(|b| b.name.clone()).collect::<Vec<_>>()).expect("oanim");
        assert_eq!(anim.seqs.len(), 60);
        assert!(anim.tracks.iter().filter(|t| t.is_some()).count() >= 40);
        let pose = model.animate(Some(&anim), 0, 33);
        let head = model.bones.iter().position(|b| b.name == "Head").unwrap();
        let p = mat_point(&pose[head], Vec3::new(0.0, 0.0, 0.0));
        assert!(p.y > 50.0 && p.y < 220.0, "head at {:?}", p);
    }
}
