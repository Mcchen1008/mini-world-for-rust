//! `RecordPkgManager` — game recording / replay packages: camera tracks
//! (`CameraNodeLua`), recorded characters and sounds, playback speed.
//! `CutScenesMgr` shares the same timeline helpers.

use crate::game::camera::CameraNode;

/// A recorded actor.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct RecordCharacter {
    pub uin: i64,
    pub name: String,
    pub start_time: f32,
    pub end_time: f32,
    pub skin: i32,
}

/// A recorded sound.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct RecordSound {
    pub name: String,
    pub start_time: f32,
    pub duration: f32,
    pub volume: f32,
}

/// `RecordPkgManager`.
#[derive(Clone, Debug)]
pub struct RecordPkgManager {
    pub camera_nodes: Vec<CameraNode>,
    pub characters: Vec<RecordCharacter>,
    pub sounds: Vec<RecordSound>,
    pub cur_time: f32,
    pub total_time: f32,
    pub speed: f32,
    pub started: bool,
    pub playing: bool,
    pub paused: bool,
    pub editing: bool,
    pub patch_num: i32,
}

impl Default for RecordPkgManager {
    fn default() -> Self {
        RecordPkgManager { camera_nodes: Vec::new(), characters: Vec::new(), sounds: Vec::new(), cur_time: 0.0, total_time: 0.0, speed: 1.0, started: false, playing: false, paused: false, editing: false, patch_num: 0 }
    }
}

impl RecordPkgManager {
    pub fn new() -> RecordPkgManager {
        RecordPkgManager::default()
    }

    /// `setCameraPos(x, y, z, yaw, pitch)` — append a node at the current time.
    pub fn set_camera_pos(&mut self, x: f32, y: f32, z: f32, yaw: f32, pitch: f32) -> usize {
        self.camera_nodes.push(CameraNode { x, y, z, yaw, pitch, speed: 1.0, start_time: self.cur_time, relate_next: false });
        self.total_time = self.total_time.max(self.cur_time);
        self.camera_nodes.len() - 1
    }
    /// `setPosToThisCamera` — jump to node `index`.
    pub fn set_pos_to_this_camera(&mut self, index: i32) -> Option<CameraNode> {
        let n = self.camera_nodes.get(usize::try_from(index).ok()?)?;
        self.cur_time = n.start_time;
        Some(n.clone())
    }
    pub fn get_camera_current_node(&self) -> Option<&CameraNode> {
        self.camera_nodes.iter().rev().find(|n| n.start_time <= self.cur_time)
    }
    pub fn get_camera_node_by_index(&self, index: i32) -> Option<&CameraNode> {
        self.camera_nodes.get(usize::try_from(index).ok()?)
    }
    pub fn get_camera_node_by_start_time(&self, t: f32) -> Option<&CameraNode> {
        self.camera_nodes.iter().find(|n| n.start_time == t)
    }
    pub fn get_camera_num(&self) -> i32 {
        self.camera_nodes.len() as i32
    }
    pub fn del_camera_pos(&mut self) {
        self.camera_nodes.clear();
    }
    pub fn set_camera_node(&mut self, index: i32, node: CameraNode) -> bool {
        match usize::try_from(index).ok().and_then(|i| self.camera_nodes.get_mut(i)) {
            Some(n) => {
                *n = node;
                true
            }
            None => false,
        }
    }

    pub fn set_character(&mut self, c: RecordCharacter) -> usize {
        match self.characters.iter_mut().find(|x| x.uin == c.uin && x.start_time == c.start_time) {
            Some(x) => {
                *x = c;
            }
            None => self.characters.push(c),
        }
        self.characters.len() - 1
    }
    pub fn set_character_by_index(&mut self, index: i32, c: RecordCharacter) -> bool {
        match usize::try_from(index).ok().and_then(|i| self.characters.get_mut(i)) {
            Some(x) => {
                *x = c;
                true
            }
            None => false,
        }
    }
    pub fn get_character_by_index(&self, index: i32) -> Option<&RecordCharacter> {
        self.characters.get(usize::try_from(index).ok()?)
    }
    pub fn get_character_by_start_time(&self, t: f32) -> Option<&RecordCharacter> {
        self.characters.iter().find(|c| c.start_time == t)
    }
    pub fn get_play_character_by_time(&self, t: f32) -> Option<&RecordCharacter> {
        self.characters.iter().find(|c| c.start_time <= t && t <= c.end_time)
    }
    pub fn get_character_num(&self) -> i32 {
        self.characters.len() as i32
    }
    pub fn del_character(&mut self, uin: i64) {
        self.characters.retain(|c| c.uin != uin);
    }

    pub fn set_sound(&mut self, s: RecordSound) -> usize {
        match self.sounds.iter_mut().find(|x| x.name == s.name && x.start_time == s.start_time) {
            Some(x) => *x = s,
            None => self.sounds.push(s),
        }
        self.sounds.len() - 1
    }
    pub fn set_sound_by_index(&mut self, index: i32, s: RecordSound) -> bool {
        match usize::try_from(index).ok().and_then(|i| self.sounds.get_mut(i)) {
            Some(x) => {
                *x = s;
                true
            }
            None => false,
        }
    }
    pub fn get_sound_by_index(&self, index: i32) -> Option<&RecordSound> {
        self.sounds.get(usize::try_from(index).ok()?)
    }
    pub fn get_sound_by_start_time(&self, t: f32) -> Option<&RecordSound> {
        self.sounds.iter().find(|s| s.start_time == t)
    }
    pub fn get_play_sound_by_time(&self, t: f32) -> Option<&RecordSound> {
        self.sounds.iter().find(|s| s.start_time <= t && t <= s.start_time + s.duration)
    }
    pub fn get_sound_num(&self) -> i32 {
        self.sounds.len() as i32
    }
    pub fn del_sound(&mut self, name: &str) {
        self.sounds.retain(|s| s.name != name);
    }
    pub fn clear_sound(&mut self) {
        self.sounds.clear();
    }

