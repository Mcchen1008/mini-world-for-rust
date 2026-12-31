//! PulseAudio output device through the simple API (`libpulse-simple.so.0`,
//! loaded at run time). Selected with `MINIWORLD_AUDIO=pulse[:sink]`.
//!
//! Like the ALSA backend a writer thread owns the stream; the mixer only
//! pushes into a ring, so a stalled server never stalls the game.

use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{Arc, Condvar, Mutex};

use super::AudioBackend;

/// `pa_sample_spec { format, rate, channels }` (`PA_SAMPLE_S16LE` = 3).
#[repr(C)]
struct SampleSpec {
    format: u8,
    rate: u32,
    channels: u8,
}
const PA_STREAM_PLAYBACK: u32 = 1;
const PA_SAMPLE_S16LE: u8 = 3;
const RING_FRAMES: usize = 44100;

extern "C" {
    fn dlopen(filename: *const u8, flag: i32) -> *mut core::ffi::c_void;
    fn dlsym(handle: *mut core::ffi::c_void, symbol: *const u8) -> *mut core::ffi::c_void;
}

/// The `libpulse-simple` entry points (plain function pointers, so `Copy`).
#[allow(non_snake_case)]
#[derive(Clone, Copy)]
struct Pulse {
    pa_simple_new: unsafe extern "C" fn(*const u8, *const u8, u32, *const u8, *const u8, *const SampleSpec, *const core::ffi::c_void, *mut i32) -> *mut core::ffi::c_void,
    pa_simple_write: unsafe extern "C" fn(*mut core::ffi::c_void, *const u8, usize, *mut i32) -> i32,
    pa_simple_drain: unsafe extern "C" fn(*mut core::ffi::c_void, *mut i32) -> i32,
    pa_simple_free: unsafe extern "C" fn(*mut core::ffi::c_void),
    pa_strerror: unsafe extern "C" fn(i32) -> *const u8,
}

unsafe impl Send for Pulse {}

impl Pulse {
    /// Loads `libpulse-simple.so.0`; the handle stays open for the process.
    fn load() -> Option<Pulse> {
        let names = [b"libpulse-simple.so.0\0".as_ptr(), b"libpulse-simple.so\0".as_ptr()];
        let mut lib = core::ptr::null_mut();
        for name in names {
            lib = unsafe { dlopen(name, 2) }; // RTLD_NOW
            if !lib.is_null() {
                break;
            }
        }
        if lib.is_null() {
            return None;
        }
        let sym = |name: &[u8]| unsafe { dlsym(lib, name.as_ptr()) };
        macro_rules! f {
            ($name:literal) => {{
                let p = sym(concat!($name, "\0").as_bytes());
                if p.is_null() {
                    return None;
                }
                unsafe { core::mem::transmute::<*mut core::ffi::c_void, _>(p) }
            }};
        }
        Some(Pulse {
            pa_simple_new: f!("pa_simple_new"),
            pa_simple_write: f!("pa_simple_write"),
            pa_simple_drain: f!("pa_simple_drain"),
            pa_simple_free: f!("pa_simple_free"),
            pa_strerror: f!("pa_strerror"),
        })
    }

    fn error(&self, code: i32) -> String {
        unsafe {
            let p = (self.pa_strerror)(code);
            let mut s = String::new();
            let mut i = 0usize;
            if !p.is_null() {
                while *p.add(i) != 0 && i < 256 {
                    s.push(*p.add(i) as char);
                    i += 1;
                }
            }
            s
        }
    }
}

struct Shared {
    ring: Mutex<VecDeque<i16>>,
    signal: Condvar,
    quit: AtomicBool,
    failed: AtomicBool,
    channels: AtomicUsize,
}

/// The PulseAudio stream writer.
pub struct PulseBackend {
    sink: Option<String>,
    shared: Arc<Shared>,
    thread: Option<std::thread::JoinHandle<()>>,
    started: bool,
}

impl PulseBackend {
    pub fn new(sink: Option<String>) -> PulseBackend {
        PulseBackend {
            sink,
            shared: Arc::new(Shared { ring: Mutex::new(VecDeque::new()), signal: Condvar::new(), quit: AtomicBool::new(false), failed: AtomicBool::new(false), channels: AtomicUsize::new(2) }),
            thread: None,
            started: false,
        }
    }
}

