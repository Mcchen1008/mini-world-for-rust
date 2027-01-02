//! `GameUI` — the WoW-FrameXML-style user interface: XML layout files,
//! frames / regions, Lua handler scripts, software rendering and hit testing.
//!
//! The original engine used a CEGUI-derived `Ogre::UIRenderer` with a
//! `FrameManager` (`UIFrameMgr` in Lua). Coordinates are top-left origin, y
//! downwards (CEGUI unified axes); the design size is the 1280×720 window of
//! `iworld.cfg`, scaled to the real window.
//!
//! Frame objects exposed to Lua carry a handle (`handles::frame`); their
//! handlers run through [`crate::ogre::script_vm::ScriptVm::call_handler`].

use std::borrow::Cow;
use std::collections::HashMap;
use std::sync::Arc;

use crate::game::def::DefManager;
use crate::game::event::GameEvent;
use crate::ogre::filesystem::FileSystem;
use crate::ogre::math::Color;
use crate::ogre::render::font::{FontId, FontManager};
use crate::ogre::render::{Canvas, IntRect};
use crate::ogre::resource::{Image, TextureCache};
use crate::ogre::script_vm::ScriptVm;
use crate::ogre::xml::XmlNode;

pub type FrameId = u32;
pub type RegionId = u32;

/// Name of the implicit parent of every top-level frame.
pub const ROOT_NAME: &str = "UIClient";
/// Default `fonttype` when a `FontString` names none.
pub const FONT_DEFAULT: &str = "BlackFont";

/// Handles of UI objects (see `lua_bindings` for the object kinds).
pub mod handles {
    use super::{FrameId, RegionId};
    pub const FRAME_BASE: u64 = 1 << 40;
    pub const REGION_BASE: u64 = 1 << 41;
    pub fn frame(id: FrameId) -> u64 {
        FRAME_BASE | id as u64
    }
    pub fn region(id: RegionId) -> u64 {
        REGION_BASE | id as u64
    }
    pub fn frame_of(h: u64) -> Option<FrameId> {
        (h & FRAME_BASE != 0 && h & REGION_BASE == 0).then_some((h & 0xFFFF_FFFF) as FrameId)
    }
    pub fn region_of(h: u64) -> Option<RegionId> {
        (h & REGION_BASE != 0).then_some((h & 0xFFFF_FFFF) as RegionId)
    }
}

/// Frame strata (`frameStrata` attribute), drawn in this order.
pub fn strata_of(name: &str) -> i32 {
    match name.to_ascii_uppercase().as_str() {
        "BACKGROUND" => 0,
        "LOW" => 1,
        "MEDIUM" => 2,
        "HIGH" => 3,
        "DIALOG" => 4,
        "OVERLAY" => 5,
        "TOOLTIP" => 6,
        "FULLSCREEN" => 7,
        _ => 2,
    }
}

