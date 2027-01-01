//! Sound (`Ogre::SoundSystem`, `Ogre::FmodSoundSystem`, `Ogre::SoundNode`,
//! `Ogre::ISound`).
//!
//! The original used FMOD Designer (libfmod.so, configured in `iworld.cfg`:
//! `<SoundSystem API="FMOD">`). The API surface here follows FMOD's design —
//! sound banks / event names, 2D and 3D (distance attenuated) voices, a music
//! bus with fade, volume groups — rendered by a tiny software mixer into a
//! pluggable backend.
//!
//! Limitations of this port: only PCM WAV is decoded natively; the game's
//! `.ogg` assets need a Vorbis decoder, which is behind the
//! [`SoundDecoder`] trait so one can be plugged in. With no decoder or
//! backend the system stays silent but keeps bookkeeping consistent.

use std::collections::HashMap;
use std::sync::Arc;

use crate::ogre::filesystem::FileSystem;
use crate::ogre::math::Vec3;

pub type SoundId = u32;
pub type ChannelId = u32;

/// Decoded mono/stereo PCM, 16-bit, at `sample_rate`.
#[derive(Clone, Debug)]
pub struct PcmSound {
    pub sample_rate: u32,
    pub channels: u8,
    pub samples: Vec<i16>,
}

impl PcmSound {
    pub fn duration(&self) -> f32 {
        let frames = self.samples.len() / self.channels.max(1) as usize;
        frames as f32 / self.sample_rate.max(1) as f32
    }
}

/// Pluggable decoder (WAV built-in; Vorbis etc. can be added).
pub trait SoundDecoder: Send + Sync {
    fn can_decode(&self, name: &str, bytes: &[u8]) -> bool;
    fn decode(&self, bytes: &[u8]) -> Option<PcmSound>;
}

/// RIFF/WAVE parser: PCM 8/16/24/32-bit and IEEE float, mono/stereo.
pub struct WavDecoder;

impl WavDecoder {
    #[allow(clippy::needless_range_loop)]
    pub fn decode(bytes: &[u8]) -> Option<PcmSound> {
        if bytes.len() < 12 || &bytes[0..4] != b"RIFF" || &bytes[8..12] != b"WAVE" {
            return None;
        }
        let mut p = 12usize;
        let (mut rate, mut ch, mut bits, mut fmt) = (44100u32, 1u8, 16u16, 1u16);
        let mut data: Option<&[u8]> = None;
        while p + 8 <= bytes.len() {
            let id = &bytes[p..p + 4];
            let len = u32::from_le_bytes([bytes[p + 4], bytes[p + 5], bytes[p + 6], bytes[p + 7]]) as usize;
            let body = bytes.get(p + 8..(p + 8 + len).min(bytes.len()))?;
            match id {
                b"fmt " => {
                    fmt = u16::from_le_bytes([body[0], body[1]]);
                    ch = u16::from_le_bytes([body[2], body[3]]) as u8;
                    rate = u32::from_le_bytes([body[4], body[5], body[6], body[7]]);
                    bits = u16::from_le_bytes([body[14], body[15]]);
                }
                b"data" => data = Some(body),
                _ => {}
            }
            p += 8 + len + (len & 1);
        }
        let data = data?;
        let samples: Vec<i16> = match (fmt, bits) {
            (1, 8) => data.iter().map(|b| (*b as i16 - 128) << 8).collect(),
            (1, 16) => data.chunks_exact(2).map(|c| i16::from_le_bytes([c[0], c[1]])).collect(),
            (1, 24) => data.chunks_exact(3).map(|c| (((c[0] as i32) | ((c[1] as i32) << 8) | ((c[2] as i32) << 16)) << 8 >> 16) as i16).collect(),
            (1, 32) => data.chunks_exact(4).map(|c| (i32::from_le_bytes([c[0], c[1], c[2], c[3]]) >> 16) as i16).collect(),
            (3, 32) => data.chunks_exact(4).map(|c| (f32::from_le_bytes([c[0], c[1], c[2], c[3]]).clamp(-1.0, 1.0) * 32767.0) as i16).collect(),
            (3, 64) => data.chunks_exact(8).map(|c| (f64::from_le_bytes(c.try_into().unwrap()).clamp(-1.0, 1.0) * 32767.0) as i16).collect(),
            _ => return None,
        };
        Some(PcmSound { sample_rate: rate, channels: ch.max(1), samples })
    }
}

