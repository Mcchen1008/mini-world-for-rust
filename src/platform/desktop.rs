//! Desktop host — a winit window that shows the engine's frames.
//!
//! With a working graphics adapter the engine thread *records* every frame as
//! a display list ([`crate::ogre::render::DisplayList`]) and the window thread
//! replays it on the GPU with wgpu ([`crate::ogre::render::gpu::Presenter`]):
//! rasterisation, texturing, the depth test and the terrain shading run on
//! the GPU, the engine thread only walks the scene and the UI. Without an
//! adapter (`--render cpu`, no driver) the window falls back to the software
//! renderer: the engine rasterises into an RGBA buffer and the window blits
//! it through softbuffer, as before.
//!
//! The engine (creation, boot, frame loop) runs on its own thread, so the
//! window thread never blocks on it: while the boot reports its steps the
//! window shows the startup screen ([`super::splash`]: black, the centred
//! title, a live progress bar), then it presents the frames the engine thread
//! sends. In GPU mode the engine waits for the window thread to take a frame
//! before recording the next one (one frame in flight), so the loop runs at
//! the display's rate under vsync instead of rendering frames nobody sees.
//! Keyboard, mouse, touch and IME events are forwarded to
//! [`crate::ogre::input::InputManager`] through a channel, exactly like the
//! Java layer did on Android.

use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::sync::mpsc::{Receiver, Sender, TryRecvError};
use std::sync::Arc;
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use winit::application::ApplicationHandler;
use winit::dpi::{LogicalPosition, LogicalSize, Position};
use winit::event::{DeviceEvent, ElementState, Ime, MouseButton, MouseScrollDelta, TouchPhase, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoop};
use winit::keyboard::{Key, NamedKey, PhysicalKey};
use winit::window::{CursorGrabMode, Window, WindowAttributes, WindowId};

use crate::ogre::app::{App, BootProgress};
use crate::ogre::input::{KeyCode, Modifiers};
use crate::ogre::render::DisplayList;
use crate::ogre::render::gpu::Presenter;
use crate::platform::{key_code, Automation, FramePacer, RenderMode, RunInfo, Splash};

/// Title of the main window.
pub const WINDOW_TITLE: &str = "MiniWorld 0.30.0 (Rust)";
/// Frames per second of the startup screen while the engine boots.
const SPLASH_FPS: u32 = 30;
/// How often the window thread looks for a new engine frame. The engine
/// renders as fast as `--max-fps` allows (no limit by default) and the window
/// shows the latest frame it finds, so the poll must be much shorter than a
/// frame: at 4 ms it added up to 4 ms per presented frame (250 a second at
/// most, on top of the time the blit itself takes).
const POLL: Duration = Duration::from_millis(1);

/// How to run the engine in a window ([`run`]).
#[derive(Debug)]
pub struct DesktopRun {
    pub assets: PathBuf,
    pub data: PathBuf,
    /// Render size / initial window size.
    pub width: u32,
    pub height: u32,
    /// Frame rate cap (`--max-fps`), 0 = no cap; the simulation steps at
    /// 30 Hz regardless (see [`App::on_frame_timed`]).
    pub max_fps: i32,
    pub quiet: bool,
    pub quit_on_esc: bool,
    /// Scripted input / stop conditions (`--frames`, `--click`, ...).
    pub auto: Automation,
    /// Software renderer or GPU (`--render`).
    pub render: RenderMode,
    /// Present at the display's refresh rate (`--vsync`); off = as fast as
    /// the frames come, like the software path.
    pub vsync: bool,
    /// Set by the host once the window exists: a GPU presenter works.
    pub gpu: bool,
}

/// Report of a run, run on the engine thread once it stopped.
pub type Report = Box<dyn Fn(&App, &RunInfo) + Send>;

/// Run the engine in a window until the user closes it or the
/// [`Automation`] stops it. Returns what happened before the engine
/// stopped; `errors` holds a startup failure (the window showed it) or is
/// empty. `on_exit` runs on the engine thread after the loop with the app
/// and the same report (end-of-run report of scripted runs).
pub fn run(run: DesktopRun, on_exit: impl Fn(&App, &RunInfo) + Send + 'static) -> Result<RunInfo, String> {
    let event_loop = new_event_loop()?;
    event_loop.set_control_flow(ControlFlow::WaitUntil(Instant::now()));
    let mut host = DesktopHost::new(run, Box::new(on_exit))?;
    event_loop.run_app(&mut host).map_err(|e| format!("winit: {e}"))?;
    host.finish()
}

/// The winit event loop. Its creation connects to the desktop display server
/// (X11/Wayland on Linux, the Windows desktop on Windows) and can panic when
/// a system library is missing, so it is caught and reported as a regular
/// error with the platform-appropriate remedy.
fn new_event_loop() -> Result<EventLoop<()>, String> {
    let attempt = std::panic::catch_unwind(|| EventLoop::new().map_err(|e| format!("winit event loop: {e}")));
    match attempt {
        Ok(r) => r,
        Err(payload) => {
            let detail = payload.downcast_ref::<String>().cloned().or_else(|| payload.downcast_ref::<&str>().map(|s| s.to_string())).unwrap_or_default();
            Err(window_open_error(&detail))
        }
    }
}

