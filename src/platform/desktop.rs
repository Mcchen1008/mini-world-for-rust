//! Desktop host — a winit window whose pixels come from the engine's
//! software renderer (softbuffer). Keyboard, mouse, touch and IME events
//! are forwarded to [`crate::ogre::input::InputManager`] exactly like the
//! Java layer did on Android.

use std::cell::RefCell;
use std::rc::Rc;
use std::sync::Arc;
use std::time::Instant;

use winit::application::ApplicationHandler;
use winit::dpi::LogicalSize;
use winit::event::{ElementState, Ime, MouseButton, MouseScrollDelta, TouchPhase, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoop};
use winit::keyboard::{Key, NamedKey};
use winit::window::{Window, WindowAttributes, WindowId};

use crate::ogre::app::App;
use crate::ogre::input::{KeyCode, Modifiers};
use crate::platform::{key_code, FramePacer};

/// Title of the main window.
pub const WINDOW_TITLE: &str = "MiniWorld 0.30.0 (Rust)";

/// Run the engine in a window until the user closes it.
pub fn run(app: App, width: u32, height: u32, max_fps: i32, quit_on_esc: bool) -> Result<(), String> {
    let event_loop = EventLoop::new().map_err(|e| format!("winit event loop: {e}"))?;
    event_loop.set_control_flow(ControlFlow::Poll);
    let mut host = DesktopHost::new(Rc::new(RefCell::new(app)), width, height, max_fps, quit_on_esc);
    event_loop.run_app(&mut host).map_err(|e| format!("winit: {e}"))
}

struct DesktopHost {
    app: Rc<RefCell<App>>,
    window: Option<Arc<Window>>,
    context: Option<softbuffer::Context<Arc<Window>>>,
    surface: Option<softbuffer::Surface<Arc<Window>, Arc<Window>>>,
    pacer: FramePacer,
    title: String,
    boot_done: bool,
    error: Option<String>,
    modifiers: Modifiers,
    cursor: Option<(f64, f64)>,
}

impl DesktopHost {
    fn new(app: Rc<RefCell<App>>, width: u32, height: u32, max_fps: i32, quit_on_esc: bool) -> DesktopHost {
        app.borrow_mut().quit_on_esc = quit_on_esc;
        app.borrow_mut().set_screen(width, height);
        DesktopHost { app, window: None, context: None, surface: None, pacer: FramePacer::new(max_fps), title: WINDOW_TITLE.to_string(), boot_done: false, error: None, modifiers: Modifiers::default(), cursor: None }
    }

    fn boot(&mut self) {
        let mut app = self.app.borrow_mut();
        if let Err(e) = app.boot() {
            self.error = Some(e);
        }
        for err in app.boot_errors.iter().take(50) {
            app.engine.borrow().log().warn("boot", err);
        }
        self.boot_done = true;
    }

    fn frame(&mut self) {
        if let Some(e) = &self.error {
            self.app.borrow_mut().quit = true;
            self.app.borrow().engine.borrow().root.log().error("host", e.clone());
            return;
        }
        let dt = self.pacer.pace();
        self.app.borrow_mut().on_frame(dt);
        if self.app.borrow().quit {
            return;
        }
        let (frame, fw, fh) = {
            let app = self.app.borrow();
            let e = app.engine.borrow();
            (e.target.frame.clone(), e.target.width, e.target.height)
        };
        if let (Some(window), Some(surface)) = (&self.window, &mut self.surface) {
            let size = window.inner_size();
            let (w, h) = (size.width.max(1), size.height.max(1));
            let nz = |v: u32| std::num::NonZeroU32::new(v.min(u16::MAX as u32)).unwrap_or(std::num::NonZeroU32::new(1).unwrap());
            let (nw, nh) = (nz(w), nz(h));
            if surface.resize(nw, nh).is_ok() {
                if let Ok(mut buffer) = surface.buffer_mut() {
                    let (bw, bh) = (buffer.width().get() as usize, buffer.height().get() as usize);
                    blit_xrgb(&frame, fw as usize, fh as usize, &mut buffer, bw, bh);
                    let _ = buffer.present();
                }
            }
            window.set_ime_allowed(self.app.borrow().ime_wanted());
            let title = format!("{} — {}", self.title, self.app.borrow().summary_short());
            window.set_title(&title);
            window.request_redraw();
        }
    }

    fn key(&mut self, key: &Key, text: Option<&str>, down: bool) {
        let mods = self.modifiers;
        let app = self.app.borrow_mut();
        let input = &mut app.engine.borrow_mut().input;
        match key {
            Key::Named(named) => {
                let code = match named {
                    NamedKey::Shift => KeyCode::Shift,
                    NamedKey::Control => KeyCode::Ctrl,
                    NamedKey::Alt => KeyCode::Alt,
                    _ => key_code(&format!("{named:?}"), text.and_then(|t| t.chars().next())),
                };
                if down {
                    input.on_key_down(code, mods);
                } else {
                    input.on_key_up(code, mods);
                }
                if !matches!(named, NamedKey::Shift | NamedKey::Control | NamedKey::Alt | NamedKey::Enter | NamedKey::Space | NamedKey::Tab | NamedKey::Escape | NamedKey::Backspace) {
                    if let (true, Some(t)) = (down, text) {
                        if !mods.ctrl && !mods.alt {
                            input.on_char(t.chars().next().unwrap_or(' '));
                        }
                    }
                }
            }
            Key::Character(s) => {
                let code = KeyCode::Char(s.chars().next().unwrap_or(' '));
                if down {
                    input.on_key_down(code, mods);
                    if !mods.ctrl && !mods.alt {
                        input.on_insert_text(s);
                    }
                } else {
                    input.on_key_up(code, mods);
                }
            }
            _ => {}
        }
    }

