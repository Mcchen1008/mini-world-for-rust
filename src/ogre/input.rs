//! `Ogre::InputManager` — touch, mouse, keyboard and IME text input.
//!
//! The Android host forwarded `MotionEvent`s and key codes through
//! `AppPlayNatives.nativeTouch*` / `nativeKeyDown`, and soft-keyboard edits
//! through `nativeInsertText` / `nativeDeleteBackward`. This type is the
//! native side of that interface; hosts translate their own events into it.

use std::collections::HashSet;
use std::time::Instant;

/// Android key codes that reach the engine (see `AppPlayGLView.onKeyDown`) plus
/// desktop keys used by the PC control scheme.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum KeyCode {
    Unknown(i32),
    /// Android BACK (4)
    Back,
    Backspace,
    Menu,
    Enter,
    DPadCenter,
    Up,
    Down,
    Left,
    Right,
    Space,
    Shift,
    Ctrl,
    Alt,
    Escape,
    Tab,
    Char(char),
    Function(u8),
}

impl KeyCode {
    /// Key name → code for the scripted input (`--keys`): `w`, `space`, `up`, …
    pub fn from_name(name: &str) -> KeyCode {
        match name {
            "space" => KeyCode::Space,
            "enter" => KeyCode::Enter,
            "esc" | "escape" => KeyCode::Escape,
            "tab" => KeyCode::Tab,
            "up" => KeyCode::Up,
            "down" => KeyCode::Down,
            "left" => KeyCode::Left,
            "right" => KeyCode::Right,
            "shift" => KeyCode::Shift,
            "ctrl" => KeyCode::Ctrl,
            "alt" => KeyCode::Alt,
            "backspace" => KeyCode::Backspace,
            other => match other.chars().next() {
                Some(c) if c.is_ascii_alphanumeric() => KeyCode::Char(c.to_ascii_lowercase()),
                _ => KeyCode::Unknown(0),
            },
        }
    }

    /// Convert an Android keycode as forwarded by the Java layer.
    pub fn from_android(code: i32) -> KeyCode {
        match code {
            4 => KeyCode::Back,
            19 => KeyCode::Up,
            20 => KeyCode::Down,
            21 => KeyCode::Left,
            22 => KeyCode::Right,
            23 => KeyCode::DPadCenter,
            61 => KeyCode::Tab,
            62 => KeyCode::Space,
            66 => KeyCode::Enter,
            67 => KeyCode::Backspace,
            82 => KeyCode::Menu,
            other => KeyCode::Unknown(other),
        }
    }

    pub fn name(&self) -> String {
        match self {
            KeyCode::Unknown(c) => format!("Unknown({})", c),
            KeyCode::Back => "Back".into(),
            KeyCode::Backspace => "Backspace".into(),
            KeyCode::Menu => "Menu".into(),
            KeyCode::Enter => "Enter".into(),
            KeyCode::DPadCenter => "DPadCenter".into(),
            KeyCode::Up => "Up".into(),
            KeyCode::Down => "Down".into(),
            KeyCode::Left => "Left".into(),
            KeyCode::Right => "Right".into(),
            KeyCode::Space => "Space".into(),
            KeyCode::Shift => "Shift".into(),
            KeyCode::Ctrl => "Ctrl".into(),
            KeyCode::Alt => "Alt".into(),
            KeyCode::Escape => "Escape".into(),
            KeyCode::Tab => "Tab".into(),
            KeyCode::Char(c) => format!("Char({})", c),
            KeyCode::Function(n) => format!("F{}", n),
        }
    }
}

/// Virtual key modifiers (UITolua `IsShiftPress`, `IsCtrlPress`, `IsAltPress`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Modifiers {
    pub shift: bool,
    pub ctrl: bool,
    pub alt: bool,
}

#[derive(Clone, Copy, Debug)]
pub struct Touch {
    pub id: i32,
    pub x: f32,
    pub y: f32,
    pub start_x: f32,
    pub start_y: f32,
    pub pressed_at: Instant,
}