#[cfg(target_os = "linux")]
fn window_open_error(detail: &str) -> String {
    format!(
        "could not open the display ({}): {}\n\
         the window needs the X11 client libraries including libxkbcommon-x11: install libxkbcommon-x11-0 (Debian/Ubuntu), libxcb-xkb1 and libxkbcommon-x11-0 (Fedora: libxkbcommon-x11) — or run with --headless",
        display_name(),
        detail
    )
}

#[cfg(target_os = "windows")]
fn window_open_error(detail: &str) -> String {
    format!(
        "could not open a window on the Windows desktop: {detail}\n\
         the desktop window needs an interactive Windows desktop session (it cannot be created from a service or a headless session) — run with --headless for the windowless mode"
    )
}

#[cfg(not(any(target_os = "linux", target_os = "windows")))]
fn window_open_error(detail: &str) -> String {
    format!("could not open the desktop display: {detail}\nrun with --headless for the windowless mode")
}

#[cfg(target_os = "linux")]
fn display_name() -> String {
    match (std::env::var("WAYLAND_DISPLAY"), std::env::var("DISPLAY")) {
        (Ok(w), _) => format!("wayland display {w}"),
        (Err(_), Ok(x)) => format!("X display {x}"),
        (Err(_), Err(_)) => "no WAYLAND_DISPLAY / DISPLAY set".to_string(),
    }
}

/// A host input event in engine units, delivered by the window thread to
/// the engine thread (which owns the input manager).
#[derive(Debug, Clone, PartialEq)]
pub enum Input {
    KeyDown {
        key: KeyCode,
        mods: Modifiers,
        /// The typed character, for keys that produce one without ctrl/alt.
        text: Option<char>,
    },
    KeyUp { key: KeyCode, mods: Modifiers },
    /// IME commit or a character key.
    InsertText(String),
    MouseMove { x: f32, y: f32 },
    /// Relative mouse motion while the cursor is locked for mouse look.
    MouseLook { dx: f32, dy: f32 },
    MouseButton { button: usize, down: bool },
    Wheel(f32),
    Touch { phase: TouchPhase, id: i32, x: f32, y: f32 },
    LostFocus,
}

/// What the engine thread sends to the window thread.
enum FromEngine {
    /// A rendered frame (RGBA8, `w`×`h`) and whether an edit box wants IME.
    Frame { rgba: Vec<u8>, w: u32, h: u32, ime: bool },
    /// New status line of the window title (every 30 frames).
    Title(String),
    /// The boot is over; frames follow.
    Booted,
    /// The engine stopped: what happened before (startup failure in `errors`).
    Done(Box<RunInfo>),
}

/// State shared between the two threads.
struct Shared {
    /// Set by the window thread when the user closes the window.
    close: AtomicBool,
    /// Cleared by the engine thread once the boot is over.
    booting: AtomicBool,
    /// Boot steps for the startup screen.
    progress: Arc<BootProgress>,
    /// GPU mode: the recorded frame waiting for the window thread (one at
    /// most; the engine thread blocks while it is taken).
    display: Mutex<Option<Box<DisplayList>>>,
    display_taken: std::sync::Condvar,
    /// The window thread stopped presenting: a waiting engine thread leaves.
    display_closed: AtomicBool,
    /// The engine is in a world (`SurviveGame`): the mouse is locked for looking.
    in_world: AtomicBool,
    /// Screenshot request of the engine thread (GPU mode): the window thread
    /// answers with the pixels of the last frame.
    readback: Mutex<Option<std::sync::mpsc::Sender<()>>>,
    readback_reply: (Mutex<Option<Option<Vec<u8>>>>, std::sync::Condvar),
}

impl Shared {
    fn new(progress: Arc<BootProgress>) -> Arc<Shared> {
        Arc::new(Shared {
            close: AtomicBool::new(false),
            booting: AtomicBool::new(true),
            progress,
            display: Mutex::new(None),
            display_taken: std::sync::Condvar::new(),
            display_closed: AtomicBool::new(false),
            in_world: AtomicBool::new(false),
            readback: Mutex::new(None),
            readback_reply: (Mutex::new(None), std::sync::Condvar::new()),
        })
    }

    /// Pixels of the last presented frame (GPU mode), `None` when the window
    /// thread does not answer.
    fn request_readback(&self) -> Option<Vec<u8>> {
        let sender = self.readback.lock().unwrap().clone();
        let _ = sender?.send(());
        let (lock, cv) = &self.readback_reply;
        let mut reply = lock.lock().unwrap();
        let deadline = std::time::Instant::now() + std::time::Duration::from_secs(5);
        while reply.is_none() {
            let left = deadline.saturating_duration_since(std::time::Instant::now());
            if left.is_zero() {
                return None;
            }
            reply = cv.wait_timeout(reply, left).unwrap().0;
        }
        reply.take().expect("some")
    }

    /// Answer a pending screenshot request with `rgba`.
    fn answer_readback(&self, rgba: Option<Vec<u8>>) {
        if self.readback.lock().unwrap().is_none() {
            return;
        }
        *self.readback_reply.0.lock().unwrap() = Some(rgba);
        self.readback_reply.1.notify_all();
    }