fn layer_level(name: &str) -> i32 {
    match name.to_ascii_uppercase().as_str() {
        "BACKGROUND" => 0,
        "ARTWORK" => 1,
        "OVERLAY" => 2,
        "HIGHLIGHT" => 3,
        _ => 1,
    }
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Anchor {
    pub point: String,
    /// Frame name or `$parent`.
    pub relative_to: String,
    pub relative_point: String,
    pub x: f32,
    pub y: f32,
}

impl Anchor {
    pub fn topleft() -> Anchor {
        Anchor { point: "topleft".into(), relative_to: "$parent".into(), relative_point: "topleft".into(), x: 0.0, y: 0.0 }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Side {
    Left,
    Right,
    Top,
    Bottom,
    Center,
}

/// Split an anchor point name into (horizontal, vertical) parts.
/// Sides of an anchor point; a one-sided point (`top`, `left`) has no side
/// on the other axis, which means it is centred there.
fn sides_raw(point: &str) -> (Option<Side>, Option<Side>) {
    let p = point.to_ascii_lowercase();
    let h = if p.contains("left") { Some(Side::Left) } else if p.contains("right") { Some(Side::Right) } else if p.contains("center") || p.contains("middle") { Some(Side::Center) } else { None };
    let v = if p.contains("top") { Some(Side::Top) } else if p.contains("bottom") { Some(Side::Bottom) } else if p.contains("center") || p.contains("middle") { Some(Side::Center) } else { None };
    (h, v)
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Size {
    pub w: f32,
    pub h: f32,
    /// `RelDimension` — fraction of the parent size added to w / h.
    pub rel_w: f32,
    pub rel_h: f32,
    pub explicit: bool,
}

impl Size {
    fn of(&self, parent: (f32, f32)) -> (f32, f32) {
        (self.w + self.rel_w * parent.0, self.h + self.rel_h * parent.1)
    }
    pub fn fixed(w: f32, h: f32) -> Size {
        Size { w, h, rel_w: 0.0, rel_h: 0.0, explicit: true }
    }
    pub fn fill() -> Size {
        Size { w: 0.0, h: 0.0, rel_w: 1.0, rel_h: 1.0, explicit: false }
    }
}

/// One sub-rectangle of a nine-slice texture (`<Center><Left …/>`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Slice {
    pub name: String,
    pub offset_x: f32,
    pub offset_y: f32,
    pub w: f32,
    pub h: f32,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Texture {
    /// Resource path: an image, or a TexturePacker `.xml` atlas (then
    /// `uvname` names the sprite).
    pub file: String,
    pub uvname: String,
    /// `x y w h` attributes: sub-rectangle in texels.
    pub sub: Option<(f32, f32, f32, f32)>,
    pub color: Color,
    pub alpha: f32,
    pub draw_type: String,
    pub stretch_edge: bool,
    pub slices: Vec<Slice>,
    /// `SetAngle` (degrees, clockwise), `MirrorVertically` / `MirrorHorizontally`.
    pub angle: f32,
    pub mirror_h: bool,
    pub mirror_v: bool,
    /// `UVType="mirroeu|mirroev|turn90|turn180|turn270"` / `setUvType(0..5)`:
    /// how the sprite is placed in its rectangle.
    pub uv_type: UvType,
    /// `<UVAnimation texrows="R" texcols="C"/>`: the image is a frame grid.
    pub anim: Option<(u32, u32)>,
    /// `alphamode="add"`: glow effects add to the background.
    pub additive: bool,
    /// `<NineSquare ox oy tilew tileh>`: a 9-slice board whose corner tiles
    /// are `tilew` x `tileh` texels at `(ox, oy)` in the sprite (expanded at
    /// draw time, when the sprite rectangle is known).
    pub nine: Option<(f32, f32, f32, f32)>,
}

impl Default for Texture {
    fn default() -> Self {
        Texture { file: String::new(), uvname: String::new(), sub: None, color: Color::WHITE, alpha: 1.0, draw_type: String::new(), stretch_edge: false, slices: Vec::new(), angle: 0.0, mirror_h: false, mirror_v: false, uv_type: UvType::None, anim: None, additive: false, nine: None }
    }
}

/// Sprite placement (`Texture UVType`). `MirrorU` flips the U axis (left ↔
/// right), `MirrorV` the V axis (top ↔ bottom); `Turn*` rotate clockwise.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub enum UvType {
    #[default]
    None,
    Turn90,
    Turn180,
    Turn270,
    MirrorU,
    MirrorV,
}

impl UvType {
    /// The `UVType` attribute of the UI XML.
    pub fn parse(v: &str) -> Option<UvType> {
        Some(match v.trim().to_ascii_lowercase().as_str() {
            "" | "none" | "0" => UvType::None,
            "turn90" | "1" => UvType::Turn90,
            "turn180" | "turn-180" | "2" => UvType::Turn180,
            "turn270" | "3" => UvType::Turn270,
            "mirroeu" | "4" => UvType::MirrorU,
            "mirroev" | "5" => UvType::MirrorV,
            _ => return None,
        })
    }

    /// Clockwise quarter turns.
    fn quarter_turns(self) -> u8 {
        match self {
            UvType::Turn90 => 1,
            UvType::Turn180 => 2,
            UvType::Turn270 => 3,
            _ => 0,
        }
    }

    pub fn is_none(self) -> bool {
        self == UvType::None
    }

    fn flips(self) -> (bool, bool) {
        match self {
            UvType::MirrorU => (true, false),
            UvType::MirrorV => (false, true),
            _ => (false, false),
        }
    }
}

/// A running `SetUVAnimation(interval, loop)`: the frame is derived from the
/// wall clock, so no per-frame bookkeeping is needed.
#[derive(Clone, Copy, Debug)]
pub struct UvAnim {
    pub start: std::time::Instant,
    pub interval_ms: u32,
    pub is_loop: bool,
}

#[derive(Clone, Debug, PartialEq)]
pub struct FontString {
    pub text: String,
    pub font: String,
    pub color: Color,
    pub shadow: Option<Color>,
    pub justify_h: String,
    pub justify_v: String,
    /// Extra pixels between lines (`lineInterval`).
    pub line_interval: f32,
    pub wrap: bool,
    pub multiline: bool,
    pub alpha: f32,
    pub scale: f32,
}

impl Default for FontString {
    fn default() -> Self {
        FontString { text: String::new(), font: "BlackFont".into(), color: Color::WHITE, shadow: None, justify_h: "left".into(), justify_v: "top".into(), line_interval: 0.0, wrap: false, multiline: false, alpha: 1.0, scale: 1.0 }
    }
}

/// One styled run of a rich text line.
#[derive(Clone, Debug, PartialEq)]
pub struct RichSpan {
    pub text: String,
    pub color: Color,
    /// Clickable run (`#b` / `#L`): `OnClick` gets its text as `arg1`.
    pub link: bool,
}

/// Parse the engine's rich text markup into lines of styled runs: `#n`
/// breaks the line, `#cRRGGBB` sets the colour, `#r` returns to the base
/// colour, `#R/#G/#B/#Y/#W/#K` are named colours, `#b` and `#L` start a
/// clickable run, `#A###` is an inline icon (dropped) and any other
/// `#letter` code is removed.
pub fn parse_rich(text: &str, base: Color) -> Vec<Vec<RichSpan>> {
    let mut lines: Vec<Vec<RichSpan>> = vec![Vec::new()];
    let mut color = base;
    let mut link = false;
    let mut chars = text.chars().peekable();
    let push = |lines: &mut Vec<Vec<RichSpan>>, ch: char, color: Color, link: bool| {
        let line = lines.last_mut().expect("a line");
        match line.last_mut() {
            Some(s) if s.color == color && s.link == link => s.text.push(ch),
            _ => line.push(RichSpan { text: ch.to_string(), color, link }),
        }
    };
    while let Some(c) = chars.next() {
        if c != '#' {
            push(&mut lines, c, color, link);
            continue;
        }
        let Some(code) = chars.next() else {
            push(&mut lines, '#', color, link);
            break;
        };
        let same_alpha = |r: f32, g: f32, b: f32| Color { r, g, b, a: base.a };
        match code {
            'n' => {
                // the new line also ends a clickable run
                lines.push(Vec::new());
                link = false;
            }
            'c' => {
                let mut hex = String::new();
                while hex.len() < 6 && chars.peek().is_some_and(|c| c.is_ascii_hexdigit()) {
                    hex.push(chars.next().unwrap());
                }
                if hex.len() == 6 {
                    let v = |i: usize| u8::from_str_radix(&hex[i..i + 2], 16).unwrap_or(255) as f32 / 255.0;
                    color = same_alpha(v(0), v(2), v(4));
                }
            }
            'r' => color = base,
            'R' => color = same_alpha(1.0, 0.0, 0.0),
            'G' => color = same_alpha(0.0, 1.0, 0.0),
            'B' => color = same_alpha(0.0, 0.0, 1.0),
            'Y' => color = same_alpha(1.0, 1.0, 0.0),
            'W' => color = same_alpha(1.0, 1.0, 1.0),
            'K' => color = same_alpha(0.0, 0.0, 0.0),
            'b' | 'L' => link = true,
            'A' => {
                let mut digits = 0;
                while digits < 3 && chars.peek().is_some_and(|c| c.is_ascii_digit()) {
                    chars.next();
                    digits += 1;
                }
            }
            '#' => push(&mut lines, '#', color, link),
            _ => {}
        }
    }
    lines
}

/// Wrap parsed rich text to `width` (0 = no wrapping).
fn rich_wrap(lines: &[Vec<RichSpan>], width: f32, measure: &mut dyn FnMut(&str) -> f32) -> Vec<Vec<RichSpan>> {
    let mut out = Vec::with_capacity(lines.len());
    for line in lines {
        let mut cur: Vec<RichSpan> = Vec::new();
        let (mut cur_w, mut chars) = (0.0f32, 0usize);
        let place = |cur: &mut Vec<RichSpan>, ch: char, span: &RichSpan| match cur.last_mut() {
            Some(s) if s.color == span.color && s.link == span.link => s.text.push(ch),
            _ => cur.push(RichSpan { text: ch.to_string(), color: span.color, link: span.link }),
        };
        for span in line {
            for ch in span.text.chars() {
                let w = measure(&ch.to_string());
                if width > 0.0 && chars > 0 && cur_w + w > width {
                    out.push(std::mem::take(&mut cur));
                    cur_w = 0.0;
                    chars = 0;
                }
                place(&mut cur, ch, span);
                cur_w += w;
                chars += 1;
            }
        }
        out.push(cur);
    }
    out
}

#[derive(Clone, Debug, PartialEq)]
pub enum RegionKind {
    Texture(Texture),
    FontString(FontString),
}

#[derive(Clone, Debug)]
pub struct Region {
    pub id: RegionId,
    pub name: String,
    pub owner: FrameId,
    pub kind: RegionKind,
    pub anchors: Vec<Anchor>,
    pub size: Size,
    pub rect: IntRect,
    pub shown: bool,
    pub layer: i32,
    /// `NormalTexture` / `PushedTexture` / `CheckedTexture` / `ThumbTexture` of buttons.
    pub role: String,
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Backdrop {
    pub color: Option<Color>,
    pub edge_file: String,
    pub border_file: String,
    pub tile: bool,
}

/// State of a `ListViewFrame` (the table view of the 0.5x client). Cells are
/// Lua-created frames (data source callbacks `<name>_numberOfCellsInTableView`,
/// `<name>_tableCellSizeForIndex`, `<name>_tableCellAtIndex`), handed out by
/// `view:dequeueCell()` and laid out in a grid by the engine.
#[derive(Clone, Debug, Default)]
pub struct ListState {
    pub columns: u32,
    pub inited: bool,
    /// cell frame names by index
    pub cells: Vec<Option<String>>,
    /// unscrolled placement (x, y) of each cell, from `_tableCellSizeForIndex`
    pub cell_pos: Vec<(f32, f32)>,
    /// hidden cells that `dequeueCell` hands out again
    pub recycled: Vec<String>,
    /// counter behind the `uiidx` returned by `dequeueCell`
    pub seq: u32,
    pub offset_y: f32,
    /// margins and cell pitch from `_tableCellSizeForIndex`
    pub pad: (f32, f32),
    pub pitch: (f32, f32),
    /// `initData` asked for the data source to be read
    pub reload: bool,
    /// cell count reported by the data source
    pub count: usize,
    /// indexes whose cells were requested before they existed
    pub pending: Vec<usize>,
}

/// Parameters the scripts set on a `<ModelView>` frame (3D actor preview).
/// The preview itself is not rendered offline; the values are kept so that
/// every `ModelView` member has a state to read back.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct ModelViewParams {
    pub actor_pos: (f32, f32, f32),
    pub look_at: (f32, f32, f32),
    pub camera_pos: (f32, f32, f32),
    pub width_fov: f32,
    pub rotate_angle: f32,
    pub scale: (f32, f32, f32),
    pub anim: String,
    pub effects: Vec<String>,
    pub attached: Vec<u64>,
}

#[derive(Clone, Debug)]
pub struct UiFrame {
    pub id: FrameId,
    pub name: String,
    /// set for `ListViewFrame`s
    pub list: Option<ListState>,
    /// XML element name: `Frame`, `Button`, `EditBox`, `Slider`, …
    pub kind: String,
    pub parent: Option<FrameId>,
    pub children: Vec<FrameId>,
    pub regions: Vec<RegionId>,
    pub shown: bool,
    pub alpha: f32,
    pub scale: f32,
    pub strata: i32,
    pub frame_level: i32,
    pub anchors: Vec<Anchor>,
    pub size: Size,
    pub rect: IntRect,
    /// `SetDispPosX/Y` display offset in design pixels, applied on layout.
    pub disp: (f32, f32),
    /// Rect needs recompute (incremental layout).
    pub rect_dirty: bool,
    pub input_transparent: bool,
    pub clipped: bool,
    /// Handler name → Lua body.
    pub scripts: HashMap<String, String>,
    /// Names registered with `RegisterEvent`.
    pub registered: Vec<String>,
    pub update_time: Option<f32>,
    pub update_accum: f32,
    /// Generic text of `Button` / `EditBox`-like frames.
    pub text: String,
    pub default_text: String,
    pub text_color: Color,
    pub enabled: bool,
    pub checked: bool,
    pub highlighted: bool,
    pub pushed: bool,
    pub client_id: i32,
    pub client_string: String,
    pub max_chars: i32,
    pub password: bool,
    pub history: Vec<String>,
    pub backdrop: Option<Backdrop>,
    pub slider_min: f32,
    pub slider_max: f32,
    pub slider_value: f32,
    pub slider_step: f32,
    pub slider_vertical: bool,
    pub thumb: Option<RegionId>,
    /// `ScrollFrame` / `SlidingFrame` child offset.
    pub scroll_x: f32,
    pub scroll_y: f32,
    pub scroll_range_x: f32,
    pub scroll_range_y: f32,
    pub scroll_step: f32,
    pub cursor: usize,
    pub tips: String,
    /// `id` attribute.
    pub xml_id: i32,
    pub checked_tex: Option<RegionId>,
    pub normal_tex: Option<RegionId>,
    pub pushed_tex: Option<RegionId>,
    /// `SlidingFrame` drag plane size.
    pub slide_plane: (f32, f32),
    /// `SlidingFrame` axes the content can slide along (`slidingX="true"`,
    /// `setSlidingX`).
    pub sliding_x: bool,
    pub sliding_y: bool,
    /// `<ModelView>` parameters (see [`ModelViewParams`]).
    pub model: ModelViewParams,
    /// `LineFrame` lines (`AddLine` / `clearLine`).
    pub lines: Vec<(f32, f32, f32, f32, u32)>,
    /// `Button:SetAngle` — rotation of the whole frame (degrees).
    pub angle: f32,
}

impl UiFrame {
    fn new(id: FrameId, kind: &str, name: &str, parent: Option<FrameId>) -> UiFrame {
        UiFrame {
            id,
            name: name.to_string(),
            kind: kind.to_string(),
            list: None,
            parent,
            children: Vec::new(),
            regions: Vec::new(),
            shown: true,
            alpha: 1.0,
            scale: 1.0,
            strata: 2,
            frame_level: 0,
            anchors: vec![Anchor::topleft()],
            size: Size::default(),
            rect: IntRect::default(),
            disp: (0.0, 0.0),
            rect_dirty: true,
            input_transparent: false,
            clipped: false,
            scripts: HashMap::new(),
            registered: Vec::new(),
            update_time: None,
            update_accum: 0.0,
            text: String::new(),
            default_text: String::new(),
            text_color: Color::WHITE,
            enabled: true,
            checked: false,
            highlighted: false,
            pushed: false,
            client_id: 0,
            client_string: String::new(),
            max_chars: 0,
            password: false,
            history: Vec::new(),
            backdrop: None,
            slider_min: 0.0,
            slider_max: 100.0,
            slider_value: 0.0,
            slider_step: 1.0,
            slider_vertical: false,
            thumb: None,
            scroll_x: 0.0,
            scroll_y: 0.0,
            scroll_range_x: 0.0,
            scroll_range_y: 0.0,
            scroll_step: 10.0,
            cursor: 0,
            tips: String::new(),
            xml_id: 0,
            checked_tex: None,
            normal_tex: None,
            pushed_tex: None,
            slide_plane: (0.0, 0.0),
            sliding_x: false,
            sliding_y: false,
            model: ModelViewParams::default(),
            lines: Vec::new(),
            angle: 0.0,
        }
    }
    pub fn is_edit_box(&self) -> bool {
        matches!(self.kind.as_str(), "EditBox" | "MultiEditBox" | "SafeEditBox" | "SafeMultiEditBox")
    }
    pub fn is_button(&self) -> bool {
        self.kind == "Button" || self.scripts.contains_key("OnClick")
    }
    pub fn is_scroll_frame(&self) -> bool {
        self.kind == "ScrollFrame" || self.kind == "SlidingFrame"
    }
    pub fn is_list_view(&self) -> bool {
        self.list.is_some()
    }
    pub fn handler(&self, name: &str) -> Option<&str> {
        self.scripts.get(name).map(String::as_str)
    }
    pub fn anchor(&self) -> &Anchor {
        self.anchors.first().unwrap_or(&ROOT_ANCHOR)
    }
}

static ROOT_ANCHOR: Anchor = Anchor { point: String::new(), relative_to: String::new(), relative_point: String::new(), x: 0.0, y: 0.0 };

#[derive(Clone, Debug)]
pub struct FontDef {
    pub file: String,
    pub px: u32,
    pub id: Option<FontId>,
}

/// A parsed TexturePacker atlas (`ui/mobile/texture/uitex2.xml`).
#[derive(Clone, Debug, Default)]
pub struct Atlas {
    pub image: String,
    pub width: f32,
    pub height: f32,
    pub sprites: HashMap<String, (f32, f32, f32, f32)>,
}

impl Atlas {
    /// Sprite by the `uvname` used in the UI: the scripts write
    /// `dljm_btn01.png` while the atlas lists `dljm_btn01`, so the name is
    /// matched with and without the file extension and case-insensitively.
    pub fn sprite(&self, uvname: &str) -> Option<(f32, f32, f32, f32)> {
        let lower = uvname.to_ascii_lowercase();
        let stem = crate::util::text::file_stem(uvname).to_string();
        let candidates = [uvname.to_string(), lower, stem.clone(), stem.to_ascii_lowercase(), format!("{stem}.png")];
        self.sprites.get(&candidates[0]).or_else(|| self.sprites.get(&candidates[1])).or_else(|| self.sprites.get(&candidates[2])).or_else(|| self.sprites.get(&candidates[3])).or_else(|| self.sprites.get(&candidates[4])).copied()
    }
}

#[derive(Clone, Debug, Default)]
pub struct UiLoad {
    /// `<Script file=…>` files to execute before the frames' `OnLoad`.
    pub scripts: Vec<String>,
    pub frames: Vec<FrameId>,
}

#[derive(Clone, Debug, Default)]
pub struct UiStats {
    pub frames: u32,
    pub regions: u32,
    pub visible: u32,
    pub draw_calls: u64,
    pub missing_textures: Vec<String>,
}

/// `FrameManager`.
pub struct FrameManager {
    pub frames: Vec<UiFrame>,
    pub regions: Vec<Region>,
    by_name: HashMap<String, FrameId>,
    regions_by_name: HashMap<String, RegionId>,
    /// `virtual="true"` element templates: name → node.
    templates: HashMap<String, XmlNode>,
    pub fonts: HashMap<String, FontDef>,
    pub font_mgr: FontManager,
    /// Parsed atlases by xml path (shared: every atlas-based texture of a
    /// frame asks for its atlas on each draw).
    atlases: HashMap<String, Option<std::rc::Rc<Atlas>>>,
    pub design_w: u32,
    pub design_h: u32,
    pub screen_w: u32,
    pub screen_h: u32,
    pub cur_edit_box: Option<FrameId>,
    /// `lang_ver` code the elements are created for (`set_language`).
    pub language: String,
    pub draw_order: Vec<FrameId>,
    /// Clickable runs of the rich text frames, in design coordinates, as laid
    /// out by the last draw (`OnClick` receives the text as `arg1`).
    pub link_hits: HashMap<FrameId, Vec<(IntRect, String)>>,
    pub layout_dirty: bool,
    /// Structure changed since the last layout (frames/regions added or removed).
    structure_dirty: bool,
    /// Frames whose rect needs recompute (incremental layout).
    dirty_frames: Vec<FrameId>,
    /// suffix name resolutions (`BackpackFrameRoleFrame` → `RoleFrame`) that
    /// stay valid until the next change to `by_name`; recomputed for every
    /// layout call they cost a scan of all names per unresolved anchor.
    suffix_cache: HashMap<String, Option<FrameId>>,
    /// per-frame shown-chain state of the last draw pass: parents come first
    /// in `draw_order`, so each frame needs one lookup, not a chain walk
    chain_shown: Vec<bool>,
    pub stats: UiStats,
    pub errors: Vec<String>,
    /// Running UV animations by texture region (`SetUVAnimation`).
    uv_anim: HashMap<RegionId, UvAnim>,
    pub file: String,
    pending_scripts: Vec<String>,
}

impl FrameManager {
    pub fn new(design_w: u32, design_h: u32) -> FrameManager {
        let mut ui = FrameManager {
            frames: Vec::new(),
            regions: Vec::new(),
            by_name: HashMap::new(),
            regions_by_name: HashMap::new(),
            templates: HashMap::new(),
            fonts: HashMap::new(),
            font_mgr: FontManager::new(),
            atlases: HashMap::new(),
            design_w: design_w.max(1),
            design_h: design_h.max(1),
            screen_w: design_w.max(1),
            screen_h: design_h.max(1),
            cur_edit_box: None,
            language: "cn".into(),
            draw_order: Vec::new(),
            link_hits: HashMap::new(),
            layout_dirty: true,
            structure_dirty: true,
            dirty_frames: Vec::new(),
            suffix_cache: HashMap::new(),
            chain_shown: Vec::new(),
            stats: UiStats::default(),
            errors: Vec::new(),
            uv_anim: HashMap::new(),
            file: String::new(),
            pending_scripts: Vec::new(),
        };
        ui.fonts.insert(FONT_DEFAULT.into(), FontDef { file: "ui/fonts/heiti.ttf".into(), px: 16, id: None });
        ui.push_frame(UiFrame::new(0, "Frame", ROOT_NAME, None), false);
        ui.frames[0].strata = -1;
        ui.frames[0].size = Size::fill();
        ui.layout();
        ui
    }

    /// A frame's rect must be recomputed (incremental layout).
    pub fn mark_frame_dirty(&mut self, id: FrameId) {
        if let Some(f) = self.frames.get_mut(id as usize) {
            if !f.rect_dirty {
                f.rect_dirty = true;
                self.dirty_frames.push(id);
            }
        }
        self.layout_dirty = true;
    }

    fn push_frame(&mut self, f: UiFrame, register: bool) -> FrameId {
        let id = f.id;
        if register && !f.name.is_empty() {
            self.by_name.insert(f.name.clone(), id);
            self.suffix_cache.clear();
        }
        self.frames.push(f);
        self.structure_dirty = true;
        id
    }

    fn push_region(&mut self, r: Region) -> RegionId {
        let id = r.id;
        if !r.name.is_empty() {
            self.regions_by_name.insert(r.name.clone(), id);
        }
        self.regions.push(r);
        self.structure_dirty = true;
        id
    }

    pub fn screen_scale_x(&self) -> f32 {
        self.screen_w as f32 / self.design_w as f32
    }
    pub fn screen_scale_y(&self) -> f32 {
        self.screen_h as f32 / self.design_h as f32
    }
    /// Set the real window size; layout coordinates stay in design space.
    pub fn set_screen(&mut self, w: u32, h: u32) {
        self.screen_w = w.max(1);
        self.screen_h = h.max(1);
    }

    /// Language for `lang_ver` elements ("cn", "tw", "en", …), read when a
    /// UI XML is loaded.
    pub fn set_language(&mut self, code: &str) {
        set_ui_language(code);
        self.language = ui_language();
    }

    pub fn frame(&self, id: FrameId) -> Option<&UiFrame> {
        self.frames.get(id as usize).filter(|f| f.id == id)
    }
    /// Mutable access: anchors / size may change, so the layout is re-run
    /// before the next draw.
    pub fn frame_mut(&mut self, id: FrameId) -> Option<&mut UiFrame> {
        self.mark_frame_dirty(id);
        self.frames.get_mut(id as usize).filter(|f| f.id == id)
    }
    pub fn region(&self, id: RegionId) -> Option<&Region> {
        self.regions.get(id as usize).filter(|r| r.id == id)
    }
    pub fn region_mut(&mut self, id: RegionId) -> Option<&mut Region> {
        if let Some(r) = self.regions.get(id as usize) {
            let owner = r.owner;
            self.mark_frame_dirty(owner);
        }
        self.regions.get_mut(id as usize).filter(|r| r.id == id)
    }
    pub fn find(&self, name: &str) -> Option<FrameId> {
        if let Some(id) = self.by_name.get(name).copied() {
            return Some(id);
        }
        // the original name lookup matches by suffix (`IsMatchPathKey` /
        // `string.find`): the scripts address `RoleFrame` through its full
        // path (`BackpackFrameRoleFrame`, `BackpackFrameRoleFrameEquipGrid1`)
        // while the shipped xml registers the leaf name only. The longest
        // registered name that the key ends with wins.
        self.by_name
            .iter()
            .filter(|(n, _)| !n.is_empty() && name.len() > n.len() && name.ends_with(n.as_str()))
            .max_by_key(|(n, _)| n.len())
            .map(|(_, id)| *id)
    }
    /// Frames by kind, in creation order.
    pub fn frames_of_kind(&self, kind: &str) -> Vec<FrameId> {
        self.frames.iter().filter(|f| f.kind == kind).map(|f| f.id).collect()
    }
    pub fn find_region(&self, name: &str) -> Option<RegionId> {
        self.regions_by_name.get(name).copied()
    }
    pub fn frame_count(&self) -> usize {
        self.frames.len()
    }
    pub fn region_count(&self) -> usize {
        self.regions.len()
    }
    pub fn named_frames(&self) -> impl Iterator<Item = &str> {
        self.by_name.keys().map(String::as_str)
    }
    pub fn root(&self) -> FrameId {
        0
    }
    pub fn frames_mut(&mut self) -> &mut Vec<UiFrame> {
        self.structure_dirty = true;
        &mut self.frames
    }
    /// A frame was renamed: keep the name index in sync.
    pub fn rename_frame(&mut self, id: FrameId, old_name: &str) {
        if old_name != self.frame(id).map(|f| f.name.as_str()).unwrap_or("") {
            self.by_name.remove(old_name);
            self.suffix_cache.clear();
            if let Some(f) = self.frame(id) {
                self.by_name.insert(f.name.clone(), id);
            }
        }
    }
    /// Number of handler scripts in all frames.
    pub fn scripts_count(&self) -> usize {
        self.frames.iter().map(|f| f.scripts.len()).sum()
    }

    /// Create a frame at run time (`CreateButton`, `CreateFrame`).
    pub fn create_frame(&mut self, kind: &str, name: &str, parent: Option<FrameId>, w: f32, h: f32, x: f32, y: f32) -> FrameId {
        let id = self.frames.len() as FrameId;
        let parent = parent.filter(|p| self.frame(*p).is_some()).unwrap_or(0);
        let mut f = UiFrame::new(id, kind, name, Some(parent));
        f.anchors = vec![Anchor { x, y, ..Anchor::topleft() }];
        f.size = Size::fixed(w, h);
        f.strata = self.frames[parent as usize].strata;
        self.push_frame(f, true);
        self.frames[parent as usize].children.push(id);
        self.layout();
        id
    }
    /// Create a region in a frame (`CreateTexture`, `CreateFontString`).
    pub fn create_region(&mut self, owner: FrameId, name: &str, kind: RegionKind) -> RegionId {
        if self.frame(owner).is_none() {
            return u32::MAX;
        }
        let id = self.regions.len() as RegionId;
        // only the owner's own regions (a full scan here is O(all regions)
        // per RichText and made boot quadratic in practice)
        let layer = self.frames[owner as usize].regions.iter().filter_map(|&rid| self.regions.get(rid as usize)).map(|r| r.layer).max().unwrap_or(0);
        self.push_region(Region { id, name: name.to_string(), owner, kind, anchors: vec![Anchor::topleft()], size: Size::default(), rect: IntRect::default(), shown: true, layer, role: String::new() });
        self.frames[owner as usize].regions.push(id);
        // layout() walks every frame and region; while a UI XML is being
        // instantiated this would make boot O(n²) — the caller lays out once
        // per toc instead.
        self.structure_dirty = true;
        id
    }
    /// Remove a frame and its descendants.
    pub fn remove_frame(&mut self, id: FrameId) -> bool {
        let Some(f) = self.frame(id).filter(|f| f.parent.is_some()) else { return false };
        let parent = f.parent;
        let mut doomed = vec![id];
        let mut i = 0;
        while i < doomed.len() {
            doomed.extend_from_slice(&self.frames[doomed[i] as usize].children);
            i += 1;
        }
        for d in &doomed {
            if let Some(f) = self.frames.get_mut(*d as usize) {
                f.shown = false;
                f.scripts.clear();
                f.registered.clear();
                self.by_name.remove(&f.name);
                for r in f.regions.clone() {
                    if let Some(n) = self.regions.get(r as usize).map(|r| r.name.clone()) {
                        self.regions_by_name.remove(&n);
                    }
                }
                f.children.clear();
            }
        }
        self.suffix_cache.clear();
        self.cur_edit_box = self.cur_edit_box.filter(|c| !doomed.contains(c));
        if let Some(p) = parent {
            self.frames[p as usize].children.retain(|c| *c != id);
        }
        self.structure_dirty = true;
        true
    }

    pub fn set_handler(&mut self, id: FrameId, name: &str, code: &str) -> bool {
        match self.frames.get_mut(id as usize) {
            Some(f) => {
                f.scripts.insert(name.to_string(), code.to_string());
                true
            }
            None => false,
        }
    }
    pub fn register_event(&mut self, id: FrameId, name: &str) -> bool {
        match self.frames.get_mut(id as usize) {
            Some(f) => {
                if !f.registered.iter().any(|n| n.eq_ignore_ascii_case(name)) {
                    f.registered.push(name.to_string());
                }
                true
            }
            None => false,
        }
    }
    pub fn unregister_event(&mut self, id: FrameId, name: &str) -> bool {
        match self.frames.get_mut(id as usize) {
            Some(f) => {
                let n = f.registered.len();
                f.registered.retain(|n| !n.eq_ignore_ascii_case(name));
                n != f.registered.len()
            }
            None => false,
        }
    }
    pub fn set_update_time(&mut self, id: FrameId, dt: f32) -> bool {
        match self.frames.get_mut(id as usize) {
            Some(f) => {
                f.update_time = (dt > 0.0).then_some(dt);
                true
            }
            None => false,
        }
    }
    pub fn set_text_color(&mut self, id: FrameId, color: Color) -> bool {
        let regions: Vec<RegionId> = self.frame(id).map(|f| f.regions.clone()).unwrap_or_default();
        let mut any = false;
        for r in regions {
            if let Some(RegionKind::FontString(fs)) = self.region_mut(r).map(|r| &mut r.kind) {
                fs.color = color;
                any = true;
            }
        }
        if let Some(f) = self.frames.get_mut(id as usize) {
            f.text_color = color;
            any = true;
        }
        any
    }

    pub fn show(&mut self, id: FrameId, shown: bool) -> bool {
        match self.frames.get_mut(id as usize) {
            Some(f) => {
                let was = f.shown;
                f.shown = shown;
                was != shown
            }
            None => false,
        }
    }
    /// Is the frame and every ancestor shown?
    pub fn is_shown_chain(&self, id: FrameId) -> bool {
        let mut cur = Some(id);
        let mut guard = 0;
        while let Some(i) = cur {
            let Some(f) = self.frame(i) else { return false };
            if !f.shown {
                return false;
            }
            cur = f.parent;
            guard += 1;
            if guard > 256 {
                return false;
            }
        }
        true
    }

    /// The first font string region of a frame (its "text").
    fn text_region(&self, f: &UiFrame) -> Option<RegionId> {
        f.regions.iter().copied().find(|r| matches!(self.region(*r).map(|r| &r.kind), Some(RegionKind::FontString(_))))
    }
    pub fn get_text(&self, id: FrameId) -> Option<String> {
        let f = self.frame(id)?;
        if let Some(r) = self.text_region(f).and_then(|r| self.region(r)) {
            if let RegionKind::FontString(fs) = &r.kind {
                return Some(fs.text.clone());
            }
        }
        Some(f.text.clone())
    }
    pub fn set_text(&mut self, id: FrameId, text: &str) -> bool {
        if let Some(r) = self.frame(id).and_then(|f| self.text_region(f)).and_then(|r| self.region_mut(r)) {
            if let RegionKind::FontString(fs) = &mut r.kind {
                fs.text = text.to_string();
                return true;
            }
        }
        match self.frames.get_mut(id as usize) {
            Some(f) => {
                f.text = text.to_string();
                if f.is_edit_box() {
                    f.cursor = text.chars().count();
                }
                true
            }
            None => false,
        }
    }
    pub fn region_text(&self, r: RegionId) -> Option<String> {
        match &self.region(r)?.kind {
            RegionKind::FontString(fs) => Some(fs.text.clone()),
            RegionKind::Texture(_) => None,
        }
    }
    pub fn set_region_text(&mut self, r: RegionId, text: &str) -> bool {
        match self.regions.get_mut(r as usize).map(|r| &mut r.kind) {
            Some(RegionKind::FontString(fs)) => {
                fs.text = text.to_string();
                true
            }
            _ => false,
        }
    }
    /// Text of a region or of the frame's first font string.
    pub fn object_text(&self, h: u64) -> Option<String> {
        if let Some(r) = handles::region_of(h) {
            return self.region_text(r);
        }
        self.frame(handles::frame_of(h)?).and_then(|f| self.get_text(f.id))
    }
    pub fn set_object_text(&mut self, h: u64, text: &str) -> bool {
        if let Some(r) = handles::region_of(h) {
            if self.set_region_text(r, text) {
                return true;
            }
            if let Some(reg) = self.region(r) {
                let owner = reg.owner;
                return self.set_text(owner, text);
            }
            return false;
        }
        let Some(fid) = handles::frame_of(h) else { return false };
        self.set_text(fid, text)
    }

    // ---- layout ----------------------------------------------------------
    fn anchor_offset(point: &str, w: f32, h: f32) -> (f32, f32) {
        // a one-sided point (`top`, `bottom`, `left`, `right`) is centred on
        // the other axis; no point at all is the top-left corner
        if point.is_empty() {
            return (0.0, 0.0);
        }
        let (h_side, v_side) = sides_raw(point);
        let (hw, hh) = (w / 2.0, h / 2.0);
        let x = match h_side.unwrap_or(Side::Center) {
            Side::Left => 0.0,
            Side::Right => w,
            Side::Center => hw,
            _ => hw,
        };
        let y = match v_side.unwrap_or(Side::Center) {
            Side::Top => 0.0,
            Side::Bottom => h,
            Side::Center => hh,
            _ => hh,
        };
        (x, y)
    }

    /// Recompute all absolute rectangles and the draw order.
    pub fn layout(&mut self) {
        if !self.structure_dirty && !self.dirty_frames.is_empty() {
            self.layout_incremental();
            self.layout_dirty = false;
            return;
        }
        self.structure_dirty = false;
        self.dirty_frames.clear();
        // per-item work goes through the borrow-split context: no anchors /
        // size clones (millions of allocations during boot otherwise)
        {
            let Self { frames, regions, by_name, regions_by_name, design_w, design_h, suffix_cache, .. } = self;
            let ctx = LayoutCtx {
                frames: &mut **frames,
                regions,
                by_name,
                regions_by_name,
                design_w: *design_w,
                design_h: *design_h,
                suffix_cache: std::cell::RefCell::new(suffix_cache),
            };
            for f in ctx.frames.iter_mut() {
                f.rect_dirty = false;
            }
            // bounded fixpoint: frames reference regions and regions reference
            // frames, and a frame may anchor to a *later* sibling
            // (`ShopCommendArea1` spans down to `ShopCommendArea3`'s left
            // edge), so iterate until the rects settle — the old code relied
            // on callers running layout twice and still left cross-wise
            // dependencies collapsed
            for pass in 0..6 {
                let mut changed = false;
                for i in 0..ctx.frames.len() {
                    let f = &ctx.frames[i];
                    let mut rect = ctx.compute_rect(&f.anchors, &f.size, f.parent, Some(i as FrameId));
                    let (dx, dy) = f.disp;
                    if dx != 0.0 || dy != 0.0 {
                        rect = rect.translated(dx.round() as i32, dy.round() as i32);
                    }
                    if ctx.frames[i].rect != rect {
                        ctx.frames[i].rect = rect;
                        changed = true;
                    }
                }
                for r in 0..ctx.regions.len() {
                    let reg = &ctx.regions[r];
                    let (dx, dy) = ctx.frames.get(reg.owner as usize).filter(|f| f.is_scroll_frame()).map(|f| (f.scroll_x, f.scroll_y)).unwrap_or((0.0, 0.0));
                    let mut rect = ctx.compute_rect(&reg.anchors, &reg.size, Some(reg.owner), None);
                    rect = rect.translated(dx.round() as i32, dy.round() as i32);
                    if ctx.regions[r].rect != rect {
                        ctx.regions[r].rect = rect;
                        changed = true;
                    }
                }
                if !changed && pass > 0 {
                    break;
                }
            }
        }
        self.draw_order.clear();
        let keys: Vec<(i32, i32, FrameId)> = (0..self.frames.len() as FrameId).map(|i| self.order_key(i)).collect();
        let mut roots: Vec<FrameId> = (0..self.frames.len() as FrameId).filter(|i| self.frames[*i as usize].parent.is_none()).collect();
        roots.sort_by_key(|i| keys[*i as usize]);
        let mut order = Vec::with_capacity(self.frames.len());
        for r in roots {
            Self::push_order_keys(&mut self.frames, r, &keys, &mut order, 0);
        }
        self.draw_order = order;
        self.layout_dirty = false;
        self.stats.frames = self.frames.len() as u32;
        self.stats.regions = self.regions.len() as u32;
    }

    /// Recompute only the dirty frames, their descendants and regions. Parents
    /// are created before children, so one ascending pass propagates a parent
    /// rect change to the whole subtree; a second pass settles frame ↔ region
    /// cross references (the same convergence the full pass gets for free).
    fn layout_incremental(&mut self) {
        let prof = std::env::var_os("MW_PROFILE").is_some();
        let t0 = std::time::Instant::now();
        let mut dirty: Vec<FrameId> = std::mem::take(&mut self.dirty_frames);
        {
            let Self { frames, regions, by_name, regions_by_name, design_w, design_h, suffix_cache, .. } = self;
            let ctx = LayoutCtx {
                frames: &mut **frames,
                regions,
                by_name,
                regions_by_name,
                design_w: *design_w,
                design_h: *design_h,
                suffix_cache: std::cell::RefCell::new(suffix_cache),
            };
            // propagate down the parent chains (ascending ids: parents first)
            for i in 0..ctx.frames.len() {
                let pd = ctx.frames[i].parent.map(|p| ctx.frames[p as usize].rect_dirty).unwrap_or(false);
                if pd && !ctx.frames[i].rect_dirty {
                    ctx.frames[i].rect_dirty = true;
                    dirty.push(i as FrameId);
                }
            }
            dirty.sort_unstable();
            dirty.dedup();
            let t_prop = std::time::Instant::now();
            let mut t1 = t_prop;
            let (mut t_frames, mut t_regions) = (std::time::Duration::ZERO, std::time::Duration::ZERO);
            let mut passes = 0u32;
            // same bounded fixpoint as the full layout: a dirty frame may
            // anchor to a later sibling that is not itself dirty
            for pass in 0..6 {
                let mut changed = false;
                for &i in &dirty {
                    let f = &ctx.frames[i as usize];
                    let mut rect = ctx.compute_rect(&f.anchors, &f.size, f.parent, Some(i));
                    let (dx, dy) = f.disp;
                    if dx != 0.0 || dy != 0.0 {
                        rect = rect.translated(dx.round() as i32, dy.round() as i32);
                    }
                    if ctx.frames[i as usize].rect != rect {
                        ctx.frames[i as usize].rect = rect;
                        changed = true;
                    }
                }
                let t2 = std::time::Instant::now();
                t_frames += t2 - t1;
                t1 = t2;
                // every region is listed on its owner (`create_region`, the XML
                // loader), so walk the dirty frames' regions instead of all
                // ~200k of them per pass
                for &i in &dirty {
                    for &r in &ctx.frames[i as usize].regions {
                        let Some(reg) = ctx.regions.get(r as usize) else { continue };
                        let owner = reg.owner;
                        let Some(of) = ctx.frames.get(owner as usize) else { continue };
                        let (dx, dy) = if of.is_scroll_frame() { (of.scroll_x, of.scroll_y) } else { (0.0, 0.0) };
                        let mut rect = ctx.compute_rect(&reg.anchors, &reg.size, Some(owner), None);
                        rect = rect.translated(dx.round() as i32, dy.round() as i32);
                        if ctx.regions[r as usize].rect != rect {
                            ctx.regions[r as usize].rect = rect;
                            changed = true;
                        }
                    }
                }
                passes += 1;
                t_regions += std::time::Instant::now() - t1;
                t1 = std::time::Instant::now();
                if !changed && pass > 0 {
                    break;
                }
            }
            for &i in &dirty {
                ctx.frames[i as usize].rect_dirty = false;
            }
            if prof {
                let total = t0.elapsed();
                eprintln!(
                    "[mw]   ui-layout: {} of {} frames dirty ({} regions, {} passes) propagate {:?} frames {:?} regions {:?} total {:?}",
                    dirty.len(),
                    ctx.frames.len(),
                    ctx.regions.len(),
                    passes,
                    t_prop - t0,
                    t_frames,
                    t_regions,
                    total
                );
            }
        }
    }

    /// Draw / hit order among siblings: `frameStrata`, then `framelevel`, then
    /// creation order (a child always draws above its parent).
    fn order_key(&self, id: FrameId) -> (i32, i32, FrameId) {
        let f = &self.frames[id as usize];
        (f.strata, f.frame_level, id)
    }

    fn push_order_keys(frames: &mut [UiFrame], id: FrameId, keys: &[(i32, i32, FrameId)], out: &mut Vec<FrameId>, depth: u32) {
        if depth > 64 {
            return;
        }
        out.push(id);
        // sorting the children list in place is safe: nothing depends on the
        // original order, draw order is (strata, level, id) sorted anyway
        frames[id as usize].children.sort_by_key(|c| keys[*c as usize]);
        for i in 0..frames[id as usize].children.len() {
            let c = frames[id as usize].children[i];
            Self::push_order_keys(frames, c, keys, out, depth + 1);
        }
    }

    // ---- XML --------------------------------------------------------------
    fn parse_anchor(node: &XmlNode) -> Anchor {
        let point = node.attr("point").unwrap_or("topleft").to_ascii_lowercase();
        let relative_point = node.attr("relativePoint").unwrap_or(node.attr("potint").unwrap_or(&point)).to_ascii_lowercase();
        let (x, y) = offset_of(node);
        Anchor { point, relative_to: node.attr_or("relativeTo", "$parent").to_string(), relative_point, x, y }
    }

    fn parse_size(node: &XmlNode) -> Size {
        let mut s = Size::default();
        if let Some(sz) = node.first_child("Size") {
            s.explicit = true;
            if let Some((x, y)) = sz.child_xy("AbsDimension") {
                s.w = x;
                s.h = y;
            }
            if let Some((x, y)) = sz.child_xy("RelDimension") {
                s.rel_w = x;
                s.rel_h = y;
            }
            // `<Dimension abs_x= abs_y= rel_x= rel_y=>` — mixed absolute /
            // relative form used by the lobby layouts
            if let Some(dim) = sz.first_child("Dimension") {
                if dim.has_attr("abs_x") {
                    s.w = dim.attr_f32("abs_x", s.w);
                }
                if dim.has_attr("abs_y") {
                    s.h = dim.attr_f32("abs_y", s.h);
                }
                if dim.has_attr("rel_x") {
                    s.rel_w = dim.attr_f32("rel_x", s.rel_w);
                }
                if dim.has_attr("rel_y") {
                    s.rel_h = dim.attr_f32("rel_y", s.rel_h);
                }
            }
            if s.w == 0.0 && s.h == 0.0 && s.rel_w == 0.0 && s.rel_h == 0.0 {
                s.explicit = false;
            }
        } else if let Some((x, y)) = node.child_xy("AbsDimension") {
            s = Size::fixed(x, y);
        }
        // The size can also sit on the element itself —
        // `<Texture file="…" abs_x="560" abs_y="466">`, `<Frame abs_x="992"
        // abs_y="577">` — which about 2300 elements of the original layouts
        // use instead of a `<Size>` block. A `<Size>` block, when present,
        // has already been applied above and wins for the values it set.
        if node.has_attr("abs_x") && s.w == 0.0 {
            s.w = node.attr_f32("abs_x", 0.0);
            s.explicit = true;
        }
        if node.has_attr("abs_y") && s.h == 0.0 {
            s.h = node.attr_f32("abs_y", 0.0);
            s.explicit = true;
        }
        if node.has_attr("rel_x") && s.rel_w == 0.0 {
            s.rel_w = node.attr_f32("rel_x", 0.0);
            s.explicit = true;
        }
        if node.has_attr("rel_y") && s.rel_h == 0.0 {
            s.rel_h = node.attr_f32("rel_y", 0.0);
            s.explicit = true;
        }
        s
    }

    /// Slices of a `DrawType` texture: `<Center>` / `<NineSquare>` (3 x 3
    /// grid) and `<Height>` (top / centre / bottom band).
    fn parse_slices(tex: &mut Texture, node: &XmlNode) {
        for center in node.children.iter().filter(|c| matches!(c.name.as_str(), "Center" | "NineSquare" | "Height")) {
            // `<NineSquare ox="0" oy="0" tilew="10" tileh="10"/>`: the tile
            // size is in the attributes (the usual form in `uitemplate.xml`);
            // the slices are laid out once the sprite rectangle is known
            if center.name == "NineSquare" && center.children.is_empty() && (center.has_attr("tilew") || center.has_attr("tileh")) {
                let tile_w = center.attr_f32("tilew", center.attr_f32("tileh", 1.0)).max(1.0);
                let tile_h = center.attr_f32("tileh", center.attr_f32("tilew", 1.0)).max(1.0);
                let (ox, oy) = offset_of(center);
                tex.nine = Some((center.attr_f32("ox", ox), center.attr_f32("oy", oy), tile_w, tile_h));
                continue;
            }
            for child in &center.children {
                if matches!(child.name.as_str(), "Offset" | "Size" | "OffSet") {
                    continue;
                }
                let (ox, oy) = offset_of(child);
                tex.slices.push(Slice { name: child.name.clone(), offset_x: child.attr_f32("offsetX", ox), offset_y: child.attr_f32("offsetY", oy), w: child.attr_f32("w", 0.0), h: child.attr_f32("h", 0.0) });
            }
        }
    }

    fn parse_texture(node: &XmlNode) -> Texture {
        let mut t = Texture::default();
        for (k, v) in &node.attrs {
            match k.as_str() {
                "file" | "Path" => t.file = v.trim().to_string(),
                "uvname" => t.uvname = v.trim().to_string(),
                "DrawType" => t.draw_type = v.to_ascii_lowercase(),
                "stretchedge" => t.stretch_edge = v == "true",
                "alpha" => t.alpha = v.parse().unwrap_or(1.0),
                "color" => t.color = parse_color_str(v),
                "UVType" => t.uv_type = UvType::parse(v).unwrap_or_default(),
                "alphamode" => t.additive = v.trim().eq_ignore_ascii_case("add"),
                _ => {}
            }
        }
        // `<UVAnimation texrows="4" texcols="4"/>`: the image holds a grid of
        // frames stepped by `SetUVAnimation`.
        if let Some(anim) = node.first_child("UVAnimation") {
            let (rows, cols) = (anim.attr_f32("texrows", 1.0).max(1.0) as u32, anim.attr_f32("texcols", 1.0).max(1.0) as u32);
            if rows > 1 || cols > 1 {
                t.anim = Some((rows, cols));
            }
        }
        let (x, y, w, h) = (node.attr_f32("x", 0.0), node.attr_f32("y", 0.0), node.attr_f32("w", 0.0), node.attr_f32("h", 0.0));
        if w > 0.0 && h > 0.0 {
            t.sub = Some((x, y, w, h));
        }
        if let Some(c) = color_of(node) {
            t.color = c;
        }
        Self::parse_slices(&mut t, node);
        t
    }

    /// One `<Texture>` / `<FontString>` inside a `<Layer>` — or directly
    /// under the frame (the `TemplateBtn13` label) — becomes a region.
    fn create_layer_region(&mut self, reg: &XmlNode, id: FrameId, name: &str, level: i32) {
        let (kind, rname) = match reg.name.to_ascii_lowercase().as_str() {
            "texture" => {
                let merged = self.merge_template(reg, true);
                let rn = merged.as_ref().unwrap_or(reg);
                let tex = Self::parse_texture(rn);
                let nm = rn.attr("name").map(|n| n.replace("$parent", name)).unwrap_or_default();
                (RegionKind::Texture(tex), nm)
            }
            "fontstring" | "richtext" | "text" => {
                let mut fsn = Self::parse_font_string(reg);
                fsn.text = fsn.text.replace("$parent", name);
                let nm = reg.attr("name").map(|n| n.replace("$parent", name)).unwrap_or_default();
                (RegionKind::FontString(fsn), nm)
            }
            _ => return,
        };
        let mut r = Region { id: 0, name: rname, owner: id, kind, anchors: vec![Anchor::topleft()], size: Size::default(), rect: IntRect::default(), shown: !reg.attr_bool("hidden", false), layer: level, role: String::new() };
        let node_for_size = reg.first_child("Anchors").is_none().then(|| reg).unwrap_or(reg);
        r.size = Self::parse_size(node_for_size);
        // every `<Anchor>` counts: a FontString pinned with
        // `left` + `right` spans that width, a Texture pinned with
        // `topleft` + `bottomright` fills it (the friend tabs, the
        // shop recommend panel …). Only the first anchor used to
        // be parsed and the rest of the extents collapsed to 0.
        let mut region_anchor_nodes: Vec<&XmlNode> = Vec::new();
        collect_platform_children(node_for_size, "Anchors", "Anchor", &mut region_anchor_nodes);
        let region_anchors: Vec<Anchor> = region_anchor_nodes.iter().map(|n| Self::parse_anchor(n)).collect();
        if !region_anchors.is_empty() {
            r.anchors = region_anchors;
        }
        // a texture without size fills its frame
        if !r.size.explicit && matches!(r.kind, RegionKind::Texture(_)) && r.anchors[0].point.is_empty() {
            r.size = Size::fill();
        } else if !r.size.explicit && matches!(r.kind, RegionKind::Texture(_)) && r.anchors.len() == 1 && r.anchors[0].relative_point == "topleft" && r.anchors[0].point == "topleft" {
            r.size = Size::fill();
        }
        // a nine-square / sliced board without a size always
        // stretches over its frame, whatever anchor places it
        // (`ShopCommendBg` is anchored `topright` and is the whole
        // shop content board)
        if !r.size.explicit && matches!(r.kind, RegionKind::Texture(_)) && r.anchors[0].point != "topleft" {
            let stretch = matches!(&r.kind, RegionKind::Texture(t) if t.nine.is_some() || matches!(t.draw_type.as_str(), "ninesquare" | "ninesquare_center") || t.slices.iter().any(|s| s.w > 0.0 && s.h > 0.0));
            if stretch {
                r.size = Size::fill();
            }
        }
        // a label without a `<Size>`: its own height is the font
        // line height and its width follows the anchors when they
        // pin both edges, else the parent's width
        if matches!(r.kind, RegionKind::FontString(_)) && !r.size.explicit {
            let font = match &r.kind {
                RegionKind::FontString(f) => f.font.clone(),
                _ => String::new(),
            };
            let px = self.fonts.get(&font).map(|d| d.px).unwrap_or(16) as f32;
            let has_lr = r.anchors.iter().any(|a| sides_raw(&a.point).0 == Some(Side::Left)) && r.anchors.iter().any(|a| sides_raw(&a.point).0 == Some(Side::Right));
            r.size = Size { w: 0.0, h: px, rel_w: if has_lr { 0.0 } else { 1.0 }, rel_h: 0.0, explicit: false };
        }
        r.id = self.regions.len() as RegionId;
        self.push_region(r);
        self.frames[id as usize].regions.push(self.regions.len() as RegionId - 1);
    }

    fn parse_font_string(node: &XmlNode) -> FontString {
        let mut fs = FontString::default();
        fs.text = node.attr_or("text", "").to_string();
        fs.font = node.attr_or("fonttype", "BlackFont").to_string();
        fs.justify_h = node.attr("justifyH").unwrap_or(node.attr("jjustifyH").or(node.attr("justifyW")).unwrap_or("left")).to_ascii_lowercase();
        fs.justify_v = node.attr("justifyV").map(|v| v.to_ascii_lowercase()).unwrap_or_else(|| "top".into());
        fs.multiline = node.attr_bool("multiLine", false);
        fs.wrap = node.attr_bool("autowrap", node.attr_bool("autoextend", false)) || fs.multiline;
        fs.line_interval = node.attr_f32("lineInterval", 0.0);
        fs.alpha = node.attr_f32("alpha", 1.0);
        if let Some(c) = color_of(node) {
            fs.color = c;
        }
        if let Some(n) = node.first_child("ShadowColor").and_then(color_of) {
            fs.shadow = Some(n);
        }
        fs
    }

    /// `<Font name="…" type="ui/fonts/x.ttf" height="30"/>`
    pub fn parse_font(&mut self, node: &XmlNode) {
        let name = match node.attr("name") {
            Some(n) if !n.is_empty() => n.to_string(),
            _ => return,
        };
        let file = node.attr_or("type", "ui/fonts/heiti.ttf").to_string();
        let px = node.attr_f32("height", 16.0).round().max(1.0) as u32;
        self.fonts.insert(name, FontDef { file, px, id: None });
    }

    fn role_of(tag: &str) -> &'static str {
        match tag {
            "NormalTexture" => "NormalTexture",
            "PushedTexture" => "PushedTexture",
            "CheckedTexture" => "CheckedTexture",
            "HighlightTexture" => "HighlightTexture",
            "ThumbTexture" => "ThumbTexture",
            "DisabledTexture" => "DisabledTexture",
            _ => "",
        }
    }

    /// `<Script file=…>` entries of a `<Ui>` document, without touching any
    /// frame (`ClientMgr:parseLuaFileInXml` — the handlers are loaded before the
    /// frames are created on demand by `parseUIInXml`).
    pub fn xml_scripts(fs: &mut FileSystem, path: &str) -> Result<Vec<String>, String> {
        let Some(bytes) = fs.read_bytes(path) else {
            return Err(format!("ui xml not found: {}", path));
        };
        let text = crate::ogre::xml::strip_hash_comment_lines(&crate::util::text::decode_text(&bytes));
        let root = XmlNode::parse_str(&text).map_err(|e| format!("{}: {:?}", path, e))?;
        let mut scripts = Vec::new();
        for child in &root.children {
            if child.name == "Script" {
                if let Some(f) = child.attr("file") {
                    scripts.push(f.trim().to_string());
                }
            }
        }
        Ok(scripts)
    }

    /// Parse a `<Ui>` document.
    pub fn load_xml(&mut self, fs: &mut FileSystem, path: &str) -> Result<UiLoad, String> {
        let t0 = std::time::Instant::now();
        let Some(bytes) = fs.read_bytes(path) else {
            return Err(format!("ui xml not found: {}", path));
        };
        self.file = path.to_string();
        let text = crate::ogre::xml::strip_hash_comment_lines(&crate::util::text::decode_text(&bytes));
        let root = XmlNode::parse_str(&text).map_err(|e| format!("{}: {:?}", path, e))?;
        let mut load = UiLoad::default();
        // some 0.53.15 files are written `<UI>` (`ingame_announcement.xml`)
        if !root.name.eq_ignore_ascii_case("Ui") {
            return Err(format!("{}: root element is <{}>, expected <Ui>", path, root.name));
        }
        collect_virtual(&root, &mut self.templates);
        for child in &root.children {
            if child.name == "Script" {
                if let Some(f) = child.attr("file") {
                    load.scripts.push(f.trim().to_string());
                }
            }
        }
        self.pending_scripts.clear();
        let t_parse = t0.elapsed();
        for child in &root.children {
            if matches!(child.name.as_str(), "Script" | "Font" | "Cursor" | "Accel") {
                if child.name == "Font" {
                    self.parse_font(child);
                }
                continue;
            }
            if child.attr_bool("virtual", false) {
                continue;
            }
            let root = self.root();
            load.frames.extend(self.instantiate(child, root));
        }
        load.scripts.append(&mut self.pending_scripts);
        // the caller decides when to lay out (once per toc at boot, lazily on
        // the next draw for runtime reloads) — a full pass over every frame
        // per XML file made boot O(files × frames)
        self.structure_dirty = true;
        crate::ogre::app::trace(&format!("ui xml: {} parse+inst {:?}", path, t0.elapsed() - t_parse));
        Ok(load)
    }

    /// `UIFrameMgr:CreateFrameByTemplate(kind, name, template, parent)`: a
    /// frame of the `virtual="true"` template `template` (0.53.15 editors
    /// build slot grids this way). `parent` is a frame name (`""` = root).
    pub fn create_from_template(&mut self, kind: &str, name: &str, template: &str, parent: &str) -> Option<FrameId> {
        if !self.templates.contains_key(template) || name.is_empty() || self.find(name).is_some() {
            return None;
        }
        let parent = if parent.is_empty() { self.root() } else { self.find(parent).unwrap_or_else(|| self.root()) };
        let mut node = XmlNode::new(kind);
        node.set_attr("name", name);
        node.set_attr("inherits", template);
        self.instantiate(&node, parent).first().copied()
    }

    /// Create the frame tree of an element (applying `inherits`).
    fn instantiate(&mut self, node: &XmlNode, parent: FrameId) -> Vec<FrameId> {
        if !platform_ok(node) {
            return Vec::new();
        }
        let merged = self.merge_template(node, false);
        let node_ref = merged.as_ref().unwrap_or(node);
        let kind = node_ref.name.clone();
        let parent_name = self.frames[parent as usize].name.clone();
        let name = node_ref.attr("name").map(|n| n.replace("$parent", &parent_name)).unwrap_or_default();
        let id = self.frames.len() as FrameId;
        let mut frame = UiFrame::new(id, &kind, &name, Some(parent));
        let parent_strata = self.frames[parent as usize].strata;
        frame.strata = node_ref.attr("frameStrata").or_else(|| node_ref.attr("frameStrat")).map(|s| strata_of(s)).unwrap_or(parent_strata);
        frame.frame_level = node_ref.attr_int("framelevel", self.frames[parent as usize].frame_level);
        frame.shown = !node_ref.attr_bool("hidden", false);
        frame.input_transparent = node_ref.attr_bool("input_transparent", false);
        frame.alpha = node_ref.attr_f32("alpha", 1.0);
        frame.scale = node_ref.attr_f32("scale", 1.0);
        frame.tips = node_ref.attr_or("tipsTex", "").to_string();
        // The XML `id` is the frame's client id: the scripts read it back
        // with `GetClientID()` (`GameTipsFrameTips1..3` → 1..3 for the tip
        // animation tables, `ArchiveBtn1..N` → the archive slot) and never
        // call `SetClientID`.
        frame.xml_id = node_ref.attr("id").and_then(|v| v.parse().ok()).unwrap_or(0);
        frame.client_id = frame.xml_id;
        frame.clipped = node_ref.attr_bool("clipped", false) && !node_ref.attr_bool("notclipped", false);
        match kind.as_str() {
            "Slider" => {
                frame.slider_min = node_ref.attr_f32("minValue", 0.0);
                frame.slider_max = node_ref.attr_f32("maxValue", 100.0);
                frame.slider_value = node_ref.attr_f32("defaultValue", node_ref.attr_f32("value", frame.slider_min));
                frame.slider_step = node_ref.attr_f32("valueStep", 1.0);
                frame.slider_vertical = node_ref.attr_or("orientation", "horizontal").to_ascii_lowercase().starts_with('v');
            }
            "EditBox" | "MultiEditBox" | "SafeEditBox" | "SafeMultiEditBox" => {
                frame.max_chars = node_ref.attr("letters").and_then(|v| v.parse().ok()).unwrap_or(0);
                frame.password = node_ref.attr("editMethod") == Some("password");
                frame.text = node_ref.attr_or("text", "").to_string();
                frame.default_text = node_ref.attr_or("default", "").to_string();
                frame.cursor = frame.text.chars().count();
                if let Some(c) = node_ref.attr("cursorColor").map(parse_color_str) {
                    frame.text_color = c;
                }
            }
            "ListViewFrame" => {
                frame.list = Some(ListState { columns: 1, ..Default::default() });
                frame.clipped = true;
            }
            "SlidingFrame" => {
                frame.sliding_x = node_ref.attr_bool("slidingX", false);
                frame.sliding_y = node_ref.attr_bool("slidingY", false);
            }
            _ => {}
        }
        if let Some(t) = node_ref.attr("text") {
            frame.text = t.replace("$parent", &parent_name);
        }
        if let Some(b) = node_ref.first_child("Backdrop") {
            frame.backdrop = Some(Backdrop { color: b.first_child("BgColor").and_then(color_of).or_else(|| node_ref.first_child("Color").and_then(color_of)), edge_file: b.attr_or("edgeFile", "").to_string(), border_file: b.attr_or("borderFile", "").to_string(), tile: b.attr_bool("tile", false) });
        }
        let mut anchor_nodes = Vec::new();
        collect_platform_children(node_ref, "Anchors", "Anchor", &mut anchor_nodes);
        let mut anchors: Vec<Anchor> = anchor_nodes.iter().map(|n| Self::parse_anchor(n)).collect();
        if anchors.is_empty() {
            if let Some((x, y)) = node_ref.child_xy("AbsDimension") {
                anchors.push(Anchor { x, y, ..Anchor::topleft() });
            }
        }
        frame.anchors = anchors;
        frame.size = Self::parse_size(node_ref);
        // A frame that declares neither anchors nor a size fills its parent:
        // the original layouts rely on it for full-screen containers such as
        // `PlayMainFrame` (its children anchor to the `$parent` edges and it
        // is `input_transparent` accordingly). With a zero rect the whole
        // in-game HUD ended up off-screen at the top-left corner.
        if frame.anchors.is_empty() && !frame.size.explicit {
            frame.size = Size::fill();
        }
        if let Some(scripts) = node_ref.first_child("Scripts") {
            for h in &scripts.children {
                if h.name == "Script" {
                    if let Some(f) = h.attr("file") {
                        self.pending_scripts.push(f.trim().to_string());
                    }
                } else if platform_ok(h) {
                    frame.scripts.insert(h.name.clone(), h.text_trim().to_string());
                }
            }
        }
        self.push_frame(frame, true);
        self.frames[parent as usize].children.push(id);
        let mut created = vec![id];
        // a rich text label is a frame with an implicit font string filling it
        if kind == "RichText" {
            let mut fs = Self::parse_font_string(node_ref);
            fs.text = fs.text.replace("$parent", &parent_name);
            let rid = self.create_region(id, &format!("{name}Text"), RegionKind::FontString(fs));
            if let Some(r) = self.region_mut(rid) {
                r.size = Size::fill();
            }
        }
        // button / slider textures
        for tag in ["NormalTexture", "PushedTexture", "CheckedTexture", "HighlightTexture", "DisabledTexture", "ThumbTexture"] {
            for tn in node_ref.children_named(tag) {
                if !platform_ok(tn) {
                    continue;
                }
                let merged = self.merge_template(tn, true);
                let rn = merged.as_ref().unwrap_or(tn);
                let tex = Self::parse_texture(rn);
                let rname = tn.attr("name").map(|n| n.replace("$parent", &name)).unwrap_or_default();
                let mut r = Region { id: 0, name: rname, owner: id, kind: RegionKind::Texture(tex), anchors: vec![Anchor::topleft()], size: Size::fill(), rect: IntRect::default(), shown: !tn.attr_bool("hidden", false), layer: 0, role: Self::role_of(tag).to_string() };
                if rn.first_child("Size").is_some() || rn.has_attr("abs_x") || rn.has_attr("abs_y") {
                    r.size = Self::parse_size(rn);
                }
                let mut role_anchor_nodes: Vec<&XmlNode> = Vec::new();
                collect_platform_children(rn, "Anchors", "Anchor", &mut role_anchor_nodes);
                let role_anchors: Vec<Anchor> = role_anchor_nodes.iter().map(|n| Self::parse_anchor(n)).collect();
                if !role_anchors.is_empty() {
                    r.anchors = role_anchors;
                }
                r.id = self.regions.len() as RegionId;
                self.push_region(r);
                self.frames[id as usize].regions.push(self.regions.len() as RegionId - 1);
                let rid = self.regions.len() as RegionId - 1;
                let frame = &mut self.frames[id as usize];
                match tag {
                    "NormalTexture" => frame.normal_tex = Some(rid),
                    "PushedTexture" => frame.pushed_tex = Some(rid),
                    "CheckedTexture" => frame.checked_tex = Some(rid),
                    "ThumbTexture" => frame.thumb = Some(rid),
                    _ => {}
                }
            }
        }
        // layers

        // a `<ModelView>` placed inside `<Layers>` (the player centre does
        // this) is a child frame, not a region: collected here, instantiated
        // with the other children below
        let mut layer_views: Vec<&XmlNode> = Vec::new();
        if let Some(layers) = node_ref.first_child("Layers") {
            for layer in layers.children_named("Layer") {
                let level = layer_level(layer.attr_or("level", "ARTWORK"));
                for reg in &layer.children {
                    if !platform_ok(reg) {
                        continue;
                    }
                    if reg.name == "ModelView" {
                        layer_views.push(reg);
                        continue;
                    }
                    self.create_layer_region(reg, id, &name, level);
                }
            }
        }
        // a button label can also be a direct `<FontString>` child of the
        // frame (`TemplateBtn13`-style buttons, 900+ usages): parse it like a
        // Layer child so it draws above the button texture and `SetText`
        // finds it
        for reg in node_ref.children.iter() {
            if !platform_ok(reg) {
                continue;
            }
            match reg.name.to_ascii_lowercase().as_str() {
                "fontstring" | "richtext" | "text" => {
                    self.create_layer_region(reg, id, &name, 1);
                }
                "modelview" => layer_views.push(reg),
                _ => {}
            }
        }
        // child frames
        if let Some(frames_node) = node_ref.first_child("Frames") {
            for child in &frames_node.children {
                if child.attr_bool("virtual", false) {
                    continue;
                }
                created.extend(self.instantiate(child, id));
            }
        }
        for view in layer_views {
            created.extend(self.instantiate(view, id));
        }
        created
    }

    /// Apply `inherits="Template"`: the template's element with this
    /// element's attributes overriding; owned `<Size>`/`<Anchors>`/`<Backdrop>`
    /// replace the template's, other children are appended.
    fn merge_template(&self, node: &XmlNode, region: bool) -> Option<XmlNode> {
        self.merge_template_depth(node, region, 0)
    }

    /// A template may itself inherit another one (`RoleattrTabBtnTemplate` →
    /// `TemplateTabBtn2` in 0.53.15); the chain is resolved up to `depth`
    /// levels so the frame gets the base's size and layers too.
    fn merge_template_depth(&self, node: &XmlNode, region: bool, depth: u8) -> Option<XmlNode> {
        let tpl = node.attr("inherits")?;
        let base = self.templates.get(tpl)?;
        let base = if depth < 8 && base.attr("inherits").is_some() { self.merge_template_depth(base, region, depth + 1)? } else { base.clone() };
        let mut merged = base;
        for (k, v) in &node.attrs {
            if k == "inherits" {
                continue;
            }
            // an absolute size replaces the base's relative one and vice
            // versa (`TemplateMainFrame2 rel_x="1"` + `<Frame abs_x="1075"
            // abs_y="677">` is 1075x677, not 1075 + parent width)
            let replaces = match k.as_str() {
                "abs_x" => Some("rel_x"),
                "abs_y" => Some("rel_y"),
                "rel_x" => Some("abs_x"),
                "rel_y" => Some("abs_y"),
                _ => None,
            };
            if let Some(r) = replaces {
                merged.attrs.retain(|(ek, _)| ek != r);
            }
            match merged.attrs.iter_mut().find(|(ek, _)| ek == k) {
                Some(e) => e.1 = v.clone(),
                None => merged.attrs.push((k.clone(), v.clone())),
            }
        }
        for own in &node.children {
            match own.name.as_str() {
                "Size" | "Anchors" | "Backdrop" | "Center" | "Offset" | "OffSet" => {
                    match merged.children.iter_mut().find(|c| c.name == own.name) {
                        Some(t) => *t = own.clone(),
                        None => merged.children.push(own.clone()),
                    }
                }
                "Color" | "ShadowColor" => match merged.children.iter_mut().find(|c| c.name == own.name) {
                    Some(t) => *t = own.clone(),
                    None => merged.children.push(own.clone()),
                },
                _ => match merged.children.iter_mut().find(|c| c.name == own.name) {
                    Some(t) => {
                        for (k, v) in &own.attrs {
                            match t.attrs.iter_mut().find(|(tk, _)| tk == k) {
                                Some(e) => e.1 = v.clone(),
                                None => t.attrs.push((k.clone(), v.clone())),
                            }
                        }
                        t.children.extend(own.children.clone());
                    }
                    None => merged.children.push(own.clone()),
                },
            }
        }
        Some(merged)
    }

    // ---- atlases and textures -------------------------------------------
    pub fn atlas(&mut self, fs: &mut FileSystem, xml: &str) -> Option<std::rc::Rc<Atlas>> {
        if let Some(a) = self.atlases.get(xml) {
            return a.clone();
        }
        let parsed = (|| -> Option<Atlas> {
            let bytes = fs.read_bytes(xml)?;
            let text = crate::util::text::decode_text(&bytes);
            let root = XmlNode::parse_str(&text).ok()?;
            let atlas = root.first_child("TextureAtlas").unwrap_or(&root);
            let dir = crate::util::text::parent_dir(xml).to_string();
            let image = atlas.attr("imagePath").map(|p| if p.starts_with('/') { p.to_string() } else { format!("{}/{}", dir, p) }).unwrap_or_default();
            let mut a = Atlas { image, width: atlas.attr_f32("width", 0.0), height: atlas.attr_f32("height", 0.0), sprites: HashMap::new() };
            for s in atlas.children_named("sprite") {
                if let Some(name) = s.attr("n") {
                    a.sprites.insert(name.to_string(), (s.attr_f32("x", 0.0), s.attr_f32("y", 0.0), s.attr_f32("w", 0.0), s.attr_f32("h", 0.0)));
                }
            }
            Some(a)
        })();
        let parsed = parsed.map(std::rc::Rc::new);
        self.atlases.insert(xml.to_string(), parsed.clone());
        parsed
    }

    /// The other quality tiers of a `ui/mobile/textureN/…` path, in tier
    /// order (the common skin `texture0` first; see `UI皮肤文件夹说明.txt`).
    fn tier_siblings(xml: &str) -> Vec<String> {
        let mut out = Vec::new();
        let Some(at) = xml.find("/texture") else { return out };
        let digits_at = at + "/texture".len();
        let digits = xml[digits_at..].bytes().take_while(|b| b.is_ascii_digit()).count();
        if digits == 0 {
            return out;
        }
        let (head, tail) = (&xml[..digits_at], &xml[digits_at + digits..]);
        for tier in 0..=9 {
            let candidate = format!("{head}{tier}{tail}");
            if candidate != xml {
                out.push(candidate);
            }
        }
        out
    }

    /// Sprite `uvname` of the atlas `xml`, as `(atlas used, image, rect)`.
    /// The scripts name the theme tier (`texture2`), but the base pack only
    /// keeps that theme's overrides there and the rest of the sprites in the
    /// common skin `texture0`: when the named atlas lacks the sprite, the
    /// same-named atlas of the other tiers is searched. Without this about
    /// half of all icon references (2753 of 4920) had no sprite.
    pub fn atlas_sprite(&mut self, fs: &mut FileSystem, xml: &str, uvname: &str) -> Option<(String, String, (f32, f32, f32, f32))> {
        if let Some(a) = self.atlas(fs, xml) {
            if let Some(sub) = a.sprite(uvname) {
                return Some((xml.to_string(), a.image.clone(), sub));
            }
        }
        for other in Self::tier_siblings(xml) {
            if let Some(a) = self.atlas(fs, &other) {
                if let Some(sub) = a.sprite(uvname) {
                    return Some((other, a.image.clone(), sub));
                }
            }
        }
        None
    }

    /// Resolve a texture to (image resource, source rect in texels).
    pub fn resolve_texture(&mut self, fs: &mut FileSystem, t: &Texture) -> Option<(String, Option<(f32, f32, f32, f32)>)> {
        if t.file.is_empty() {
            return None;
        }
        let lower = t.file.to_ascii_lowercase();
        if lower.ends_with(".xml") || lower.ends_with(".txt") {
            if t.uvname.is_empty() {
                // An atlas without a sprite name only has something to show
                // when the element carries explicit `x y w h` texels; the
                // scripts fill the name in later (`SetTexUV`). Drawing the
                // whole atlas here squeezed a 1024² sheet into the icon.
                let a = self.atlas(fs, &t.file)?;
                return t.sub.filter(|(_, _, w, h)| *w > 0.0 && *h > 0.0).map(|sub| (a.image.clone(), Some(sub)));
            }
            let (_, image, sub) = self.atlas_sprite(fs, &t.file, &t.uvname)?;
            return Some((image, Some(sub)));
        }
        Some((t.file.clone(), t.sub))
    }

    /// The natural texel size of a texture: the atlas sprite it names, or
    /// the loaded image's own size. Used by the no-`<Size>` draw fallback.
    fn texture_natural_size(&mut self, fs: &mut FileSystem, textures: &mut TextureCache, t: &Texture) -> Option<(i32, i32)> {
        if t.file.is_empty() {
            return None;
        }
        let lower = t.file.to_ascii_lowercase();
        if lower.ends_with(".xml") || lower.ends_with(".txt") {
            if t.uvname.is_empty() {
                let (_, _, w, h) = t.sub.filter(|(_, _, w, h)| *w > 0.0 && *h > 0.0)?; // explicit texels already carry a size
                return Some((w as i32, h as i32));
            }
            let (_, _, sub) = self.atlas_sprite(fs, &t.file, &t.uvname)?;
            return Some((sub.2 as i32, sub.3 as i32));
        }
        if let Some((x, y, w, h)) = t.sub {
            if w > 0.0 && h > 0.0 {
                let _ = (x, y);
                return Some((w as i32, h as i32));
            }
        }
        let img = textures.load(fs, &t.file)?;
        Some((img.width as i32, img.height as i32))
    }

    /// Start / restart a UV animation on texture region `r` (`SetUVAnimation`).
    pub fn set_uv_animation(&mut self, r: RegionId, interval_ms: u32, is_loop: bool) {
        self.uv_anim.insert(r, UvAnim { start: std::time::Instant::now(), interval_ms, is_loop });
    }

    /// Stop it (the first frame is shown again).
    pub fn stop_uv_animation(&mut self, r: RegionId) {
        self.uv_anim.remove(&r);
    }

    /// The running animation of region `r`, if any (UI dump).
    pub fn uv_anim_state(&self, r: RegionId) -> Option<UvAnim> {
        self.uv_anim.get(&r).copied()
    }

    /// The texel rectangle of the current frame of `t` inside `src`: a
    /// `<UVAnimation texrows texcols>` image is a row-major grid of frames.
    fn uv_frame(&self, r: RegionId, t: &Texture, src: IntRect) -> IntRect {
        let Some((rows, cols)) = t.anim else { return src };
        let (rows, cols) = (rows.max(1), cols.max(1));
        let mut frame = 0u32;
        if let Some(an) = self.uv_anim.get(&r) {
            let total = rows * cols;
            if an.interval_ms > 0 {
                let step = (an.start.elapsed().as_millis() / an.interval_ms as u128) as u32;
                frame = if an.is_loop { step % total.max(1) } else { step.min(total.saturating_sub(1)) };
            }
        }
        let (fw, fh) = (src.w / cols as i32, src.h / rows as i32);
        let (cx, cy) = ((frame % cols) as i32, (frame / cols) as i32);
        IntRect::new(src.x + cx * fw, src.y + cy * fh, fw, fh)
    }

    /// Load a font by `fonttype` name.
    pub fn font(&mut self, fs: &mut FileSystem, name: &str) -> Option<(FontId, u32)> {
        let def = self.fonts.get(name).cloned().or_else(|| self.fonts.get("BlackFont").cloned())?;
        if let Some(id) = def.id {
            return Some((id, def.px));
        }
        let bytes = fs.read_bytes(&def.file).or_else(|| fs.read_bytes("ui/fonts/heiti.ttf"))?;
        let id = self.font_mgr.load(&def.file, bytes).ok()?;
        let px = def.px;
        if let Some(d) = self.fonts.get_mut(name) {
            d.id = Some(id);
        }
        Some((id, px))
    }

    // ---- text --------------------------------------------------------------
    /// `$3201` references resolved through `stringdef`.
    pub fn resolve_text<'a>(&self, raw: &'a str, defs: &'a DefManager) -> Cow<'a, str> {
        if let Some(rest) = raw.strip_prefix('$') {
            if let Ok(id) = rest.trim().parse::<i32>() {
                if let Some(t) = defs.get_string(id) {
                    return Cow::Owned(t);
                }
            }
        }
        Cow::Borrowed(raw)
    }

    fn wrap_lines(text: &str, width: f32, measure: &mut dyn FnMut(&str) -> f32) -> Vec<String> {
        let mut lines = Vec::new();
        for raw in text.split('\n') {
            if width <= 0.0 || measure(raw) <= width {
                lines.push(raw.to_string());
                continue;
            }
            let mut cur = String::new();
            for ch in raw.chars() {
                let mut next = cur.clone();
                next.push(ch);
                if !cur.is_empty() && measure(&next) > width {
                    lines.push(std::mem::take(&mut cur));
                }
                cur.push(ch);
            }
            lines.push(cur);
        }
        lines
    }

    // ---- rendering ---------------------------------------------------------
    pub fn draw(&mut self, canvas: &mut Canvas, textures: &mut TextureCache, fs: &mut FileSystem, defs: &DefManager) {
        let t_d0 = std::time::Instant::now();
        if self.layout_dirty || !self.dirty_frames.is_empty() {
            self.layout();
        }
        let t_dlayout = t_d0.elapsed();
        let (sx, sy) = (self.screen_scale_x(), self.screen_scale_y());
        if self.chain_shown.len() < self.frames.len() {
            self.chain_shown.resize(self.frames.len(), false);
        }
        let mut visible = 0u32;
        let mut calls = 0u64;
        for k in 0..self.draw_order.len() {
            let id = self.draw_order[k];
            let Some(f) = self.frames.get(id as usize) else { continue };
            // parents precede children in the draw order: a frame is on screen
            // when it and its parent are (instead of walking the whole chain
            // again for each of the ~50k frames)
            let shown = f.shown && f.parent.map(|p| self.chain_shown.get(p as usize).copied().unwrap_or(false)).unwrap_or(true);
            self.chain_shown[id as usize] = shown;
            if f.parent.is_none() || !shown {
                continue;
            }
            visible += 1;
            let rect = IntRect::new((f.rect.x as f32 * sx).round() as i32, (f.rect.y as f32 * sy).round() as i32, (f.rect.w as f32 * sx).round() as i32, (f.rect.h as f32 * sy).round() as i32);
            // copy everything needed so the frame borrow ends before drawing
            let clipped = f.clipped;
            let alpha = f.alpha;
            let backdrop_color = f.backdrop.as_ref().and_then(|b| b.color);
            let pushed = f.pushed && f.pushed_tex.is_none();
            let normal_tex = f.normal_tex;
            let pushed_tex = f.pushed_tex.filter(|_| f.pushed);
            let checked = f.checked;
            let checked_tex = f.checked_tex;
            let thumb = f.thumb;
            let default_text = if f.is_edit_box() && f.text.is_empty() && !f.default_text.is_empty() { Some(f.default_text.clone()) } else { None };
            let mut sorted: Vec<RegionId> = f.regions.iter().copied().filter(|r| Some(*r) != f.normal_tex && Some(*r) != f.pushed_tex && Some(*r) != f.checked_tex && Some(*r) != f.thumb).collect();
            sorted.sort_by_key(|r| self.regions.get(*r as usize).map(|r| r.layer).unwrap_or(0));
            if clipped {
                canvas.push_clip(rect);
            }
            if let Some(c) = backdrop_color {
                canvas.fill_rect_alpha(rect, c, alpha);
            }
            if pushed {
                canvas.fill_rect_alpha(rect, Color::new(1.0, 1.0, 1.0, 0.25), alpha);
            }
            for r in normal_tex.into_iter().chain(pushed_tex).chain(sorted) {
                calls += self.draw_region(r, canvas, textures, fs, defs, (sx, sy), alpha);
            }
            if checked {
                match checked_tex {
                    Some(c) => calls += self.draw_region(c, canvas, textures, fs, defs, (sx, sy), alpha),
                    None => canvas.stroke_rect(rect, Color::WHITE.with_alpha(0.6 * alpha), 2),
                }
            }
            if let Some(t) = thumb {
                calls += self.draw_region(t, canvas, textures, fs, defs, (sx, sy), alpha);
            }
            if let Some(text) = default_text {
                let mut r = rect;
                r.x += 4;
                self.draw_text_line(canvas, fs, &text, r, Color::new(0.6, 0.6, 0.6, alpha), "left", "middle", "BlackFont", 16.0);
            }
            if clipped {
                canvas.pop_clip();
            }
        }
        canvas.reset_clip();
        self.stats.visible = visible;
        self.stats.draw_calls = calls;
        if std::env::var_os("MW_PROFILE").is_some() {
            eprintln!("[mw]   draw:layout {:?} draw {:?}", t_dlayout, t_d0.elapsed() - t_dlayout);
        }
    }

    fn draw_region(&mut self, r: RegionId, canvas: &mut Canvas, textures: &mut TextureCache, fs: &mut FileSystem, defs: &DefManager, scale: (f32, f32), alpha: f32) -> u64 {
        let Some(region) = self.regions.get(r as usize).cloned() else { return 0 };
        if !region.shown || !self.is_shown_chain(region.owner) {
            return 0;
        }
        let mut dst = IntRect::new((region.rect.x as f32 * scale.0).round() as i32, (region.rect.y as f32 * scale.1).round() as i32, (region.rect.w as f32 * scale.0).round() as i32, (region.rect.h as f32 * scale.1).round() as i32);
        if dst.is_empty() {
            // A texture without a `<Size>` whose anchors do not pin both
            // extents (e.g. a lone `center` / `top` anchor) used to collapse
            // to a zero rect and never draw. Draw it at the sprite's natural
            // size, positioned by its anchor side.
            match &region.kind {
                RegionKind::Texture(t) if !region.size.explicit => {
                    let Some((natural_w, natural_h)) = self.texture_natural_size(fs, textures, t) else { return 0 };
                    let (aw, ah) = ((natural_w as f32 * scale.0).round() as i32, (natural_h as f32 * scale.1).round() as i32);
                    let a0 = region.anchors.first().map(|a| a.point.as_str()).unwrap_or("");
                    let (hs, vs) = sides_raw(a0);
                    let x = region.rect.x as f32 * scale.0;
                    let y = region.rect.y as f32 * scale.1;
                    let nx = if dst.w > 0 {
                        dst.x
                    } else {
                        (match hs {
                            Some(Side::Right) => x - aw as f32,
                            Some(Side::Center) => x - aw as f32 / 2.0,
                            _ => x,
                        }).round() as i32
                    };
                    let ny = if dst.h > 0 {
                        dst.y
                    } else {
                        (match vs {
                            Some(Side::Bottom) => y - ah as f32,
                            Some(Side::Center) => y - ah as f32 / 2.0,
                            _ => y,
                        }).round() as i32
                    };
                    dst = IntRect::new(nx, ny, if dst.w > 0 { dst.w } else { aw }, if dst.h > 0 { dst.h } else { ah });
                }
                _ => return 0,
            }
        }
        let a = alpha.clamp(0.0, 1.0);
        match &region.kind {
            RegionKind::Texture(t) => match self.resolve_texture(fs, t) {
                Some((image_path, sub)) => match textures.load(fs, &image_path) {
                    Some(img) => {
                        if textures.info(&image_path).map(|i| i.placeholder).unwrap_or(false) {
                            self.missing(&image_path);
                            // `data/http/…` files are download-server content:
                            // offline they are simply absent, so show nothing
                            // instead of a stretched magenta placeholder
                            if image_path.starts_with("data/http/") || image_path.starts_with("http/") {
                                return 0;
                            }
                        }
                        let a = a * t.alpha;
                        if a <= 0.0 {
                            return 0;
                        }
                                                let (sw, sh) = (img.width as i32, img.height as i32);
                        let src = sub.map(|(x, y, w, h)| IntRect::new(x as i32, y as i32, w as i32, h as i32)).unwrap_or(IntRect::new(0, 0, sw, sh));
                        let src = src.intersect(&IntRect::new(0, 0, sw, sh));
                        if src.is_empty() {
                            return 0;
                        }
                        // 9-slice boards: `<NineSquare ox oy tilew tileh>` (tile
                        // size in the attributes) or explicit `Topleft`-style
                        // slices. Corners keep their size, edges and centre stretch.
                        let nine = t.nine.or_else(|| t.slices.iter().find(|s| s.name.eq_ignore_ascii_case("topleft") && s.w > 0.0 && s.h > 0.0).map(|c| (c.offset_x, c.offset_y, c.w, c.h)));
                        let nine_draw = t.nine.is_some() || matches!(t.draw_type.as_str(), "ninesquare" | "ninesquare_center");
                        if let Some(grid) = nine.filter(|_| nine_draw) {
                            return self.draw_nine_square(&img, src, dst, canvas, a, grid, scale);
                        }
                        let sliced = t.slices.iter().any(|s| s.w > 0.0 && s.h > 0.0);
                        if sliced && matches!(t.draw_type.as_str(), "center" | "ninesquare" | "ninesquare_center") {
                            return self.draw_nine_slice(&img, t, src, dst, canvas, a);
                        }
                        if sliced && t.draw_type == "height" {
                            return self.draw_height_slices(&img, t, src, dst, canvas, a);
                        }
                        // UV animation: the running frame of the grid
                        let src = self.uv_frame(r, t, src);
                        let (fx, fy) = t.uv_type.flips();
                        let tint = (t.stretch_edge || t.color != Color::WHITE).then_some(t.color);
                        canvas.set_additive(t.additive);
                        if t.angle != 0.0 {
                            canvas.draw_image_rotated(&img, Some(src), dst, t.angle, a);
                        } else {
                            canvas.draw_image_xf(&img, src, dst, a, t.mirror_h || fx, t.mirror_v || fy, t.uv_type.quarter_turns(), tint);
                        }
                        canvas.set_additive(false);
                        1
                    }
                    None => {
                        self.missing(&image_path);
                        // `data/http/…` / remote files are download-server
                        // content: offline they are simply absent, so show
                        // nothing instead of a magenta placeholder block
                        if image_path.starts_with("data/http/") || image_path.starts_with("http/") {
                            return 0;
                        }
                        canvas.fill_rect_alpha(dst, Color::new(1.0, 0.0, 1.0, 0.25), a);
                        1
                    }
                },
                None => {
                    // an atlas whose sprite the scripts have not named yet
                    // is blank, not missing — and so is a texture with no
                    // file at all (the archive-cover box the snapshot script
                    // fills in with `SetTexture` later)
                    let blank = (t.uvname.is_empty() && (t.file.to_ascii_lowercase().ends_with(".xml") || t.file.to_ascii_lowercase().ends_with(".txt"))) || t.file.is_empty();
                    if !blank {
                        self.missing(&t.file);
                    }
                    0
                }
            },
            RegionKind::FontString(fs_) => {
                let font = fs_.font.clone();
                let text = self.resolve_text(&fs_.text, defs).into_owned();
                let color = fs_.color.with_alpha(fs_.color.a * fs_.alpha * a);
                if text.contains('#') {
                    self.link_hits.remove(&region.owner);
                    self.draw_rich_block(canvas, fs, &font, &text, dst, color, fs_.justify_h.clone(), fs_.justify_v.clone(), fs_.wrap, fs_.line_interval, fs_.shadow, fs_.scale, Some((region.owner, scale)));
                } else {
                    self.draw_text_block(canvas, fs, &font, &text, dst, color, fs_.justify_h.clone(), fs_.justify_v.clone(), fs_.wrap, fs_.line_interval, fs_.shadow, fs_.scale);
                }
                1
            }
        }
    }

    /// A 9-slice board: `src` is the sprite, `(ox, oy)` the grid origin inside
    /// it and `(tw, th)` the corner tiles in texels (scaled to the screen like
    /// the layout). The four corners keep their size, the edges stretch along
    /// their axis and the centre fills the rest. Drawn centre → edges →
    /// corners so the corners are never covered by a stretched edge.
    fn draw_nine_square(&self, img: &Arc<Image>, src: IntRect, dst: IntRect, canvas: &mut Canvas, a: f32, grid: (f32, f32, f32, f32), scale: (f32, f32)) -> u64 {
        let (ox, oy, tw, th) = grid;
        let (gx, gy) = (src.x + ox as i32, src.y + oy as i32);
        let (gw, gh) = (src.right() - gx, src.bottom() - gy);
        if gw <= 0 || gh <= 0 || dst.is_empty() {
            return 0;
        }
        // tiles stay inside the sprite and leave room for the opposite corner
        let (tw, th) = ((tw * scale.0).round() as i32, (th * scale.1).round() as i32);
        let tw = tw.clamp(1, (gw / 2).max(1)).min((dst.w / 2).max(1));
        let th = th.clamp(1, (gh / 2).max(1)).min((dst.h / 2).max(1));
        let (cw, ch) = ((dst.w - 2 * tw).max(0), (dst.h - 2 * th).max(0));
        let (gcw, gch) = ((gw - 2 * tw).max(0), (gh - 2 * th).max(0));
        let mut n = 0;
        let mut piece = |s: IntRect, d: IntRect| {
            if !s.is_empty() && !d.is_empty() {
                canvas.draw_image(img, Some(s), d, a);
                n += 1;
            }
        };
        // centre
        piece(IntRect::new(gx + tw, gy + th, gcw, gch), IntRect::new(dst.x + tw, dst.y + th, cw, ch));
        // edges
        piece(IntRect::new(gx + tw, gy, gcw, th), IntRect::new(dst.x + tw, dst.y, cw, th));
        piece(IntRect::new(gx + tw, gy + gh - th, gcw, th), IntRect::new(dst.x + tw, dst.y + dst.h - th, cw, th));
        piece(IntRect::new(gx, gy + th, tw, gch), IntRect::new(dst.x, dst.y + th, tw, ch));
        piece(IntRect::new(gx + gw - tw, gy + th, tw, gch), IntRect::new(dst.x + dst.w - tw, dst.y + th, tw, ch));
        // corners
        piece(IntRect::new(gx, gy, tw, th), IntRect::new(dst.x, dst.y, tw, th));
        piece(IntRect::new(gx + gw - tw, gy, tw, th), IntRect::new(dst.x + dst.w - tw, dst.y, tw, th));
        piece(IntRect::new(gx, gy + gh - th, tw, th), IntRect::new(dst.x, dst.y + dst.h - th, tw, th));
        piece(IntRect::new(gx + gw - tw, gy + gh - th, tw, th), IntRect::new(dst.x + dst.w - tw, dst.y + dst.h - th, tw, th));
        n
    }

    /// `DrawType="center"` with explicit slices (`<Center><Left/><Center/><Right/>`
    /// or a `Top` / `Bottom` pair): the edge slices keep their size, the middle
    /// stretches. The centre is placed between the *edge* slices (a
    /// `Left 45 / Center 91 / Right 46` button used to start its centre at
    /// x = 91 and collapse it to a line).
    fn draw_nine_slice(&self, img: &Arc<Image>, t: &Texture, src: IntRect, dst: IntRect, canvas: &mut Canvas, a: f32) -> u64 {
        let mut n = 0;
        let size = |name: &str, w: bool| t.slices.iter().find(|s| s.name.eq_ignore_ascii_case(name)).map(|s| if w { s.w } else { s.h }).unwrap_or(0.0) as i32;
        let (left_w, right_w) = (size("Left", true).min(dst.w / 2), size("Right", true).min(dst.w / 2));
        let (top_h, bottom_h) = (size("Top", false).min(dst.h / 2), size("Bottom", false).min(dst.h / 2));
        for s in t.slices.iter().filter(|s| s.w > 0.0 && s.h > 0.0) {
            let part = IntRect::new(s.offset_x as i32 + src.x, s.offset_y as i32 + src.y, s.w as i32, s.h as i32).intersect(&IntRect::new(src.x, src.y, src.w, src.h));
            if part.is_empty() {
                continue;
            }
            let (pw, ph) = (part.w.min(dst.w), part.h.min(dst.h));
            let place = |name: &str| -> Option<(i32, i32, i32, i32)> {
                Some(match name {
                    "Left" => (0, top_h, pw, dst.h - top_h - bottom_h),
                    "Center" => (left_w, top_h, (dst.w - left_w - right_w).max(1), (dst.h - top_h - bottom_h).max(1)),
                    "Right" => (dst.w - pw, top_h, pw, dst.h - top_h - bottom_h),
                    "Top" => (left_w, 0, (dst.w - left_w - right_w).max(1), ph),
                    "Bottom" => (left_w, dst.h - ph, (dst.w - left_w - right_w).max(1), ph),
                    "Topleft" | "TopLeft" => (0, 0, pw, ph),
                    "Topright" | "TopRight" => (dst.w - pw, 0, pw, ph),
                    "Bottomleft" | "BottomLeft" => (0, dst.h - ph, pw, ph),
                    "Bottomright" | "BottomRight" => (dst.w - pw, dst.h - ph, pw, ph),
                    _ => (0, 0, dst.w, dst.h),
                })
            };
            if let Some((px, py, pw2, ph2)) = place(&s.name) {
                let sub_dst = IntRect::new(dst.x + px, dst.y + py, pw2.max(1).min(dst.w), ph2.max(1).min(dst.h));
                let sub_src = IntRect::new(part.x, part.y, if s.name == "Center" { part.w } else { part.w.min(sub_dst.w) }, if s.name == "Center" { part.h } else { part.h.min(sub_dst.h) });
                canvas.draw_image(img, Some(sub_src), sub_dst, a);
                n += 1;
            }
        }
        n
    }

    /// `DrawType="height"`: a full-width top band and bottom band keep their
    /// height, the band between them is stretched vertically.
    fn draw_height_slices(&self, img: &Arc<Image>, t: &Texture, src: IntRect, dst: IntRect, canvas: &mut Canvas, a: f32) -> u64 {
        let mut n = 0;
        let band = |name: &str, t: &Texture| t.slices.iter().find(|s| s.name.eq_ignore_ascii_case(name)).map(|s| (s.offset_y as i32 + src.y, s.h as i32));
        let (top, bottom) = (band("top", t), band("bottom", t));
        let top_h = top.map(|(_, h)| h.min(dst.h / 2)).unwrap_or(0);
        let bottom_h = bottom.map(|(_, h)| h.min((dst.h - top_h) / 2)).unwrap_or(0);
        let mut draw = |sy: i32, sh: i32, dy: i32, dh: i32| {
            if sh > 0 && dh > 0 {
                canvas.draw_image(img, Some(IntRect::new(src.x, sy, src.w, sh)), IntRect::new(dst.x, dst.y + dy, dst.w, dh), a);
                n += 1;
            }
        };
        if let Some((sy, _)) = top {
            draw(sy, top_h, 0, top_h);
        }
        if let Some((sy, _)) = band("center", t).or(top.map(|(y, _)| (y, 0))) {
            draw(sy, src.h - top_h - bottom_h, top_h, (dst.h - top_h - bottom_h).max(0));
        }
        if let Some((sy, _)) = bottom {
            draw(sy, bottom_h, dst.h - bottom_h, bottom_h);
        }
        n
    }

    /// Lists with work for the Lua data source: `(frame, reload?, indexes)`.
    pub fn list_requests(&mut self) -> Vec<(FrameId, bool, Vec<usize>)> {
        let mut out = Vec::new();
        for f in &mut self.frames {
            if let Some(l) = &mut f.list {
                if l.reload || !l.pending.is_empty() {
                    let pending = std::mem::take(&mut l.pending);
                    out.push((f.id, l.reload, pending));
                }
            }
        }
        out
    }

    /// The data source asked for a reload: read the cell count and queue
    /// every index (the cells are then created by `list_cell_loaded`).
    pub fn list_reloaded(&mut self, id: FrameId, count: usize) {
        if let Some(l) = self.frames.iter_mut().find(|f| f.id == id).and_then(|f| f.list.as_mut()) {
            l.reload = false;
            l.count = count;
            l.pending.extend(0..count);
        }
    }

    /// Record the cell the data source returned for `idx` and place it.
    /// `size` is the data source's `(x, y, w, h)` for the cell: x / y are the
    /// offsets inside the list (x already includes the column), rows are
    /// stacked by `h` (the callbacks return the same y for every row).
    pub fn list_cell_loaded(&mut self, id: FrameId, idx: usize, cell: Option<FrameId>, size: Option<(f32, f32, f32, f32)>) {
        let Some(cell) = cell else { return };
        let name = self.frame(cell).map(|f| f.name.clone());
        let Some(name) = name else { return };
        let mut placement = None;
        if let Some(l) = self.frames.iter_mut().find(|f| f.id == id).and_then(|f| f.list.as_mut()) {
            if l.cells.len() <= idx {
                l.cells.resize(idx + 1, None);
                l.cell_pos.resize(idx + 1, (0.0, 0.0));
            }
            l.cells[idx] = Some(name);
            let row = (idx as u32 / l.columns.max(1)) as f32;
            let (x, y) = size.map(|(x, y, _, h)| (x, y + row * h)).unwrap_or((0.0, row * l.pitch.1));
            l.cell_pos[idx] = (x, y);
            placement = Some((x, y - l.offset_y));
        }
        if let (Some((x, y)), Some(f)) = (placement, self.frame_mut(cell)) {
            f.anchors = vec![Anchor { point: "topleft".into(), relative_to: "$parent".into(), relative_point: "topleft".into(), x, y }];
            f.rect_dirty = true;
        }
        self.layout_dirty = true;
    }

    /// Apply the scroll offset of a list to its cells.
    pub fn list_set_offset(&mut self, id: FrameId, offset_y: f32) {
        let mut moves = Vec::new();
        if let Some(l) = self.frames.iter().find(|f| f.id == id).and_then(|f| f.list.as_ref()) {
            for (idx, name) in l.cells.iter().enumerate() {
                if let Some(name) = name {
                    let (x, y) = l.cell_pos.get(idx).copied().unwrap_or((0.0, 0.0));
                    moves.push((name.clone(), x, y - offset_y));
                }
            }
        }
        if let Some(l) = self.frames.iter_mut().find(|f| f.id == id).and_then(|f| f.list.as_mut()) {
            l.offset_y = offset_y;
        }
        for (name, x, y) in moves {
            if let Some(f) = self.frames.iter_mut().find(|f| *f.name == name) {
                f.anchors = vec![Anchor { point: "topleft".into(), relative_to: "$parent".into(), relative_point: "topleft".into(), x, y }];
                f.rect_dirty = true;
            }
        }
        self.layout_dirty = true;
    }

    fn missing(&mut self, name: &str) -> u64 {
        if self.stats.missing_textures.len() < 64 && !self.stats.missing_textures.iter().any(|n| n == name) {
            self.stats.missing_textures.push(name.to_string());
        }
        0
    }

    #[allow(clippy::too_many_arguments)]
    fn draw_text_block(&mut self, canvas: &mut Canvas, fs: &mut FileSystem, font: &str, text: &str, dst: IntRect, color: Color, justify_h: String, justify_v: String, wrap: bool, line_interval: f32, shadow: Option<Color>, scale: f32) {
        if text.is_empty() || dst.is_empty() {
            return;
        }
        let font = if font.is_empty() { "BlackFont" } else { font };
        let Some((fid, px)) = self.font(fs, font) else { return };
        let px = (px as f32 * scale).round().max(1.0) as u32;
        let lh = self.font_mgr.line_height(fid, px).max(px as f32) + line_interval;
        let wrap_w = if wrap { dst.w as f32 } else { 0.0 };
        let lines = Self::wrap_lines(text, wrap_w, &mut |s| self.font_mgr.measure(fid, s, px));
        let total = lh * lines.len() as f32;
        // the em box is centred in the line; glyphs hang from the baseline
        let top = match justify_v.as_str() {
            "middle" | "center" => dst.y as f32 + (dst.h as f32 - total) / 2.0,
            "bottom" => dst.y as f32 + dst.h as f32 - total,
            _ => dst.y as f32,
        };
        let mut y = top + (lh - px as f32) * 0.5 + self.font_mgr.ascent(fid, px);
        let x0 = match justify_h.as_str() {
            "center" => dst.x as f32 + dst.w as f32 / 2.0,
            "right" => dst.x as f32 + dst.w as f32,
            _ => dst.x as f32,
        };
        canvas.push_clip(dst);
        for line in &lines {
            if y as i32 >= dst.bottom() {
                break;
            }
            let lw = self.font_mgr.measure(fid, line, px);
            let x = match justify_h.as_str() {
                "center" => x0 - lw / 2.0,
                "right" => x0 - lw,
                _ => x0,
            };
            self.draw_glyphs(canvas, fid, px, line, x, y, color, shadow);
            y += lh;
        }
        canvas.pop_clip();
    }

    /// Text with the rich markup: styled runs, explicit and wrapped lines.
    /// With `hits` the clickable runs are recorded for the frame (in design
    /// coordinates: `scale` is applied back).
    #[allow(clippy::too_many_arguments)]
    fn draw_rich_block(
        &mut self,
        canvas: &mut Canvas,
        fs: &mut FileSystem,
        font: &str,
        text: &str,
        dst: IntRect,
        base: Color,
        justify_h: String,
        justify_v: String,
        wrap: bool,
        line_interval: f32,
        shadow: Option<Color>,
        scale: f32,
        hits: Option<(FrameId, (f32, f32))>,
    ) {
        let font = if font.is_empty() { "BlackFont" } else { font };
        let Some((fid, px)) = self.font(fs, font) else { return };
        let px = (px as f32 * scale).round().max(1.0) as u32;
        let lh = self.font_mgr.line_height(fid, px).max(px as f32) + line_interval;
        let lines = self.rich_lines(fid, px, text, base, if wrap { dst.w as f32 } else { 0.0 });
        if lines.is_empty() || dst.is_empty() {
            return;
        }
        let total = lh * lines.len() as f32;
        let top = match justify_v.as_str() {
            "middle" | "center" => dst.y as f32 + (dst.h as f32 - total) / 2.0,
            "bottom" => dst.y as f32 + dst.h as f32 - total,
            _ => dst.y as f32,
        };
        let mut y = top + (lh - px as f32) * 0.5 + self.font_mgr.ascent(fid, px);
        let x0 = match justify_h.as_str() {
            "center" => dst.x as f32 + dst.w as f32 / 2.0,
            "right" => dst.x as f32 + dst.w as f32,
            _ => dst.x as f32,
        };
        canvas.push_clip(dst);
        for line in &lines {
            if y as i32 >= dst.bottom() {
                break;
            }
            let width = line.iter().map(|s| self.font_mgr.measure(fid, &s.text, px)).sum::<f32>();
            let mut x = match justify_h.as_str() {
                "center" => x0 - width / 2.0,
                "right" => x0 - width,
                _ => x0,
            };
            for span in line {
                let w = self.font_mgr.measure(fid, &span.text, px);
                if span.link {
                    if let Some((owner, (sx, sy))) = hits {
                        let (sx, sy) = (sx.max(1e-6), sy.max(1e-6));
                        let rect = IntRect::new((x / sx).round() as i32, ((y - lh + px as f32) / sy).round() as i32, (w / sx).round() as i32, (lh / sy).round() as i32);
                        self.link_hits.entry(owner).or_default().push((rect, span.text.clone()));
                    }
                }
                self.draw_glyphs(canvas, fid, px, &span.text, x, y, span.color, shadow);
                x += w;
            }
            y += lh;
        }
        canvas.pop_clip();
    }

    /// Line count of a text with the rich markup, wrapped to `wrap_w` (0 = no
    /// wrapping) — `GetTextLines` of a rich text label.
    pub fn rich_line_count(&mut self, fs: &mut FileSystem, font: &str, text: &str, wrap_w: f32) -> usize {
        let font = if font.is_empty() { "BlackFont" } else { font };
        let Some((fid, px)) = self.font(fs, font) else { return 1 };
        self.rich_lines(fid, px, text, Color::WHITE, wrap_w).len()
    }

    /// Lines of a rich text, laid out with the font at `px`.
    fn rich_lines(&mut self, fid: FontId, px: u32, text: &str, base: Color, wrap_w: f32) -> Vec<Vec<RichSpan>> {
        let parsed = parse_rich(text, base);
        rich_wrap(&parsed, wrap_w, &mut |s| self.font_mgr.measure(fid, s, px))
    }

    fn draw_text_line(&mut self, canvas: &mut Canvas, fs: &mut FileSystem, text: &str, rect: IntRect, color: Color, justify_h: &str, justify_v: &str, font: &str, px: f32) {
        self.draw_text_block(canvas, fs, font, text, rect, color, justify_h.to_string(), justify_v.to_string(), false, 0.0, None, px / 16.0);
    }

    fn draw_glyphs(&mut self, canvas: &mut Canvas, fid: FontId, px: u32, text: &str, x: f32, y: f32, color: Color, shadow: Option<Color>) {
        let mut pen = x;
        for ch in text.chars() {
            match self.font_mgr.glyph(fid, ch, px) {
                Some(g) => {
                    let (gx, gy) = (pen as i32, y as i32);
                    if let Some(s) = shadow {
                        canvas.draw_glyph(&g, gx + 1, gy + 1, s, color.a);
                    }
                    canvas.draw_glyph(&g, gx, gy, color, color.a);
                    pen += g.advance;
                }
                None => pen += px as f32 * 0.5,
            }
        }
    }

    // ---- hit testing / input ---------------------------------------------
    /// Top-most interactive frame containing a design-space point.
    pub fn hit_test(&self, x: i32, y: i32) -> Option<FrameId> {
        for &id in self.draw_order.iter().rev() {
            let Some(f) = self.frames.get(id as usize) else { continue };
            if f.parent.is_none() || f.input_transparent || !self.is_shown_chain(id) || f.rect.w <= 0 || f.rect.h <= 0 {
                continue;
            }
            if f.rect.contains(x, y) && (f.is_button() || f.is_edit_box() || f.kind == "Slider" || f.is_scroll_frame() || f.handler("OnMouseDown").is_some() || (f.kind == "RichText" && f.handler("OnClick").is_some())) {
                return Some(id);
            }
        }
        None
    }
}

/// `<Offset><AbsDimension x y/></Offset>` of an anchor.
fn offset_of(node: &XmlNode) -> (f32, f32) {
    for tag in ["Offset", "OffSet", "offset"] {
        if let Some(o) = node.first_child(tag) {
            if let Some(v) = o.child_xy("AbsDimension").or_else(|| o.child_xy("RelDimension")) {
                return v;
            }
            return (o.attr_f32("x", 0.0), o.attr_f32("y", 0.0));
        }
    }
    (0.0, 0.0)
}

/// Colour of a `<Color>` element or of the node's `<Color>` child.
fn color_of(node: &XmlNode) -> Option<Color> {
    if node.name == "Color" {
        return Some(Color::from_rgba8(node.attr_int("r", 255) as u8, node.attr_int("g", 255) as u8, node.attr_int("b", 255) as u8, node.attr_int("a", 255) as u8));
    }
    if let Some(c) = node.attr("color").or_else(|| node.attr("textcolor")) {
        return Some(parse_color_str(c));
    }
    node.color()
}

thread_local! {
    /// Temporary instantiate profiling accumulators.
    static SEC_INST: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    static SEC_BODY: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    static SEC_TEXLOOP: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    static SEC_NEW: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    static SEC_ATTRS: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    static SEC_LAY: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    /// `lang_ver` code of the UI language ("cn", "tw", "en", …); the game
    /// ships one element per language and creates the matching one.
    static UI_LANGUAGE: std::cell::RefCell<String> = const { std::cell::RefCell::new(String::new()) };
}

/// `FrameManager::set_language` stores it here for the element filters.
pub fn set_ui_language(code: &str) {
    UI_LANGUAGE.with(|l| *l.borrow_mut() = code.to_string());
}
/// Current `lang_ver` code.
pub fn ui_language() -> String {
    let l = UI_LANGUAGE.with(|l| l.borrow().clone());
    if l.is_empty() { "cn".into() } else { l }
}

/// Is a `<… lang_ver="cn">` element created for the current language?
/// `foreign` stands for every non-Chinese language.
fn lang_ok(node: &XmlNode) -> bool {
    match node.attr("lang_ver") {
        None | Some("") => true,
        Some(v) => {
            let lang = ui_language();
            let v = v.trim();
            v == lang || (v == "foreign" && lang != "cn")
        }
    }
}

/// Desktop host: elements whose `platform` list names only touch / Apple /
/// Windows-Phone platforms are not created ("pc|android" stays), and only
/// the element of the current language is.
/// Borrow-split view of the frame tables for one layout pass; the manager
/// hands its tables over so per-frame work needs no clones (boot used to
/// spend seconds in anchor/size clones alone).
struct LayoutCtx<'a> {
    frames: &'a mut [UiFrame],
    regions: &'a mut [Region],
    by_name: &'a HashMap<String, FrameId>,
    regions_by_name: &'a HashMap<String, RegionId>,
    design_w: u32,
    design_h: u32,
    /// memo of the suffix name resolutions (`BackpackFrameRoleFrame` →
    /// `RoleFrame`); the manager's own table, valid until `by_name` changes
    suffix_cache: std::cell::RefCell<&'a mut HashMap<String, Option<FrameId>>>,
}

impl<'a> LayoutCtx<'a> {
    fn relative_rect_scratch(&self, relative_to: &str, parent: Option<FrameId>, own: Option<FrameId>, scratch: &mut String) -> IntRect {
        let name = relative_to.trim();
        let default = IntRect::new(0, 0, self.design_w as i32, self.design_h as i32);
        if name.is_empty() || name == "$parent" {
            return match parent {
                Some(p) => self.frames.get(p as usize).map(|f| f.rect).unwrap_or(default),
                None => default,
            };
        }
        // `$parentName` — a sibling of the parent frame, e.g. one of its regions
        if let Some(rest) = name.strip_prefix("$parent") {
            let Some(p) = parent else { return default };
            // resolve against the parent's name (rare path; the common
            // `$parent` case is handled above without touching scratch)
            scratch.clear();
            scratch.push_str(self.frames[p as usize].name.as_str());
            scratch.push_str(rest);
            let resolved = scratch.clone();
            return self.relative_rect_scratch(resolved.as_str(), None, None, scratch);
        }
        if name == "$screen" || name == ROOT_NAME {
            return default;
        }
        if let Some(&id) = self.by_name.get(name) {
            return self.frames[id as usize].rect;
        }
        // suffix match, mirroring `FrameManager::find`: the scripts anchor to
        // full-path names (`BackpackFrameRoleFrame`) whose xml only registers
        // the leaf (`RoleFrame`)
        let cached = { self.suffix_cache.borrow().get(name).copied() };
        let resolved = match cached {
            Some(hit) => hit,
            None => {
                let hit = self.suffix_frame(name);
                self.suffix_cache.borrow_mut().insert(name.to_string(), hit);
                hit
            }
        };
        if let Some(id) = resolved {
            return self.frames[id as usize].rect;
        }
        // regions (`$parentChenDi` of a texture) can be the relative frame too
        if let Some(&id) = self.regions_by_name.get(name) {
            return self.regions[id as usize].rect;
        }
        if let Some(o) = own {
            if let Some(f) = self.frames.get(o as usize) {
                if f.name == name {
                    return f.rect;
                }
            }
        }
        default
    }

    /// The longest registered frame name that `name` ends with (full-path
    /// lookups against leaf-registered names, see `find`).
    fn suffix_frame(&self, name: &str) -> Option<FrameId> {
        self.by_name
            .iter()
            .filter(|(n, _)| !n.is_empty() && name.len() > n.len() && name.ends_with(n.as_str()))
            .max_by_key(|(n, _)| n.len())
            .map(|(_, id)| *id)
    }

    /// Absolute rect from anchors and size.
    fn compute_rect(&self, anchors: &[Anchor], size: &Size, parent: Option<FrameId>, own: Option<FrameId>) -> IntRect {
        let mut scratch = String::new();
        let mut left: Option<f32> = None;
        let mut right: Option<f32> = None;
        let mut top: Option<f32> = None;
        let mut bottom: Option<f32> = None;
        let mut cx: Option<f32> = None;
        let mut cy: Option<f32> = None;
        let mut pw = self.design_w as f32;
        let mut ph = self.design_h as f32;
        let n = anchors.len().max(1);
        for i in 0..n {
            let a = anchors.get(i).unwrap_or(&ROOT_ANCHOR);
            let rel = self.relative_rect_scratch(&a.relative_to, parent, own, &mut scratch);
            let (rw, rh) = (rel.w as f32, rel.h as f32);
            if i == 0 {
                pw = rw;
                ph = rh;
            }
            let (ox, oy) = FrameManager::anchor_offset(&a.relative_point, rw, rh);
            let (px, py) = (rel.x as f32 + ox + a.x, rel.y as f32 + oy + a.y);
            // `point="bottom"` means the bottom-centre of the object; a frame
            // without anchors sits at its parent's top-left
            let (hs, vs) = if a.point.is_empty() { (Some(Side::Left), Some(Side::Top)) } else { sides_raw(&a.point) };
            match hs.unwrap_or(Side::Center) {
                Side::Left => left = Some(px),
                Side::Right => right = Some(px),
                Side::Center => cx = Some(px),
                _ => cx = Some(px),
            }
            match vs.unwrap_or(Side::Center) {
                Side::Top => top = Some(py),
                Side::Bottom => bottom = Some(py),
                Side::Center => cy = Some(py),
                _ => cy = Some(py),
            }
        }
        let (sw, sh) = size.of((pw, ph));
        let w = match (left, right) {
            (Some(l), Some(r)) => (r - l).max(0.0),
            _ => sw.max(0.0),
        };
        let h = match (top, bottom) {
            (Some(t), Some(b)) => (b - t).max(0.0),
            _ => sh.max(0.0),
        };
        let x = left.or_else(|| right.map(|r| r - w)).or_else(|| cx.map(|c| c - w / 2.0)).unwrap_or(0.0);
        let y = top.or_else(|| bottom.map(|b| b - h)).or_else(|| cy.map(|c| c - h / 2.0)).unwrap_or(0.0);
        IntRect::new(x.round() as i32, y.round() as i32, w.round() as i32, h.round() as i32)
    }
}

fn platform_ok(node: &XmlNode) -> bool {
    let platform = match node.attr("platform") {
        None | Some("") => true,
        Some(p) => !p.split('|').all(|v| matches!(v.trim(), "ios" | "android" | "mac" | "wp")),
    };
    platform && lang_ok(node)
}

/// Collect elements named `name` under `container` elements (or directly
/// under the node when they are not nested), honouring `platform`.
fn collect_platform_children<'a>(node: &'a XmlNode, container: &str, name: &str, out: &mut Vec<&'a XmlNode>) {
    for c in &node.children {
        if c.name == container {
            for cc in &c.children {
                if cc.name == name && platform_ok(cc) {
                    out.push(cc);
                }
            }
        } else if c.name == name && platform_ok(c) {
            out.push(c);
        }
    }
}

