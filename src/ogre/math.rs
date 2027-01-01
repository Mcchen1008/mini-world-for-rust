//! Math primitives (`Ogre::Matrix4`, `Ogre::Quaternion`, `Ogre::Vector3`,
//! `Ogre::ColourValue`, `Ogre::AxisAlignedBox`, `Ogre::Ray`, `Ogre::Plane`).
//!
//! Single precision like the original engine. Block space in MiniWorld uses
//! "centi-units": one block is 100 units (`BLOCK_SIZE = 100` in Lua).

use std::ops::{Add, AddAssign, Div, Mul, MulAssign, Neg, Sub, SubAssign};

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Vec2 {
    pub x: f32,
    pub y: f32,
}

impl Vec2 {
    pub const ZERO: Vec2 = Vec2 { x: 0.0, y: 0.0 };
    pub const ONE: Vec2 = Vec2 { x: 1.0, y: 1.0 };

    pub const fn new(x: f32, y: f32) -> Self {
        Vec2 { x, y }
    }
    pub fn from_angle(radians: f32) -> Self {
        Vec2 { x: radians.cos(), y: radians.sin() }
    }
    pub fn dot(self, o: Vec2) -> f32 {
        self.x * o.x + self.y * o.y
    }
    pub fn length(self) -> f32 {
        self.dot(self).sqrt()
    }
    pub fn normalize(self) -> Vec2 {
        let l = self.length();
        if l > 0.0 { Vec2::new(self.x / l, self.y / l) } else { self }
    }
    pub fn perp(self) -> Vec2 {
        Vec2::new(-self.y, self.x)
    }
}