    /// Hand a recorded frame to the window thread; waits until the previous
    /// one was taken so that one frame is in flight at most.
    fn put_display(&self, list: Box<DisplayList>) {
        let mut slot = self.display.lock().unwrap();
        while slot.is_some() && !self.display_closed.load(Ordering::Acquire) {
            slot = self.display_taken.wait(slot).unwrap();
        }
        if self.display_closed.load(Ordering::Acquire) {
            return;
        }
        *slot = Some(list);
    }

    /// The recorded frame, if the engine thread produced one.
    fn take_display(&self) -> Option<Box<DisplayList>> {
        let list = self.display.lock().unwrap().take();
        self.display_taken.notify_all();
        list
    }
}

/// The engine thread and its channels.
struct Engine {
    thread: Option<JoinHandle<()>>,
    input: Sender<Input>,
    out: Receiver<FromEngine>,
    shared: Arc<Shared>,
    /// Screenshot requests of the engine thread.
    readback: Receiver<()>,
}

/// A rendered frame waiting to be presented.
struct Frame {
    rgba: Vec<u8>,
    w: u32,
    h: u32,
}

struct DesktopHost {
    window: Option<Arc<Window>>,
    context: Option<softbuffer::Context<Arc<Window>>>,
    surface: Option<softbuffer::Surface<Arc<Window>, Arc<Window>>>,
    /// The GPU presenter once the window is up and an adapter works.
    gpu: Option<Presenter>,
    /// The last recorded frame, shown again when the window is resized.
    last_display: Option<Box<DisplayList>>,
    splash: Splash,
    /// The run parameters, kept until the window exists and the engine starts.
    pending: Option<DesktopRun>,
    /// The end-of-run report of scripted runs (runs on the engine thread).
    on_exit: Option<Report>,
    engine: Option<Engine>,
    /// Latest engine frame, if any (replaced when a newer one arrives).
    frame: Option<Frame>,
    /// The boot finished: the engine renders frames.
    booted: bool,
    /// Whether an edit box wants the IME (latest frame's value) and the
    /// value last applied to the window.
    ime: bool,
    ime_shown: bool,
    /// The loop ends after the next paint (engine stopped or window failed).
    exiting: bool,
    /// A resize / expose needs a repaint even without a new frame.
    dirty: bool,
    /// A frame arrived since the last paint.
    fresh: bool,
    /// Report of the stopped engine.
    info: Option<RunInfo>,
    /// A startup failure, shown on the startup screen until the window is closed.
    error: Option<String>,
    modifiers: Modifiers,
    /// Mouse look: the cursor is grabbed and hidden, its motion turns the
    /// camera. On while a world is played; `~` toggles it.
    look: bool,
    /// The engine is in a world (mirror of `Shared::in_world`).
    in_world: bool,
    /// The window has the keyboard focus (a locked cursor needs it).
    focused: bool,
    /// Scripted run (`--frames`, `--screenshot`, `--lua`): no waiting for the user.
    scripted: bool,
    title: String,
}

impl DesktopHost {
    fn new(run: DesktopRun, on_exit: Report) -> Result<DesktopHost, String> {
        let splash = Splash::new().map_err(|e| format!("startup screen: {e}"))?;
        let scripted = run.auto.stop_frame.is_some() || run.auto.screenshot.is_some() || !run.auto.lua.is_empty();
        Ok(DesktopHost {
            window: None,
            context: None,
            surface: None,
            gpu: None,
            last_display: None,
            splash,
            pending: Some(run),
            on_exit: Some(on_exit),
            engine: None,
            frame: None,
            booted: false,
            ime: false,
            ime_shown: false,
            exiting: false,
            dirty: true,
            fresh: false,
            info: None,
            error: None,
            modifiers: Modifiers::default(),
            look: false,
            in_world: false,
            focused: false,
            scripted,
            title: WINDOW_TITLE.to_string(),
        })
    }

    /// The window or the engine could not be set up: report it (the error is
    /// shown when there is a window) and leave after the next paint.
    fn fail(&mut self, error: String) {
        self.info = Some(RunInfo { errors: vec![error.clone()], ..Default::default() });
        if self.window.is_some() {
            self.error = Some(error);
        }
        self.exiting = true;
    }

    /// After the event loop: wait for the engine thread (it shuts the engine
    /// down after its current frame) and report what happened. A window closed
    /// during the boot does not wait for it — the boot writes nothing that
    /// needs finishing, and the process ends anyway.
    fn finish(mut self) -> Result<RunInfo, String> {
        let mut info = self.info.take();
        let engine = self.engine.take();
        if let Some(engine) = &engine {
            // an engine thread waiting for the window to take its frame leaves
            engine.shared.display_closed.store(true, Ordering::Release);
            engine.shared.display_taken.notify_all();
            engine.shared.answer_readback(None);
        }
        if let Some(engine) = engine {
            if !engine.shared.booting.load(Ordering::Acquire) {
                if let Some(thread) = engine.thread {
                    if let Err(payload) = thread.join() {
                        let detail = payload.downcast_ref::<String>().cloned().or_else(|| payload.downcast_ref::<&str>().map(|s| s.to_string())).unwrap_or_default();
                        return Err(format!("engine thread panicked: {detail}"));
                    }
                }
                // the final report, if the window went first
                while let Ok(message) = engine.out.try_recv() {
                    if let FromEngine::Done(report) = message {
                        info = Some(*report);
                    }
                }
            }
        }
        // no report and no failure: the user closed the window during the boot
        Ok(info.unwrap_or_default())
    }