fn collect_virtual(node: &XmlNode, out: &mut HashMap<String, XmlNode>) {
    if node.attr_bool("virtual", false) {
        if let Some(n) = node.attr("name") {
            out.entry(n.to_string()).or_insert_with(|| node.clone());
        }
    }
    for c in &node.children {
        collect_virtual(c, out);
    }
}

/// `color="A0000000`"` (AARRGGBB) or `"FF0000"` (RRGGBB).
pub fn parse_color_str(v: &str) -> Color {
    let hex = v.trim().trim_start_matches('#');
    let u = u32::from_str_radix(hex, 16).unwrap_or(0xFFFF_FFFF);
    match hex.len() {
        6 => Color::from_rgb255(((u >> 16) & 0xFF) as i32, ((u >> 8) & 0xFF) as i32, (u & 0xFF) as i32),
        8 => Color::from_rgba8(((u >> 16) & 0xFF) as u8, ((u >> 8) & 0xFF) as u8, (u & 0xFF) as u8, (u >> 24) as u8),
        3 => Color::from_rgba8(((u >> 8) & 0xF) as u8 * 17, ((u >> 4) & 0xF) as u8 * 17, (u & 0xF) as u8 * 17, 255),
        4 => Color::from_rgba8(((u >> 12) & 0xF) as u8 * 17, ((u >> 8) & 0xF) as u8 * 17, ((u >> 4) & 0xF) as u8 * 17, (u & 0xF) as u8 * 17),
        _ => Color::WHITE,
    }
}