impl Touch {
    pub fn new(id: i32, x: f32, y: f32) -> Self {
        Touch { id, x, y, start_x: x, start_y: y, pressed_at: Instant::now() }
    }
    pub fn held_ms(&self) -> i64 {
        self.pressed_at.elapsed().as_millis() as i64
    }
    pub fn distance(&self) -> f32 {
        ((self.x - self.start_x).powi(2) + (self.y - self.start_y).powi(2)).sqrt()
    }
}

/// A single mouse button state.
#[derive(Clone, Copy, Debug, Default)]
pub struct MouseButton {
    pub down: bool,
    pub pressed_this_frame: bool,
    pub released_this_frame: bool,
    pub x: f32,
    pub y: f32,
}

#[derive(Clone, Debug, Default)]
pub struct MouseState {
    pub left: MouseButton,
    pub right: MouseButton,
    pub middle: MouseButton,
    pub x: f32,
    pub y: f32,
    pub dx: f32,
    pub dy: f32,
    pub wheel: f32,
}

/// Soft keyboard input type as passed to `OpenIMEKeyboard(type)`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum ImeType {
    /// Android `InputType.TYPE_CLASS_TEXT`
    #[default]
    Text,
    /// `TYPE_CLASS_NUMBER`
    Number,
    /// `TYPE_CLASS_TEXT | TYPE_NUMBER_FLAG_SIGNED` (password-like)
    Password,
    /// `TYPE_TEXT_FLAG_CAP_CHARACTERS` variant used for nicknames
    CapChars,
}

#[derive(Clone, Debug, Default)]
pub struct TextInput {
    /// True while the soft keyboard is requested (OpenIMEKeyboard).
    pub ime_open: bool,
    pub ime_type: Option<ImeType>,
    pub content: String,
    /// Whether newly typed characters are masked (password box).
    pub secret: bool,
}

/// Input events that happened since the last frame, in order.
#[derive(Clone, Debug, PartialEq)]
pub enum InputEvent {
    TouchPressed { id: i32, x: f32, y: f32 },
    TouchMoved { id: i32, x: f32, y: f32 },
    TouchReleased { id: i32, x: f32, y: f32 },
    TouchCancelled { id: i32 },
    KeyPressed { key: KeyCode, mods: Modifiers },
    KeyReleased { key: KeyCode },
    Char(char),
    BackPressed,
    LostFocus,
    InsertText(String),
    DeleteBackward,
    MouseMove { x: f32, y: f32 },
}

#[derive(Default)]
pub struct InputManager {
    touches: Vec<Touch>,
    mouse: MouseState,
    keys_down: HashSet<KeyCode>,
    mods: Modifiers,
    pub text: TextInput,
    events: Vec<InputEvent>,
    /// Last Back-press that was not consumed (`nativeOnBackPressed`).
    back_pressed: bool,
    focus_lost: bool,
    /// Buffer of text the soft keyboard should be seeded with.
    initial_content: String,
    /// Relative mouse motion since the last frame (pixels, locked cursor).
    look: (f32, f32),
}

impl InputManager {
    pub fn new() -> Self {
        InputManager { initial_content: String::new(), ..Default::default() }
    }

    // ---- host callbacks (the `native*` entry points) ----------------------
    pub fn on_touch_pressed(&mut self, id: i32, x: f32, y: f32) {
        self.touches.retain(|t| t.id != id);
        self.touches.push(Touch::new(id, x, y));
        self.events.push(InputEvent::TouchPressed { id, x, y });
    }
    pub fn on_touch_moved(&mut self, ids: &[i32], xs: &[f32], ys: &[f32]) {
        for i in 0..ids.len().min(xs.len()).min(ys.len()) {
            if let Some(t) = self.touches.iter_mut().find(|t| t.id == ids[i]) {
                t.x = xs[i];
                t.y = ys[i];
                self.events.push(InputEvent::TouchMoved { id: ids[i], x: xs[i], y: ys[i] });
            }
        }
    }
    pub fn on_touch_released(&mut self, id: i32, x: f32, y: f32) {
        self.touches.retain(|t| t.id != id);
        self.events.push(InputEvent::TouchReleased { id, x, y });
    }
    pub fn on_touch_cancelled(&mut self, ids: &[i32]) {
        for id in ids {
            self.touches.retain(|t| t.id != *id);
            self.events.push(InputEvent::TouchCancelled { id: *id });
        }
    }