    /// Start the engine thread behind the startup screen.
    fn start_engine(&mut self) {
        if self.pending.is_none() {
            return;
        }
        let Some(on_exit) = self.on_exit.take() else { return };
        let Some(run) = self.pending.take() else { return };
        let shared = Shared::new(Arc::new(BootProgress::new()));
        let (input, input_rx) = std::sync::mpsc::channel();
        let (out, out_rx) = std::sync::mpsc::channel();
        let spawned = std::thread::Builder::new()
            .name("engine".to_string())
            .spawn({
                let shared = shared.clone();
                move || {
                    engine_main(run, shared, input_rx, out, on_exit);
                }
            });
        let (readback_tx, readback_rx) = std::sync::mpsc::channel();
        *shared.readback.lock().unwrap() = Some(readback_tx);
        match spawned {
            Ok(thread) => self.engine = Some(Engine { thread: Some(thread), input, out: out_rx, shared, readback: readback_rx }),
            Err(e) => self.fail(format!("engine thread: {e}")),
        }
    }

    fn progress(&self) -> f32 {
        self.engine.as_ref().map(|e| e.shared.progress.progress()).unwrap_or(0.0)
    }

    fn label(&self) -> String {
        self.engine.as_ref().map(|e| e.shared.progress.label()).unwrap_or_default()
    }

    /// Take what the engine thread sent since the last look.
    fn poll(&mut self) {
        let Some(shared) = self.engine.as_ref().map(|e| e.shared.clone()) else { return };
        // GPU mode: a recorded frame handed over by the engine thread is
        // replayed right away (the engine thread waits until it is taken)
        let taken = shared.take_display();
        if let (Some(gpu), Some(list)) = (self.gpu.as_mut(), taken) {
            let fresh = gpu.present(&list);
            self.last_display = Some(list);
            self.fresh = fresh;
            self.ime = false;
        }
        // entering a world locks the mouse for looking around; leaving it
        // (or the engine stopping) hands the cursor back
        let in_world = shared.in_world.load(Ordering::Acquire);
        if in_world != self.in_world {
            self.in_world = in_world;
            self.set_look(in_world);
        }
        let out = self.engine.as_ref().map(|e| &e.out).expect("engine");
        // a screenshot asked for after the last frame was handed over: the
        // frame is presented first, then read back
        let readback = self.engine.as_ref().and_then(|e| e.readback.try_recv().ok());
        loop {
            match out.try_recv() {
                Ok(FromEngine::Frame { rgba, w, h, ime }) => {
                    self.frame = Some(Frame { rgba, w, h });
                    self.ime = ime;
                    self.fresh = true;
                }
                Ok(FromEngine::Title(status)) => {
                    self.title = format!("{} — {}", WINDOW_TITLE, status);
                    if let Some(w) = &self.window {
                        w.set_title(&self.title);
                    }
                }
                Ok(FromEngine::Booted) => self.booted = true,
                Ok(FromEngine::Done(report)) => {
                    let errors = report.errors.clone();
                    self.info = Some(*report);
                    // a failed startup stays on the screen until the window is
                    // closed, unless nobody looks at it (scripted runs)
                    if self.scripted || errors.is_empty() {
                        self.exiting = true;
                    } else {
                        self.error = Some(errors[0].clone());
                    }
                }
                Err(TryRecvError::Empty) => break,
                Err(TryRecvError::Disconnected) => {
                    // the engine thread ended without a report (a panic in it
                    // is printed by the runtime): the window cannot do anything.
                    // After a report the `Done` handling decides how to end.
                    if self.info.is_none() {
                        self.info = Some(RunInfo { errors: vec![String::from("the engine thread stopped unexpectedly")], ..Default::default() });
                        self.exiting = true;
                    }
                    break;
                }
            }
        }
        if let Some(shared) = self.engine.as_ref().map(|e| e.shared.clone()) {
            if readback.is_some() {
                let rgba = match (self.gpu.as_mut(), self.last_display.as_deref()) {
                    (Some(gpu), Some(list)) => gpu.render_to_rgba(list).ok(),
                    _ => None,
                };
                shared.answer_readback(rgba);
            }
        }
    }

    /// Present: the latest engine frame once the boot is over, else the
    /// startup screen with the progress reported so far.
    fn paint(&mut self) {
        if self.gpu.is_some() {
            // the GPU presenter owns the window once the engine records
            // frames; the startup screen still goes through softbuffer
            if self.booted && self.error.is_none() {
                if let Some(list) = self.last_display.take() {
                    let fresh = self.gpu.as_mut().expect("checked").present(&list);
                    self.last_display = Some(list);
                    self.dirty = false;
                    self.fresh = fresh;
                }
                return;
            }
        }
        let (progress, label, error) = (self.progress(), self.label(), self.error.clone());
        let (Some(window), Some(surface)) = (self.window.clone(), self.surface.as_mut()) else { return };
        let size = window.inner_size();
        let nz = |v: u32| std::num::NonZeroU32::new(v.min(u16::MAX as u32)).unwrap_or(std::num::NonZeroU32::new(1).unwrap());
        let (nw, nh) = (nz(size.width.max(1)), nz(size.height.max(1)));
        if surface.resize(nw, nh).is_err() {
            return;
        }
        let Ok(mut buffer) = surface.buffer_mut() else { return };
        let (bw, bh) = (buffer.width().get() as usize, buffer.height().get() as usize);
        let live = self.booted && error.is_none();
        match if live { self.frame.as_ref() } else { None } {
            Some(frame) => blit_xrgb(&frame.rgba, frame.w as usize, frame.h as usize, &mut buffer, bw, bh),
            None => self.splash.draw(&mut buffer, nw.get(), nh.get(), progress, &label, error.as_deref()),
        }
        let _ = buffer.present();
        self.dirty = false;
        self.fresh = false;
        // the IME follows the engine's edit boxes; the platform restarts its
        // input method on every change, hence only when it changed
        if self.ime != self.ime_shown {
            window.set_ime_allowed(self.ime);
            self.ime_shown = self.ime;
        }
    }

