//! Cameras: `CameraConfig`, `CameraNodeLua` (`RecordPkgManager` nodes) and
//! the camera manager that turns yaw / pitch / distance into eye and target.

use crate::ogre::math::Vec3;

/// `CAMERA_OPTION_INDEX_*` slots of `CameraConfig:getCameraConfigOption`.
pub mod option {
    pub const CONFIG_SET: usize = 0;
    pub const CROSSHAIR: usize = 1;
    pub const MOVEMENT_LIMIT: usize = 2;
    pub const CAMERA_MOTION: usize = 3;
    pub const ROTATING: usize = 4;
    pub const ROTATING_LIMIT: usize = 5;
    pub const FACE: usize = 6;
    pub const AUTO_ZOOM: usize = 7;
    pub const MAX: usize = 8;
}

/// View modes (`getViewMode`, `CCG_*`).
pub const VIEW_BACK: i32 = 1;
pub const VIEW_FLAT: i32 = 2;
pub const VIEW_TOP: i32 = 3;
pub const VIEW_SYSTEM_DEFAULT: i32 = 0;

/// `CAMERA_EDIT_STATE_*`.
pub const EDIT_NONE: i32 = 0;
pub const EDIT_EDIT: i32 = 1;
pub const EDIT_TEST: i32 = 2;

/// A camera configuration (`CameraConfig` usertype of the binding).
#[derive(Clone, Debug, PartialEq)]
pub struct CameraConfig {
    pub position: Vec3,
    pub look_dir: Vec3,
    pub fov: f32,
    pub options: [f32; option::MAX],
    pub view_mode: i32,
}

impl Default for CameraConfig {
    fn default() -> Self {
        CameraConfig { position: Vec3::new(0.0, 70.0, 0.0), look_dir: Vec3::new(0.0, 0.0, 1.0), fov: 60.0, options: [0.0; option::MAX], view_mode: VIEW_BACK }
    }
}

impl CameraConfig {
    pub fn option(&self, i: i32) -> f32 {
        usize::try_from(i).ok().and_then(|i| self.options.get(i)).copied().unwrap_or(0.0)
    }
    pub fn set_option(&mut self, i: i32, v: f32) -> bool {
        match usize::try_from(i).ok().filter(|i| *i < option::MAX) {
            Some(i) => {
                self.options[i] = v;
                true
            }
            None => false,
        }
    }
    pub fn is_config_set(&self) -> bool {
        self.options[option::CONFIG_SET] != 0.0
    }
}

/// One node of a recorded camera track (`CameraNodeLua`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CameraNode {
    pub x: f32,
    pub y: f32,
    pub z: f32,
    pub yaw: f32,
    pub pitch: f32,
    pub speed: f32,
    pub start_time: f32,
    pub relate_next: bool,
}

/// The game camera.
#[derive(Clone, Debug)]
pub struct CameraManager {
    pub yaw: f32,
    pub pitch: f32,
    /// Distance behind the player in world units.
    pub distance: f32,
    pub min_distance: f32,
    pub max_distance: f32,
    pub target: Vec3,
    pub config: CameraConfig,
    pub edit_state: i32,
    pub shake: f32,
    pub depth_start: f32,
    pub depth_end: f32,
    /// Cached eye position / direction for the frame.
    pub eye: Vec3,
    pub dir: Vec3,
}

impl Default for CameraManager {
    fn default() -> Self {
        CameraManager { yaw: 0.0, pitch: 20.0, distance: 600.0, min_distance: 150.0, max_distance: 1200.0, target: Vec3::new(0.0, 80.0, 0.0), config: CameraConfig::default(), edit_state: EDIT_NONE, shake: 0.0, depth_start: 1.0, depth_end: 40000.0, eye: Vec3::splat(0.0), dir: Vec3::new(0.0, 0.0, 1.0) }
    }
}

