//! `Ogre::Timer` — monotonic game clock, frame delta, FPS and fixed-step ticks.
//!
//! Scripts receive "seconds, milliseconds" pairs from the engine
//! (`__tick__(sec, msec)`); `ClientMgr` also exposes `getCurTick` /
//! `getPartialTick` which are driven by a fixed tick interval (default 50 ms,
//! i.e. 20 logic ticks per second like the original).

use std::time::Instant;

pub const DEFAULT_TICK_MS: i64 = 50;

pub struct Timer {
    start: Instant,
    /// Last time `tick()` was called.
    last: Instant,
    /// Milliseconds of the last frame.
    frame_delta_ms: i64,
    /// Frames since start.
    frame_count: u64,
    /// Smoothed frames per second.
    fps: f32,
    fps_acc_frames: u32,
    fps_acc_ms: i64,
    /// Fixed-step tick counter.
    tick_interval_ms: i64,
    tick_count: i64,
    tick_accum_ms: i64,
    paused: bool,
}

impl Default for Timer {
    fn default() -> Self {
        Timer::new(DEFAULT_TICK_MS)
    }
}

impl Timer {
    pub fn new(tick_interval_ms: i64) -> Self {
        let now = Instant::now();
        Timer {
            start: now,
            last: now,
            frame_delta_ms: 0,
            frame_count: 0,
            fps: 0.0,
            fps_acc_frames: 0,
            fps_acc_ms: 0,
            tick_interval_ms: tick_interval_ms.max(1),
            tick_count: 0,
            tick_accum_ms: 0,
            paused: false,
        }
    }

    pub fn reset(&mut self) {
        *self = Timer::new(self.tick_interval_ms);
    }

    /// Milliseconds since the timer was created.
    pub fn elapsed_ms(&self) -> i64 {
        self.start.elapsed().as_millis() as i64
    }

    pub fn elapsed_secs(&self) -> i64 {
        self.start.elapsed().as_secs() as i64
    }

    /// Seconds / milliseconds pair as passed to Lua (`sec`, `msec`).
    pub fn sec_msec(&self) -> (i64, i64) {
        let ms = self.elapsed_ms();
        (ms / 1000, ms % 1000)
    }

    /// Milliseconds of the frame that just ended.
    pub fn frame_delta_ms(&self) -> i64 {
        self.frame_delta_ms
    }
    pub fn frame_delta_secs(&self) -> f32 {
        self.frame_delta_ms as f32 / 1000.0
    }
    pub fn frame_count(&self) -> u64 {
        self.frame_count
    }
    pub fn fps(&self) -> f32 {
        self.fps
    }
    pub fn tick_interval_ms(&self) -> i64 {
        self.tick_interval_ms
    }
    pub fn set_tick_interval(&mut self, ms: i64) {
        self.tick_interval_ms = ms.max(1);
    }
    pub fn set_paused(&mut self, paused: bool) {
        self.paused = paused;
        self.last = Instant::now();
    }
    pub fn paused(&self) -> bool {
        self.paused
    }

    /// Number of fixed ticks elapsed since start.
    pub fn tick_count(&self) -> i64 {
        self.tick_count
    }
    /// Fraction of the current fixed tick already elapsed (0..1).
    pub fn partial_tick(&self) -> f32 {
        self.tick_accum_ms as f32 / self.tick_interval_ms as f32
    }

    /// Begin a new frame: updates delta, FPS and fixed-step ticks. Returns the
    /// number of new fixed ticks (usually 0 or 1) that the caller must run.
    pub fn tick(&mut self) -> i64 {
        let now = Instant::now();
        let mut delta = (now - self.last).as_millis() as i64;
        self.last = now;
        if self.paused {
            delta = 0;
        }
        // clamp very long stalls (debugger, window dragged) to 250 ms
        self.frame_delta_ms = delta.min(250);
        if self.paused {
            return 0;
        }
        self.frame_count += 1;
        self.update_fps();
        self.tick_accum_ms += self.frame_delta_ms;
        let mut new_ticks = 0;
        while self.tick_accum_ms >= self.tick_interval_ms {
            self.tick_accum_ms -= self.tick_interval_ms;
            self.tick_count += 1;
            new_ticks += 1;
        }
        new_ticks
    }

    fn update_fps(&mut self) {
        self.fps_acc_frames += 1;
        self.fps_acc_ms += self.frame_delta_ms;
        if self.fps_acc_ms >= 500 {
            self.fps = self.fps_acc_frames as f32 * 1000.0 / self.fps_acc_ms as f32;
            self.fps_acc_frames = 0;
            self.fps_acc_ms = 0;
        }
    }

    /// Advance time manually (used by the headless test harness).
    pub fn advance_ms(&mut self, ms: i64) -> i64 {
        self.last = Instant::now();
        self.frame_delta_ms = ms.min(250);
        self.frame_count += 1;
        self.update_fps();
        self.tick_accum_ms += self.frame_delta_ms;
        let mut new_ticks = 0;
        while self.tick_accum_ms >= self.tick_interval_ms {
            self.tick_accum_ms -= self.tick_interval_ms;
            self.tick_count += 1;
            new_ticks += 1;
        }
        new_ticks
    }
}

/// Conversion helper for scripts: milliseconds → "seconds.milliseconds".
pub fn split_ms(ms: i64) -> (i64, i64) {
    (ms.div_euclid(1000), ms.rem_euclid(1000))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fixed_ticks() {
        let mut t = Timer::new(50);
        assert_eq!(t.advance_ms(16), 0);
        assert_eq!(t.advance_ms(16), 0);
        assert_eq!(t.advance_ms(16), 0);
        assert_eq!(t.advance_ms(16), 1);
        assert_eq!(t.tick_count(), 1);
        assert!(t.partial_tick() > 0.0 && t.partial_tick() < 1.0);
        assert_eq!(split_ms(61_234), (61, 234));
        assert_eq!(split_ms(-7), (-1, 993));
    }

    #[test]
    fn fps_smoothing() {
        let mut t = Timer::new(50);
        for _ in 0..40 {
            t.advance_ms(16);
        }
        assert!((t.fps() - 62.5).abs() < 0.5, "fps {}", t.fps());
    }
}