impl Add for Vec2 {
    type Output = Vec2;
    fn add(self, o: Vec2) -> Vec2 {
        Vec2::new(self.x + o.x, self.y + o.y)
    }
}
impl Sub for Vec2 {
    type Output = Vec2;
    fn sub(self, o: Vec2) -> Vec2 {
        Vec2::new(self.x - o.x, self.y - o.y)
    }
}
impl Mul<f32> for Vec2 {
    type Output = Vec2;
    fn mul(self, s: f32) -> Vec2 {
        Vec2::new(self.x * s, self.y * s)
    }
}
impl Neg for Vec2 {
    type Output = Vec2;
    fn neg(self) -> Vec2 {
        Vec2::new(-self.x, -self.y)
    }
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Vec3 {
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

impl Vec3 {
    pub const ZERO: Vec3 = Vec3 { x: 0.0, y: 0.0, z: 0.0 };
    pub const ONE: Vec3 = Vec3 { x: 1.0, y: 1.0, z: 1.0 };
    /// MiniWorld is Y-up: this is the "up" axis of the world.
    pub const UP: Vec3 = Vec3 { x: 0.0, y: 1.0, z: 0.0 };
    pub const UNIT_X: Vec3 = Vec3 { x: 1.0, y: 0.0, z: 0.0 };
    pub const UNIT_Y: Vec3 = Vec3 { x: 0.0, y: 1.0, z: 0.0 };
    pub const UNIT_Z: Vec3 = Vec3 { x: 0.0, y: 0.0, z: 1.0 };

    pub const fn new(x: f32, y: f32, z: f32) -> Self {
        Vec3 { x, y, z }
    }
    pub fn splat(v: f32) -> Self {
        Vec3::new(v, v, v)
    }
    pub fn from_ints(x: i32, y: i32, z: i32) -> Self {
        Vec3::new(x as f32, y as f32, z as f32)
    }
    pub fn dot(self, o: Vec3) -> f32 {
        self.x * o.x + self.y * o.y + self.z * o.z
    }
    pub fn cross(self, o: Vec3) -> Vec3 {
        Vec3::new(
            self.y * o.z - self.z * o.y,
            self.z * o.x - self.x * o.z,
            self.x * o.y - self.y * o.x,
        )
    }
    pub fn length(self) -> f32 {
        self.dot(self).sqrt()
    }
    pub fn length_sq(self) -> f32 {
        self.dot(self)
    }
    pub fn distance(self, o: Vec3) -> f32 {
        (self - o).length()
    }
    pub fn normalize(self) -> Vec3 {
        let l = self.length();
        if l > 0.0 { Vec3::new(self.x / l, self.y / l, self.z / l) } else { self }
    }
    /// Yaw/pitch to a look direction (degrees, MiniWorld convention: yaw
    /// around Y, pitch up positive).
    pub fn from_yaw_pitch(yaw_deg: f32, pitch_deg: f32) -> Vec3 {
        let (sy, cy) = yaw_deg.to_radians().sin_cos();
        let (sp, cp) = pitch_deg.to_radians().sin_cos();
        Vec3::new(sy * cp, sp, cy * cp)
    }
    pub fn min(self, o: Vec3) -> Vec3 {
        Vec3::new(self.x.min(o.x), self.y.min(o.y), self.z.min(o.z))
    }
    pub fn max(self, o: Vec3) -> Vec3 {
        Vec3::new(self.x.max(o.x), self.y.max(o.y), self.z.max(o.z))
    }
    pub fn lerp(self, o: Vec3, t: f32) -> Vec3 {
        self + (o - self) * t
    }
    pub fn abs(self) -> Vec3 {
        Vec3::new(self.x.abs(), self.y.abs(), self.z.abs())
    }
}

impl Add for Vec3 {
    type Output = Vec3;
    fn add(self, o: Vec3) -> Vec3 {
        Vec3::new(self.x + o.x, self.y + o.y, self.z + o.z)
    }
}
impl Sub for Vec3 {
    type Output = Vec3;
    fn sub(self, o: Vec3) -> Vec3 {
        Vec3::new(self.x - o.x, self.y - o.y, self.z - o.z)
    }
}
impl Mul<f32> for Vec3 {
    type Output = Vec3;
    fn mul(self, s: f32) -> Vec3 {
        Vec3::new(self.x * s, self.y * s, self.z * s)
    }
}
impl Div<f32> for Vec3 {
    type Output = Vec3;
    fn div(self, s: f32) -> Vec3 {
        Vec3::new(self.x / s, self.y / s, self.z / s)
    }
}
impl Neg for Vec3 {
    type Output = Vec3;
    fn neg(self) -> Vec3 {
        Vec3::new(-self.x, -self.y, -self.z)
    }
}
impl AddAssign for Vec3 {
    fn add_assign(&mut self, o: Vec3) {
        *self = *self + o;
    }
}
impl SubAssign for Vec3 {
    fn sub_assign(&mut self, o: Vec3) {
        *self = *self - o;
    }
}
impl MulAssign<f32> for Vec3 {
    fn mul_assign(&mut self, s: f32) {
        *self = *self * s;
    }
}

/// Unit quaternion (x, y, z, w), same storage order as `Ogre::Quaternion`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Quaternion {
    pub x: f32,
    pub y: f32,
    pub z: f32,
    pub w: f32,
}

impl Default for Quaternion {
    fn default() -> Self {
        Quaternion { x: 0.0, y: 0.0, z: 0.0, w: 1.0 }
    }
}

impl Quaternion {
    pub const IDENTITY: Quaternion = Quaternion { x: 0.0, y: 0.0, z: 0.0, w: 1.0 };