    /// Input events of a key press / release, in the order the Java layer
    /// produced them.
    fn key_events(key: &Key, text: Option<&str>, down: bool, mods: Modifiers) -> Vec<Input> {
        match key {
            Key::Named(named) => {
                let code = match named {
                    NamedKey::Shift => KeyCode::Shift,
                    NamedKey::Control => KeyCode::Ctrl,
                    NamedKey::Alt => KeyCode::Alt,
                    _ => key_code(&format!("{named:?}"), text.and_then(|t| t.chars().next())),
                };
                // the text of a plain key arrives as a character; modifiers,
                // Enter, Space, Tab, Escape and Backspace do not type
                let plain = !mods.ctrl && !mods.alt && !matches!(named, NamedKey::Shift | NamedKey::Control | NamedKey::Alt | NamedKey::Enter | NamedKey::Space | NamedKey::Tab | NamedKey::Escape | NamedKey::Backspace);
                let typed = if plain { text.and_then(|t| t.chars().next()) } else { None };
                if down {
                    vec![Input::KeyDown { key: code, mods, text: typed }]
                } else {
                    vec![Input::KeyUp { key: code, mods }]
                }
            }
            Key::Character(s) => {
                let code = KeyCode::Char(s.chars().next().unwrap_or(' '));
                if down {
                    let mut events = vec![Input::KeyDown { key: code, mods, text: None }];
                    if !mods.ctrl && !mods.alt {
                        events.push(Input::InsertText(s.to_string()));
                    }
                    events
                } else {
                    vec![Input::KeyUp { key: code, mods }]
                }
            }
            _ => Vec::new(),
        }
    }

    fn send(&self, events: impl IntoIterator<Item = Input>) {
        if let Some(engine) = &self.engine {
            // the engine thread is gone: nothing to deliver to
            for event in events {
                let _ = engine.input.send(event);
            }
        }
    }

    fn mouse_pos(window: &Window, x: f64, y: f64) -> (f32, f32) {
        let scale = window.scale_factor();
        ((x / scale) as f32, (y / scale) as f32)
    }

    /// Mouse look on or off: grab the cursor (hidden) or give it back to the
    /// UI. Without the focus the grab is only remembered and applied when the
    /// window is focused again.
    fn set_look(&mut self, on: bool) {
        self.look = on;
        self.apply_cursor_grab();
    }

    fn apply_cursor_grab(&mut self) {
        let Some(w) = self.window.clone() else { return };
        if self.look && self.focused {
            // `Locked` keeps the cursor in place and reports relative motion
            // (Windows, Wayland, macOS); X11 has no locked grab, so the cursor
            // is confined to the window and warped back to the centre instead
            let locked = w.set_cursor_grab(CursorGrabMode::Locked).is_ok();
            let confined = !locked && w.set_cursor_grab(CursorGrabMode::Confined).is_ok();
            if std::env::var_os("MW_TRACE").is_some() {
                eprintln!("[mw] mouse look on (cursor {})", if locked { "locked" } else if confined { "confined" } else { "free" });
            }
            w.set_cursor_visible(false);
            let (cx, cy) = Self::centre(&w);
            // clicks land on the centre (the crosshair) while looking
            self.send([Input::MouseMove { x: cx, y: cy }]);
            if !locked {
                Self::warp_to_centre(&w);
            }
        } else {
            let _ = w.set_cursor_grab(CursorGrabMode::None);
            w.set_cursor_visible(true);
            if std::env::var_os("MW_TRACE").is_some() {
                eprintln!("[mw] mouse look off (cursor released)");
            }
        }
    }

    /// Centre of the window's client area, in engine units.
    fn centre(w: &Window) -> (f32, f32) {
        let size = w.inner_size();
        let scale = w.scale_factor();
        ((size.width as f32 / scale as f32) * 0.5, (size.height as f32 / scale as f32) * 0.5)
    }

    fn warp_to_centre(w: &Window) {
        let size = w.inner_size();
        let scale = w.scale_factor();
        let _ = w.set_cursor_position(Position::Logical(LogicalPosition::new(size.width as f64 / scale * 0.5, size.height as f64 / scale * 0.5)));
    }
}