    pub fn on_key_down(&mut self, key: KeyCode, mods: Modifiers) -> bool {
        self.mods = mods;
        self.events.push(InputEvent::KeyPressed { key, mods });
        self.keys_down.insert(key);
        true
    }
    pub fn on_key_up(&mut self, key: KeyCode, mods: Modifiers) {
        self.mods = mods;
        self.keys_down.remove(&key);
        self.events.push(InputEvent::KeyReleased { key });
    }
    pub fn is_key_down(&self, key: KeyCode) -> bool {
        self.keys_down.contains(&key)
    }
    pub fn is_key_pressed(&self, key: KeyCode) -> bool {
        self.events.iter().any(|e| matches!(e, InputEvent::KeyPressed { key: k, .. } if *k == key))
    }
    /// `isKeyPressed("Shift")`, `IsCtrlPress()` … (UITolua).
    pub fn modifier_down(&self, which: &str) -> bool {
        match which {
            "Shift" | "shift" => self.mods.shift,
            "Ctrl" | "ctrl" | "Control" => self.mods.ctrl,
            "Alt" | "alt" => self.mods.alt,
            _ => false,
        }
    }

    pub fn on_char(&mut self, c: char) {
        if self.text.ime_open {
            self.text.content.push(c);
        }
        self.events.push(InputEvent::Char(c));
    }

    pub fn on_back_pressed(&mut self) {
        self.back_pressed = true;
        self.events.push(InputEvent::BackPressed);
    }
    pub fn take_back_pressed(&mut self) -> bool {
        std::mem::take(&mut self.back_pressed)
    }
    pub fn on_lost_focus(&mut self) {
        self.focus_lost = true;
        self.touches.clear();
        self.keys_down.clear();
        self.events.push(InputEvent::LostFocus);
    }
    pub fn take_lost_focus(&mut self) -> bool {
        std::mem::take(&mut self.focus_lost)
    }

    pub fn on_mouse_move(&mut self, x: f32, y: f32, dx: f32, dy: f32) {
        self.mouse.dx = dx;
        self.mouse.dy = dy;
        self.mouse.x = x;
        self.mouse.y = y;
        for b in [&mut self.mouse.left, &mut self.mouse.right, &mut self.mouse.middle] {
            b.x = x;
            b.y = y;
        }
        self.events.push(InputEvent::MouseMove { x, y });
    }
    /// Mouse look: relative motion of a locked cursor (`dx` right, `dy` down).
    pub fn on_mouse_look(&mut self, dx: f32, dy: f32) {
        self.look.0 += dx;
        self.look.1 += dy;
    }
    /// The mouse look motion accumulated since the last frame.
    pub fn take_mouse_look(&mut self) -> (f32, f32) {
        std::mem::take(&mut self.look)
    }
    pub fn on_mouse_button(&mut self, button: usize, down: bool) {
        let b = match button {
            0 => &mut self.mouse.left,
            2 => &mut self.mouse.right,
            _ => &mut self.mouse.middle,
        };
        if down && !b.down {
            b.pressed_this_frame = true;
            self.events.push(InputEvent::TouchPressed { id: 0, x: self.mouse.x, y: self.mouse.y });
        }
        if !down && b.down {
            b.released_this_frame = true;
            self.events.push(InputEvent::TouchReleased { id: 0, x: self.mouse.x, y: self.mouse.y });
        }
        b.down = down;
    }
    pub fn on_wheel(&mut self, delta: f32) {
        self.mouse.wheel += delta;
    }
    pub fn mouse(&self) -> &MouseState {
        &self.mouse
    }

