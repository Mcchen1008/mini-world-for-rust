//! Particles: block break / hit fragments, torch flames and smoke, lava
//! sparks, rain and snow, and scripted effects. Everything is CPU simulated
//! (a few thousand particles at most) and drawn as camera-facing sprites that
//! depth-test against the world.

use std::collections::HashMap;
use std::sync::Arc;

use crate::game::camera::CameraBasis;
use crate::ogre::math::{Vec2, Vec3};
use crate::ogre::render::texture::Tex;
use crate::ogre::render::Canvas;
use crate::ogre::resource::Image;

const MAX_PARTICLES: usize = 4000;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Weather {
    None,
    Rain,
    Snow,
}

#[derive(Clone)]
struct Particle {
    pos: Vec3,
    vel: Vec3,
    life: f32,
    max_life: f32,
    /// Half size in engine units.
    size: f32,
    color: [f32; 3],
    gravity: f32,
    drag: f32,
    tex: Option<Arc<Tex>>,
    uv: [[f32; 2]; 4],
    /// > 1 stretches the sprite along its velocity (rain streaks).
    stretch: f32,
    /// Fades in over the first part of its life (smoke).
    soft: bool,
}

#[derive(Clone)]
struct Emitter {
    /// Torches / lava / fire: flame colour.
    kind: u8,
    acc: f32,
    seen: f64,
}

/// Deterministic small random generator (xorshift).
struct Rng(u32);

impl Rng {
    fn next(&mut self) -> u32 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.0 = x;
        x
    }
    fn unit(&mut self) -> f32 {
        (self.next() & 0xffff) as f32 / 65535.0
    }
    fn range(&mut self, a: f32, b: f32) -> f32 {
        a + (b - a) * self.unit()
    }
}

pub struct ParticleSystem {
    particles: Vec<Particle>,
    emitters: HashMap<(i32, i32, i32), Emitter>,
    pub weather: Weather,
    weather_acc: f32,
    sprite: Option<Arc<Tex>>,
    rng: Rng,
    pub frames: u64,
}

impl Default for ParticleSystem {
    fn default() -> Self {
        Self::new()
    }
}

impl ParticleSystem {
    pub fn new() -> ParticleSystem {
        ParticleSystem { particles: Vec::new(), emitters: HashMap::new(), weather: Weather::None, weather_acc: 0.0, sprite: None, rng: Rng(0x9e37_79b9), frames: 0 }
    }

    /// Soft round sprite (white, alpha falls off from the centre).
    fn disc(&mut self) -> Arc<Tex> {
        if let Some(s) = &self.sprite {
            return s.clone();
        }
        const N: u32 = 16;
        let mut rgba = Vec::with_capacity((N * N * 4) as usize);
        for y in 0..N {
            for x in 0..N {
                let dx = (x as f32 + 0.5) / N as f32 * 2.0 - 1.0;
                let dy = (y as f32 + 0.5) / N as f32 * 2.0 - 1.0;
                let r = (dx * dx + dy * dy).sqrt();
                let a = (1.0 - r).max(0.0);
                let a = a * a * (3.0 - 2.0 * a);
                rgba.extend_from_slice(&[255, 255, 255, (a * 255.0) as u8]);
            }
        }
        let tex = Arc::new(Tex::from_image(&Image { width: N, height: N, rgba }));
        self.sprite = Some(tex.clone());
        tex
    }

    fn push(&mut self, p: Particle) {
        if self.particles.len() < MAX_PARTICLES {
            self.particles.push(p);
        }
    }