impl SoundDecoder for WavDecoder {
    fn can_decode(&self, name: &str, bytes: &[u8]) -> bool {
        bytes.starts_with(b"RIFF") || crate::util::text::extension(name).eq_ignore_ascii_case("wav")
    }
    fn decode(&self, bytes: &[u8]) -> Option<PcmSound> {
        WavDecoder::decode(bytes)
    }
}

/// Ogg Vorbis decoder (lewton, pure Rust): every sound in the shipped assets
/// is `.ogg`, so without this the whole game is silent.
pub struct OggVorbisDecoder;

impl OggVorbisDecoder {
    pub fn decode(bytes: &[u8]) -> Option<PcmSound> {
        use lewton::inside_ogg::OggStreamReader;
        let mut reader = OggStreamReader::new(std::io::Cursor::new(bytes)).ok()?;
        let rate = reader.ident_hdr.audio_sample_rate;
        let channels = reader.ident_hdr.audio_channels.max(1) as u8;
        let mut out: Vec<i16> = Vec::new();
        loop {
            // `read_dec_packet` yields decoded `Pcm { channels: Vec<Vec<i16>> }`
            match reader.read_dec_packet() {
                Ok(Some(pcm)) => {
                    // lewton hands over Vec<Vec<i16>> (per channel)
                    let ch = pcm.len().max(1);
                    let frames = pcm.first().map(|c| c.len()).unwrap_or(0);
                    out.reserve(frames * ch);
                    for f in 0..frames {
                        for c in 0..ch {
                            out.push(pcm.get(c).and_then(|cc| cc.get(f)).copied().unwrap_or(0));
                        }
                    }
                }
                Ok(None) => break,
                Err(_) => break, // corrupt tail: keep what decoded so far
            }
        }
        if out.is_empty() {
            return None;
        }
        Some(PcmSound { sample_rate: rate, channels, samples: out })
    }
}

impl SoundDecoder for OggVorbisDecoder {
    fn can_decode(&self, _name: &str, bytes: &[u8]) -> bool {
        bytes.starts_with(b"OggS")
    }
    fn decode(&self, bytes: &[u8]) -> Option<PcmSound> {
        OggVorbisDecoder::decode(bytes)
    }
}

/// Audio output: PCM16 interleaved frames. Implementors provide a device,
/// a file writer, or nothing at all.
///
/// ALSA and PulseAudio are Linux-only system libraries, so their backends are
/// compiled only on Linux. Other desktop hosts use the WAV recorder unless a
/// native backend is supplied.
#[cfg(target_os = "linux")]
pub mod alsa;
#[cfg(target_os = "linux")]
pub mod pulse;

/// The output device chosen through `MINIWORLD_AUDIO`:
///
/// * `alsa[:device]` — ALSA through `libasound.so.2` (default device `default`)
/// * `pulse[:sink]` — PulseAudio through `libpulse-simple.so.0`
/// * `wav` — the mixed output goes to `<data>/miniworld-audio.wav` (default
///   in window mode, so a machine without a sound stack still records what
///   would be heard; also the default on non-Linux hosts)
/// * `null` — silent
///
/// Linux additionally accepts `alsa[:device]` and `pulse[:sink]`. A device
/// that cannot be opened falls back to the WAV file.
pub fn backend_from_env(data_dir: &std::path::Path) -> Option<Box<dyn AudioBackend>> {
    let setting = std::env::var("MINIWORLD_AUDIO").unwrap_or_default();
    let (kind, target) = match setting.split_once(':') {
        Some((k, t)) => (k.to_string(), Some(t.to_string())),
        None => (setting, None),
    };
    #[cfg(not(target_os = "linux"))]
    let _ = target;
    match kind.as_str() {
        "" | "wav" => Some(Box::new(WaveFileBackend::new(data_dir.join("miniworld-audio.wav")))),
        "null" | "none" | "silent" => None,
        #[cfg(target_os = "linux")]
        "alsa" => Some(Box::new(alsa::AlsaBackend::new(target))),
        #[cfg(target_os = "linux")]
        "pulse" | "pulseaudio" => Some(Box::new(pulse::PulseBackend::new(target))),
        #[cfg(not(target_os = "linux"))]
        "alsa" | "pulse" | "pulseaudio" => {
            eprintln!("audio: ALSA and PulseAudio are only available on Linux; using the WAV file");
            Some(Box::new(WaveFileBackend::new(data_dir.join("miniworld-audio.wav"))))
        }
        other => {
            eprintln!("audio: unknown MINIWORLD_AUDIO '{other}' ({}wav, null); using the WAV file", if cfg!(target_os = "linux") { "alsa, pulse, " } else { "" });
            Some(Box::new(WaveFileBackend::new(data_dir.join("miniworld-audio.wav"))))
        }
    }
}