    // ---- text input ------------------------------------------------------
    /// Soft keyboard content for seeding (`nativeGetContentText`).
    pub fn get_content_text(&self) -> String {
        self.text.content.clone()
    }
    /// Called by the host when the IME should appear; returns the text to seed.
    pub fn open_ime(&mut self, ime_type: ImeType) -> (String, bool) {
        let was_open = self.text.ime_open;
        self.text.ime_open = true;
        self.text.ime_type = Some(ime_type);
        (std::mem::take(&mut self.initial_content), was_open)
    }
    /// Ask to open the keyboard with existing content (from Lua `enableIME`).
    pub fn request_ime(&mut self, content: &str, ime_type: ImeType) {
        self.initial_content = content.to_string();
        self.text.content = content.to_string();
        self.text.ime_type = Some(ime_type);
        // the open call is consumed by the host through `open_ime`
        self.text.ime_open = true;
    }
    pub fn ime_wanted(&self) -> bool {
        self.text.ime_open && self.text.ime_type.is_some()
    }
    pub fn close_ime(&mut self) {
        self.text.ime_open = false;
        self.text.ime_type = None;
    }
    pub fn on_insert_text(&mut self, text: &str) {
        self.text.content.push_str(text);
        self.events.push(InputEvent::InsertText(text.to_string()));
    }
    pub fn on_delete_backward(&mut self) {
        self.text.content.pop();
        self.events.push(InputEvent::DeleteBackward);
    }

    pub fn touches(&self) -> &[Touch] {
        &self.touches
    }
    /// Primary touch (first pressed finger), if any.
    pub fn primary_touch(&self) -> Option<&Touch> {
        self.touches.first()
    }

    /// Take all events accumulated since the last frame.
    pub fn take_events(&mut self) -> Vec<InputEvent> {
        std::mem::take(&mut self.events)
    }
    pub fn has_events(&self) -> bool {
        !self.events.is_empty()
    }

    /// Clear per-frame transient state (called at the end of a frame).
    pub fn end_frame(&mut self) {
        self.mouse.left.pressed_this_frame = false;
        self.mouse.left.released_this_frame = false;
        self.mouse.right.pressed_this_frame = false;
        self.mouse.right.released_this_frame = false;
        self.mouse.middle.pressed_this_frame = false;
        self.mouse.middle.released_this_frame = false;
        self.mouse.dx = 0.0;
        self.mouse.dy = 0.0;
        self.mouse.wheel = 0.0;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn touch_lifecycle() {
        let mut im = InputManager::new();
        im.on_touch_pressed(7, 10.0, 20.0);
        im.on_touch_moved(&[7], &[11.0], &[25.0]);
        assert_eq!(im.primary_touch().unwrap().distance() as i32, 5);
        im.on_touch_released(7, 11.0, 25.0);
        assert!(im.primary_touch().is_none());
        let ev = im.take_events();
        assert_eq!(ev.len(), 3);
        assert!(matches!(ev[0], InputEvent::TouchPressed { id: 7, .. }));
        assert!(im.take_events().is_empty());
    }

    #[test]
    fn ime_text() {
        let mut im = InputManager::new();
        im.request_ime("ab", ImeType::Password);
        assert!(im.ime_wanted());
        im.on_insert_text("c");
        im.on_delete_backward();
        assert_eq!(im.get_content_text(), "ab");
        im.close_ime();
        assert!(!im.ime_wanted());
    }

    #[test]
    fn keys() {
        let mut im = InputManager::new();
        assert!(matches!(KeyCode::from_android(4), KeyCode::Back));
        im.on_key_down(KeyCode::Left, Modifiers { shift: true, ..Default::default() });
        assert!(im.is_key_down(KeyCode::Left));
        assert!(im.modifier_down("Shift"));
        im.on_lost_focus();
        assert!(!im.is_key_down(KeyCode::Left));
        assert!(im.take_lost_focus());
    }
}