// ---- Lua dispatch ---------------------------------------------------------
/// A handler call prepared for the VM (the engine is not borrowed while it runs).
#[derive(Clone, Debug)]
pub struct UiCall {
    pub frame: FrameId,
    pub handler: String,
    pub code: String,
    pub args: Vec<UiArg>,
}

/// Argument of a UI handler (plain data: the Lua value is created when run).
#[derive(Clone, Debug, PartialEq)]
pub enum UiArg {
    Nil,
    Int(i64),
    Num(f64),
    Str(String),
    Bool(bool),
}

fn args4(mut values: Vec<UiArg>) -> Vec<UiArg> {
    values.resize(4, UiArg::Nil);
    values
}

fn call_of(f: &UiFrame, handler: &str, args: Vec<UiArg>) -> Option<UiCall> {
    f.handler(handler).map(|code| UiCall { frame: f.id, handler: handler.to_string(), code: code.to_string(), args: args4(args) })
}

impl FrameManager {
    /// `OnLoad` of the given frames.
    pub fn load_calls(&self, ids: &[FrameId]) -> Vec<UiCall> {
        ids.iter().filter_map(|&id| self.frame(id).and_then(|f| call_of(f, "OnLoad", vec![]))).collect()
    }
    /// `OnEvent` of every shown frame registered for the event's name.
    pub fn event_calls(&self, ev: &GameEvent) -> Vec<UiCall> {
        // the original delivers registered events to hidden frames as well
        self.frames
            .iter()
            .filter(|f| f.registered.iter().any(|n| n.eq_ignore_ascii_case(&ev.name)))
            .filter_map(|f| call_of(f, "OnEvent", vec![UiArg::Str(ev.name.clone())]))
            .collect()
    }
    /// `OnShow` / `OnHide` of a frame.
    pub fn show_hide_calls(&self, id: FrameId) -> Vec<UiCall> {
        let Some(f) = self.frame(id) else { return Vec::new() };
        call_of(f, if f.shown { "OnShow" } else { "OnHide" }, vec![]).into_iter().collect()
    }
    /// `OnUpdate` of all frames whose interval elapsed. Only frames whose
    /// whole parent chain is shown tick (a hidden HUD must not run handlers).
    pub fn update_calls(&mut self, dt: f32) -> Vec<UiCall> {
        let mut calls = Vec::new();
        let ticking: Vec<FrameId> = self.frames.iter().filter(|f| f.update_time.is_some() && f.shown && self.is_shown_chain(f.id)).map(|f| f.id).collect();
        for id in ticking {
            let Some(f) = self.frame_mut(id) else { continue };
            let interval = f.update_time.unwrap_or(0.05);
            f.update_accum += dt;
            if f.update_accum >= interval {
                f.update_accum = 0.0;
                if let Some(c) = call_of(f, "OnUpdate", vec![UiArg::Num(interval.max(1e-3) as f64)]) {
                    calls.push(c);
                }
            }
        }
        calls
    }
    /// Mouse press / release at a design-space point; returns the frame hit.
    pub fn click_calls(&mut self, x: i32, y: i32) -> (Option<FrameId>, Vec<UiCall>) {
        let Some(id) = self.hit_test(x, y) else {
            self.cur_edit_box = None;
            return (None, Vec::new());
        };
        self.cur_edit_box = self.frame(id).filter(|f| f.is_edit_box()).map(|f| f.id);
        let mut calls = Vec::new();
        if let Some(f) = self.frame(id) {
            // the original passes the button name and the modifier keys
            // (`if arg1 ~= "LeftButton" then return end`,
            // `string.find(arg2, "S")` for shift)
            let button = vec![UiArg::Str("LeftButton".to_string()), UiArg::Str(String::new())];
            calls.extend(call_of(f, "OnMouseDown", button.clone()));
            calls.extend(call_of(f, "OnMouseUp", button.clone()));
            // buttons and rich text labels (their `OnClick`) react to a click;
            // a click on a rich text link passes its text as `arg1`
            let link = self.link_hits.get(&id).and_then(|v| v.iter().find(|(r, _)| r.contains(x, y)).map(|(_, s)| s.clone()));
            if (f.is_button() && f.enabled) || (f.kind == "RichText" && f.handler("OnClick").is_some()) {
                let mut args = button;
                if let Some(link) = link {
                    args[0] = UiArg::Str(link);
                }
                calls.extend(call_of(f, "OnClick", args));
            }
        }
        (Some(id), calls)
    }
    /// `button:OnMouseUp()` from a script (the original's `press_btn`): the
    /// release of a pushed, enabled button runs its `OnMouseUp` / `OnClick`.
    pub fn release_calls(&mut self, id: FrameId) -> Vec<UiCall> {
        let Some(f) = self.frame(id) else { return Vec::new() };
        if !f.pushed || !f.is_button() || !f.enabled {
            return Vec::new();
        }
        let button = vec![UiArg::Str("LeftButton".to_string()), UiArg::Str(String::new())];
        let mut calls = call_of(f, "OnMouseUp", button.clone()).into_iter().collect::<Vec<_>>();
        calls.extend(call_of(f, "OnClick", button));
        calls
    }
    /// Text typed into the current edit box.
    pub fn typed_calls(&mut self, text: &str) -> Vec<UiCall> {
        let Some(id) = self.cur_edit_box else { return Vec::new() };
        let changed = match self.frames.get_mut(id as usize) {
            Some(f) if f.max_chars <= 0 || (f.text.chars().count() as i32) < f.max_chars => {
                f.text.push_str(text);
                f.cursor = f.text.chars().count();
                true
            }
            _ => false,
        };
        if changed {
            if let Some(f) = self.frame(id) {
                return call_of(f, "OnTextChanged", vec![]).into_iter().collect();
            }
        }
        Vec::new()
    }
    /// Backspace in the current edit box.
    pub fn backspace_calls(&mut self) -> Vec<UiCall> {
        let Some(id) = self.cur_edit_box else { return Vec::new() };
        if let Some(f) = self.frames.get_mut(id as usize) {
            f.text.pop();
            f.cursor = f.text.chars().count();
        }
        self.frame(id).and_then(|f| call_of(f, "OnTextChanged", vec![])).into_iter().collect()
    }
    /// Enter in the current edit box (`OnEnterPressed` gets the text).
    pub fn enter_calls(&mut self) -> Vec<UiCall> {
        let Some(id) = self.cur_edit_box else { return Vec::new() };
        let text = self.frames.get_mut(id as usize).map(|f| {
            f.history.push(f.text.clone());
            f.text.clone()
        }).unwrap_or_default();
        self.frame(id).and_then(|f| call_of(f, "OnEnterPressed", vec![UiArg::Str(text)])).into_iter().collect()
    }
    /// Slider / scroll helpers used by input routing.
    pub fn set_scroll(&mut self, id: FrameId, x: Option<f32>, y: Option<f32>) -> bool {
        let Some(f) = self.frames.get_mut(id as usize) else { return false };
        if let Some(y) = y {
            f.scroll_y = y.clamp(-f.scroll_range_y.max(0.0), f.scroll_range_y.max(0.0));
        }
        if let Some(x) = x {
            f.scroll_x = x.clamp(-f.scroll_range_x.max(0.0), f.scroll_range_x.max(0.0));
        }
        self.layout_dirty = true;
        true
    }
}

