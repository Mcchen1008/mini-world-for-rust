//! ALSA output device: `libasound.so.2` is loaded at run time (nothing is
//! linked), the device is opened like FMOD's ALSA output and fed by a writer
//! thread so the mixing thread never blocks on the sound card.
//!
//! Selected with `MINIWORLD_AUDIO=alsa[:device]` (`default` device unless
//! given); `MINIWORLD_AUDIO=pulse` picks the PulseAudio backend instead.

use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{Arc, Condvar, Mutex};

use super::AudioBackend;

const SND_PCM_STREAM_PLAYBACK: u32 = 0;
const SND_PCM_ACCESS_RW_INTERLEAVED: u32 = 3;
const SND_PCM_FORMAT_S16_LE: u32 = 2;
const EPIPE: isize = -32;
const EAGAIN: isize = -11;
/// Frames kept waiting for the device at most (drops the oldest when full).
const RING_FRAMES: usize = 44100;

extern "C" {
    fn dlopen(filename: *const u8, flag: i32) -> *mut core::ffi::c_void;
    fn dlsym(handle: *mut core::ffi::c_void, symbol: *const u8) -> *mut core::ffi::c_void;
}

/// The `libasound` entry points (plain function pointers, so `Copy`).
#[allow(non_snake_case)]
#[derive(Clone, Copy)]
struct Alsa {
    snd_pcm_open: unsafe extern "C" fn(*mut *mut core::ffi::c_void, *const u8, u32, i32) -> i32,
    snd_pcm_set_params: unsafe extern "C" fn(*mut core::ffi::c_void, u32, u32, u32, u32, i32, u32) -> i32,
    snd_pcm_writei: unsafe extern "C" fn(*mut core::ffi::c_void, *const core::ffi::c_void, usize) -> isize,
    snd_pcm_drop: unsafe extern "C" fn(*mut core::ffi::c_void) -> i32,
    snd_pcm_close: unsafe extern "C" fn(*mut core::ffi::c_void) -> i32,
    snd_pcm_recover: unsafe extern "C" fn(*mut core::ffi::c_void, i32, i32) -> i32,
    snd_strerror: unsafe extern "C" fn(i32) -> *const u8,
}

unsafe impl Send for Alsa {}

impl Alsa {
    /// Loads `libasound.so.2`; the library handle stays open for the process
    /// lifetime (the writer thread calls into it until the backend is dropped).
    fn load() -> Option<Alsa> {
        let names = [b"libasound.so.2\0".as_ptr(), b"libasound.so\0".as_ptr()];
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
        Some(Alsa {
            snd_pcm_open: f!("snd_pcm_open"),
            snd_pcm_set_params: f!("snd_pcm_set_params"),
            snd_pcm_writei: f!("snd_pcm_writei"),
            snd_pcm_drop: f!("snd_pcm_drop"),
            snd_pcm_close: f!("snd_pcm_close"),
            snd_pcm_recover: f!("snd_pcm_recover"),
            snd_strerror: f!("snd_strerror"),
        })
    }

    fn error(&self, code: i32) -> String {
        unsafe {
            let p = (self.snd_strerror)(code);
            if p.is_null() {
                return format!("ALSA error {code}");
            }
            let mut s = String::new();
            let mut i = 0usize;
            while *p.add(i) != 0 && i < 256 {
                s.push(*p.add(i) as char);
                i += 1;
            }
            s
        }
    }
}

struct Shared {
    /// Interleaved samples waiting for the device.
    ring: Mutex<VecDeque<i16>>,
    signal: Condvar,
    quit: AtomicBool,
    failed: AtomicBool,
    channels: AtomicUsize,
}

/// The ALSA device writer.
pub struct AlsaBackend {
    device: String,
    shared: Arc<Shared>,
    thread: Option<std::thread::JoinHandle<()>>,
    started: bool,
}

impl AlsaBackend {
    pub fn new(device: Option<String>) -> AlsaBackend {
        AlsaBackend {
            device: device.unwrap_or_else(|| "default".to_string()),
            shared: Arc::new(Shared { ring: Mutex::new(VecDeque::new()), signal: Condvar::new(), quit: AtomicBool::new(false), failed: AtomicBool::new(false), channels: AtomicUsize::new(2) }),
            thread: None,
            started: false,
        }
    }

}