pub trait AudioBackend: Send {
    fn start(&mut self, sample_rate: u32, channels: u8) -> bool;
    fn queue(&mut self, frames: &[i16]);
    /// Frames the backend still has buffered (for pacing).
    fn buffered_frames(&self) -> usize {
        0
    }
    fn stop(&mut self);
    fn active(&self) -> bool;
}

pub struct NullBackend {
    pub rate: u32,
}

impl AudioBackend for NullBackend {
    fn start(&mut self, _sample_rate: u32, _channels: u8) -> bool {
        true
    }
    fn queue(&mut self, _frames: &[i16]) {}
    fn stop(&mut self) {}
    fn active(&self) -> bool {
        false
    }
}

/// Writes whatever is mixed to a WAV file — useful to verify the mixer.
pub struct WaveFileBackend {
    buf: Vec<i16>,
    rate: u32,
    channels: u8,
    path: std::path::PathBuf,
}

impl WaveFileBackend {
    pub fn new(path: std::path::PathBuf) -> Self {
        WaveFileBackend { buf: Vec::new(), rate: 44100, channels: 2, path }
    }
    fn flush(&mut self) {
        let bytes = Self::encode_wav(&self.buf, self.rate, self.channels);
        let _ = std::fs::write(&self.path, bytes);
    }
    pub fn encode_wav(samples: &[i16], rate: u32, channels: u8) -> Vec<u8> {
        let data = samples.len() * 2;
        let mut out = Vec::with_capacity(44 + data);
        out.extend_from_slice(b"RIFF");
        out.extend_from_slice(&((36 + data) as u32).to_le_bytes());
        out.extend_from_slice(b"WAVEfmt ");
        out.extend_from_slice(&16u32.to_le_bytes());
        out.extend_from_slice(&1u16.to_le_bytes());
        out.extend_from_slice(&(channels as u16).to_le_bytes());
        out.extend_from_slice(&rate.to_le_bytes());
        out.extend_from_slice(&(rate * channels as u32 * 2).to_le_bytes());
        out.extend_from_slice(&((channels * 2) as u16).to_le_bytes());
        out.extend_from_slice(&16u16.to_le_bytes());
        out.extend_from_slice(b"data");
        out.extend_from_slice(&(data as u32).to_le_bytes());
        for s in samples {
            out.extend_from_slice(&s.to_le_bytes());
        }
        out
    }
}

impl AudioBackend for WaveFileBackend {
    fn start(&mut self, sample_rate: u32, channels: u8) -> bool {
        self.rate = sample_rate;
        self.channels = channels;
        true
    }
    fn queue(&mut self, frames: &[i16]) {
        self.buf.extend_from_slice(frames);
        if self.buf.len() >= 2 * 44100 {
            self.flush();
        }
    }
    fn stop(&mut self) {
        self.flush();
        self.buf.clear();
    }
    fn active(&self) -> bool {
        true
    }
}

impl Drop for WaveFileBackend {
    fn drop(&mut self) {
        // `stop` already flushed and cleared the buffer
        if !self.buf.is_empty() {
            self.flush();
        }
    }
}