    pub fn from_axis_angle(axis: Vec3, radians: f32) -> Self {
        let a = radians * 0.5;
        let s = a.sin();
        let n = axis.normalize();
        Quaternion { x: n.x * s, y: n.y * s, z: n.z * s, w: a.cos() }
    }
    pub fn from_yaw_pitch_roll(yaw: f32, pitch: f32, roll: f32) -> Self {
        Self::from_axis_angle(Vec3::UP, yaw) * Self::from_axis_angle(Vec3::UNIT_X, pitch)
            * Self::from_axis_angle(Vec3::UNIT_Z, roll)
    }
    pub fn dot(self, o: Quaternion) -> f32 {
        self.x * o.x + self.y * o.y + self.z * o.z + self.w * o.w
    }
    pub fn normalize(mut self) -> Self {
        let l = self.dot(self).sqrt();
        if l > 0.0 {
            self.x /= l;
            self.y /= l;
            self.z /= l;
            self.w /= l;
        }
        self
    }
    pub fn conjugate(self) -> Self {
        Quaternion { x: -self.x, y: -self.y, z: -self.z, w: self.w }
    }
    pub fn rotate_vec(self, v: Vec3) -> Vec3 {
        // v' = q v q*
        let q = self;
        let u = Vec3::new(q.x, q.y, q.z);
        let t = u.cross(v) * 2.0;
        v + t * q.w + u.cross(t)
    }
    /// Yaw (around Y) in degrees, the heading used by actors.
    pub fn yaw_deg(self) -> f32 {
        let fwd = self.rotate_vec(Vec3::UNIT_Z);
        fwd.x.atan2(fwd.z).to_degrees()
    }
    pub fn slerp(self, other: Quaternion, mut t: f32) -> Quaternion {
        let mut cos = self.dot(other);
        let mut end = other;
        if cos < 0.0 {
            cos = -cos;
            end = Quaternion { x: -end.x, y: -end.y, z: -end.z, w: -end.w };
        }
        if cos > 0.9995 {
                let r = Quaternion {
                x: self.x + t * (end.x - self.x),
                y: self.y + t * (end.y - self.y),
                z: self.z + t * (end.z - self.z),
                w: self.w + t * (end.w - self.w),
            };
            return r.normalize();
        }
        let theta0 = cos.acos();
        let theta = theta0 * t;
        let (sin_t, sin_t0) = (theta.sin(), theta0.sin());
        let s1 = sin_t0 - sin_t;
        let s2 = sin_t;
        t = 1.0 / sin_t0;
        let r = Quaternion {
            x: (self.x * s1 + end.x * s2) * t,
            y: (self.y * s1 + end.y * s2) * t,
            z: (self.z * s1 + end.z * s2) * t,
            w: (self.w * s1 + end.w * s2) * t,
        };
        r.normalize()
    }
}

impl Mul for Quaternion {
    type Output = Quaternion;
    fn mul(self, b: Quaternion) -> Quaternion {
        Quaternion {
            x: self.w * b.x + self.x * b.w + self.y * b.z - self.z * b.y,
            y: self.w * b.y + self.y * b.w + self.z * b.x - self.x * b.z,
            z: self.w * b.z + self.z * b.w + self.x * b.y - self.y * b.x,
            w: self.w * b.w - self.x * b.x - self.y * b.y - self.z * b.z,
        }
    }
}

/// Row-major 4x4 matrix with Ogre's conventions (vectors are row vectors:
/// `v * M`, storage for DirectX-style APIs).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Matrix4 {
    pub m: [[f32; 4]; 4],
}

impl Default for Matrix4 {
    fn default() -> Self {
        Matrix4::IDENTITY
    }
}

impl Matrix4 {
    pub const IDENTITY: Matrix4 = Matrix4 {
        m: [[1.0, 0.0, 0.0, 0.0], [0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0], [0.0, 0.0, 0.0, 1.0]],
    };