/// The engine thread: create and boot the engine (the startup screen follows
/// [`BootProgress`]), then run the frame loop until the window closes, the
/// engine quits or the [`Automation`] stops it.
fn engine_main(run: DesktopRun, shared: Arc<Shared>, input: Receiver<Input>, out: Sender<FromEngine>, on_exit: Report) {
    let DesktopRun { assets, data, width, height, max_fps, quiet, quit_on_esc, mut auto, gpu, .. } = run;
    let scripted = auto.stop_frame.is_some() || auto.screenshot.is_some() || !auto.lua.is_empty();
    let mut app = match App::new(&assets, &data, false, quiet) {
        Ok(a) => a,
        Err(e) => {
            let _ = out.send(FromEngine::Done(Box::new(RunInfo { errors: vec![e], ..Default::default() })));
            return;
        }
    };
    if gpu {
        // the window thread replays the frames on the GPU; screenshots come
        // back from it
        app.engine.borrow_mut().set_gpu_rendering(true);
        let shared_png = shared.clone();
        app.engine.borrow_mut().set_frame_reader(move || shared_png.request_readback());
    }
    app.max_frames = auto.stop_frame;
    app.quit_on_esc = quit_on_esc;
    app.set_screen(width, height);
    app.track_boot(shared.progress.clone());
    let started = Instant::now();
    let mut info = RunInfo::default();
    let mut failed = None;
    match app.boot() {
        Ok(n) => {
            info.toc = n;
            info.errors = app.boot_errors.clone();
            info.ui_files = app.ui_files.len();
        }
        Err(e) => {
            info.errors = vec![e.clone()];
            failed = Some(e);
        }
    }
    for err in app.boot_errors.iter().take(50) {
        app.engine.borrow().log().warn("boot", err);
    }
    info.boot_ms = started.elapsed().as_millis();
    shared.booting.store(false, Ordering::Release);
    if let Some(e) = failed {
        // the host showed the error (or nobody looks: scripted runs)
        app.engine.borrow().root.log().error("host", e);
        if scripted {
            on_exit(&app, &info);
        }
        let _ = out.send(FromEngine::Done(Box::new(info)));
        return;
    }
    let _ = out.send(FromEngine::Booted);
    // input that arrived while the boot ran (the user clicking the window to
    // focus it) must not hit the first game frame
    while input.try_recv().is_ok() {}
    let mut stdout = std::io::stdout();
    auto.after_boot(&mut app, &mut stdout);
    let mut pacer = FramePacer::new(max_fps);
    loop {
        if shared.close.load(Ordering::Acquire) {
            break;
        }
        while let Ok(event) = input.try_recv() {
            apply_input(&mut app, event);
        }
        // real time since the previous frame began (the pacer only waits when
        // the frame rate is capped); the simulation steps over it in fixed
        // 30 Hz steps, the frame is rendered once
        let dt = pacer.pace();
        let steps = app.on_frame_timed(dt, |app| auto.before_frame(app));
        // what is keyed to a step number runs once per step, not per render
        if steps > 0 {
            auto.after_frame(&mut app);
        }
        if app.quit {
            break;
        }
        shared.in_world.store(app.engine.borrow().in_world(), Ordering::Release);
        let ime = app.ime_wanted();
        let title = (steps > 0 && app.frames % 30 == 1).then(|| app.summary_short());
        if gpu {
            // the recorded frame goes to the window thread (one in flight)
            if let Some(list) = app.engine.borrow_mut().take_display() {
                shared.put_display(list);
            }
            if shared.close.load(Ordering::Acquire) {
                break;
            }
        } else {
            // the frame goes to the window; the engine keeps its own copy for
            // screenshots
            let frame = {
                let e = app.engine.borrow();
                Frame { rgba: e.target.frame.clone(), w: e.target.width, h: e.target.height }
            };
            if out.send(FromEngine::Frame { rgba: frame.rgba, w: frame.w, h: frame.h, ime }).is_err() {
                break;
            }
        }
        if let Some(status) = title {
            let _ = out.send(FromEngine::Title(status));
        }
    }
    // `--lua-after`: the snippets look at the state after the last frame,
    // before the engine shuts down (as the headless host runs them)
    if !auto.lua_after.is_empty() {
        auto.after_frames(&mut app, &mut stdout);
    }
    app.shutdown();
    let (_, written) = auto.finish(&mut app);
    info.screenshot = written;
    info.saved = auto.saved().to_vec();
    if scripted {
        on_exit(&app, &info);
    }
    let _ = out.send(FromEngine::Done(Box::new(info)));
}

/// Apply one host input event to the engine's input manager (engine thread).
fn apply_input(app: &mut App, event: Input) {
    let mut e = app.engine.borrow_mut();
    let input = &mut e.input;
    match event {
        Input::KeyDown { key, mods, text } => {
            input.on_key_down(key, mods);
            if let Some(c) = text {
                input.on_char(c);
            }
        }
        Input::KeyUp { key, mods } => input.on_key_up(key, mods),
        Input::InsertText(text) => input.on_insert_text(&text),
        Input::MouseMove { x, y } => input.on_mouse_move(x, y, 0.0, 0.0),
        Input::MouseLook { dx, dy } => input.on_mouse_look(dx, dy),
        Input::MouseButton { button, down } => input.on_mouse_button(button, down),
        Input::Wheel(delta) => input.on_wheel(delta),
        Input::Touch { phase, id, x, y } => match phase {
            TouchPhase::Started => input.on_touch_pressed(id, x, y),
            TouchPhase::Moved => input.on_touch_moved(&[id], &[x], &[y]),
            TouchPhase::Ended => input.on_touch_released(id, x, y),
            TouchPhase::Cancelled => input.on_touch_cancelled(&[id]),
        },
        Input::LostFocus => input.on_lost_focus(),
    }
}