    fn mouse_pos(window: &Window, x: f64, y: f64) -> (f32, f32) {
        let scale = window.scale_factor();
        ((x / scale) as f32, (y / scale) as f32)
    }
}

impl ApplicationHandler for DesktopHost {
    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if self.window.is_some() {
            return;
        }
        let (w, h) = self.app.borrow().screen_size();
        let attrs = WindowAttributes::default().with_title(self.title.clone()).with_inner_size(LogicalSize::new(w as f64, h as f64)).with_resizable(true);
        let window = match event_loop.create_window(attrs) {
            Ok(w) => Arc::new(w),
            Err(e) => {
                self.error = Some(format!("window: {e}"));
                return;
            }
        };
        match softbuffer::Context::new(window.clone()) {
            Ok(context) => {
                match softbuffer::Surface::new(&context, window.clone()) {
                    Ok(s) => {
                        self.window = Some(window);
                        self.context = Some(context);
                        self.surface = Some(s);
                    }
                    Err(e) => self.error = Some(format!("surface: {e}")),
                }
            }
            Err(e) => self.error = Some(format!("softbuffer context: {e}")),
        }
        self.boot();
    }

    fn window_event(&mut self, event_loop: &ActiveEventLoop, _id: WindowId, event: WindowEvent) {
        match event {
            WindowEvent::CloseRequested => {
                self.app.borrow_mut().shutdown();
                event_loop.exit();
            }
            WindowEvent::RedrawRequested => self.frame(),
            WindowEvent::Resized(_) => {
                if let Some(w) = &self.window {
                    w.request_redraw();
                }
            }
            WindowEvent::KeyboardInput { event, .. } => {
                let down = event.state == ElementState::Pressed;
                self.key(&event.logical_key, event.text.as_ref().map(|t| t.as_str()), down);
            }
            WindowEvent::Ime(Ime::Commit(text)) => {
                let app = self.app.borrow_mut();
                app.engine.borrow_mut().input.on_insert_text(&text);
            }
            WindowEvent::ModifiersChanged(m) => {
                let s = m.state();
                let (shift, ctrl, alt) = (s.shift_key(), s.control_key(), s.alt_key());
                self.modifiers = Modifiers { shift, ctrl, alt };
                let mods = self.modifiers;
                let app = self.app.borrow_mut();
                let input = &mut app.engine.borrow_mut().input;
                for (on, code) in [(shift, KeyCode::Shift), (ctrl, KeyCode::Ctrl), (alt, KeyCode::Alt)] {
                    let was = input.is_key_down(code);
                    if on && !was {
                        input.on_key_down(code, mods);
                    } else if !on && was {
                        input.on_key_up(code, mods);
                    }
                }
            }
            WindowEvent::CursorMoved { position, .. } => {
                self.cursor = Some((position.x, position.y));
                if let Some(w) = &self.window {
                    let (x, y) = Self::mouse_pos(w, position.x, position.y);
                    let app = self.app.borrow_mut();
                    app.engine.borrow_mut().input.on_mouse_move(x, y, 0.0, 0.0);
                }
            }
            WindowEvent::MouseInput { state, button, .. } => {
                let idx = match button {
                    MouseButton::Left => 0,
                    MouseButton::Right => 1,
                    MouseButton::Middle => 2,
                    _ => 3,
                };
                let down = state == ElementState::Pressed;
                {
                    let app = self.app.borrow_mut();
                    app.engine.borrow_mut().input.on_mouse_button(idx, down);
                }
                if button == MouseButton::Left && down {
                    if let Some(w) = &self.window {
                        if let Some((px, py)) = self.cursor {
                            let (x, y) = Self::mouse_pos(w, px, py);
                            self.app.borrow_mut().click(x, y);
                        }
                    }
                }
            }
            WindowEvent::MouseWheel { delta, .. } => {
                let d = match delta {
                    MouseScrollDelta::LineDelta(_, y) => y * 60.0,
                    MouseScrollDelta::PixelDelta(p) => p.y as f32,
                };
                let app = self.app.borrow_mut();
                app.engine.borrow_mut().input.on_wheel(d);
            }
            WindowEvent::Touch(touch) => {
                if let Some(w) = &self.window {
                    let (x, y) = Self::mouse_pos(w, touch.location.x, touch.location.y);
                    let app = self.app.borrow_mut();
                    match touch.phase {
                        TouchPhase::Started => {
                            app.engine.borrow_mut().input.on_touch_pressed(touch.id as i32, x, y);
                            drop(app);
                            self.app.borrow_mut().click(x, y);
                        }
                        TouchPhase::Moved => app.engine.borrow_mut().input.on_touch_moved(&[touch.id as i32], &[x], &[y]),
                        TouchPhase::Ended => app.engine.borrow_mut().input.on_touch_released(touch.id as i32, x, y),
                        TouchPhase::Cancelled => app.engine.borrow_mut().input.on_touch_cancelled(&[touch.id as i32]),
                    }
                }
            }
            WindowEvent::Focused(f) => {
                if !f {
                    let app = self.app.borrow_mut();
                    app.engine.borrow_mut().input.on_lost_focus();
                }
            }
            _ => {}
        }
    }

    fn about_to_wait(&mut self, event_loop: &ActiveEventLoop) {
        if self.boot_done {
            self.frame();
            if self.app.borrow().quit {
                self.app.borrow_mut().shutdown();
                event_loop.exit();
            }
        }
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

/// Keep `Instant` referenced: the pacer uses it for frame timing.
#[allow(dead_code)]
fn _now() -> Instant {
    Instant::now()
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
}