#[derive(Clone, Debug)]
struct Voice {
    id: ChannelId,
    sound: Arc<PcmSound>,
    position: f64, // in frames
    looped: bool,
    volume: f32,
    paused: bool,
    world_pos: Option<Vec3>,
    bus: Bus,
    speed: f32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Bus {
    Music,
    Sfx,
}

#[derive(Clone, Copy, Debug, Default)]
pub struct Listener {
    pub position: Vec3,
    pub forward: Vec3,
}

/// FMOD-style sound system with software mixing.
pub struct SoundSystem {
    backend: Option<Box<dyn AudioBackend>>,
    decoders: Vec<Box<dyn SoundDecoder>>,
    sounds: HashMap<String, Arc<PcmSound>>,
    voices: Vec<Voice>,
    next_channel: ChannelId,
    pub sample_rate: u32,
    pub out_channels: u8,
    pub max_channels: usize,
    pub music_volume: f32,
    pub sound_volume: f32,
    pub muted: bool,
    pub paused: bool,
    pub listener: Listener,
    /// Distance (world units, 100 = one block) at which a 3D sound is silent.
    pub max_distance: f32,
    current_music: Vec<ChannelId>,
    unsupported_logged: Vec<String>,
    pub mixed_frames: u64,
}

impl Default for SoundSystem {
    fn default() -> Self {
        SoundSystem::new(None, 44100, 2)
    }
}

impl SoundSystem {
    pub fn new(backend: Option<Box<dyn AudioBackend>>, sample_rate: u32, out_channels: u8) -> Self {
        SoundSystem {
            backend,
            decoders: vec![Box::new(WavDecoder)],
            sounds: HashMap::new(),
            voices: Vec::new(),
            next_channel: 1,
            sample_rate,
            out_channels,
            max_channels: 256,
            music_volume: 1.0,
            sound_volume: 1.0,
            muted: false,
            paused: false,
            listener: Listener::default(),
            max_distance: 2500.0,
            current_music: Vec::new(),
            unsupported_logged: Vec::new(),
            mixed_frames: 0,
        }
    }

    pub fn add_decoder(&mut self, d: Box<dyn SoundDecoder>) {
        self.decoders.push(d);
    }

    pub fn init(&mut self) -> bool {
        match self.backend.as_mut() {
            Some(b) => b.start(self.sample_rate, self.out_channels),
            None => true,
        }
    }

    pub fn active(&self) -> bool {
        self.backend.as_ref().map(|b| b.active()).unwrap_or(false)
    }

    pub fn set_backend(&mut self, backend: Option<Box<dyn AudioBackend>>) {
        if let Some(mut old) = self.backend.take() {
            old.stop();
        }
        self.backend = backend;
        self.init();
    }

    pub fn sound_count(&self) -> usize {
        self.sounds.len()
    }
    pub fn voice_count(&self) -> usize {
        self.voices.len()
    }

    /// Load and decode a sound (cached by name). None if undecodable.
    pub fn load(&mut self, fs: &mut FileSystem, name: &str) -> Option<Arc<PcmSound>> {
        let key = crate::util::text::normalize_path(name);
        if let Some(s) = self.sounds.get(&key) {
            return Some(s.clone());
        }
        let bytes = fs.read_bytes(&key)?;
        for d in &self.decoders {
            if d.can_decode(&key, &bytes) {
                if let Some(pcm) = d.decode(&bytes) {
                    let arc = Arc::new(pcm);
                    self.sounds.insert(key, arc.clone());
                    return Some(arc);
                }
            }
        }
        if self.unsupported_logged.len() < 50 {
            self.unsupported_logged.push(key);
        }
        None
    }

    pub fn unload(&mut self, name: &str) -> bool {
        self.sounds.remove(&crate::util::text::normalize_path(name)).is_some()
    }

    fn spawn(&mut self, sound: Arc<PcmSound>, looped: bool, volume: f32, pos: Option<Vec3>, bus: Bus) -> ChannelId {
        if self.voices.len() >= self.max_channels {
            if let Some(v) = self.voices.first() {
                let oldest = v.id;
                self.voices.retain(|v| v.id != oldest);
            }
        }
        let id = self.next_channel;
        self.next_channel += 1;
        self.voices.push(Voice { id, sound, position: 0.0, looped, volume: volume.clamp(0.0, 4.0), paused: false, world_pos: pos, bus, speed: 1.0 });
        id
    }

    /// Ensure a sound is decoded (cached) before it can play.
    pub fn ensure_loaded(&mut self, fs: &mut FileSystem, name: &str) -> bool {
        if self.sounds.contains_key(&crate::util::text::normalize_path(name)) {
            return true;
        }
        self.load(fs, name).is_some()
    }

    /// Load (if needed) and play: the usual entry point from scripts and the
    /// engine hooks — `play_2d` alone only finds already-decoded sounds.
    pub fn play_2d_loaded(&mut self, fs: &mut FileSystem, name: &str, looped: bool, volume: f32) -> Option<ChannelId> {
        self.ensure_loaded(fs, name);
        self.play_2d(name, looped, volume)
    }