impl CameraManager {
    pub fn new() -> CameraManager {
        CameraManager::default()
    }
    pub fn set_yaw(&mut self, yaw: f32) {
        self.yaw = yaw.rem_euclid(360.0);
    }
    pub fn set_pitch(&mut self, pitch: f32) {
        self.pitch = pitch.clamp(-89.0, 89.0);
    }
    pub fn add_yaw(&mut self, d: f32) {
        self.set_yaw(self.yaw + d);
    }
    pub fn add_pitch(&mut self, d: f32) {
        self.set_pitch(self.pitch + d);
    }
    pub fn set_distance(&mut self, d: f32) {
        self.distance = d.clamp(self.min_distance, self.max_distance);
    }
    /// Recompute eye / direction from yaw, pitch and distance.
    pub fn update(&mut self) {
        // positive pitch looks down onto the target; the eye sits behind it
        let fwd = Vec3::from_yaw_pitch(self.yaw, -self.pitch);
        self.dir = fwd;
        self.eye = self.target - fwd * self.distance;
        self.config.look_dir = self.dir;
        self.config.position = self.eye;
    }
    /// Eye for first person (`getViewMode` 0).
    pub fn eye_dir(&self) -> (Vec3, Vec3) {
        (self.eye, self.dir)
    }
    /// Centre of the screen aim, `max_dist` in world units.
    pub fn aim(&self, max_dist: f32) -> Vec3 {
        self.eye + self.dir * max_dist
    }
    pub fn set_edit_state(&mut self, s: i32) {
        self.edit_state = s.clamp(EDIT_NONE, EDIT_TEST);
    }
    /// Projection used by `getPointToScreen`: x/y in pixels, z = distance
    /// along the view axis (negative when behind the camera).
    pub fn project(&self, p: Vec3, width: u32, height: u32) -> (f32, f32, f32) {
        let up = Vec3::new(0.0, 1.0, 0.0);
        let f = self.dir;
        let right = up.cross(f).normalize();
        let cam_up = f.cross(right);
        let d = p - self.eye;
        let z = d.dot(f);
        if z < self.depth_start {
            return (f32::NAN, f32::NAN, z);
        }
        let tan_half = (self.config.fov.max(10.0).min(150.0)).to_radians().mul_add(0.5, 0.0).tan();
        let (x, y) = (d.dot(right), d.dot(cam_up));
        let ndc_x = x / (z * tan_half * (width as f32 / height.max(1) as f32));
        let ndc_y = y / (z * tan_half);
        ((ndc_x * 0.5 + 0.5) * width as f32, (0.5 - ndc_y * 0.5) * height as f32, z)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn config_options() {
        let mut c = CameraConfig::default();
        assert_eq!(c.fov, 60.0);
        assert!(!c.is_config_set());
        assert!(c.set_option(option::AUTO_ZOOM as i32, 1.0));
        assert!(!c.set_option(8, 1.0));
        assert!(!c.set_option(-1, 1.0));
        assert_eq!(c.option(7), 1.0);
        assert_eq!(c.option(99), 0.0);
        c.options[0] = 1.0;
        assert!(c.is_config_set());
    }

    #[test]
    fn camera_update_and_projection() {
        let mut cam = CameraManager::new();
        cam.set_yaw(370.0);
        cam.set_pitch(200.0);
        assert_eq!(cam.yaw, 10.0);
        assert_eq!(cam.pitch, 89.0);
        cam.set_pitch(-200.0);
        assert_eq!(cam.pitch, -89.0);
        cam.set_pitch(0.0);
        cam.set_yaw(0.0);
        cam.update();
        // yaw 0 looks along +z, eye sits behind the target
        assert!((cam.dir.z - 1.0).abs() < 1e-4, "{:?}", cam.dir);
        assert!((cam.eye.z - (cam.target.z - cam.distance)).abs() < 1e-3);
        cam.set_distance(10.0);
        assert_eq!(cam.distance, cam.min_distance);
        cam.set_distance(9e9);
        assert_eq!(cam.distance, cam.max_distance);
        let (x, y, d) = cam.project(cam.target + cam.dir * 500.0, 1280, 720);
        assert!((x - 640.0).abs() < 0.5 && (y - 360.0).abs() < 0.5 && d > 0.0, "{} {} {}", x, y, d);
        let behind = cam.project(cam.eye - cam.dir * 100.0, 1280, 720);
        assert!(behind.0.is_nan() && behind.2 < 0.0);
        // a point to the right of the view axis lands on the right half
        let r = cam.project(cam.target + Vec3::new(300.0, 0.0, 0.0), 1280, 720);
        assert!(r.0 > 640.0 && r.0 < 1280.0, "{}", r.0);
        cam.set_edit_state(5);
        assert_eq!(cam.edit_state, EDIT_TEST);
        let n = CameraNode { yaw: 10.0, ..Default::default() };
        assert_eq!(n.yaw, 10.0);
        assert!(!n.relate_next);
    }
}