impl ApplicationHandler for DesktopHost {
    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if self.window.is_some() || self.pending.is_none() {
            return;
        }
        let (w, h) = self.pending.as_ref().map(|r| (r.width, r.height)).unwrap_or((1280, 720));
        let attrs = WindowAttributes::default().with_title(self.title.clone()).with_inner_size(LogicalSize::new(w as f64, h as f64)).with_resizable(true);
        let window = match event_loop.create_window(attrs) {
            Ok(w) => Arc::new(w),
            Err(e) => {
                self.fail(format!("window: {e}"));
                return;
            }
        };
        match softbuffer::Context::new(window.clone()) {
            Ok(context) => match softbuffer::Surface::new(&context, window.clone()) {
                Ok(s) => {
                    self.window = Some(window);
                    self.context = Some(context);
                    self.surface = Some(s);
                }
                Err(e) => self.fail(format!("surface: {e}")),
            },
            Err(e) => self.fail(format!("softbuffer context: {e}")),
        }
        if self.exiting {
            return;
        }
        let (mode, vsync) = self.pending.as_ref().map(|r| (r.render, r.vsync)).unwrap_or((RenderMode::Cpu, false));
        if mode != RenderMode::Cpu {
            match Presenter::new(self.window.as_ref().expect("window").clone(), (w, h), vsync, mode == RenderMode::Gpu) {
                Ok(p) => {
                    eprintln!("[mw] gpu: {} ({:?})", p.info.name, p.info.backend);
                    self.gpu = Some(p);
                }
                Err(e) => eprintln!("[mw] gpu unavailable, software renderer: {e}"),
            }
        }
        if let Some(run) = self.pending.as_mut() {
            run.gpu = self.gpu.is_some();
        }
        // the window is up: the engine starts loading behind the startup screen
        self.start_engine();
    }

    fn window_event(&mut self, event_loop: &ActiveEventLoop, _id: WindowId, event: WindowEvent) {
        match event {
            WindowEvent::CloseRequested => {
                // the engine thread shuts the engine down after its frame
                if let Some(engine) = &self.engine {
                    engine.shared.close.store(true, Ordering::Release);
                }
                self.exiting = true;
                event_loop.exit();
            }
            // expose / resize: repaint what is on screen (splash or the last frame)
            WindowEvent::RedrawRequested => self.paint(),
            WindowEvent::Resized(size) => {
                if let Some(gpu) = self.gpu.as_mut() {
                    gpu.resize(size.width, size.height);
                }
                self.paint();
            }
            WindowEvent::KeyboardInput { event, .. } => {
                let down = event.state == ElementState::Pressed;
                // `~` (the backquote key, with or without shift) hands the
                // mouse to the UI and back while a world is played
                if down && self.in_world && event.physical_key == PhysicalKey::Code(winit::keyboard::KeyCode::Backquote) {
                    self.set_look(!self.look);
                }
                self.send(DesktopHost::key_events(&event.logical_key, event.text.as_ref().map(|t| t.as_str()), down, self.modifiers));
            }
            WindowEvent::Ime(Ime::Commit(text)) => self.send([Input::InsertText(text)]),
            WindowEvent::ModifiersChanged(m) => {
                let s = m.state();
                let was = self.modifiers;
                self.modifiers = Modifiers { shift: s.shift_key(), ctrl: s.control_key(), alt: s.alt_key() };
                let mods = self.modifiers;
                self.send(
                    [(mods.shift, was.shift, KeyCode::Shift), (mods.ctrl, was.ctrl, KeyCode::Ctrl), (mods.alt, was.alt, KeyCode::Alt)].into_iter().filter_map(|(on, was, key)| match (on, was) {
                        (true, false) => Some(Input::KeyDown { key, mods, text: None }),
                        (false, true) => Some(Input::KeyUp { key, mods }),
                        _ => None,
                    }),
                );
            }
            WindowEvent::CursorMoved { position, .. } => {
                if let Some(w) = &self.window {
                    if self.look {
                        // confined cursor (X11): keep it away from the window
                        // edges; the motion itself arrives as raw `MouseMotion`
                        let size = w.inner_size();
                        let (cx, cy) = (size.width as f64 * 0.5, size.height as f64 * 0.5);
                        if (position.x - cx).abs() > 1.0 || (position.y - cy).abs() > 1.0 {
                            Self::warp_to_centre(w);
                        }
                        return;
                    }
                    let (x, y) = Self::mouse_pos(w, position.x, position.y);
                    self.send([Input::MouseMove { x, y }]);
                }
            }
            WindowEvent::MouseInput { state, button, .. } => {
                let idx = match button {
                    MouseButton::Left => 0,
                    MouseButton::Right => 1,
                    MouseButton::Middle => 2,
                    _ => 3,
                };
                // the input manager queues the press / release; the frame
                // loop (`App::handle_input`) turns it into the UI click
                self.send([Input::MouseButton { button: idx, down: state == ElementState::Pressed }]);
            }
            WindowEvent::MouseWheel { delta, .. } => {
                let d = match delta {
                    MouseScrollDelta::LineDelta(_, y) => y * 60.0,
                    MouseScrollDelta::PixelDelta(p) => p.y as f32,
                };
                self.send([Input::Wheel(d)]);
            }
            WindowEvent::Touch(touch) => {
                if let Some(w) = &self.window {
                    let (x, y) = Self::mouse_pos(w, touch.location.x, touch.location.y);
                    self.send([Input::Touch { phase: touch.phase, id: touch.id as i32, x, y }]);
                }
            }
            WindowEvent::Focused(f) => {
                if std::env::var_os("MW_TRACE").is_some() {
                    eprintln!("[mw] window focus {f}");
                }
                self.focused = f;
                if !f {
                    self.send([Input::LostFocus]);
                }
                // the grab only exists while the window has the focus
                self.apply_cursor_grab();
            }
            _ => {}
        }
    }

    fn device_event(&mut self, _event_loop: &ActiveEventLoop, _device: winit::event::DeviceId, event: DeviceEvent) {
        // raw pointer motion (not the warped cursor position) turns the camera
        if let DeviceEvent::MouseMotion { delta } = event {
            if self.look && self.focused {
                self.send([Input::MouseLook { dx: delta.0 as f32, dy: delta.1 as f32 }]);
            }
        }
    }

    fn about_to_wait(&mut self, event_loop: &ActiveEventLoop) {
        self.poll();
        if self.exiting {
            event_loop.exit();
            return;
        }
        // the startup screen animates on its own; once the engine renders, the
        // window only changes when a frame arrived (or the window did)
        if self.dirty || self.fresh || !self.booted {
            self.paint();
        }
        let wait = if self.booted { POLL } else { Duration::from_secs(1) / SPLASH_FPS.max(1) };
        event_loop.set_control_flow(ControlFlow::WaitUntil(Instant::now() + wait));
    }
}