/// Run prepared handler calls (`this` = the frame).
/// Time spent in UI handlers by (frame, handler): (calls, nanoseconds).
/// Only filled when `MW_PROFILE` is set (the report prints the hotest).
pub static HANDLER_PROFILE: std::sync::LazyLock<std::sync::Mutex<HashMap<(FrameId, String), (u64, u128)>>> = std::sync::LazyLock::new(|| std::sync::Mutex::new(HashMap::new()));

fn handler_profile_on() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("MW_PROFILE").is_some())
}

/// `MW_UITRACE=1` prints every dispatched UI handler (`frame handler: code`).
fn ui_trace_on() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("MW_UITRACE").is_some())
}

pub fn run_calls(vm: &mut ScriptVm, calls: Vec<UiCall>) -> usize {
    let n = calls.len();
    let profile = handler_profile_on();
    let trace = ui_trace_on();
    for c in calls {
        if trace {
            crate::ogre::app::trace(&format!("ui call #{} {}: {}", c.frame, c.handler, c.code.chars().take(80).collect::<String>()));
        }
        let started = profile.then(std::time::Instant::now);
        let mut args = Vec::with_capacity(c.args.len());
        for a in &c.args {
            let v = match a {
                UiArg::Nil => mlua::Value::Nil,
                UiArg::Int(i) => mlua::Value::Integer(*i),
                UiArg::Num(f) => mlua::Value::Number(*f),
                UiArg::Bool(b) => mlua::Value::Boolean(*b),
                UiArg::Str(s) => mlua::Value::String(match vm.lua.create_string(s.as_bytes()) {
                    Ok(s) => s,
                    Err(_) => return n,
                }),
            };
            args.push(v);
        }
        let _ = vm.call_handler(c.frame, &c.handler, &c.code, Some(handles::frame(c.frame)), args);
        if let (Some(t0), Ok(mut map)) = (started, HANDLER_PROFILE.lock()) {
            let e = map.entry((c.frame, c.handler.clone())).or_insert((0, 0));
            e.0 += 1;
            e.1 += t0.elapsed().as_nanos();
        }
    }
    n
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ui() -> FrameManager {
        FrameManager::new(1280, 720)
    }

    fn temp_fs(tag: &str) -> (FileSystem, std::path::PathBuf) {
        let dir = std::env::temp_dir().join(format!("mw-ui-{}-{}", tag, std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let _ = std::fs::create_dir_all(dir.join("ui"));
        (FileSystem::new(dir.clone(), dir.join("data")), dir)
    }

    #[test]
    fn handles_strata_colors_and_sides() {
        assert_eq!(handles::frame(7), handles::FRAME_BASE | 7);
        assert_eq!(handles::frame_of(handles::frame(7)), Some(7));
        assert_eq!(handles::region_of(handles::frame(7)), None);
        assert_eq!(handles::region_of(handles::region(3)), Some(3));
        assert_eq!(handles::frame_of(handles::region(3)), None);
        assert_eq!(strata_of("TOOLTIP"), 6);
        assert!(strata_of("BACKGROUND") < strata_of("FULLSCREEN"));
        assert_eq!(parse_color_str("FF0000"), Color::RED);
        assert!((parse_color_str("A0000000").a - 160.0 / 255.0).abs() < 1e-6);
        assert_eq!(parse_color_str("F00"), Color::RED);
        assert_eq!(parse_color_str("bogus"), Color::WHITE);
        assert_eq!(layer_level("HIGHLIGHT"), 3);
        assert_eq!(sides_raw("topleft"), (Some(Side::Left), Some(Side::Top)));
        assert_eq!(sides_raw("bottomright"), (Some(Side::Right), Some(Side::Bottom)));
        assert_eq!(sides_raw("center"), (Some(Side::Center), Some(Side::Center)));
        assert_eq!(sides_raw("left"), (Some(Side::Left), None), "`left` is left-centre");
        assert_eq!(sides_raw("bottom"), (None, Some(Side::Bottom)), "`bottom` is bottom-centre");
        assert_eq!(FrameManager::anchor_offset("bottomright", 10.0, 20.0), (10.0, 20.0));
        assert_eq!(FrameManager::anchor_offset("center", 10.0, 20.0), (5.0, 10.0));
        assert_eq!(offset_of(&XmlNode::parse_str("<Anchor point=\"left\"><Offset><AbsDimension x=\"3\" y=\"-1\"/></Offset></Anchor>").unwrap()), (3.0, -1.0));
        assert_eq!(offset_of(&XmlNode::parse_str("<Anchor point=\"left\"/>").unwrap()), (0.0, 0.0));
        let c = XmlNode::parse_str("<Color r=\"1\" g=\"2\" b=\"3\"/>").unwrap();
        assert_eq!(color_of(&c).unwrap().to_rgba8(), [1, 2, 3, 255]);
        assert_eq!(color_of(&XmlNode::parse_str("<FontString color=\"00FF00\"/>").unwrap()).unwrap(), Color::GREEN);
        assert!(color_of(&XmlNode::parse_str("<FontString/>").unwrap()).is_none());
        assert!(platform_ok(&XmlNode::parse_str("<Frame platform=\"pc|android\"/>").unwrap()));
        assert!(!platform_ok(&XmlNode::parse_str("<Frame platform=\"ios\"/>").unwrap()));
    }

    #[test]
    fn create_frames_and_layout() {
        let mut m = ui();
        let a = m.create_frame("Frame", "A", None, 200.0, 100.0, 10.0, 20.0);
        assert_eq!(m.find("A"), Some(a));
        let b = m.create_frame("Button", "B", Some(a), 50.0, 30.0, 5.0, 5.0);
        assert_eq!(m.frame(b).unwrap().parent, Some(a));
        let c = m.create_frame("Frame", "C", Some(9999), 10.0, 10.0, 0.0, 0.0);
        assert_eq!(m.frame(c).unwrap().parent, Some(0), "unknown parent falls back to the root");
        let ra = m.frame(a).unwrap().rect;
        let rb = m.frame(b).unwrap().rect;
        assert_eq!((ra.x, ra.y, ra.w, ra.h), (10, 20, 200, 100));
        assert_eq!((rb.x, rb.y, rb.w, rb.h), (15, 25, 50, 30));
        assert!(m.draw_order.iter().position(|i| *i == a) < m.draw_order.iter().position(|i| *i == b));
        m.frame_mut(b).unwrap().anchors = vec![Anchor { point: "center".into(), relative_point: "center".into(), ..Anchor::topleft() }];
        m.layout();
        let rb2 = m.frame(b).unwrap().rect;
        assert_eq!((rb2.x, rb2.y), (10 + 100 - 25, 20 + 50 - 15));
        assert_eq!(m.hit_test(110, 70), Some(b), "button hit at its centred position");
        assert!(m.hit_test(600, 600).is_none(), "plain frame is not interactive");
        assert!(m.hit_test(16, 26).is_none(), "A alone is not interactive");
        m.show(b, false);
        assert!(!m.is_shown_chain(b));
        assert!(m.hit_test(110, 70).is_none());
        m.show(a, false);
        assert!(!m.is_shown_chain(a));
        assert_eq!(m.remove_frame(a), true);
        assert!(m.find("A").is_none() && m.find("B").is_none());
        assert!(m.frame(a).unwrap().children.is_empty());
        assert!(!m.remove_frame(99));
        assert!(!m.remove_frame(0), "the root cannot be removed");
        // two anchors size the frame
        let d = m.create_frame("Frame", "D", None, 1.0, 1.0, 0.0, 0.0);
        m.frame_mut(d).unwrap().anchors = vec![
            Anchor { point: "topleft".into(), relative_point: "topleft".into(), x: 10.0, y: 20.0, ..Anchor::topleft() },
            Anchor { point: "bottomright".into(), relative_point: "bottomright".into(), x: -5.0, y: -6.0, ..Anchor::topleft() },
        ];
        m.layout();
        assert_eq!(m.frame(d).unwrap().rect, IntRect::new(10, 20, 1280 - 15, 720 - 26));
        // right/bottom only: position is derived from the size
        m.frame_mut(d).unwrap().anchors = vec![Anchor { point: "bottomright".into(), relative_point: "bottomright".into(), ..Anchor::topleft() }];
        m.layout();
        let rd = m.frame(d).unwrap().rect;
        assert_eq!((rd.x + rd.w, rd.y + rd.h), (1280, 720));
        assert!(m.create_frame("Frame", "", None, 1.0, 1.0, 0.0, 0.0) > 0);
    }

    #[test]
    fn text_events_and_regions() {
        let mut m = ui();
        let a = m.create_frame("Frame", "T", None, 200.0, 50.0, 0.0, 0.0);
        let r = m.create_region(a, "TText", RegionKind::FontString(FontString::default()));
        assert_eq!(m.find_region("TText"), Some(r));
        assert!(m.set_text(a, "hello"));
        assert_eq!(m.get_text(a).as_deref(), Some("hello"));
        assert_eq!(m.region_text(r).as_deref(), Some("hello"));
        assert_eq!(m.object_text(handles::frame(a)).as_deref(), Some("hello"));
        assert!(m.set_object_text(handles::region(r), "w"));
        assert_eq!(m.object_text(handles::region(r)).as_deref(), Some("w"));
        let mut fs = FontString::default();
        fs.text = "x".into();
        fs.color = Color::RED;
        let r2 = m.create_region(a, "T2", RegionKind::FontString(fs));
        assert_eq!(m.region_text(r2).as_deref(), Some("x"));
        assert!(m.set_text_color(a, Color::BLUE));
        assert_eq!(m.frame(a).unwrap().text_color, Color::BLUE);
        match &m.region(r2).unwrap().kind {
            RegionKind::FontString(f) => assert_eq!(f.color, Color::BLUE),
            _ => panic!(),
        }
        assert_eq!(m.create_region(a, "Tex", RegionKind::Texture(Texture::default())), 2);
        assert_eq!(m.object_text(handles::region(2)), None);
        assert!(m.set_object_text(handles::region(2), "y"), "texture region → owner text");
        assert_eq!(m.get_text(a).as_deref(), Some("y"));
        assert!(!m.set_object_text(12345, "z"));
        assert_eq!(m.create_region(999, "x", RegionKind::Texture(Texture::default())), u32::MAX);
        assert!(m.register_event(a, "GE_LOAD_PROGRESS"));
        assert!(m.register_event(a, "ge_load_progress"));
        assert_eq!(m.frame(a).unwrap().registered.len(), 1);
        assert!(m.unregister_event(a, "GE_LOAD_PROGRESS"));
        assert!(m.frame(a).unwrap().registered.is_empty());
        assert!(!m.register_event(50, "X"));
        assert!(m.set_update_time(a, 0.1));
        assert_eq!(m.frame(a).unwrap().update_time, Some(0.1));
        assert!(m.set_update_time(a, 0.0));
        assert!(m.frame(a).unwrap().update_time.is_none());
        assert!(m.set_handler(a, "OnClick", "print(1)"));
        assert_eq!(m.frame(a).unwrap().handler("OnClick"), Some("print(1)"));
        assert!(m.frame(a).unwrap().is_button(), "OnClick script makes it a button");
        assert_eq!(m.frame(0).unwrap().name, ROOT_NAME);
        assert!(m.named_frames().any(|n| n == "T"));
        assert_eq!((m.frame_count(), m.region_count()), (2, 3));
        assert_eq!(m.frames_of_kind("Frame"), [0, a]);
        m.set_screen(640, 360);
        assert!((m.screen_scale_x() - 0.5).abs() < 1e-6 && (m.screen_scale_y() - 0.5).abs() < 1e-6);
        let defs = DefManager::new();
        assert_eq!(m.resolve_text("$3201", &defs), "$3201", "no defs loaded → unchanged");
        assert_eq!(m.resolve_text("plain", &defs), "plain");
        assert_eq!(FrameManager::wrap_lines("ab cd ef", 0.0, &mut |_| 0.0), ["ab cd ef"]);
        assert_eq!(FrameManager::wrap_lines("abcdef", 3.0, &mut |s| s.len() as f32), ["abc", "def"]);
        assert_eq!(FrameManager::wrap_lines("a\nb", 0.0, &mut |_| 0.0), ["a", "b"]);
    }

    #[test]
    fn load_xml_templates_and_scripts() {
        let (mut fs, dir) = temp_fs("xml");
        std::fs::write(dir.join("ui/t.xml"), r#"<Ui><Script file="ui/t.lua"/><Font name="BlackFont12" type="ui/fonts/heiti.ttf" height="12"/>
            <Texture name="TplBkg" virtual="true" file="ui/white.png" color="FF0000"/>
            <Frame name="TplFrame" virtual="true"><Scripts><OnShow>tplShown = 1</OnShow></Scripts><Frames><Frame name="$parentInner"/></Frames></Frame>
            <Frame name="A" inherits="TplFrame" hidden="false" platform="pc">
                <Size><AbsDimension x="100" y="50"/></Size>
                <Anchors><Anchor point="center" relativePoint="center" relativeTo="$parent"><Offset><AbsDimension x="0" y="0"/></Offset></Anchor></Anchors>
                <Scripts><Script file="ui/inner.lua"/><OnLoad>loaded = 1</OnLoad><OnEvent>handled()</OnEvent></Scripts>
                <Layers><Layer level="BACKGROUND"><Texture name="$parentBkg" inherits="TplBkg" file="ui/blue.png"/><FontString name="$parentText" text="$3201" fonttype="BlackFont12" justifyH="center"/></Layer></Layers>
                <Frames><Button name="A_Btn" text="Go" platform="android"><Size><AbsDimension x="40" y="20"/></Size><Scripts><OnClick>clicked = 1</OnClick></Scripts></Button>
                <Button name="A_Btn2" text="Go2" platform="pc|ios"/></Frames>
            </Frame></Ui>"#).unwrap();
        let mut m = ui();
        let load = m.load_xml(&mut fs, "ui/t.xml").unwrap();
        m.layout(); // rects are laid out by the caller now (once per toc)
        let a = m.find("A").unwrap();
        let inner = m.find("AInner").unwrap();
        let btn2 = m.find("A_Btn2").unwrap();
        assert_eq!(load.scripts, ["ui/t.lua", "ui/inner.lua"]);
        assert_eq!(load.frames, [a, inner, btn2], "android-only button skipped on pc");
        assert!(m.find("A_Btn").is_none());
        assert!(m.frame(a).unwrap().shown);
        assert!(m.fonts.contains_key("BlackFont12"));
        assert_eq!(m.frame(a).unwrap().rect, IntRect::new(590, 335, 100, 50), "centred 100x50 in 1280x720");
        assert_eq!(m.frame(inner).unwrap().parent, Some(a));
        assert_eq!(m.frame(a).unwrap().handler("OnShow"), Some("tplShown = 1"), "script inherited from the template");
        let bkg = m.find_region("ABkg").unwrap();
        let text = m.find_region("AText").unwrap();
        match &m.region(bkg).unwrap().kind {
            RegionKind::Texture(t) => {
                assert_eq!(t.file, "ui/blue.png", "own file overrides the template");
                assert_eq!(t.color, Color::RED, "colour inherited from the template");
            }
            _ => panic!(),
        }
        assert_eq!(m.region(text).unwrap().layer, 0);
        assert_eq!(m.frame(btn2).unwrap().text, "Go2");
        assert_eq!(m.frame(a).unwrap().handler("OnLoad"), Some("loaded = 1"));
        let btn = m.create_frame("Button", "B", Some(a), 10.0, 10.0, 0.0, 0.0);
        assert_eq!(m.frame(btn).unwrap().strata, m.frame(a).unwrap().strata);
        m.frame_mut(a).unwrap().shown = false;
        m.layout();
        assert!(!m.is_shown_chain(btn));
        let mut vm = ScriptVm::new().unwrap();
        let load_calls = m.load_calls(&[a, inner, btn2]);
        assert_eq!(load_calls.len(), 1);
        assert_eq!(run_calls(&mut vm, load_calls), 1);
        let loaded: i64 = vm.eval("return loaded").unwrap();
        assert_eq!(loaded, 1);
        m.register_event(a, "GE_LOAD_PROGRESS");
        m.frame_mut(a).unwrap().shown = true;
        let ev = GameEvent::new(19, vec![("loadprogress".into(), crate::game::event::EventValue::Table(vec![("progress".into(), crate::game::event::EventValue::Int(40))]))]);
        assert_eq!(ev.name, "GE_LOAD_PROGRESS");
        assert_eq!(run_calls(&mut vm, m.event_calls(&ev)), 1);
        m.show(a, false);
        // like the original client, registered events reach hidden frames too
        assert_eq!(run_calls(&mut vm, m.event_calls(&ev)), 1, "hidden frames still get events");
        m.frame_mut(a).unwrap().shown = true;
        m.frame_mut(a).unwrap().scripts.insert("OnLoad".into(), "x = = 1".into());
        run_calls(&mut vm, m.load_calls(&[a]));
        assert!(vm.last_error.contains("syntax"), "{}", vm.last_error);
        assert!(m.load_xml(&mut fs, "ui/none.xml").is_err());
        std::fs::write(dir.join("ui/bad.xml"), "<Nope/>").unwrap();
        assert!(m.load_xml(&mut fs, "ui/bad.xml").is_err());
        std::fs::write(dir.join("ui/bad2.xml"), "<Ui><Frame><Size><AbsDimension x='10'></Size></Frame></Ui>").unwrap();
        assert!(m.load_xml(&mut fs, "ui/bad2.xml").is_err(), "malformed xml");
        let _ = std::fs::remove_dir_all(&dir);
    }

    /// Layout dialect the original layouts rely on (each broke a screen of
    /// the game before): size attributes on the element, the XML `id` as the
    /// client id, containers without anchors, nine-slice textures.
    #[test]
    fn original_layout_dialect() {
        let (mut fs, dir) = temp_fs("dialect");
        std::fs::write(dir.join("ui/d.xml"), r#"<Ui>
            <Font name="BlackFont12" type="ui/fonts/heiti.ttf" height="12"/>
            <Texture name="Nine" virtual="true" file="ui/white.png" DrawType="ninesquare">
                <NineSquare>
                    <Topleft offsetX="0" offsetY="0" w="10" h="10"/>
                    <Top offsetX="10" offsetY="0" w="10" h="10"/>
                    <Topright offsetX="20" offsetY="0" w="10" h="10"/>
                    <Left offsetX="0" offsetY="10" w="10" h="10"/>
                    <Center offsetX="10" offsetY="10" w="10" h="10"/>
                    <Right offsetX="20" offsetY="10" w="10" h="10"/>
                    <Bottomleft offsetX="0" offsetY="20" w="10" h="10"/>
                    <Bottom offsetX="10" offsetY="20" w="10" h="10"/>
                    <Bottomright offsetX="20" offsetY="20" w="10" h="10"/>
                </NineSquare>
            </Texture>
            <Texture name="Band" virtual="true" file="ui/white.png" DrawType="height">
                <Height><top offsetX="0" offsetY="0" w="30" h="10"/><Center offsetX="0" offsetY="10" w="30" h="10"/><Bottom offsetX="0" offsetY="20" w="30" h="10"/></Height>
            </Texture>
            <Frame name="Hud" hidden="true">
                <Frames>
                    <Frame name="HudTips1" id="1"/>
                    <Frame name="HudTips3" id="3"/>
                    <Frame name="HudPanel" abs_x="560" abs_y="466"/>
                </Frames>
                <Layers>
                    <Layer level="BACKGROUND">
                        <Texture name="$parentBigPic" file="ui/white.png" abs_x="560" abs_y="466"/>
                        <Texture name="$parentNine" inherits="Nine"/>
                        <Texture name="$parentBand" inherits="Band"/>
                    </Layer>
                </Layers>
            </Frame>
        </Ui>"#).unwrap();
        let mut m = ui();
        m.load_xml(&mut fs, "ui/d.xml").unwrap();
        m.layout();
        let hud = m.find("Hud").unwrap();
        // no anchors and no size: the container fills its parent
        assert_eq!(m.frame(hud).unwrap().rect, IntRect::new(0, 0, 1280, 720));
        // the XML `id` is the client id the scripts read back
        assert_eq!(m.frame(m.find("HudTips1").unwrap()).unwrap().client_id, 1);
        assert_eq!(m.frame(m.find("HudTips3").unwrap()).unwrap().client_id, 3);
        assert_eq!(m.frame(m.find("HudTips1").unwrap()).unwrap().xml_id, 1);
        // size attributes on the element itself
        assert_eq!(m.frame(m.find("HudPanel").unwrap()).unwrap().rect, IntRect::new(0, 0, 560, 466));
        let big = m.find_region("HudBigPic").unwrap();
        assert_eq!(m.region(big).unwrap().rect, IntRect::new(0, 0, 560, 466));
        let nine = m.find_region("HudNine").unwrap();
        match &m.region(nine).unwrap().kind {
            RegionKind::Texture(t) => {
                assert_eq!(t.draw_type, "ninesquare");
                assert_eq!(t.slices.len(), 9, "the 3 x 3 grid is parsed once");
                assert!(t.slices.iter().any(|s| s.name == "Topleft" && s.w == 10.0 && s.h == 10.0));
            }
            _ => panic!("texture"),
        }
        let band = m.find_region("HudBand").unwrap();
        match &m.region(band).unwrap().kind {
            RegionKind::Texture(t) => assert_eq!(t.slices.len(), 3),
            _ => panic!("texture"),
        }
        // the child of the container is positioned against the full parent
        let tips = m.frame(m.find("HudTips3").unwrap()).unwrap();
        assert_eq!(tips.parent, Some(hud));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn handler_calls_click_and_typing() {
        let mut m = ui();
        let b = m.create_frame("Button", "B", None, 40.0, 20.0, 100.0, 100.0);
        m.set_handler(b, "OnClick", "hits = (hits or 0) + 1");
        m.set_handler(b, "OnMouseDown", "downs = (downs or 0) + 1");
        m.set_handler(b, "OnShow", "shows = (shows or 0) + 1");
        m.set_handler(b, "OnHide", "hides = (hides or 0) + 1");
        m.set_handler(b, "OnTextChanged", "changed = (changed or 0) + 1");
        m.set_update_time(b, 0.5);
        let mut vm = ScriptVm::new().unwrap();
        assert!(m.update_calls(0.3).is_empty());
        assert!(m.update_calls(0.3).is_empty(), "no OnUpdate handler");
        m.set_handler(b, "OnUpdate", "ups = (ups or 0) + arg1");
        let calls = m.update_calls(0.6);
        assert_eq!(calls.len(), 1);
        assert_eq!(run_calls(&mut vm, calls), 1);
        let ups: f64 = vm.eval("return ups").unwrap();
        assert_eq!(ups, 0.5);
        assert!(m.load_calls(&[b, 999]).is_empty());
        let (hit, calls) = m.click_calls(110, 110);
        assert_eq!(hit, Some(b));
        assert_eq!(calls.len(), 2, "OnMouseDown and OnClick (no OnMouseUp handler)");
        run_calls(&mut vm, calls);
        let hits: i64 = vm.eval("return hits").unwrap();
        let downs: i64 = vm.eval("return downs").unwrap();
        assert_eq!((hits, downs), (1, 1));
        assert!(m.cur_edit_box.is_none(), "buttons do not take the text cursor");
        let (none, calls3) = m.click_calls(500, 500);
        assert!(none.is_none() && calls3.is_empty());
        m.frame_mut(b).unwrap().enabled = false;
        let (_, calls4) = m.click_calls(110, 110);
        run_calls(&mut vm, calls4);
        let hits3: i64 = vm.eval("return hits").unwrap();
        assert_eq!(hits3, 1, "disabled buttons do not fire OnClick");
        m.frame_mut(b).unwrap().enabled = true;
        m.show(b, false);
        run_calls(&mut vm, m.show_hide_calls(b));
        let hides: i64 = vm.eval("return hides").unwrap();
        assert_eq!(hides, 1);
        m.show(b, true);
        run_calls(&mut vm, m.show_hide_calls(b));
        let shows: i64 = vm.eval("return shows").unwrap();
        assert_eq!(shows, 1);
        // edit box
        let e = m.create_frame("EditBox", "E", None, 200.0, 30.0, 0.0, 0.0);
        m.frame_mut(e).unwrap().max_chars = 3;
        m.set_handler(e, "OnTextChanged", "changed = (changed or 0) + 1");
        let (hit, _) = m.click_calls(10, 10);
        assert_eq!(hit, Some(e));
        assert_eq!(m.cur_edit_box, Some(e));
        run_calls(&mut vm, m.typed_calls("ab"));
        run_calls(&mut vm, m.typed_calls("c"));
        run_calls(&mut vm, m.typed_calls("d"));
        assert_eq!(m.get_text(e).as_deref(), Some("abc"), "max chars honoured");
        let changed: i64 = vm.eval("return changed").unwrap();
        assert_eq!(changed, 2);
        run_calls(&mut vm, m.backspace_calls());
        assert_eq!(m.get_text(e).as_deref(), Some("ab"));
        run_calls(&mut vm, m.enter_calls());
        assert_eq!(m.frame(e).unwrap().history, ["ab"]);
        m.cur_edit_box = None;
        assert!(m.typed_calls("x").is_empty() && m.enter_calls().is_empty() && m.backspace_calls().is_empty());
        m.cur_edit_box = Some(e);
        assert!(m.remove_frame(e));
        assert!(m.cur_edit_box.is_none());
        assert!(m.show_hide_calls(999).is_empty());
        let sc = m.create_frame("ScrollFrame", "S", None, 100.0, 100.0, 0.0, 0.0);
        m.frame_mut(sc).unwrap().scroll_range_y = 50.0;
        assert!(m.set_scroll(sc, None, Some(80.0)));
        assert_eq!(m.frame(sc).unwrap().scroll_y, 50.0);
        assert!(m.set_scroll(sc, Some(-10.0), None) && !m.set_scroll(999, None, None));
        vm.clear_handlers(b);
    }

    fn rgb(hex: u32) -> Color {
        Color { r: ((hex >> 16) & 0xFF) as f32 / 255.0, g: ((hex >> 8) & 0xFF) as f32 / 255.0, b: (hex & 0xFF) as f32 / 255.0, a: 1.0 }
    }

    #[test]
    fn rich_text_markup() {
        let base = Color::WHITE;
        let flat = |text: &str| parse_rich(text, base).into_iter().map(|l| l.into_iter().map(|s| (s.text, s.color, s.link)).collect::<Vec<_>>()).collect::<Vec<_>>();
        assert_eq!(flat("plain"), vec![vec![("plain".into(), base, false)]]);
        assert_eq!(flat("#cf15200x#ny"), vec![vec![("x".into(), rgb(0xf15200), false)], vec![("y".into(), rgb(0xf15200), false)]], "a colour lasts over line breaks");
        assert_eq!(flat("#cf15200x#r y"), vec![vec![("x".into(), rgb(0xf15200), false), (" y".into(), base, false)]], "`#r` returns to the base colour");
        assert_eq!(flat("#L#Ylink#n#A017tail##!#Tt"), vec![vec![("link".into(), rgb(0xFFFF00), true)], vec![("tail#!t".into(), rgb(0xFFFF00), false)]], "link run ends at the break, icon code and unknown code are dropped");
        assert_eq!(flat("#Rr#Gg#Bb"), vec![vec![("r".into(), Color::RED, false), ("g".into(), Color::GREEN, false), ("b".into(), rgb(0x0000FF), false)]]);
        assert_eq!(flat("a#czz"), vec![vec![("azz".into(), base, false)]], "a colour code without hex digits is dropped");
        let dark = Color { r: 0.5, g: 0.5, b: 0.5, a: 0.25 };
        assert_eq!(parse_rich("#Rr", dark)[0][0].color.a, 0.25, "named colours keep the base alpha");
        // wrapping by measure: "abcdef" at 3 chars per line
        let spans = parse_rich("abcdef", base);
        let wrapped = rich_wrap(&spans, 3.0, &mut |s| s.chars().count() as f32);
        let texts: Vec<String> = wrapped.iter().map(|l| l.iter().map(|s| s.text.as_str()).collect()).collect();
        assert_eq!(texts, ["abc", "def"]);
    }

    #[test]
    fn rich_anchors_atlas_and_sibling_order() {
        let (mut fs, dir) = temp_fs("rich-anchor");
        std::fs::write(
            dir.join("ui/t.xml"),
            r#"<Ui>
            <Frame name="Panel" parent="UIClient" frameStrata="HIGH" framelevel="5000">
                <Size><AbsDimension x="200" y="100"/></Size>
            </Frame>
            <Frame name="Login" parent="UIClient">
                <Size><AbsDimension x="400" y="300"/></Size>
                <Layers><Layer level="background">
                    <Texture name="LoginChenDi" file="ui/sheet.xml" uvname="panel.png">
                        <Size><AbsDimension x="100" y="80"/></Size>
                        <Anchors><Anchor point="center" relativePoint="center" relativeTo="$parent"/></Anchors>
                    </Texture>
                </Layer></Layers>
                <Frames>
                    <Button name="LoginBtn"><Size><AbsDimension x="40" y="20"/></Size>
                        <Anchors><Anchor point="bottom" relativePoint="bottom" relativeTo="$parentChenDi"><Offset><AbsDimension x="0" y="-4"/></Offset></Anchor></Anchors>
                        <Scripts><OnClick>btn()</OnClick></Scripts>
                    </Button>
                    <RichText name="LoginDesc" fonttype="BlackFont18" autoextend="true" text="read#nmore">
                        <Size><AbsDimension x="120" y="40"/></Size>
                        <Scripts><OnClick>clicked()</OnClick></Scripts>
                    </RichText>
                </Frames>
            </Frame>
        </Ui>"#,
        )
        .unwrap();
        std::fs::write(dir.join("ui/sheet.xml"), r#"<TextureAtlas imagePath="sheet.png" width="64" height="64"><sprite n="panel" x="1" y="2" w="30" h="40"/></TextureAtlas>"#).unwrap();
        let mut m = ui();
        m.load_xml(&mut fs, "ui/t.xml").unwrap();
        m.layout();
        // HIGH strata draw above the default one whatever the creation order
        let pos = |m: &FrameManager, name: &str| m.draw_order.iter().position(|i| m.frame(*i).is_some_and(|f| f.name == name)).unwrap();
        assert!(pos(&m, "Login") < pos(&m, "Panel"));
        // `point="bottom"` is the bottom-centre; `$parentChenDi` names the region
        let chendi = m.find_region("LoginChenDi").unwrap();
        assert_eq!(m.region(chendi).unwrap().rect, IntRect::new(150, 110, 100, 80));
        let btn = m.find("LoginBtn").unwrap();
        // bottom-centre of the texture (200, 190), 4 pixels up
        assert_eq!(m.frame(btn).unwrap().rect, IntRect::new(180, 166, 40, 20));
        // the atlas sprite is found with the file extension the scripts use
        let t = Texture { file: "ui/sheet.xml".into(), uvname: "Panel.PNG".into(), ..Default::default() };
        assert_eq!(m.resolve_texture(&mut fs, &t).unwrap(), ("ui/sheet.png".to_string(), Some((1.0, 2.0, 30.0, 40.0))));
        // a rich text label renders through an implicit font string filling it
        let desc = m.find("LoginDesc").unwrap();
        let rid = m.frame(desc).unwrap().regions[0];
        assert_eq!(m.frame(m.find("Login").unwrap()).unwrap().rect, IntRect::new(0, 0, 400, 300), "no anchors: top-left of the parent");
        let region = m.region(rid).unwrap().clone();
        assert!(matches!(region.kind, RegionKind::FontString(ref f) if f.text == "read#nmore" && f.wrap));
        assert_eq!(region.rect, IntRect::new(0, 0, 120, 40));
        m.set_text(desc, "read#nmore#Llink#n");
        assert_eq!(m.get_text(desc).as_deref(), Some("read#nmore#Llink#n"));
        // a click on the label fires its OnClick
        let calls = m.click_calls(10, 10).1;
        assert!(calls.iter().any(|c| c.handler == "OnClick"));
        // a click on the button fires OnClick once
        let calls = m.click_calls(190, 180).1;
        assert_eq!(calls.iter().filter(|c| c.handler == "OnClick").count(), 1);
    }

    #[test]
    fn atlas_fonts_and_drawing() {
        let (mut fs, dir) = temp_fs("atlas");
        std::fs::create_dir_all(dir.join("ui/tex")).unwrap();
        std::fs::create_dir_all(dir.join("ui/fonts")).unwrap();
        std::fs::write(dir.join("ui/tex/a.xml"), r#"<TextureAtlas imagePath="sheet.png" width="128" height="64"><sprite n="btn.png" x="0" y="0" w="32" h="16"/><sprite n="dot" x="32" y="16" w="4" h="4"/></TextureAtlas>"#).unwrap();
        std::fs::write(dir.join("ui/tex/sheet.png"), Image::new(128, 64, [255, 0, 0, 255]).to_png().unwrap()).unwrap();
        let font_src = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets/ui/fonts/heiti.ttf");
        std::fs::copy(&font_src, dir.join("ui/fonts/heiti.ttf")).unwrap();
        let mut m = ui();
        let mut t = Texture { file: "ui/tex/a.xml".into(), uvname: "btn.png".into(), ..Default::default() };
        let (image, sub) = m.resolve_texture(&mut fs, &t).unwrap();
        assert_eq!(image, "ui/tex/sheet.png");
        assert_eq!(sub, Some((0.0, 0.0, 32.0, 16.0)));
        t.uvname = "dot".into();
        assert_eq!(m.resolve_texture(&mut fs, &t).unwrap().1, Some((32.0, 16.0, 4.0, 4.0)));
        t.uvname = "missing".into();
        assert!(m.resolve_texture(&mut fs, &t).is_none());
        assert!(m.atlases.contains_key("ui/tex/a.xml"));
        assert!(m.resolve_texture(&mut fs, &t).is_none());
        let plain = Texture { file: "items/icon1.png".into(), sub: Some((1.0, 2.0, 3.0, 4.0)), ..Default::default() };
        assert_eq!(m.resolve_texture(&mut fs, &plain), Some(("items/icon1.png".into(), Some((1.0, 2.0, 3.0, 4.0)))));
        assert!(m.resolve_texture(&mut fs, &Texture::default()).is_none());
        let (fid, px) = m.font(&mut fs, "BlackFont").unwrap();
        assert_eq!(px, 16);
        assert!(m.font_mgr.measure(fid, "abc", px) > 0.0);
        let again = m.font(&mut fs, "BlackFont").unwrap();
        assert_eq!((fid, px), again, "cached");
        let (fid2, px2) = m.font(&mut fs, "NoSuch").unwrap();
        assert_eq!((fid2, px2), (fid, px), "unknown fonttype falls back to BlackFont");
        // draw a frame with an atlas texture and text, then check pixels
        fn pix(c: &Canvas, x: usize, y: usize) -> [u8; 3] {
            let i = (y * c.width as usize + x) * 4;
            [c.rgba8()[i], c.rgba8()[i + 1], c.rgba8()[i + 2]]
        }
        let f = m.create_frame("Frame", "F", None, 200.0, 100.0, 0.0, 0.0);
        t.uvname = "btn.png".into();
        let r = m.create_region(f, "FTex", RegionKind::Texture(t.clone()));
        m.region_mut(r).unwrap().anchors = vec![Anchor::topleft()];
        m.region_mut(r).unwrap().size = Size::fixed(64.0, 32.0);
        let mut fsn = FontString::default();
        fsn.text = "Hi".into();
        fsn.color = Color::BLACK;
        let tr = m.create_region(f, "FText", RegionKind::FontString(fsn));
        m.region_mut(tr).unwrap().size = Size::fixed(100.0, 30.0);
        m.region_mut(tr).unwrap().anchors = vec![Anchor { x: 5.0, y: 40.0, ..Anchor::topleft() }];
        m.region_mut(tr).unwrap().layer = 1;
        let defs = DefManager::new();
        let mut canvas = Canvas::new(200, 100);
        let mut textures = TextureCache::new(0);
        m.draw(&mut canvas, &mut textures, &mut fs, &defs);
        assert!(m.stats.draw_calls >= 2);
        assert_eq!(pix(&canvas, 10, 10), [255, 0, 0], "atlas sprite drawn");
        assert_eq!(pix(&canvas, 150, 80), [0, 0, 0], "untouched area stays clear");
        let mut dark = 0;
        for x in 5usize..60 {
            for y in 40usize..70 {
                let p = pix(&canvas, x, y);
                if p[0] < 128 {
                    dark += 1;
                }
            }
        }
        assert!(dark > 20, "text glyphs rendered: {}", dark);
        assert!(m.stats.visible >= 1);
        // missing texture → magenta placeholder, recorded
        let mtex = Texture { file: "ui/missing.png".into(), ..Default::default() };
        let mr = m.create_region(f, "FMissing", RegionKind::Texture(mtex));
        m.region_mut(mr).unwrap().size = Size::fixed(10.0, 10.0);
        m.region_mut(mr).unwrap().anchors = vec![Anchor { x: 150.0, y: 10.0, ..Anchor::topleft() }];
        let mut canvas2 = Canvas::new(200, 100);
        let mut textures2 = TextureCache::new(0);
        m.draw(&mut canvas2, &mut textures2, &mut fs, &defs);
        assert!(m.stats.missing_textures.contains(&"ui/missing.png".to_string()));
        // nine-slice
        let mut nine = Texture { file: "ui/tex/a.xml".into(), uvname: "btn.png".into(), draw_type: "center".into(), ..Default::default() };
        nine.slices = vec![Slice { name: "Left".into(), offset_x: 0.0, offset_y: 0.0, w: 8.0, h: 16.0 }, Slice { name: "Right".into(), offset_x: 24.0, offset_y: 0.0, w: 8.0, h: 16.0 }];
        let nr = m.create_region(f, "FNine", RegionKind::Texture(nine));
        m.region_mut(nr).unwrap().size = Size::fixed(100.0, 30.0);
        let mut canvas3 = Canvas::new(200, 100);
        let mut textures3 = TextureCache::new(0);
        m.draw(&mut canvas3, &mut textures3, &mut fs, &defs);
        assert_eq!(pix(&canvas3, 2, 2), [255, 0, 0]);
        assert_eq!(pix(&canvas3, 97, 2), [255, 0, 0], "right slice keeps its place");
        assert!(m.frame(f).unwrap().regions.len() >= 4);
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn atlas_tier_fallback_uv_types_and_animation() {
        let (mut fs, dir) = temp_fs("tiers");
        for tier in ["texture2", "texture0"] {
            std::fs::create_dir_all(dir.join("ui/mobile").join(tier)).unwrap();
        }
        // the theme atlas keeps only that theme's overrides; the common skin
        // (`texture0`) has the rest of the sprites
        std::fs::write(dir.join("ui/mobile/texture2/icons.xml"), r#"<TextureAtlas imagePath="icons.png" width="8" height="8"><sprite n="theme" x="0" y="0" w="4" h="4"/></TextureAtlas>"#).unwrap();
        std::fs::write(dir.join("ui/mobile/texture2/icons.png"), Image::new(8, 8, [0, 255, 0, 255]).to_png().unwrap()).unwrap();
        std::fs::write(dir.join("ui/mobile/texture0/icons.xml"), r#"<TextureAtlas imagePath="icons.png" width="8" height="8"><sprite n="theme" x="0" y="0" w="4" h="4"/><sprite n="common" x="4" y="0" w="4" h="4"/></TextureAtlas>"#).unwrap();
        std::fs::write(dir.join("ui/mobile/texture0/icons.png"), Image::new(8, 8, [255, 0, 0, 255]).to_png().unwrap()).unwrap();
        let mut m = ui();
        let (xml, image, _) = m.atlas_sprite(&mut fs, "ui/mobile/texture2/icons.xml", "theme").unwrap();
        assert_eq!((xml.as_str(), image.as_str()), ("ui/mobile/texture2/icons.xml", "ui/mobile/texture2/icons.png"), "the theme's own sprite wins");
        let (xml, image, sub) = m.atlas_sprite(&mut fs, "ui/mobile/texture2/icons.xml", "common.png").unwrap();
        assert_eq!((xml.as_str(), image.as_str()), ("ui/mobile/texture0/icons.xml", "ui/mobile/texture0/icons.png"), "a sprite the theme lacks comes from the common skin");
        assert_eq!(sub, (4.0, 0.0, 4.0, 4.0));
        assert!(m.atlas_sprite(&mut fs, "ui/mobile/texture2/icons.xml", "nowhere").is_none());
        let hit = m.resolve_texture(&mut fs, &Texture { file: "ui/mobile/texture2/icons.xml".into(), uvname: "common".into(), ..Default::default() }).unwrap();
        assert_eq!(hit, ("ui/mobile/texture0/icons.png".to_string(), Some((4.0, 0.0, 4.0, 4.0))));
        // an atlas without a sprite name is blank, not the whole sheet
        let blank = Texture { file: "ui/mobile/texture2/icons.xml".into(), ..Default::default() };
        assert!(m.resolve_texture(&mut fs, &blank).is_none());
        let explicit = Texture { file: "ui/mobile/texture2/icons.xml".into(), sub: Some((0.0, 0.0, 4.0, 4.0)), ..Default::default() };
        assert_eq!(m.resolve_texture(&mut fs, &explicit).unwrap().1, Some((0.0, 0.0, 4.0, 4.0)), "explicit texels still draw");
        // UV types (attribute names and the `setUvType` numbers)
        assert_eq!(UvType::parse("mirroeu"), Some(UvType::MirrorU));
        assert_eq!(UvType::parse("MIRROEV"), Some(UvType::MirrorV));
        assert_eq!(UvType::parse("turn90"), Some(UvType::Turn90));
        assert_eq!(UvType::parse("turn-180"), Some(UvType::Turn180));
        assert_eq!(UvType::parse("turn270"), Some(UvType::Turn270));
        assert_eq!(UvType::parse("4"), Some(UvType::MirrorU));
        assert_eq!(UvType::parse("5"), Some(UvType::MirrorV));
        assert_eq!(UvType::parse("2"), Some(UvType::Turn180));
        assert_eq!(UvType::parse("bogus"), None);
        // `<UVAnimation texrows texcols>`, `UVType` and `alphamode` on the element
        let node = XmlNode::parse_str(r#"<Texture name="x" file="ui/mobile/effect/a.png" UVType="mirroeu" alphamode="add"><UVAnimation texrows="2" texcols="4"/></Texture>"#).unwrap();
        let t = FrameManager::parse_texture(&node);
        assert_eq!(t.anim, Some((2, 4)));
        assert_eq!(t.uv_type, UvType::MirrorU);
        assert!(t.additive);
        // the frame grid is row-major over the sprite; nothing runs before
        // `SetUVAnimation`
        let sheet = IntRect::new(8, 8, 40, 16);
        let tex = Texture { anim: Some((2, 4)), ..Default::default() };
        let f = m.create_frame("Frame", "F", None, 100.0, 100.0, 0.0, 0.0);
        let r = m.create_region(f, "FAnim", RegionKind::Texture(tex.clone()));
        assert_eq!(m.uv_frame(r, &tex, sheet), IntRect::new(8, 8, 10, 8));
        m.set_uv_animation(r, 60, true);
        std::thread::sleep(std::time::Duration::from_millis(150));
        let now = m.uv_frame(r, &tex, sheet);
        assert!(now != IntRect::new(8, 8, 10, 8), "the running animation left its first frame: {now:?}");
        assert!(now.w == 10 && now.h == 8, "frames keep the grid cell size: {now:?}");
        m.stop_uv_animation(r);
        assert_eq!(m.uv_frame(r, &tex, sheet), IntRect::new(8, 8, 10, 8));
        // transforms on a 2x2 image: R G / B W
        let mut img = Image::new(2, 2, [0, 0, 0, 0]);
        img.set_pixel(0, 0, [255, 0, 0, 255]);
        img.set_pixel(1, 0, [0, 255, 0, 255]);
        img.set_pixel(0, 1, [0, 0, 255, 255]);
        img.set_pixel(1, 1, [255, 255, 255, 255]);
        let img = Arc::new(img);
        let mut c = Canvas::new(2, 2);
        let draw = |c: &mut Canvas, fx: bool, fy: bool, rot: u8| {
            c.clear(Color::new(0.0, 0.0, 0.0, 0.0));
            c.draw_image_xf(&img, IntRect::new(0, 0, 2, 2), IntRect::new(0, 0, 2, 2), 1.0, fx, fy, rot, None);
            let p = c.rgba8();
            [[p[0], p[1], p[2]], [p[4], p[5], p[6]], [p[8], p[9], p[10]], [p[12], p[13], p[14]]]
        };
        let red = [255u8, 0, 0];
        let green = [0, 255, 0];
        let blue = [0, 0, 255];
        let white = [255, 255, 255];
        assert_eq!(draw(&mut c, false, false, 0), [red, green, blue, white]);
        assert_eq!(draw(&mut c, true, false, 0), [green, red, white, blue], "mirror U");
        assert_eq!(draw(&mut c, false, true, 0), [blue, white, red, green], "mirror V");
        assert_eq!(draw(&mut c, false, false, 1), [blue, red, white, green], "turn 90 clockwise");
        assert_eq!(draw(&mut c, false, false, 2), [white, blue, green, red], "turn 180");
        assert_eq!(draw(&mut c, false, false, 3), [green, white, red, blue], "turn 270");
        // additive blending adds to what is already there
        c.clear(Color::new(0.0, 0.0, 1.0, 1.0));
        c.set_additive(true);
        c.draw_image_xf(&img, IntRect::new(0, 0, 1, 1), IntRect::new(0, 0, 1, 1), 1.0, false, false, 0, None);
        c.set_additive(false);
        assert_eq!(&c.rgba8()[..4], &[255, 0, 255, 255]);
        c.draw_image_xf(&img, IntRect::new(0, 0, 1, 1), IntRect::new(0, 0, 1, 1), 1.0, false, false, 0, None);
        assert_eq!(&c.rgba8()[..4], &[255, 0, 0, 255], "back to normal blending");
        let _ = std::fs::remove_dir_all(&dir);
    }

}