impl AudioBackend for PulseBackend {
    fn start(&mut self, sample_rate: u32, channels: u8) -> bool {
        self.stop();
        let Some(pa) = Pulse::load() else {
            eprintln!("audio: libpulse-simple.so.0 not found");
            return false;
        };
        let sink = self.sink.as_ref().map(|s| format!("{s}\0"));
        let name = b"miniworld\0";
        let stream = b"game audio\0";
        let spec = SampleSpec { format: PA_SAMPLE_S16LE, rate: sample_rate, channels };
        let mut error = 0i32;
        let simple = unsafe {
            (pa.pa_simple_new)(
                core::ptr::null(),
                name.as_ptr(),
                PA_STREAM_PLAYBACK,
                sink.as_ref().map_or(core::ptr::null(), |s| s.as_ptr()),
                stream.as_ptr(),
                &spec,
                core::ptr::null(),
                &mut error,
            )
        };
        if simple.is_null() {
            let reason = pa.error(error);
            eprintln!("audio: cannot connect to PulseAudio{}", if reason.is_empty() { String::new() } else { format!(": {reason}") });
            return false;
        }
        self.shared.ring.lock().unwrap().clear();
        self.shared.quit.store(false, Ordering::Release);
        self.shared.failed.store(false, Ordering::Release);
        self.shared.channels.store(channels as usize, Ordering::Release);
        let shared = Arc::clone(&self.shared);
        struct SendPtr(*mut core::ffi::c_void);
        unsafe impl Send for SendPtr {}
        impl SendPtr {
            // a method keeps edition-2021 closures from capturing the bare pointer
            fn get(self) -> *mut core::ffi::c_void {
                self.0
            }
        }
        let simple_raw = simple;
        let simple = SendPtr(simple);
        self.thread = std::thread::Builder::new().name("pulse-writer".into()).spawn(move || {
            let simple = simple.get();
            let frame = shared.channels.load(Ordering::Acquire).max(1);
            let mut buf: Vec<i16> = Vec::with_capacity(4096 * frame);
            while !shared.quit.load(Ordering::Acquire) {
                buf.clear();
                {
                    let mut ring = shared.ring.lock().unwrap();
                    while ring.is_empty() && !shared.quit.load(Ordering::Acquire) {
                        ring = shared.signal.wait(ring).unwrap();
                    }
                    let take = (sample_rate as usize / 100).max(1) * frame;
                    let n = ring.len().min(take);
                    buf.extend(ring.drain(..n));
                }
                if buf.is_empty() {
                    continue;
                }
                let ok = unsafe {
                    let bytes = core::slice::from_raw_parts(buf.as_ptr() as *const u8, buf.len() * 2);
                    (pa.pa_simple_write)(simple, bytes.as_ptr(), bytes.len(), &mut error) >= 0
                };
                if !ok {
                    eprintln!("audio: PulseAudio write failed: {}", pa.error(error));
                    shared.failed.store(true, Ordering::Release);
                    break;
                }
            }
            // play what is left (bounded by the ring, at most a second)
            unsafe {
                if !shared.failed.load(Ordering::Acquire) {
                    (pa.pa_simple_drain)(simple, &mut error);
                }
                (pa.pa_simple_free)(simple);
            }
        }).ok();
        if self.thread.is_none() {
            unsafe { (pa.pa_simple_free)(simple_raw) };
            return false;
        }
        self.started = true;
        true
    }

    fn queue(&mut self, frames: &[i16]) {
        let channels = self.shared.channels.load(Ordering::Acquire).max(1);
        if frames.len() % channels != 0 {
            return;
        }
        let mut ring = self.shared.ring.lock().unwrap();
        let overflow = (ring.len() + frames.len()).saturating_sub(RING_FRAMES * channels);
        if overflow > 0 {
            let drop = overflow.min(ring.len());
            ring.drain(..drop);
        }
        ring.extend(frames.iter().copied());
        drop(ring);
        self.shared.signal.notify_one();
    }

    fn buffered_frames(&self) -> usize {
        self.shared.ring.lock().unwrap().len() / self.shared.channels.load(Ordering::Acquire).max(1)
    }

    fn stop(&mut self) {
        if let Some(thread) = self.thread.take() {
            self.shared.quit.store(true, Ordering::Release);
            self.shared.signal.notify_one();
            let _ = thread.join();
        }
        self.shared.ring.lock().unwrap().clear();
        self.started = false;
    }

    fn active(&self) -> bool {
        self.started && !self.shared.failed.load(Ordering::Acquire)
    }
}

impl Drop for PulseBackend {
    fn drop(&mut self) {
        self.stop();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ring_pacing_and_overflow() {
        let mut b = PulseBackend::new(None);
        b.shared.channels.store(2, Ordering::Release);
        b.queue(&[0i16; 2 * 480]);
        assert_eq!(b.buffered_frames(), 480);
        let chunk = vec![1i16; 2 * 1024];
        for _ in 0..60 {
            b.queue(&chunk);
        }
        assert!(b.buffered_frames() <= RING_FRAMES);
        assert!(!b.active(), "no stream was opened");
    }
}
#[cfg(test)]
mod device_tests {
    use super::*;

    /// Plays a second of silence through a running PulseAudio server:
    /// `PULSE_SERVER=… cargo test --release --lib pulse -- --ignored`
    #[test]
    #[ignore]
    fn plays_through_the_server() {
        let mut b = PulseBackend::new(None);
        assert!(b.start(44100, 2), "server connects");
        assert!(b.active());
        let chunk = vec![0i16; 2 * 735];
        for _ in 0..60 {
            b.queue(&chunk);
            std::thread::sleep(std::time::Duration::from_millis(5));
        }
        let deadline = std::time::Instant::now() + std::time::Duration::from_secs(5);
        while b.buffered_frames() > 0 && std::time::Instant::now() < deadline {
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
        assert_eq!(b.buffered_frames(), 0, "ring drained");
        assert!(b.active(), "no write error");
        b.stop();
        assert!(!b.active());
    }
}