/// Blit an RGBA8 frame into a softbuffer (`XRGB8888`) with nearest-neighbour scaling.
fn blit_xrgb(frame: &[u8], fw: usize, fh: usize, buffer: &mut [u32], bw: usize, bh: usize) {
    if fw == 0 || fh == 0 || bw == 0 || bh == 0 || frame.len() < fw * fh * 4 {
        return;
    }
    for y in 0..bh {
        let sy = (y * fh / bh).min(fh - 1);
        for x in 0..bw {
            let sx = (x * fw / bw).min(fw - 1);
            let i = (sy * fw + sx) * 4;
            buffer[y * bw + x] = ((frame[i] as u32) << 16) | ((frame[i + 1] as u32) << 8) | frame[i + 2] as u32;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn blit_scales_and_packs() {
        let frame = [255u8, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 255, 255, 255, 255];
        let mut buf = vec![0u32; 4];
        blit_xrgb(&frame, 2, 2, &mut buf, 2, 2);
        assert_eq!(buf, [0xFF0000, 0x00FF00, 0x0000FF, 0xFFFFFF]);
        let mut small = vec![0u32; 1];
        blit_xrgb(&frame, 2, 2, &mut small, 1, 1);
        assert_eq!(small, [0xFF0000], "top-left pixel");
        let mut big = vec![0u32; 16];
        blit_xrgb(&frame, 2, 2, &mut big, 4, 4);
        assert_eq!(big[15], 0xFFFFFF);
        let mut none = vec![7u32; 2];
        blit_xrgb(&[0u8; 3], 1, 1, &mut none, 2, 1);
        assert_eq!(none, [7, 7], "short frame leaves the buffer alone");
    }

    fn key(k: NamedKey) -> Key {
        Key::Named(k)
    }

    #[test]
    fn key_events_match_the_java_layer() {
        let none = Modifiers::default();
        let ctrl = Modifiers { ctrl: true, ..none };
        // a character key: key down, then the text
        assert_eq!(DesktopHost::key_events(&Key::Character("a".into()), None, true, none), vec![Input::KeyDown { key: KeyCode::Char('a'), mods: none, text: None }, Input::InsertText("a".to_string())]);
        // ctrl combos do not type
        assert_eq!(DesktopHost::key_events(&Key::Character("a".into()), None, true, ctrl), vec![Input::KeyDown { key: KeyCode::Char('a'), mods: ctrl, text: None }]);
        // special keys never type
        assert_eq!(DesktopHost::key_events(&key(NamedKey::Enter), Some("\r"), true, none), vec![Input::KeyDown { key: KeyCode::Enter, mods: none, text: None }]);
        assert_eq!(DesktopHost::key_events(&key(NamedKey::Space), Some(" "), true, none), vec![Input::KeyDown { key: KeyCode::Space, mods: none, text: None }]);
        assert_eq!(DesktopHost::key_events(&key(NamedKey::ArrowUp), None, true, none), vec![Input::KeyDown { key: KeyCode::Up, mods: none, text: None }]);
        // releases never carry text
        assert_eq!(DesktopHost::key_events(&Key::Character("b".into()), None, false, none), vec![Input::KeyUp { key: KeyCode::Char('b'), mods: none }]);
        // the modifiers themselves
        assert_eq!(DesktopHost::key_events(&key(NamedKey::Shift), None, true, none), vec![Input::KeyDown { key: KeyCode::Shift, mods: none, text: None }]);
        // keys without a name produce nothing
        assert!(DesktopHost::key_events(&Key::Unidentified(winit::keyboard::NativeKey::Unidentified), None, true, none).is_empty());
    }
}