    pub fn start_record(&mut self) {
        self.started = true;
        self.playing = false;
        self.cur_time = 0.0;
    }
    pub fn stop_record(&mut self) {
        self.started = false;
        self.total_time = self.total_time.max(self.cur_time);
    }
    pub fn play(&mut self) {
        self.playing = true;
        self.paused = false;
        self.cur_time = 0.0;
    }
    pub fn stop_play(&mut self) {
        self.playing = false;
        self.paused = false;
    }
    pub fn set_pause(&mut self, p: bool) {
        self.paused = p;
    }
    pub fn set_edit(&mut self, e: bool) {
        self.editing = e;
    }
    pub fn set_speed(&mut self, s: f32) {
        self.speed = s.clamp(0.1, 4.0);
    }
    pub fn get_speed(&self) -> f32 {
        self.speed
    }
    pub fn get_total_time(&self) -> f32 {
        self.total_time
    }
    pub fn get_current_time(&self) -> f32 {
        self.cur_time
    }
    pub fn add_patch_num(&mut self) {
        self.patch_num += 1;
    }
    pub fn get_patch_num(&self) -> i32 {
        self.patch_num
    }

    /// `executePkgToTick(dt)` — advance the timeline; true while playing.
    pub fn execute_to_tick(&mut self, dt: f32) -> bool {
        if self.playing && !self.paused {
            self.cur_time += dt * self.speed;
            if self.cur_time >= self.total_time && self.total_time > 0.0 {
                self.cur_time = self.total_time;
                self.playing = false;
            }
        }
        self.playing
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn camera_track() {
        let mut r = RecordPkgManager::new();
        assert_eq!(r.get_camera_num(), 0);
        assert_eq!(r.set_camera_pos(1.0, 2.0, 3.0, 10.0, 5.0), 0);
        r.cur_time = 2.0;
        r.set_camera_pos(4.0, 5.0, 6.0, 20.0, 6.0);
        assert_eq!(r.get_camera_num(), 2);
        assert_eq!(r.get_total_time(), 2.0);
        let n = r.get_camera_node_by_index(1).unwrap();
        assert_eq!((n.x, n.yaw, n.start_time), (4.0, 20.0, 2.0));
        assert!(r.get_camera_node_by_start_time(2.0).is_some());
        assert!(r.get_camera_node_by_start_time(3.0).is_none());
        assert!(r.set_pos_to_this_camera(0).is_some());
        assert_eq!(r.get_current_time(), 0.0);
        assert_eq!(r.get_camera_current_node().unwrap().x, 1.0);
        assert!(r.set_pos_to_this_camera(5).is_none());
        let mut node = CameraNode::default();
        node.speed = 3.0;
        assert!(r.set_camera_node(0, node.clone()));
        assert_eq!(r.get_camera_node_by_index(0).unwrap().speed, 3.0);
        assert!(!r.set_camera_node(-1, node));
        r.del_camera_pos();
        assert_eq!(r.get_camera_num(), 0);
    }

    #[test]
    fn characters_sounds_timeline() {
        let mut r = RecordPkgManager::new();
        let c = RecordCharacter { uin: 7, name: "a".into(), start_time: 0.0, end_time: 10.0, ..Default::default() };
        r.set_character(c.clone());
        r.set_character(c.clone());
        assert_eq!(r.get_character_num(), 1);
        assert!(r.get_play_character_by_time(5.0).is_some() && r.get_play_character_by_time(11.0).is_none());
        r.set_character_by_index(0, RecordCharacter { uin: 7, name: "b".into(), start_time: 0.0, end_time: 1.0, ..Default::default() });
        assert_eq!(r.get_character_by_index(0).unwrap().name, "b");
        assert!(!r.set_character_by_index(3, c.clone()));
        r.del_character(7);
        assert_eq!(r.get_character_num(), 0);
        let s = RecordSound { name: "hit".into(), start_time: 1.0, duration: 2.0, volume: 1.0 };
        r.set_sound(s.clone());
        assert_eq!(r.get_sound_num(), 1);
        assert!(r.get_play_sound_by_time(2.5).is_some() && r.get_play_sound_by_time(3.5).is_none());
        assert_eq!(r.get_sound_by_start_time(1.0).unwrap().name, "hit");
        r.del_sound("hit");
        r.clear_sound();
        assert_eq!(r.get_sound_num(), 0);
        assert_eq!(r.get_speed(), 1.0);
        r.set_speed(9.0);
        assert_eq!(r.get_speed(), 4.0);
        r.set_speed(0.0);
        assert_eq!(r.get_speed(), 0.1);
        assert!(!r.started && !r.playing && !r.paused && !r.editing);
        r.start_record();
        assert!(r.started && !r.playing);
        r.cur_time = 4.0;
        r.stop_record();
        assert!(!r.started);
        r.play();
        assert!(r.playing);
        r.set_pause(true);
        assert!(!r.execute_to_tick(1.0) || r.get_current_time() == 0.0);
        r.set_pause(false);
        assert!(r.execute_to_tick(1.0));
        assert!((r.get_current_time() - 0.1).abs() < 1e-6, "dt × speed 0.1 → {}", r.get_current_time());
        r.execute_to_tick(100.0);
        assert!(!r.playing);
        assert_eq!(r.get_current_time(), r.get_total_time());
        r.set_edit(true);
        assert!(r.editing);
        r.add_patch_num();
        assert_eq!(r.get_patch_num(), 1);
    }
}