    fn simple(&mut self, pos: Vec3, vel: Vec3, life: f32, size: f32, color: [f32; 3], gravity: f32, drag: f32, stretch: f32, soft: bool) {
        let sprite = self.disc();
        let uv = [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]];
        self.push(Particle { pos, vel, life, max_life: life, size, color, gravity, drag, tex: Some(sprite), uv, stretch, soft });
    }

    /// Fragment burst of a broken block: texel-sized chips of its texture.
    pub fn block_break(&mut self, pos: Vec3, tex: Option<Arc<Tex>>, color: [f32; 3], count: usize) {
        for _ in 0..count {
            let vel = Vec3::new(self.rng.range(-1.0, 1.0), self.rng.range(0.5, 1.6), self.rng.range(-1.0, 1.0)) * 160.0;
            let (u0, v0) = (self.rng.unit() * 0.875, self.rng.unit() * 0.875);
            let off = Vec3::new(self.rng.range(-30.0, 30.0), self.rng.range(-30.0, 30.0), self.rng.range(-30.0, 30.0));
            let life = self.rng.range(0.5, 0.9);
            let size = self.rng.range(5.0, 9.0);
            let uv = [[u0, v0], [u0 + 0.125, v0], [u0 + 0.125, v0 + 0.125], [u0, v0 + 0.125]];
            let sprite = self.disc();
            self.push(Particle { pos: pos + off, vel, life, max_life: 0.9, size, color, gravity: 900.0, drag: 0.6, tex: tex.clone().or(Some(sprite)), uv, stretch: 1.0, soft: false });
        }
        // a puff of dust
        for _ in 0..6 {
            let off = Vec3::new(self.rng.range(-30.0, 30.0), self.rng.range(-20.0, 30.0), self.rng.range(-30.0, 30.0));
            let vel = Vec3::new(self.rng.range(-40.0, 40.0), self.rng.range(10.0, 50.0), self.rng.range(-40.0, 40.0));
            let life = self.rng.range(0.4, 0.8);
            let size = self.rng.range(12.0, 22.0);
            self.simple(pos + off, vel, life, size, [color[0] * 0.9 + 0.1, color[1] * 0.9 + 0.1, color[2] * 0.9 + 0.1], -20.0, 2.0, 1.0, true);
        }
    }

    /// Small chip burst when a block is hit.
    pub fn block_hit(&mut self, pos: Vec3, tex: Option<Arc<Tex>>, color: [f32; 3], normal: Vec3) {
        for _ in 0..5 {
            let dir = normal + Vec3::new(self.rng.range(-0.6, 0.6), self.rng.range(-0.2, 0.8), self.rng.range(-0.6, 0.6));
            let vel = dir.normalize() * self.rng.range(80.0, 160.0);
            let (u0, v0) = (self.rng.unit() * 0.875, self.rng.unit() * 0.875);
            let uv = [[u0, v0], [u0 + 0.125, v0], [u0 + 0.125, v0 + 0.125], [u0, v0 + 0.125]];
            let life = self.rng.range(0.3, 0.6);
            let size = self.rng.range(3.0, 6.0);
            let sprite = self.disc();
            self.push(Particle { pos, vel, life, max_life: 0.6, size, color, gravity: 900.0, drag: 0.5, tex: tex.clone().or(Some(sprite)), uv, stretch: 1.0, soft: false });
        }
    }

    /// Scripted effect at a world position (`name` selects the look).
    pub fn play(&mut self, name: &str, pos: Vec3, count: usize) {
        let mut rng = Rng(self.rng.0);
        let n = count.clamp(1, 200);
        let (color, speed, life, size, gravity, soft) = match name {
            s if s.contains("fire") || s.contains("flame") => ([1.0, 0.55, 0.1], 90.0, 0.7, 7.0, -120.0, true),
            s if s.contains("smoke") => ([0.5, 0.5, 0.5], 40.0, 1.6, 14.0, -30.0, true),
            s if s.contains("explo") => ([1.0, 0.8, 0.3], 260.0, 0.8, 10.0, 300.0, false),
            s if s.contains("snow") || s.contains("ice") => ([0.9, 0.95, 1.0], 60.0, 1.0, 5.0, 120.0, false),
            s if s.contains("water") || s.contains("splash") => ([0.6, 0.8, 1.0], 120.0, 0.6, 5.0, 500.0, false),
            s if s.contains("heart") || s.contains("love") => ([1.0, 0.3, 0.5], 50.0, 1.2, 8.0, -60.0, false),
            s if s.contains("green") || s.contains("poison") => ([0.4, 1.0, 0.3], 50.0, 1.0, 7.0, -40.0, true),
            _ => ([1.0, 1.0, 0.6], 80.0, 0.9, 6.0, -40.0, false),
        };
        for _ in 0..n {
            let dir = Vec3::new(rng.range(-1.0, 1.0), rng.range(-0.3, 1.0), rng.range(-1.0, 1.0)).normalize();
            let p = pos + Vec3::new(rng.range(-20.0, 20.0), rng.range(-10.0, 30.0), rng.range(-20.0, 20.0));
            self.simple(p, dir * speed * rng.range(0.5, 1.0), life * rng.range(0.7, 1.3), size * rng.range(0.7, 1.3), color, gravity, 1.5, 1.0, soft);
        }
        self.rng = rng;
}

    /// Keep a flame / spark emitter at a light source block (called every
    /// frame for every visible source; `kind` 0 = torch, 1 = lava, 2 = fire).
    pub fn source(&mut self, x: i32, y: i32, z: i32, kind: u8, time: f64) {
        let e = self.emitters.entry((x, y, z)).or_insert(Emitter { kind, acc: 0.0, seen: time });
        e.seen = time;
    }

    /// Advance the simulation; `eye` is the camera (weather spawns around it).
    pub fn update(&mut self, dt: f32, time: f64, eye: Vec3) {
        let mut rng = Rng(self.rng.0);
        let mut spawn: Vec<(Vec3, u8)> = Vec::new();
        let keys: Vec<(i32, i32, i32)> = self.emitters.keys().copied().collect();
        for k in keys {
            let remove = {
                let e = self.emitters.get_mut(&k);
                match e {
                    Some(e) if time - e.seen < 1.5 => {
                        e.acc += dt * match e.kind {
                            0 => 14.0,
                            1 => 2.5,
                            _ => 24.0,
                        };
                        while e.acc >= 1.0 {
                            e.acc -= 1.0;
                            spawn.push((Vec3::new(k.0 as f32 * 100.0 + 50.0, k.1 as f32 * 100.0 + 90.0, k.2 as f32 * 100.0 + 50.0), e.kind));
                        }
                        false
                    }
                    _ => true,
                }
            };
            if remove {
                self.emitters.remove(&k);
            }
        }
        for (pos, kind) in spawn {
            let p = pos + Vec3::new(rng.range(-14.0, 14.0), rng.range(-6.0, 6.0), rng.range(-14.0, 14.0));
            match kind {
                0 => {
                    // torch: small flame, occasional smoke
                    if rng.unit() < 0.8 {
                        self.simple(p, Vec3::new(rng.range(-8.0, 8.0), rng.range(40.0, 70.0), rng.range(-8.0, 8.0)), rng.range(0.25, 0.5), rng.range(4.0, 7.0), [1.0, 0.6, 0.15], -40.0, 1.0, 1.0, false);
                    } else {
                        self.simple(p, Vec3::new(rng.range(-10.0, 10.0), rng.range(25.0, 40.0), rng.range(-10.0, 10.0)), rng.range(0.8, 1.4), rng.range(7.0, 12.0), [0.45, 0.42, 0.4], -15.0, 0.8, 1.0, true);
                    }
                }
                1 => {
                    // lava: glowing bubbles
                    self.simple(p, Vec3::new(rng.range(-15.0, 15.0), rng.range(50.0, 110.0), rng.range(-15.0, 15.0)), rng.range(0.4, 0.9), rng.range(4.0, 8.0), [1.0, 0.45, 0.05], 250.0, 0.5, 1.0, false);
                }
                _ => {
                    // fire block: flames rising
                    self.simple(p, Vec3::new(rng.range(-15.0, 15.0), rng.range(70.0, 130.0), rng.range(-15.0, 15.0)), rng.range(0.3, 0.7), rng.range(8.0, 16.0), [1.0, 0.5 + rng.range(0.0, 0.3), 0.08], -60.0, 1.2, 1.0, true);
                }
            }
        }
        // weather around the camera
        if self.weather != Weather::None {
            self.weather_acc += dt * if self.weather == Weather::Rain { 900.0 } else { 160.0 };
            while self.weather_acc >= 1.0 {
                self.weather_acc -= 1.0;
                let p = eye + Vec3::new(rng.range(-1100.0, 1100.0), rng.range(200.0, 900.0), rng.range(-1100.0, 1100.0));
                if self.weather == Weather::Rain {
                    self.simple(p, Vec3::new(rng.range(-30.0, 30.0), -1500.0, rng.range(-30.0, 30.0)), 1.0, 3.0, [0.65, 0.75, 0.95], 0.0, 0.0, 7.0, false);
                } else {
                    self.simple(p, Vec3::new(rng.range(-40.0, 40.0), -90.0, rng.range(-40.0, 40.0)), rng.range(4.0, 7.0), rng.range(3.0, 6.0), [1.0, 1.0, 1.0], 0.0, 0.0, 1.0, false);
                }
            }
        }
        self.particles.retain_mut(|p| {
            p.life -= dt;
            if p.life <= 0.0 {
                return false;
            }
            p.vel.y -= p.gravity * dt;
            let k = (1.0 - p.drag * dt).max(0.0);
            p.vel = p.vel * k;
            p.pos = p.pos + p.vel * dt;
            true
        });
        self.frames += 1;
        self.rng = rng;
}

    /// Draw the particles far to near, depth tested against the world.
    pub fn draw(&self, canvas: &mut Canvas, basis: &CameraBasis, w: u32, h: u32, ambient: [f32; 3]) {
        let mut order: Vec<usize> = (0..self.particles.len()).collect();
        let depth = |i: usize| (self.particles[i].pos - basis.eye).dot(basis.fwd);
        order.sort_by(|a, b| depth(*b).partial_cmp(&depth(*a)).unwrap_or(std::cmp::Ordering::Equal));
        for i in order {
            let p = &self.particles[i];
            let Some(tex) = &p.tex else { continue };
            let d = p.pos - basis.eye;
            let z = d.dot(basis.fwd);
            if z < basis.depth_start {
                continue;
            }
            let mut shade = [0.0f32; 3];
            for c in 0..3 {
                shade[c] = (ambient[c] + 0.35).min(1.0) * p.color[c];
            }
            let t = p.life / p.max_life;
            let alpha = if p.soft { (t.min(1.0 - t) * 4.0).min(1.0) * 0.55 } else { t.min(1.0) };
            let size = p.size * if p.soft { 1.0 + (1.0 - t) * 1.5 } else { 1.0 };
            // sprite axes: camera right, and up stretched along the velocity
            let right = basis.right * size;
            let along = if p.stretch > 1.0 && p.vel.length() > 1.0 { p.vel.normalize() * size * p.stretch } else { basis.up * size };
            let corners = [p.pos - right - along, p.pos + right - along, p.pos + right + along, p.pos - right + along];
            let mut quad = [Vec2::new(0.0, 0.0); 4];
            let mut zs = [0.0f32; 4];
            let mut ok = true;
            for (k, c) in corners.iter().enumerate() {
                let (px, py, pz) = basis.project(*c, w, h);
                if px.is_nan() {
                    ok = false;
                    break;
                }
                quad[k] = Vec2::new(px, py);
                zs[k] = pz;
            }
            if !ok {
                continue;
            }
            let shade4 = [shade; 4];
            canvas.textured_poly_g(quad, zs, p.uv, tex, shade4, [0.0; 3], alpha, false, false);
        }
    }

    pub fn len(&self) -> usize {
        self.particles.len()
    }

    pub fn is_empty(&self) -> bool {
        self.particles.is_empty()
    }
}