    pub fn play_2d(&mut self, name: &str, looped: bool, volume: f32) -> Option<ChannelId> {
        let s = self.sounds.get(&crate::util::text::normalize_path(name))?.clone();
        Some(self.spawn(s, looped, volume, None, Bus::Sfx))
    }

    pub fn play_3d(&mut self, name: &str, pos: Vec3, looped: bool, volume: f32) -> Option<ChannelId> {
        let s = self.sounds.get(&crate::util::text::normalize_path(name))?.clone();
        Some(self.spawn(s, looped, volume, Some(pos), Bus::Sfx))
    }

    /// Start background music (stops the current one first).
    pub fn play_music(&mut self, name: &str, volume: f32) -> Option<ChannelId> {
        self.stop_music();
        let s = self.sounds.get(&crate::util::text::normalize_path(name))?.clone();
        let id = self.spawn(s, true, volume, None, Bus::Music);
        self.current_music.push(id);
        Some(id)
    }

    /// Load (if needed) and start background music.
    pub fn play_music_loaded(&mut self, fs: &mut FileSystem, name: &str, volume: f32) -> Option<ChannelId> {
        self.ensure_loaded(fs, name);
        self.play_music(name, volume)
    }

    pub fn stop_music(&mut self) {
        let ids = std::mem::take(&mut self.current_music);
        self.voices.retain(|v| !ids.contains(&v.id));
    }

    pub fn stop_channel(&mut self, id: ChannelId) {
        self.voices.retain(|v| v.id != id);
    }

    pub fn stop_all(&mut self) {
        self.voices.clear();
        self.current_music.clear();
    }

    pub fn is_playing(&self, id: ChannelId) -> bool {
        self.voices.iter().any(|v| v.id == id && !v.paused)
    }

    pub fn set_paused(&mut self, paused: bool) {
        self.paused = paused;
        self.voices.iter_mut().for_each(|v| v.paused = paused);
    }

    /// Mix `frames` frames of master output (called from the audio pump).
    pub fn mix(&mut self, frames: usize) -> Vec<i16> {
        let ch = self.out_channels.max(1) as usize;
        let mut out = vec![0i32; frames * ch];
        if self.muted {
            return vec![0i16; frames * ch];
        }
        let listener = self.listener;
        for v in &mut self.voices {
            if v.paused {
                continue;
            }
            let sr = v.sound.sample_rate.max(1) as f64;
            let ratio = sr / self.sample_rate.max(1) as f64 * v.speed as f64;
            let att = v.world_pos.map(|p| 1.0 - (p.distance(listener.position) / self.max_distance).clamp(0.0, 1.0)).unwrap_or(1.0);
            let gain = v.volume * att * att * match v.bus {
                Bus::Music => self.music_volume,
                Bus::Sfx => self.sound_volume,
            };
            let sch = v.sound.channels.max(1) as usize;
            let len = v.sound.samples.len();
            for f in 0..frames {
                let i = v.position as usize;
                if i >= len {
                    if v.looped {
                        v.position -= len as f64;
                        continue;
                    }
                    break;
                }
                for c in 0..ch {
                    let s = v.sound.samples[(i / sch) * sch + (c % sch)] as i32;
                    out[f * ch + c] += (s as f32 * gain) as i32;
                }
                v.position += ratio;
            }
        }
        // voices that ran past their end are dropped after the mix
        self.voices.retain(|v| v.position < v.sound.samples.len() as f64 || v.looped);
        self.mixed_frames += frames as u64;
        out.iter().map(|s| (*s).clamp(-32768, 32767) as i16).collect()
    }

    /// Mix a chunk of frames and hand it to the backend (call each frame).
    pub fn pump(&mut self) {
        if self.voices.is_empty() {
            return;
        }
        let frames = ((self.sample_rate as f32 / 60.0) as usize).max(1);
        let pcm = self.mix(frames);
        if let Some(b) = self.backend.as_mut() {
            if b.buffered_frames() < frames * 4 {
                b.queue(&pcm);
            }
        }
    }

    pub fn term(&mut self) {
        if let Some(mut b) = self.backend.take() {
            b.stop();
        }
        self.voices.clear();
    }