    pub fn from_translation(t: Vec3) -> Self {
        let mut m = Matrix4::IDENTITY;
        m.m[0][3] = t.x;
        m.m[1][3] = t.y;
        m.m[2][3] = t.z;
        m
    }
    pub fn from_scale(s: Vec3) -> Self {
        let mut m = Matrix4::IDENTITY;
        m.m[0][0] = s.x;
        m.m[1][1] = s.y;
        m.m[2][2] = s.z;
        m
    }
    pub fn from_quat(q: Quaternion) -> Self {
        let (x, y, z, w) = (q.x, q.y, q.z, q.w);
        let mut m = Matrix4::IDENTITY;
        m.m[0][0] = 1.0 - 2.0 * (y * y + z * z);
        m.m[0][1] = 2.0 * (x * y + z * w);
        m.m[0][2] = 2.0 * (x * z - y * w);
        m.m[1][0] = 2.0 * (x * y - z * w);
        m.m[1][1] = 1.0 - 2.0 * (x * x + z * z);
        m.m[1][2] = 2.0 * (y * z + x * w);
        m.m[2][0] = 2.0 * (x * z + y * w);
        m.m[2][1] = 2.0 * (y * z - x * w);
        m.m[2][2] = 1.0 - 2.0 * (x * x + y * y);
        m
    }
    /// Right-handed perspective projection (OpenGL style, z in [-1,1]).
    pub fn perspective(fov_y_radians: f32, aspect: f32, z_near: f32, z_far: f32) -> Self {
        let mut m = Matrix4 { m: [[0.0; 4]; 4] };
        let f = 1.0 / (fov_y_radians * 0.5).tan();
        m.m[0][0] = f / aspect;
        m.m[1][1] = f;
        m.m[2][2] = (z_far + z_near) / (z_near - z_far);
        m.m[2][3] = -1.0;
        m.m[3][2] = (2.0 * z_far * z_near) / (z_near - z_far);
        m
    }
    pub fn orthographic(left: f32, right: f32, bottom: f32, top: f32, z_near: f32, z_far: f32) -> Self {
        let mut m = Matrix4 { m: [[0.0; 4]; 4] };
        m.m[0][0] = 2.0 / (right - left);
        m.m[1][1] = 2.0 / (top - bottom);
        m.m[2][2] = -2.0 / (z_far - z_near);
        m.m[0][3] = -(right + left) / (right - left);
        m.m[1][3] = -(top + bottom) / (top - bottom);
        m.m[2][3] = -(z_far + z_near) / (z_far - z_near);
        m.m[3][3] = 1.0;
        m
    }
    /// View matrix for a camera at `eye` looking at `target`.
    pub fn look_at(eye: Vec3, target: Vec3, up: Vec3) -> Self {
        let z = (eye - target).normalize();
        let x = up.cross(z).normalize();
        let y = z.cross(x);
        let mut m = Matrix4::IDENTITY;
        m.m[0][0] = x.x;
        m.m[0][1] = y.x;
        m.m[0][2] = z.x;
        m.m[1][0] = x.y;
        m.m[1][1] = y.y;
        m.m[1][2] = z.y;
        m.m[2][0] = x.z;
        m.m[2][1] = y.z;
        m.m[2][2] = z.z;
        m.m[0][3] = -x.dot(eye);
        m.m[1][3] = -y.dot(eye);
        m.m[2][3] = -z.dot(eye);
        m
    }
    pub fn multiply(&self, o: &Matrix4) -> Matrix4 {
        let mut r = Matrix4 { m: [[0.0; 4]; 4] };
        for i in 0..4 {
            for j in 0..4 {
                r.m[i][j] = self.m[i][0] * o.m[0][j]
                    + self.m[i][1] * o.m[1][j]
                    + self.m[i][2] * o.m[2][j]
                    + self.m[i][3] * o.m[3][j];
            }
        }
        r
    }
    pub fn transpose(&self) -> Matrix4 {
        let mut r = Matrix4 { m: [[0.0; 4]; 4] };
        for i in 0..4 {
            for j in 0..4 {
                r.m[i][j] = self.m[j][i];
            }
        }
        r
    }
    pub fn determinant(&self) -> f32 {
        let m = &self.m;
        let s0 = m[0][0] * m[1][1] - m[1][0] * m[0][1];
        let s1 = m[0][0] * m[1][2] - m[1][0] * m[0][2];
        let s2 = m[0][0] * m[1][3] - m[1][0] * m[0][3];
        let s3 = m[0][1] * m[1][2] - m[1][1] * m[0][2];
        let s4 = m[0][1] * m[1][3] - m[1][1] * m[0][3];
        let s5 = m[0][2] * m[1][3] - m[1][2] * m[0][3];
        let c5 = m[2][2] * m[3][3] - m[3][2] * m[2][3];
        let c4 = m[2][1] * m[3][3] - m[3][1] * m[2][3];
        let c3 = m[2][1] * m[3][2] - m[3][1] * m[2][2];
        let c2 = m[2][0] * m[3][3] - m[3][0] * m[2][3];
        let c1 = m[2][0] * m[3][2] - m[3][0] * m[2][2];
        let c0 = m[2][0] * m[3][1] - m[3][0] * m[2][1];
        s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0
    }
    pub fn inverse(&self) -> Option<Matrix4> {
        let det = self.determinant();
        if det.abs() < 1e-9 {
            return None;
        }
        let inv = 1.0 / det;
        let m = &self.m;
        let mut r = Matrix4 { m: [[0.0; 4]; 4] };
        for i in 0..4 {
            for j in 0..4 {
                let mut sub = [[0.0f32; 3]; 3];
                let mut si = 0;
                for (row, mrow) in m.iter().enumerate() {
                    if row == i {
                        continue;
                    }
                    let mut sj = 0;
                    for (col, v) in mrow.iter().enumerate() {
                        if col == j {
                            continue;
                        }
                        sub[si][sj] = *v;
                        sj += 1;
                    }
                    si += 1;
                }
                let c = sub[0][0] * (sub[1][1] * sub[2][2] - sub[1][2] * sub[2][1])
                    - sub[0][1] * (sub[1][0] * sub[2][2] - sub[1][2] * sub[2][0])
                    + sub[0][2] * (sub[1][0] * sub[2][1] - sub[1][1] * sub[2][0]);
                r.m[j][i] = c * inv * if (i + j) % 2 == 1 { -1.0 } else { 1.0 };
            }
        }
        Some(r)
    }
    /// Transform a point (w = 1) by a matrix.
    pub fn transform_point(&self, v: Vec3) -> Vec3 {
        let m = &self.m;
        Vec3::new(
            m[0][0] * v.x + m[1][0] * v.y + m[2][0] * v.z + m[3][0],
            m[0][1] * v.x + m[1][1] * v.y + m[2][1] * v.z + m[3][1],
            m[0][2] * v.x + m[1][2] * v.y + m[2][2] * v.z + m[3][2],
        )
    }
    /// Transform a point as a row vector (v * M) — Ogre's storage convention.
    pub fn transform_row(&self, v: Vec3) -> Vec3 {
        let m = &self.m;
        Vec3::new(
            v.x * m[0][0] + v.y * m[1][0] + v.z * m[2][0] + m[3][0],
            v.x * m[0][1] + v.y * m[1][1] + v.z * m[2][1] + m[3][1],
            v.x * m[0][2] + v.y * m[1][2] + v.z * m[2][2] + m[3][2],
        )
    }
    pub fn transform_vector(&self, v: Vec3) -> Vec3 {
        let m = &self.m;
        Vec3::new(
            v.x * m[0][0] + v.y * m[1][0] + v.z * m[2][0],
            v.x * m[0][1] + v.y * m[1][1] + v.z * m[2][1],
            v.x * m[0][2] + v.y * m[1][2] + v.z * m[2][2],
        )
    }
    /// Translation row of the matrix.
    pub fn translation(&self) -> Vec3 {
        Vec3::new(self.m[0][3], self.m[1][3], self.m[2][3])
    }
}