impl AudioBackend for AlsaBackend {
    fn start(&mut self, sample_rate: u32, channels: u8) -> bool {
        self.stop();
        let Some(alsa) = Alsa::load() else {
            eprintln!("audio: libasound.so.2 not found");
            return false;
        };
        let mut pcm = core::ptr::null_mut();
        let dev = format!("{}\0", self.device);
        let rc = unsafe { (alsa.snd_pcm_open)(&mut pcm, dev.as_ptr(), SND_PCM_STREAM_PLAYBACK, 0) };
        if rc < 0 {
            eprintln!("audio: cannot open ALSA device '{}': {}", self.device, alsa.error(rc));
            return false;
        }
        // 16-bit interleaved, resampled by ALSA when the card cannot do 44.1 kHz;
        // a 200 ms device latency keeps the writer ahead of the mixer
        let rc = unsafe { (alsa.snd_pcm_set_params)(pcm, SND_PCM_FORMAT_S16_LE, SND_PCM_ACCESS_RW_INTERLEAVED, channels as u32, sample_rate, 1, 200_000) };
        if rc < 0 {
            eprintln!("audio: ALSA device '{}' rejects {:?} ch @ {sample_rate} Hz: {}", self.device, channels, alsa.error(rc));
            unsafe { (alsa.snd_pcm_close)(pcm) };
            return false;
        }
        self.shared.ring.lock().unwrap().clear();
        self.shared.quit.store(false, Ordering::Release);
        self.shared.failed.store(false, Ordering::Release);
        self.shared.channels.store(channels as usize, Ordering::Release);
        let shared = Arc::clone(&self.shared);
        // the pcm handle belongs to the writer from here on
        struct SendPtr(*mut core::ffi::c_void);
        unsafe impl Send for SendPtr {}
        impl SendPtr {
            // a method keeps edition-2021 closures from capturing the bare pointer
            fn get(self) -> *mut core::ffi::c_void {
                self.0
            }
        }
        let pcm_raw = pcm;
        let pcm = SendPtr(pcm);
        self.thread = std::thread::Builder::new().name("alsa-writer".into()).spawn(move || {
            let pcm = pcm.get();
            let frame = shared.channels.load(Ordering::Acquire).max(1);
            let mut buf: Vec<i16> = Vec::with_capacity(4096 * frame);
            loop {
                if shared.quit.load(Ordering::Acquire) {
                    break;
                }
                buf.clear();
                {
                    let mut ring = shared.ring.lock().unwrap();
                    while ring.is_empty() && !shared.quit.load(Ordering::Acquire) {
                        ring = shared.signal.wait(ring).unwrap();
                    }
                    // write in blocks of at least 10 ms, at most 50 ms
                    let take = (sample_rate as usize / 100).max(1) * frame;
                    let n = ring.len().min(take);
                    buf.extend(ring.drain(..n));
                }
                if buf.is_empty() {
                    continue;
                }
                let mut done = 0usize;
                while done < buf.len() {
                    let frames = (buf.len() - done) / frame;
                    if frames == 0 {
                        break;
                    }
                    let written = unsafe { (alsa.snd_pcm_writei)(pcm, buf.as_ptr().add(done) as *const core::ffi::c_void, frames) };
                    if written == EPIPE || written == EAGAIN {
                        // underrun / busy: recover and write the rest again
                        unsafe { (alsa.snd_pcm_recover)(pcm, written as i32, 1) };
                        continue;
                    }
                    if written < 0 {
                        eprintln!("audio: ALSA write failed: {}", alsa.error(written as i32));
                        shared.failed.store(true, Ordering::Release);
                        unsafe { (alsa.snd_pcm_drop)(pcm) };
                        unsafe { (alsa.snd_pcm_close)(pcm) };
                        return;
                    }
                    done += written as usize * frame;
                }
            }
            unsafe {
                (alsa.snd_pcm_drop)(pcm);
                (alsa.snd_pcm_close)(pcm);
            }
        }).ok();
        if self.thread.is_none() {
            // the thread never started: close the device here
            unsafe { (alsa.snd_pcm_close)(pcm_raw) };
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
        let cap = RING_FRAMES * channels;
        let overflow = (ring.len() + frames.len()).saturating_sub(cap);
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

impl Drop for AlsaBackend {
    fn drop(&mut self) {
        self.stop();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn library_loads_when_present() {
        // the sandbox has no sound card but the library may exist; either way
        // the loader must not panic
        let _ = Alsa::load();
    }

    #[test]
    fn ring_pacing_and_overflow() {
        let mut b = AlsaBackend::new(None);
        b.shared.channels.store(2, Ordering::Release);
        b.queue(&[0i16; 2 * 480]);
        assert_eq!(b.buffered_frames(), 480);
        // more than the ring holds: the oldest samples make room
        let chunk = vec![1i16; 2 * 1024];
        for _ in 0..60 {
            b.queue(&chunk);
        }
        assert!(b.buffered_frames() <= RING_FRAMES);
        assert!(!b.active(), "no device was opened");
    }
}
#[cfg(test)]
mod device_tests {
    use super::*;

    /// Plays a second of silence through a real (null) ALSA device:
    /// `~/.asoundrc` with `pcm.nulldev { type null }`, then
    /// `cargo test --release --lib alsa -- --ignored`
    #[test]
    #[ignore]
    fn plays_through_a_null_device() {
        let mut b = AlsaBackend::new(Some("nulldev".to_string()));
        assert!(b.start(44100, 2), "device opens");
        assert!(b.active());
        let chunk = vec![0i16; 2 * 735];
        for _ in 0..60 {
            b.queue(&chunk);
            std::thread::sleep(std::time::Duration::from_millis(5));
        }
        // the writer drains the ring
        let deadline = std::time::Instant::now() + std::time::Duration::from_secs(5);
        while b.buffered_frames() > 0 && std::time::Instant::now() < deadline {
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
        assert_eq!(b.buffered_frames(), 0, "ring drained");
        assert!(b.active(), "no write error on the null device");
        b.stop();
        assert!(!b.active());
    }
}