    pub fn unsupported_samples(&self) -> &[String] {
        &self.unsupported_logged
    }
}

impl Drop for SoundSystem {
    fn drop(&mut self) {
        if let Some(mut b) = self.backend.take() {
            b.stop();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn wav_bytes(rate: u32, samples: &[i16], channels: u16) -> Vec<u8> {
        WaveFileBackend::encode_wav(samples, rate, channels as u8)
    }

    #[test]
    fn wav_round_trip() {
        let bytes = wav_bytes(22050, &[0, 1000, -1000, 32767, -32768], 1);
        let pcm = WavDecoder::decode(&bytes).unwrap();
        assert_eq!(pcm.sample_rate, 22050);
        assert_eq!(pcm.channels, 1);
        assert_eq!(pcm.samples, vec![0, 1000, -1000, 32767, -32768]);
        assert!((pcm.duration() - 5.0 / 22050.0).abs() < 1e-6);
        assert!(WavDecoder::decode(b"RIFFxxxxWAVE").is_none());
    }

    #[test]
    fn mixer_attenuates_and_loops() {
        let mut sys = SoundSystem::new(None, 1000, 1);
        let s = Arc::new(PcmSound { sample_rate: 1000, channels: 1, samples: vec![1000; 100] });
        sys.sounds.insert("s.wav".into(), s.clone());
        let id = sys.play_2d("s.wav", false, 1.0).unwrap();
        let out = sys.mix(50);
        assert!(out.iter().all(|v| *v == 1000));
        sys.stop_channel(id);
        assert!(sys.mix(10).iter().all(|v| *v == 0));
        let _far = sys.play_3d("s.wav", Vec3::new(2500.0, 0.0, 0.0), false, 1.0).unwrap();
        let _near = sys.play_3d("s.wav", Vec3::new(500.0, 0.0, 0.0), true, 1.0).unwrap();
        let _ = sys.mix(1000);
        assert!(sys.voice_count() == 1, "the non-looping far voice ends, the looping voice stays");
        assert!(sys.unsupported_samples().is_empty());
    }

    #[test]
    fn wave_backend_writes_file() {
        let dir = std::env::temp_dir().join(format!("mw-snd-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("out.wav");
        let mut sys = SoundSystem::new(Some(Box::new(WaveFileBackend::new(path.clone()))), 8000, 1);
        assert!(sys.init());
        let s = Arc::new(PcmSound { sample_rate: 8000, channels: 1, samples: vec![300; 800] });
        sys.sounds.insert("a.wav".into(), s);
        let _ = sys.play_2d("a.wav", false, 1.0);
        sys.pump();
        sys.term();
        let pcm = WavDecoder::decode(&std::fs::read(&path).unwrap()).unwrap();
        assert_eq!(pcm.sample_rate, 8000);
        assert!(pcm.samples.iter().any(|v| *v > 0));
        std::fs::remove_dir_all(&dir).unwrap();
    }
    #[test]
    fn decodes_vorbis() {
        // the shipped files carry the `Ogre::confuse` wrapper: open them the
        // way the engine does
        let mut fs = crate::ogre::filesystem::FileSystem::new(
            std::path::PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("assets"),
            std::env::temp_dir().join("mw-ogg-data"),
        );
        let bytes = fs.read_bytes("sounds/ui/button/button_click.ogg").expect("button_click.ogg");
        assert!(bytes.starts_with(b"OggS"));
        let pcm = OggVorbisDecoder::decode(&bytes).expect("click decodes");
        assert!(pcm.sample_rate >= 8000, "rate {}", pcm.sample_rate);
        assert!((1..=2).contains(&pcm.channels), "channels {}", pcm.channels);
        assert!(pcm.samples.len() > 1000, "frames {}", pcm.samples.len());
        assert!(pcm.samples.iter().any(|s| *s != 0), "not silence");
        assert!(pcm.duration() > 0.05 && pcm.duration() < 5.0, "duration {}", pcm.duration());
    }

    #[test]
    fn decodes_music_theme() {
        let bytes = std::fs::read(concat!(env!("CARGO_MANIFEST_DIR"), "/assets/sounds/music/theme1.ogg")).unwrap();
        let pcm = OggVorbisDecoder::decode(&bytes).expect("theme decodes");
        assert!(pcm.duration() > 5.0, "duration {}", pcm.duration());
    }
}