#[derive(Clone, Copy, Debug, Default)]
pub struct Aabb {
    pub min: Vec3,
    pub max: Vec3,
}

impl Aabb {
    pub fn new(min: Vec3, max: Vec3) -> Self {
        Aabb { min, max }
    }
    pub fn from_center_half(center: Vec3, half: Vec3) -> Self {
        Aabb { min: center - half, max: center + half }
    }
    pub fn center(&self) -> Vec3 {
        (self.min + self.max) * 0.5
    }
    pub fn extent(&self) -> Vec3 {
        (self.max - self.min) * 0.5
    }
    pub fn contains(&self, p: Vec3) -> bool {
        p.x >= self.min.x
            && p.y >= self.min.y
            && p.z >= self.min.z
            && p.x <= self.max.x
            && p.y <= self.max.y
            && p.z <= self.max.z
    }
    pub fn intersects(&self, o: &Aabb) -> bool {
        self.min.x <= o.max.x
            && self.max.x >= o.min.x
            && self.min.y <= o.max.y
            && self.max.y >= o.min.y
            && self.min.z <= o.max.z
            && self.max.z >= o.min.z
    }
    pub fn union(&self, o: &Aabb) -> Aabb {
        Aabb { min: self.min.min(o.min), max: self.max.max(o.max) }
    }
    pub fn is_finite(&self) -> bool {
        self.min.x <= self.max.x && self.min.y <= self.max.y && self.min.z <= self.max.z
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Ray {
    pub origin: Vec3,
    pub dir: Vec3,
}

impl Ray {
    pub fn new(origin: Vec3, dir: Vec3) -> Self {
        Ray { origin, dir: dir.normalize() }
    }
    pub fn at(&self, t: f32) -> Vec3 {
        self.origin + self.dir * t
    }
    /// Slab method. Returns entry (and exit) distances if the ray hits.
    pub fn intersects_aabb(&self, b: &Aabb) -> Option<(f32, f32)> {
        let mut tmin = f32::NEG_INFINITY;
        let mut tmax = f32::INFINITY;
        for a in 0..3 {
            let (o, d) = (axis(self.origin, a), axis(self.dir, a));
            let (lo, hi) = (axis(b.min, a), axis(b.max, a));
            if d.abs() < 1e-8 {
                if o < lo || o > hi {
                    return None;
                }
            } else {
                let t1 = (lo - o) / d;
                let t2 = (hi - o) / d;
                tmin = tmin.max(t1.min(t2));
                tmax = tmax.min(t1.max(t2));
                if tmin > tmax {
                    return None;
                }
            }
        }
        Some((tmin, tmax))
    }
}

fn axis(v: Vec3, i: usize) -> f32 {
    match i {
        0 => v.x,
        1 => v.y,
        _ => v.z,
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Plane {
    pub normal: Vec3,
    pub d: f32,
}

impl Plane {
    /// `d` is the signed distance of the plane from the origin along normal.
    pub fn new(normal: Vec3, d: f32) -> Self {
        Plane { normal: normal.normalize(), d }
    }
    pub fn from_point_normal(p: Vec3, n: Vec3) -> Self {
        let n = n.normalize();
        Plane { normal: n, d: -n.dot(p) }
    }
    pub fn distance(&self, p: Vec3) -> f32 {
        self.normal.dot(p) + self.d
    }
}

/// 0..1 colour (`Ogre::ColourValue`).
#[derive(Clone, Copy, Debug, PartialEq, Default)]
pub struct Color {
    pub r: f32,
    pub g: f32,
    pub b: f32,
    pub a: f32,
}

impl Color {
    pub const WHITE: Color = Color { r: 1.0, g: 1.0, b: 1.0, a: 1.0 };
    pub const BLACK: Color = Color { r: 0.0, g: 0.0, b: 0.0, a: 1.0 };
    pub const TRANSPARENT: Color = Color { r: 0.0, g: 0.0, b: 0.0, a: 0.0 };
    pub const RED: Color = Color { r: 1.0, g: 0.0, b: 0.0, a: 1.0 };
    pub const GREEN: Color = Color { r: 0.0, g: 1.0, b: 0.0, a: 1.0 };
    pub const BLUE: Color = Color { r: 0.0, g: 0.0, b: 1.0, a: 1.0 };

    pub const fn new(r: f32, g: f32, b: f32, a: f32) -> Self {
        Color { r, g, b, a }
    }
    pub const fn from_rgba8(r: u8, g: u8, b: u8, a: u8) -> Self {
        Color {
            r: r as f32 / 255.0,
            g: g as f32 / 255.0,
            b: b as f32 / 255.0,
            a: a as f32 / 255.0,
        }
    }
    /// UI XML uses 0-255 integer colour components.
    pub fn from_rgb255(r: i32, g: i32, b: i32) -> Self {
        Color::from_rgba8(r.clamp(0, 255) as u8, g.clamp(0, 255) as u8, b.clamp(0, 255) as u8, 255)
    }
    /// Pack into 32-bit RGBA (bytes R,G,B,A in memory order).
    pub fn to_rgba8(self) -> [u8; 4] {
        [
            (self.r.clamp(0.0, 1.0) * 255.0 + 0.5) as u8,
            (self.g.clamp(0.0, 1.0) * 255.0 + 0.5) as u8,
            (self.b.clamp(0.0, 1.0) * 255.0 + 0.5) as u8,
            (self.a.clamp(0.0, 1.0) * 255.0 + 0.5) as u8,
        ]
    }
    pub fn premultiplied(self) -> Color {
        Color { r: self.r * self.a, g: self.g * self.a, b: self.b * self.a, a: self.a }
    }
    pub fn with_alpha(self, a: f32) -> Color {
        Color { a, ..self }
    }
}

impl Mul<f32> for Color {
    type Output = Color;
    fn mul(self, s: f32) -> Color {
        Color { r: self.r * s, g: self.g * s, b: self.b * s, a: self.a }
    }
}

/// Integer block/world coordinate.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct IVec3 {
    pub x: i32,
    pub y: i32,
    pub z: i32,
}

impl IVec3 {
    pub const fn new(x: i32, y: i32, z: i32) -> Self {
        IVec3 { x, y, z }
    }
    pub fn manhattan(self, o: IVec3) -> i32 {
        (self.x - o.x).abs() + (self.y - o.y).abs() + (self.z - o.z).abs()
    }
    pub fn dist_sq(self, o: IVec3) -> i64 {
        let d = |a: i32, b: i32| (a as i64 - b as i64) * (a as i64 - b as i64);
        d(self.x, o.x) + d(self.y, o.y) + d(self.z, o.z)
    }
}

impl Add for IVec3 {
    type Output = IVec3;
    fn add(self, o: IVec3) -> IVec3 {
        IVec3::new(self.x + o.x, self.y + o.y, self.z + o.z)
    }
}
impl AddAssign for IVec3 {
    fn add_assign(&mut self, o: IVec3) {
        *self = *self + o;
    }
}

impl Sub for IVec3 {
    type Output = IVec3;
    fn sub(self, o: IVec3) -> IVec3 {
        IVec3::new(self.x - o.x, self.y - o.y, self.z - o.z)
    }
}

/// Convert a world position to the block that contains it.
pub fn coord_div_block(v: Vec3) -> IVec3 {
    IVec3::new(
        (v.x / 100.0).floor() as i32,
        (v.y / 100.0).floor() as i32,
        (v.z / 100.0).floor() as i32,
    )
}

/// Centre of a block in world units.
pub fn block_center(b: IVec3) -> Vec3 {
    Vec3::new(b.x as f32 * 100.0 + 50.0, b.y as f32 * 100.0 + 50.0, b.z as f32 * 100.0 + 50.0)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close(a: f32, b: f32) -> bool {
        (a - b).abs() < 1e-3
    }

    #[test]
    fn vec3_ops() {
        let a = Vec3::new(1.0, 2.0, 2.0);
        assert!(close(a.length(), 3.0));
        assert_eq!(Vec3::UNIT_X.cross(Vec3::UNIT_Y), Vec3::UNIT_Z);
        assert_eq!(Vec3::UNIT_Z.cross(Vec3::UNIT_X), Vec3::UNIT_Y);
    }

    #[test]
    fn quaternion_rotates() {
        let q = Quaternion::from_axis_angle(Vec3::UP, std::f32::consts::FRAC_PI_2);
        let v = q.rotate_vec(Vec3::UNIT_Z);
        assert!(close(v.x, 1.0) && close(v.z, 0.0));
    }

    #[test]
    fn matrix_inverse() {
        let m = Matrix4::from_translation(Vec3::new(1.0, 2.0, 3.0))
            .multiply(&Matrix4::from_quat(Quaternion::from_axis_angle(Vec3::UP, 0.7)))
            .multiply(&Matrix4::from_scale(Vec3::new(2.0, 3.0, 4.0)));
        let inv = m.inverse().unwrap();
        let id = m.multiply(&inv);
        for i in 0..4 {
            for j in 0..4 {
                assert!(close(id.m[i][j], if i == j { 1.0 } else { 0.0 }));
            }
        }
    }

    #[test]
    fn ray_aabb() {
        let b = Aabb::new(Vec3::ZERO, Vec3::ONE);
        let r = Ray::new(Vec3::new(0.5, 0.5, -3.0), Vec3::UNIT_Z);
        let (t0, _) = r.intersects_aabb(&b).unwrap();
        assert!(close(t0, 3.0));
        assert!(Ray::new(Vec3::new(5.0, 5.0, -3.0), Vec3::UNIT_Z).intersects_aabb(&b).is_none());
    }

    #[test]
    fn block_coords() {
        assert_eq!(coord_div_block(Vec3::new(150.0, -0.5, 99.0)), IVec3::new(1, -1, 0));
        assert_eq!(block_center(IVec3::new(2, 0, -1)), Vec3::new(250.0, 50.0, -50.0));
    }
}
