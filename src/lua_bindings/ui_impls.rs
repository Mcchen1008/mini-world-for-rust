//! Bindings of the UI: the `UITolua` root functions (`GetScreenWidth`,
//! `Log`, `ShowUIPanel`, …), `FrameManager` (`UIFrameMgr`) and the frame /
//! region classes (`LayoutFrame`, `Frame`, `Button`, `EditBox`,
//! `FontString`, `ScrollFrame`, `Slider`, and the shared `(root)` methods
//! such as `SetText` / `SetTexture`).
//!
//! Frames and regions are addressed by their handles
//! (`crate::game::ui::handles`); handlers are never run from here — the
//! dispatcher queues Lua work and the host runs it between engine borrows.

use mlua::{Lua, Value};

use super::values::{colour_arg, Args};
use crate::game::ui::{handles, RegionKind, FONT_DEFAULT};
use crate::ogre::engine::Engine;
use crate::ogre::math::Color;
use crate::ogre::script_vm::ScriptVm;

type Out = std::result::Result<Option<Vec<Value>>, mlua::Error>;

fn one(v: Value) -> Out {
    Ok(Some(vec![v]))
}
fn floats(v: Vec<f32>) -> Out {
    Ok(Some(v.into_iter().map(|x| Value::Number(x as f64)).collect()))
}
fn boolean(b: bool) -> Out {
    one(Value::Boolean(b))
}
fn integer<T: super::values::ToI64>(n: T) -> Out {
    one(Value::Integer(n.to_i64()))
}
fn string(lua: &Lua, s: &str) -> Out {
    one(Value::String(lua.create_string(s)?))
}
fn handle(lua: &Lua, e: &mut Engine, h: u64) -> Out {
    let _ = e;
    one(super::handle_value(lua, h)?)
}

/// The frame a call was made on, if any.
/// Frame handles are encoded (`handles::frame`), not stored objects; a
/// registered `Object::Frame` is accepted too.
fn frame_of(e: &Engine, this: Option<u64>) -> Option<crate::game::ui::FrameId> {
    let h = this?;
    handles::frame_of(h).or(match e.object(h) {
        Some(crate::ogre::engine::Object::Frame(id)) => Some(*id),
        _ => None,
    })
}
fn region_of(e: &Engine, this: Option<u64>) -> Option<crate::game::ui::RegionId> {
    let h = this?;
    handles::region_of(h).or(match e.object(h) {
        Some(crate::ogre::engine::Object::Region(id)) => Some(*id),
        _ => None,
    })
}

/// Texture / font members the scripts call on the *frame* that owns the
/// region (`frame:SetTexUV`, `frame:SetTextColor`).
fn frame_member_region(e: &Engine, f: crate::game::ui::FrameId, m: &str) -> Option<crate::game::ui::RegionId> {
    let want_texture = matches!(
        m,
        "SetTexture" | "SetTextureHuires" | "SetTextureHuiresXml" | "SetFaceTexture" | "SetFaceTexture2" | "SetTexUV" | "SetTexRelUV" | "SetFaceTexUV" | "SetFaceTexRelUV"
            | "SetAngle" | "GetAngle" | "MirrorVertically" | "MirrorHorizontally" | "SetModAlpha" | "GetTextureHuires" | "ChangeTexUVWidth" | "SetTextureMainlandOrOverseas"
            | "SetUVAnimation" | "StopUVAnim" | "setUvType" | "SetUvType"
    );
    let want_font = matches!(m, "SetTextColor" | "SetFontType" | "GetTextExtentWidth" | "GetTextExtentHeight" | "SetShadowColor" | "GetLineHeight");
    if !want_texture && !want_font {
        return None;
    }
    let is_tex = |r: &&crate::game::ui::Region| matches!(r.kind, crate::game::ui::RegionKind::Texture(_));
    let is_font = |r: &&crate::game::ui::Region| matches!(r.kind, crate::game::ui::RegionKind::FontString(_));
    let regions = &e.ui.regions;
    let pick = |pred: &dyn Fn(&&crate::game::ui::Region) -> bool| {
        regions.iter().filter(|r| r.owner == f).filter(pred).min_by_key(|r| (r.layer, r.id)).map(|r| r.id)
    };
    if want_texture {
        pick(&is_tex)
    } else {
        pick(&is_font)
    }
}

/// Set the mirror flags of a texture region.
fn mirror(e: &mut Engine, r: crate::game::ui::RegionId, h: bool, v: bool) {
    if let Some(r) = e.ui.region_mut(r) {
        if let crate::game::ui::RegionKind::Texture(t) = &mut r.kind {
            t.mirror_h = h;
            t.mirror_v = v;
        }
    }
}

/// Entry point of the group.
pub fn call(lua: &Lua, e: &mut Engine, module: &str, member: &str, this: Option<&Value>, args: &Args) -> Out {
    let this_h = this.and_then(ScriptVm::take_handle);
    match module {
        "FrameManager" | "UIFrameMgr" => frame_manager(lua, e, member, args),
        "(root)" | "" => root(lua, e, this_h, member, args),
        _ => {
            // a region: the `(root)` methods apply, then its own class
            if region_of(e, this_h).is_some() && !matches!(module, "FontString" | "UIObject" | "LayoutFrame") {
                return root(lua, e, this_h, member, args);
            }
            match module {
                // base-class members first, then the full `Frame` API
                "UIObject" | "LayoutFrame" => {
                    // regions are layout frames of the owner in the original
                    // client: their own geometry / visibility applies
                    if let Some(r) = region_of(e, this_h) {
                        return region_call(lua, e, r, member, args);
                    }
                    match frame_of(e, this_h) {
                        Some(f) => match frame_generic(lua, e, f, member, args) {
                            Ok(None) => frame(lua, e, this_h, member, args),
                            other => other,
                        },
                        None => Ok(None),
                    }
                }
                "Frame" => match frame_of(e, this_h) {
                    Some(f) => match frame(lua, e, this_h, member, args) {
                        Ok(None) => frame_generic(lua, e, f, member, args),
                        other => other,
                    },
                    None => Ok(None),
                },
                "Button" => button(lua, e, this_h, member, args),
                "ListViewFrame" => match list_view(lua, e, this_h, member, args) {
                    Ok(None) => match frame_of(e, this_h) {
                        Some(f) => frame_generic(lua, e, f, member, args),
                        None => Ok(None),
                    },
                    other => other,
                },
                "EditBox" | "MultiEditBox" | "SafeEditBox" | "SafeMultiEditBox" => match edit_box(lua, e, this_h, member, args) {
                    Ok(None) => match frame_of(e, this_h) {
                        Some(f) => frame_generic(lua, e, f, member, args),
                        None => Ok(None),
                    },
                    other => other,
                },
                "FontString" => font_string(lua, e, this_h, member, args),
                "ScrollFrame" | "SlidingFrame" => scroll_frame(lua, e, this_h, member, args),
                "Slider" | "ProgressBar" => slider(lua, e, this_h, member, args),
                "CustomView" | "IconBar" | "LineFrame" | "DrawLineFrame" | "HollowShade" => scroll_frame(lua, e, this_h, member, args),
                _ => Ok(None),
            }
        }
    }
}

// ---- FrameManager ----------------------------------------------------------

fn frame_manager(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let name = a.str(0);
    // named objects of the original client include `FontString` / `Texture`
    // regions ("layout frames"), so the lookup falls back to those
    let named = |e: &Engine| {
        e.ui.find(&name).map(|id| handles::frame(id)).or_else(|| e.ui.find_region(&name).map(|id| handles::region(id)))
    };
    match m {
        // the global must be set before the call returns: the scripts read
        // `ToGlobal_TmpVar` right after the call (`GetUIFrame`)
        "SetLayoutFrameToGlobal" => match named(e) {
            Some(h) => {
                let v = super::handle_value(lua, h)?;
                lua.globals().set("ToGlobal_TmpVar", v)?;
                boolean(true)
            }
            None => boolean(false),
        },
        // "not found" is a nil result, not a missing implementation (the
        // stub counter must not report lookups that simply missed)
        "FindLayoutFrame" => match named(e) {
            Some(h) => handle(lua, e, h),
            None => one(Value::Nil),
        },
        "FindButton" => match e.ui.find(&name).filter(|id| e.ui.frame(*id).is_some_and(|f| f.is_button())) {
            Some(id) => handle(lua, e, handles::frame(id)),
            None => one(Value::Nil),
        },
        // `CreateFrameByTemplate(kind, name, template, parent)` (0.53.15)
        "CreateFrameByTemplate" => {
            let (kind, frame_name, template, parent) = (a.str(0), a.str(1), a.str(2), a.str(3));
            match e.ui.create_from_template(&kind, &frame_name, &template, &parent) {
                Some(id) => handle(lua, e, handles::frame(id)),
                None => one(Value::Nil),
            }
        }
        "FindTexture" | "FindFontString" => match e.ui.find_region(&name) {
            Some(id) => handle(lua, e, handles::region(id)),
            None => one(Value::Nil),
        },
        "GetFrameCount" => integer(e.ui.frame_count()),
        "GetFrameByIndex" => match e.ui.frames.get(usize::try_from(a.int(0)).unwrap_or(usize::MAX)).map(|f| f.id) {
            Some(id) => handle(lua, e, handles::frame(id)),
            None => Ok(None),
        },
        "GetScreenScale" | "GetScreenScaleX" => floats(vec![e.ui.screen_scale_x()]),
        "GetScreenScaleY" => floats(vec![e.ui.screen_scale_y()]),
        "GetEditMode" => integer(0),
        "GetCurEditBox" => match e.ui.cur_edit_box {
            Some(id) => handle(lua, e, handles::frame(id)),
            None => Ok(None),
        },
        "SetCurEditBox" | "setCurEditBox" => {
            let id = frame_of(e, this_opt(a));
            e.ui.cur_edit_box = id.filter(|i| e.ui.frame(*i).is_some_and(|f| f.is_edit_box()));
            e.input.open_ime(crate::ogre::input::ImeType::Text).1;
            boolean(e.ui.cur_edit_box.is_some())
        }
        "frameShow" | "frameHide" => {
            // both a frame handle (`frameShow(getglobal("X"))`) and a name are
            // passed by the scripts
            let id = frame_of(e, this_opt(a)).or_else(|| e.ui.find(&name));
            match id {
                Some(id) => {
                    let show = m == "frameShow";
                    if e.ui.show(id, show) {
                        e.queue_show_hide(id);
                    }
                    boolean(true)
                }
                None => boolean(false),
            }
        }
        "hideAllFrame" => {
            let ids: Vec<_> = e.ui.frames.iter().filter(|f| f.parent.is_some() && f.shown).map(|f| f.id).collect();
            crate::ogre::app::trace(&format!("hideAllFrame: {} frames hidden", ids.len()));
            for id in ids {
                e.ui.show(id, false);
            }
            Ok(Some(Vec::new()))
        }
        "BringFrameAboveFrame" => Ok(None),
        "EnableAccelerator" | "ForceUpdateFramePos" => {
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

/// `this` passed as a handle argument (`SetCurEditBox(this)`).
fn this_opt(a: &Args) -> Option<u64> {
    a.handle(0)
}

impl Engine {
    pub(crate) fn queue_show_hide(&mut self, id: crate::game::ui::FrameId) {
        self.queue_call("__ui_showhide__", vec![crate::ogre::script_vm::PendingValue::Int(id as i64)]);
    }
}

// ---- UITolua root functions and `(root)` frame methods -----------------------

fn root(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    // ---- functions called on frames / regions -----------------------------------
    if let Some(r) = region_of(e, this) {
        if let Some(v) = region_call(lua, e, r, m, a)? {
            return Ok(Some(v));
        }
    } else if let Some(f) = frame_of(e, this) {
        if let Some(v) = frame_generic(lua, e, f, m, a)? {
            return Ok(Some(v));
        }
        // Members the catalog lists as root functions but the scripts call
        // on a frame (`rich:getLineWidth(0)`, `RichText:Setfilterstring`)
        // resolve to the frame's own API, in the usual class order
        if let Some(v) = frame(lua, e, this, m, a)? {
            return Ok(Some(v));
        }
        // In the original every UI object derives from the texture/font
        // types, so `icon:SetTexUV(..)` / `name:SetTextColor(..)` also work
        // on the frame that carries the region: forward to that region.
        if let Some(r) = frame_member_region(e, f, m) {
            if let Some(v) = region_call(lua, e, r, m, a)? {
                return Ok(Some(v));
            }
        }
        let kind = e.ui.frame(f).map(|x| x.kind.as_str()).unwrap_or("");
        let specific = match kind {
            "Button" | "CheckButton" => button(lua, e, this, m, a),
            "EditBox" | "MultiEditBox" | "SafeEditBox" | "SafeMultiEditBox" => edit_box(lua, e, this, m, a),
            "ScrollFrame" | "SlidingFrame" => scroll_frame(lua, e, this, m, a),
            "Slider" | "ProgressBar" => slider(lua, e, this, m, a),
            "ListViewFrame" => list_view(lua, e, this, m, a),
            _ => Ok(None),
        };
        if let Some(v) = specific? {
            return Ok(Some(v));
        }
    }
    // ---- global functions ------------------------------------------------------
    let (w, h) = e.screen_size();
    match m {
        "GetScreenWidth" => integer(w),
        "GetScreenHeight" => integer(h),
        "GetScreenScaleX" => floats(vec![e.ui.screen_scale_x()]),
        "GetScreenScaleY" => floats(vec![e.ui.screen_scale_y()]),
        "GetScreenUIScale" | "GetScreenUIScaleX" | "GetScreenUIScaleY" => floats(vec![1.0]),
        "GetFontTextWidth" => {
            let text = a.str(0);
            let font = a.str(1);
            let px = e.ui.fonts.get(&font).map(|f| f.px).unwrap_or(16);
            floats(vec![measure_text(e, &font, &text, px)])
        }
        "GetControlKeyCode" | "GetCurrentCursor" => integer(0),
        "GetCurrentCursorLevel" => integer(1),
        "GetCursorPosX" => floats(vec![e.input.mouse().x]),
        "GetCursorPosY" => floats(vec![e.input.mouse().y]),
        "IsAlpha" => boolean(a.str(0).chars().all(|c| c.is_alphabetic())),
        "IsDigit" => boolean(a.str(0).chars().all(|c| c.is_ascii_digit()) && !a.str(0).is_empty()),
        "IsPrint" => boolean(!a.str(0).is_empty()),
        "IsInExistence" | "isAlreadyExistFrame" => boolean(e.ui.find(&a.str(0)).is_some()),
        "IsCtrlPress" => boolean(e.input.modifier_down("ctrl")),
        "IsShiftPress" => boolean(e.input.modifier_down("shift")),
        "IsAltPress" => boolean(e.input.modifier_down("alt")),
        "isKeyPressed" => boolean(key_down(e, &a.str(0))),
        "Log" => {
            e.log().info("UI", a.str(0));
            Ok(Some(Vec::new()))
        }
        "Ogre__SendTextMessage" => {
            e.log().info("UI", a.str(0));
            Ok(Some(Vec::new()))
        }
        "Ogre__CheckHasPermission" => boolean(true),
        "ShowUIPanel" | "HideUIPanel" => {
            let id = e.ui.find(&a.str(0));
            match id {
                Some(id) => {
                    let show = m == "ShowUIPanel";
                    e.ui.show(id, show);
                    e.queue_show_hide(id);
                    boolean(true)
                }
                None => boolean(false),
            }
        }
        "FindButton" => match e.ui.find(&a.str(0)) {
            Some(id) => handle(lua, e, handles::frame(id)),
            None => Ok(None),
        },
        "FindTexture" | "FindFontString" => match e.ui.find_region(&a.str(0)) {
            Some(id) => handle(lua, e, handles::region(id)),
            None => Ok(None),
        },
        "CreateButton" => {
            let name = a.str(0);
            let parent = e.ui.find(&a.str(1)).unwrap_or(0);
            let id = e.ui.create_frame("Button", &name, Some(parent), a.f32(4), a.f32(5), a.f32(2), a.f32(3));
            handle(lua, e, handles::frame(id))
        }
        "getRand" => floats(vec![e.seed_rand.next_f64() as f32]),
        "bitband" => integer(a.int(0) & a.int(1)),
        "isPointInFrame" => {
            let (hit, _) = frame_rect(e, a.handle(0));
            boolean(hit.is_some_and(|r| r.contains(a.i32(1), a.i32(2))))
        }
        "isFiliation" => boolean(false),
        "isTwoFrameXConflict" => boolean(false),
        "isInVisibleArea" => boolean(true),
        "GetCurrentDialogFrame" => Ok(None),
        "ChangeCursorState" | "SetCurrentCursor" | "UIBeginDrag" | "UIEndDrag" | "closePopWin" | "pushUnCloseWin" | "playUISound" | "replaceFaceString" | "updateHeadBindingFrame" | "addChangedFrames" | "CopyToMemory" | "UIIsInDragState" => Ok(None),
        // a texture / font member on a UI object that carries no such region
        // (typically the `EmptyFrame` standing in for a control that only
        // exists in the hot-update XMLs): nothing to change, not a stub
        "SetTextColor" | "SetFontType" | "SetShadowColor" | "SetTexUV" | "SetTexRelUV" | "SetFaceTexUV" | "SetFaceTexRelUV" | "SetTextureHuires"
        | "SetTextureHuiresXml" | "SetTexture" | "SetFaceTexture" | "SetFaceTexture2" | "SetAngle" | "SetModAlpha" | "GetTextureHuires" | "SetTextureMainlandOrOverseas"
        | "SetUVAnimation" | "StopUVAnim" | "setUvType" | "SetUvType"
            if this.is_some() =>
        {
            // a frame without a texture region keeps the rotation itself
            // (`Button:SetAngle` on a frame whose textures are child frames),
            // `GetAngle` reads it back through `more_impls`
            if m == "SetAngle" {
                if let Some(f) = frame_of(e, this) {
                    if let Some(x) = e.ui.frame_mut(f) {
                        x.angle = a.f32(0);
                    }
                }
            }
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

fn key_down(e: &Engine, key: &str) -> bool {
    use crate::ogre::input::KeyCode;
    let code = match key.to_ascii_uppercase().as_str() {
        "SPACE" => KeyCode::Space,
        "ENTER" => KeyCode::Enter,
        "ESC" | "ESCAPE" => KeyCode::Escape,
        "TAB" => KeyCode::Tab,
        "UP" => KeyCode::Up,
        "DOWN" => KeyCode::Down,
        "LEFT" => KeyCode::Left,
        "RIGHT" => KeyCode::Right,
        other => match other.chars().next() {
            Some(c) if c.is_ascii_alphabetic() => KeyCode::Char(c.to_ascii_lowercase()),
            _ => KeyCode::Unknown(0),
        },
    };
    e.input.is_key_down(code)
}

fn measure_text(e: &mut Engine, font: &str, text: &str, px: u32) -> f32 {
    let _ = px;
    match e.ui.font(&mut e.fs, font) {
        Some((id, px)) => e.ui.font_mgr.measure(id, text, px),
        None => 0.0,
    }
}

fn frame_rect(e: &Engine, h: Option<u64>) -> (Option<crate::ogre::render::IntRect>, Option<crate::game::ui::FrameId>) {
    match h.and_then(|h| e.object(h)) {
        Some(crate::ogre::engine::Object::Frame(id)) => e.ui.frame(*id).map(|f| (Some(f.rect), Some(*id))).unwrap_or((None, None)),
        Some(crate::ogre::engine::Object::Region(id)) => e.ui.region(*id).map(|r| (Some(r.rect), Some(r.owner))).unwrap_or((None, None)),
        _ => (None, None),
    }
}

/// Methods of texture / font-string regions (`(root)` + `FontString` + `Texture`).
fn region_call(lua: &Lua, e: &mut Engine, r: crate::game::ui::RegionId, m: &str, a: &Args) -> Out {
    let Some(region) = e.ui.region(r) else { return Ok(None) };
    let is_text = matches!(region.kind, RegionKind::FontString(_));
    let mut handled = true;
    let out: Out = match m {
        "SetText" | "AddText" if is_text => {
            let text = if m == "AddText" { format!("{}{}", e.ui.region_text(r).unwrap_or_default(), a.str(0)) } else { a.str(0) };
            e.ui.set_region_text(r, &text);
            Ok(Some(Vec::new()))
        }
        "GetText" if is_text => match e.ui.region_text(r) {
            Some(t) => string(lua, &t),
            None => Ok(None),
        },
        "Clear" if is_text => {
            e.ui.set_region_text(r, "");
            Ok(Some(Vec::new()))
        }
        "SetTextColor" | "SetColor" | "SetMaskColor" if is_text => {
            if let Some(RegionKind::FontString(fs)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                fs.color = colour_arg(a, 0);
            }
            Ok(Some(Vec::new()))
        }
        "SetShadowColor" if is_text => {
            if let Some(RegionKind::FontString(fs)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                fs.shadow = Some(colour_arg(a, 0));
            }
            Ok(Some(Vec::new()))
        }
        "SetFontType" if is_text => {
            if let Some(RegionKind::FontString(fs)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                fs.font = a.str(0);
            }
            Ok(Some(Vec::new()))
        }
        "GetTextExtentWidth" => {
            let (text, font, px) = text_metrics(e, r);
            let _ = px;
            // the original measures the string passed as an argument
            // (`text:GetTextExtentWidth(tipsText)` sizes a toast box before
            // `SetText` stores the text)
            let measured = a.opt_str(0).filter(|s| !s.is_empty()).unwrap_or(text);
            floats(vec![measure_text(e, &font, &measured, px)])
        }
        // wrapped line count of the text at the region width
        "GetTextLines" => {
            let (text, font, px) = text_metrics(e, r);
            let width = e.ui.region(r).map(|x| x.rect.w).filter(|w| *w > 0).unwrap_or(i32::MAX);
            let lines = if text.contains('#') {
                e.ui.rich_line_count(&mut e.fs, &font, &text, if width == i32::MAX { 0.0 } else { width as f32 })
            } else {
                let mut lines = 1;
                let mut line_width = 0.0f32;
                for ch in text.chars() {
                    if ch == '\n' {
                        lines += 1;
                        line_width = 0.0;
                        continue;
                    }
                    line_width += measure_text(e, &font, &ch.to_string(), px);
                    if line_width > width as f32 {
                        lines += 1;
                        line_width = 0.0;
                    }
                }
                lines
            };
            integer(lines as i64)
        }
        "clearHistory" => Ok(Some(Vec::new())),
        "GetTextExtentHeight" | "GetLineHeight" => {
            let (_, font, px) = text_metrics(e, r);
            let lh = match e.ui.font(&mut e.fs, &font) {
                Some((id, px)) => e.ui.font_mgr.line_height(id, px),
                None => px as f32,
            };
            floats(vec![lh])
        }
        "SetTexture" | "SetFaceTexture" => set_texture(e, r, &a.str(0), ""),
        "SetTextureHuires" | "SetTextureHuiresXml" | "SetFaceTexture2" => set_texture(e, r, &a.str(0), &a.str(1)),
        // region variant of the mainland / overseas art: whichever file exists
        "SetTextureMainlandOrOverseas" => {
            let (mainland, overseas) = (a.str(0), a.str(1));
            let pick = if mainland.is_empty() { None } else { e.fs.exists(&mainland).then(|| mainland.clone()) }
                .or_else(|| if overseas.is_empty() { None } else { e.fs.exists(&overseas).then(|| overseas.clone()) });
            match pick {
                Some(path) => {
                    set_texture(e, r, &path, "")?;
                    one(Value::Boolean(true))
                }
                None => one(Value::Boolean(false)),
            }
        }
        "GetTextureHuires" => match &e.ui.region(r).map(|r| &r.kind) {
            Some(RegionKind::Texture(t)) => string(lua, &t.file),
            _ => Ok(None),
        },
        // 0.53.15 texture transforms: rotation about the centre (degrees,
        // clockwise), mirroring, and the `SetModAlpha` flag (no visible
        // effect in the original's 2D UI either)
        "SetAngle" => {
            if let Some(r) = e.ui.region_mut(r) {
                if let crate::game::ui::RegionKind::Texture(t) = &mut r.kind {
                    t.angle = a.f32(0);
                }
            }
            Ok(Some(Vec::new()))
        }
        "GetAngle" => floats(vec![match e.ui.region(r).map(|r| &r.kind) {
            Some(crate::game::ui::RegionKind::Texture(t)) => t.angle,
            _ => 0.0,
        }]),
        "MirrorVertically" => {
            mirror(e, r, false, true);
            Ok(Some(Vec::new()))
        }
        "MirrorHorizontally" => {
            mirror(e, r, true, false);
            Ok(Some(Vec::new()))
        }
        // `SetUVAnimation(interval_ms, loop)` steps a `<UVAnimation texrows
        // texcols>` image through its frames; `StopUVAnim` shows the first
        // frame again. Without it the animated icons (button glows, finger
        // hints, coin effects) stayed on a single frame.
        "SetUVAnimation" => {
            e.ui.set_uv_animation(r, a.f32(0).max(0.0) as u32, a.bool(1));
            Ok(Some(Vec::new()))
        }
        "StopUVAnim" => {
            e.ui.stop_uv_animation(r);
            Ok(Some(Vec::new()))
        }
        // `setUvType(0..5)`: 0 plain, 1 turn 90°, 2 turn 180°, 3 turn 270°,
        // 4 mirror left/right, 5 mirror top/bottom (the `UVType` attribute
        // names the same transforms)
        "setUvType" | "SetUvType" => {
            let v = match a.values().first() {
                Some(Value::Integer(i)) => i.to_string(),
                _ => a.str(0),
            };
            let ty = crate::game::ui::UvType::parse(&v).unwrap_or_default();
            if let Some(RegionKind::Texture(t)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                t.uv_type = ty;
            }
            Ok(Some(Vec::new()))
        }
        "SetModAlpha" => Ok(Some(Vec::new())),
        "SetTexUV" | "SetTexRelUV" | "SetFaceTexUV" | "SetFaceTexRelUV" => {
            // either four numbers (a raw uv rect) or a sprite name that is
            // resolved in the texture's atlas, like `uvname` attributes
            if a.values().first().is_some_and(|v| matches!(v, Value::String(_))) {
                let name = a.str(0);
                let file = e.ui.region(r).and_then(|x| match &x.kind {
                    RegionKind::Texture(t) => Some(t.file.clone()),
                    _ => None,
                });
                if let Some(file) = file {
                    let fs = &mut e.fs;
                    // sprite lookup with the theme-tier → common-skin fallback;
                    // the texture then uses the atlas that has the sprite
                    let hit = e.ui.atlas_sprite(fs, &file, &name);
                    let is_atlas = e.ui.atlas(fs, &file).is_some();
                    let sub = match &hit {
                        Some((_, _, rect)) => Some(*rect),
                        // a sprite the atlas does not have anywhere: draw
                        // nothing (the whole atlas used to be squeezed into
                        // the icon's rectangle)
                        None if is_atlas && !name.is_empty() => Some((0.0, 0.0, 0.0, 0.0)),
                        None => None,
                    };
                    let used = hit.map(|(xml, _, _)| xml);
                    if let Some(RegionKind::Texture(t)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                        t.uvname = name;
                        t.sub = sub;
                        if let Some(xml) = used.filter(|x| *x != file) {
                            t.file = xml;
                        }
                    }
                }
                Ok(Some(Vec::new()))
            } else {
                let (x, y, w, h) = (a.f32(0), a.f32(1), a.f32(2), a.f32(3));
                // a zero-sized rect (`getItemIcon` for a whole texture) means
                // "the whole image", not an empty source rectangle
                let sub = (w > 0.0 && h > 0.0).then_some((x, y, w, h));
                if let Some(RegionKind::Texture(t)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                    t.sub = sub;
                }
                Ok(Some(Vec::new()))
            }
        }
        "ChangeTexUVWidth" => {
            let w = a.f32(0);
            if let Some(RegionKind::Texture(t)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                if let Some(s) = t.sub.as_mut() {
                    s.2 = w;
                }
            }
            Ok(Some(Vec::new()))
        }
        "SetColor" | "SetMaskColor" => {
            let c = crate::ogre::math::Color::from_rgba8(a.i32(0).clamp(0, 255) as u8, a.i32(1).clamp(0, 255) as u8, a.i32(2).clamp(0, 255) as u8, (if a.values().len() > 3 { a.i32(3) } else { 255 }).clamp(0, 255) as u8);
            match e.ui.region_mut(r).map(|x| &mut x.kind) {
                Some(RegionKind::Texture(t)) => t.color = c,
                Some(RegionKind::FontString(fs)) => fs.color = c,
                None => {}
            }
            Ok(Some(Vec::new()))
        }
        // the glow overlay of enchanted item icons is not drawn
        "SetOverlay" => Ok(Some(Vec::new())),
        "SetAlpha" | "SetBlendAlpha" => {
            let v = a.f32(0).clamp(0.0, 1.0);
            if let Some(reg) = e.ui.region_mut(r) {
                match &mut reg.kind {
                    RegionKind::FontString(fs) => fs.alpha = v,
                    RegionKind::Texture(t) => t.alpha = v,
                }
            }
            Ok(Some(Vec::new()))
        }
        "GetAlpha" | "GetBlendAlpha" => {
            let v = match &e.ui.region(r).map(|r| &r.kind) {
                Some(RegionKind::FontString(fs)) => fs.alpha,
                Some(RegionKind::Texture(t)) => t.alpha,
                None => 0.0,
            };
            floats(vec![v])
        }
        "SetGray" | "IsGray" => {
            let gray = a.bool(0);
            if let Some(RegionKind::Texture(t)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
                t.color = if gray { Color::new(0.5, 0.5, 0.5, 1.0) } else { Color::WHITE };
            }
            boolean(gray)
        }
        "Hide" => {
            if let Some(reg) = e.ui.region_mut(r) {
                reg.shown = false;
            }
            Ok(Some(Vec::new()))
        }
        "Show" => {
            if let Some(reg) = e.ui.region_mut(r) {
                reg.shown = true;
            }
            Ok(Some(Vec::new()))
        }
        "IsShown" => boolean(e.ui.region(r).map(|r| r.shown).unwrap_or(false)),
        // `LayoutFrame` / `UIObject` members on the region itself
        "GetName" => string(lua, &e.ui.region(r).map(|x| x.name.clone()).unwrap_or_default()),
        "SetPoint" => {
            let rel = match a.get(1) {
                Some(Value::LightUserData(_)) => ScriptVm::take_handle(a.get(1).unwrap()).and_then(|h| frame_of(e, Some(h))).and_then(|f| e.ui.frame(f).map(|x| x.name.clone())).unwrap_or_default(),
                _ => a.str(1),
            };
            let (point, relpt, x, y) = (a.str(0), a.str(2), a.f32(3), a.f32(4));
            let anchor = crate::game::ui::Anchor { point, relative_to: rel, relative_point: relpt, x, y };
            if let Some(x) = e.ui.region_mut(r) {
                x.anchors = vec![anchor];
            }
            Ok(Some(Vec::new()))
        }
        "SetSize" | "SetSizeNoRecal" => {
            if let Some(x) = e.ui.region_mut(r) {
                x.size = crate::game::ui::Size::fixed(a.f32(0).max(0.0), a.f32(1).max(0.0));
            }
            Ok(Some(Vec::new()))
        }
        "SetWidth" | "SetHeight" => {
            let v = a.f32(0).max(0.0);
            if let Some(x) = e.ui.region_mut(r) {
                if m == "SetWidth" {
                    x.size.w = v;
                    x.size.rel_w = 0.0;
                } else {
                    x.size.h = v;
                    x.size.rel_h = 0.0;
                }
                x.size.explicit = true;
            }
            Ok(Some(Vec::new()))
        }
        "GetWidth" => integer(e.ui.region(r).map(|x| x.rect.w).unwrap_or(0)),
        "GetHeight" => integer(e.ui.region(r).map(|x| x.rect.h).unwrap_or(0)),
        "GetRelWidth" | "getRelWidth" => integer(e.ui.region(r).map(|x| x.rect.w).unwrap_or(0)),
        "GetRelHeight" | "getRelHeight" => integer(e.ui.region(r).map(|x| x.rect.h).unwrap_or(0)),
        "GetLeft" => integer(e.ui.region(r).map(|x| x.rect.x).unwrap_or(0)),
        "GetTop" => integer(e.ui.region(r).map(|x| x.rect.y).unwrap_or(0)),
        "GetRight" => integer(e.ui.region(r).map(|x| x.rect.right()).unwrap_or(0)),
        "GetBottom" => integer(e.ui.region(r).map(|x| x.rect.bottom()).unwrap_or(0)),
        "GetParent" => string(lua, &e.ui.region(r).map(|x| x.owner).and_then(|p| e.ui.frame(p).map(|pf| pf.name.clone())).unwrap_or_default()),
        "GetParentFrame" => match e.ui.region(r).map(|x| x.owner) {
            Some(p) => handle(lua, e, handles::frame(p)),
            None => Ok(None),
        },
        _ => {
            handled = false;
            Ok(Some(Vec::new()))
        }
    };
    if handled {
        return out;
    }
    // fall back to the frame-level methods of the owner
    if let Some(owner) = e.ui.region(r).map(|r| r.owner) {
        return frame_generic(lua, e, owner, m, a);
    }
    Ok(None)
}

fn text_metrics(e: &mut Engine, r: crate::game::ui::RegionId) -> (String, String, u32) {
    match e.ui.region(r).map(|r| &r.kind) {
        Some(RegionKind::FontString(fs)) => {
            let font = fs.font.clone();
            let px = e.ui.fonts.get(&font).map(|f| f.px).unwrap_or(16);
            (fs.text.clone(), font, px)
        }
        _ => (String::new(), String::from(FONT_DEFAULT), 16),
    }
}

fn set_texture(e: &mut Engine, r: crate::game::ui::RegionId, file: &str, uvname: &str) -> Out {
    if let Some(RegionKind::Texture(t)) = e.ui.region_mut(r).map(|r| &mut r.kind) {
        // an empty path clears the texture (the "null item" icon of the
        // backpack: nothing is drawn for an empty grid)
        if file.is_empty() && uvname.is_empty() {
            t.file = String::new();
            t.uvname = String::new();
            t.sub = None;
            return Ok(Some(Vec::new()));
        }
        if !uvname.is_empty() {
            t.file = file.to_string();
            t.uvname = uvname.to_string();
        } else if file.contains(".xml#") {
            let mut it = file.splitn(2, ".xml#");
            let base = it.next().unwrap_or_default().to_string();
            t.file = format!("{}.xml", base);
            t.uvname = it.next().unwrap_or_default().to_string();
        } else {
            t.file = file.to_string();
            t.uvname = String::new();
            t.sub = None;
        }
    }
    Ok(Some(Vec::new()))
}

/// Generic frame methods shared by all frame kinds (`(root)` + `LayoutFrame`).
fn frame_generic(lua: &Lua, e: &mut Engine, f: crate::game::ui::FrameId, m: &str, a: &Args) -> Out {
    match m {
        "GetName" => string(lua, &e.ui.frame(f).map(|x| x.name.clone()).unwrap_or_default()),
        "GetScale" => floats(vec![e.ui.frame(f).map(|x| x.scale).unwrap_or(1.0)]),
        "SetScale" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.scale = a.f32(0);
            }
            Ok(Some(Vec::new()))
        }
        "SetName" => {
            if let Some(x) = e.ui.frame_mut(f) {
                let old = x.name.clone();
                x.name = a.str(0);
                e.ui.rename_frame(f, &old);
            }
            Ok(Some(Vec::new()))
        }
        "Show" => {
            let was = e.ui.frame(f).map(|x| x.shown).unwrap_or(true);
            if e.ui.show(f, true) && !was {
                crate::ogre::app::trace(&format!("frame {} Show()", e.ui.frame(f).map(|x| x.name.clone()).unwrap_or_default()));
                e.queue_show_hide(f);
            }
            Ok(Some(Vec::new()))
        }
        "Hide" => {
            let was = e.ui.frame(f).map(|x| x.shown).unwrap_or(true);
            if e.ui.show(f, false) && was {
                crate::ogre::app::trace(&format!("frame {} Hide()", e.ui.frame(f).map(|x| x.name.clone()).unwrap_or_default()));
                e.queue_show_hide(f);
            }
            Ok(Some(Vec::new()))
        }
        "IsShown" => boolean(e.ui.frame(f).map(|x| x.shown).unwrap_or(false)),
        "IsShownSelf" => boolean(e.ui.frame(f).map(|x| x.shown).unwrap_or(false)),
        "Active" => {
            if e.ui.frame(f).is_some_and(|x| !x.shown) {
                e.ui.show(f, true);
                e.queue_show_hide(f);
            }
            Ok(Some(Vec::new()))
        }
        "GetWidth" => integer(e.ui.frame(f).map(|x| x.rect.w).unwrap_or(0)),
        "GetHeight" => integer(e.ui.frame(f).map(|x| x.rect.h).unwrap_or(0)),
        // `RelWidth/Height` (the size relative to the parent) = the laid-out size
        "GetRelWidth" | "getRelWidth" => integer(e.ui.frame(f).map(|x| x.rect.w).unwrap_or(0)),
        "GetRelHeight" | "getRelHeight" => integer(e.ui.frame(f).map(|x| x.rect.h).unwrap_or(0)),
        "GetLeft" => integer(e.ui.frame(f).map(|x| x.rect.x).unwrap_or(0)),
        "GetTop" => integer(e.ui.frame(f).map(|x| x.rect.y).unwrap_or(0)),
        "GetRight" => integer(e.ui.frame(f).map(|x| x.rect.right()).unwrap_or(0)),
        "GetBottom" => integer(e.ui.frame(f).map(|x| x.rect.bottom()).unwrap_or(0)),
        "GetRealLeft" | "GetRealTop" | "GetRealRight" | "GetRealBottom" | "GetRealWidth" | "GetRealHeight" | "GetRealWidth2" | "GetRealHeight2" => {
            let r = e.ui.frame(f).map(|x| x.rect).unwrap_or_default();
            integer(match m {
                "GetRealLeft" => r.x,
                "GetRealTop" => r.y,
                "GetRealRight" => r.right(),
                "GetRealBottom" => r.bottom(),
                "GetRealWidth" | "GetRealWidth2" => r.w,
                _ => r.h,
            })
        }
        // the LayoutFrame family reaches the parent object the same way
        // (`PlayerExhibitionCenter` list rows: `this:GetParentFrame():GetClientID()`)
        "GetParentFrame" => match e.ui.frame(f).and_then(|x| x.parent) {
            Some(p) => handle(lua, e, handles::frame(p)),
            None => Ok(None),
        },
        // `SetDispPosX/Y` display offset (scrolling ticker texts, …)
        "GetDispPosX" => floats(vec![e.ui.frame(f).map(|x| x.disp.0).unwrap_or(0.0)]),
        "GetDispPosY" => floats(vec![e.ui.frame(f).map(|x| x.disp.1).unwrap_or(0.0)]),
        "SetDispPosX" | "SetDispPosY" => {
            let v = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                if m == "SetDispPosX" {
                    x.disp.0 = v;
                } else {
                    x.disp.1 = v;
                }
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        // RichText helpers: line metrics of the resolved text (one wrapped
        // block; the width is the text measure, the height the frame box).
        // The scripts spell the name in both cases (`rich:getLineWidth(0)`,
        // `ins:GetLineWidth(1)`).
        "Setfilterstring" | "setFilterString" => Ok(Some(Vec::new())),
        "GetLineWidth" | "getLineWidth" => {
            let (w, _) = rich_text_metrics(e, f);
            floats(vec![w])
        }
        "GetTotalHeight" | "getTotalHeight" => {
            let (_, h) = rich_text_metrics(e, f);
            floats(vec![h])
        }
        "ScrollFirst" | "ScrollNext" | "ScrollToLine" | "ScrollBottom" | "resetOffsetPos" => Ok(Some(Vec::new())),
        "SetColor" => {
            let c = crate::ogre::math::Color::from_rgba8(a.i32(0).clamp(0, 255) as u8, a.i32(1).clamp(0, 255) as u8, a.i32(2).clamp(0, 255) as u8, (if a.values().len() > 3 { a.i32(3) } else { 255 }).clamp(0, 255) as u8);
            if let Some(x) = e.ui.frame_mut(f) {
                x.text_color = c;
            }
            Ok(Some(Vec::new()))
        }
        "GetSelfScale" => floats(vec![e.ui.frame(f).map(|x| x.scale).unwrap_or(1.0)]),
        "SetSelfScale" => {
            let s = a.f32(0).max(0.01);
            if let Some(x) = e.ui.frame_mut(f) {
                x.scale = s;
            }
            Ok(Some(Vec::new()))
        }
        "SetWidth" | "SetHeight" => {
            let v = a.f32(0).max(0.0);
            if let Some(x) = e.ui.frame_mut(f) {
                if m == "SetWidth" {
                    x.size.w = v;
                    x.size.rel_w = 0.0;
                } else {
                    x.size.h = v;
                    x.size.rel_h = 0.0;
                }
                x.size.explicit = true;
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "SetSize" | "SetSizeNoRecal" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.size = crate::game::ui::Size::fixed(a.f32(0).max(0.0), a.f32(1).max(0.0));
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "SetPoint" => {
            // the relative frame is given by name or as a frame object
            let rel = match a.get(1) {
                Some(Value::LightUserData(_)) => ScriptVm::take_handle(a.get(1).unwrap()).and_then(|h| frame_of(e, Some(h))).and_then(|f| e.ui.frame(f).map(|x| x.name.clone())).unwrap_or_default(),
                _ => a.str(1),
            };
            let (point, relpt, x, y) = (a.str(0), a.str(2), a.f32(3), a.f32(4));
            let anchor = crate::game::ui::Anchor { point, relative_to: rel, relative_point: relpt, x, y };
            if let Some(x) = e.ui.frame_mut(f) {
                x.anchors = vec![anchor];
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "SetAnchorOffset" => {
            let (x, y) = (a.f32(0), a.f32(1));
            if let Some(fr) = e.ui.frame_mut(f) {
                if let Some(an) = fr.anchors.first_mut() {
                    an.x = x;
                    an.y = y;
                }
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "GetAnchorOffsetX" => floats(vec![e.ui.frame(f).and_then(|x| x.anchors.first()).map(|x| x.x).unwrap_or(0.0)]),
        "GetAnchorOffsetY" => floats(vec![e.ui.frame(f).and_then(|x| x.anchors.first()).map(|x| x.y).unwrap_or(0.0)]),
        "CalAbsRect" => {
            e.ui.layout();
            Ok(Some(Vec::new()))
        }
        // the original returns a `tagRect` object (`boxRect:getHeight()` in
        // friend.lua); a bare number list would break the callers
        "getAbsRect" | "GetAbsRect" => {
            let r = e.ui.frame(f).map(|x| x.rect).unwrap_or_default();
            let h = e.alloc("tagRect_ToLua", crate::ogre::engine::Object::Rect { left: r.x as f32, top: r.y as f32, right: (r.x + r.w) as f32, bottom: (r.y + r.h) as f32 });
            one(super::handle_value(lua, h)?)
        }
        "setAbsRect" => {
            let (x, y, w, h) = (a.f32(0), a.f32(1), a.f32(2), a.f32(3));
            if let Some(fr) = e.ui.frame_mut(f) {
                fr.anchors = vec![crate::game::ui::Anchor { x, y, ..crate::game::ui::Anchor::topleft() }];
                fr.size = crate::game::ui::Size::fixed(w, h);
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        // `GetParent()` is the parent's *name* in the scripts
        // (`this:GetParent().."Bar"`); the object is `GetParentFrame()`
        "GetParent" => string(lua, &e.ui.frame(f).and_then(|x| x.parent).and_then(|p| e.ui.frame(p).map(|pf| pf.name.clone())).unwrap_or_default()),
        "getRootFrameName" => string(lua, crate::game::ui::ROOT_NAME),
        "setInputTransparent" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.input_transparent = a.bool(0);
            }
            Ok(Some(Vec::new()))
        }
        // text metrics of the frame's first font string
        "GetTextExtentWidth" | "GetTextExtentHeight" | "GetTextLines" => {
            let r = e.ui.frame(f).and_then(|x| x.regions.iter().copied().find(|r| matches!(e.ui.region(*r).map(|x| &x.kind), Some(RegionKind::FontString(_)))));
            match r {
                Some(r) => region_call(lua, e, r, m, a),
                None => floats(vec![0.0]),
            }
        }
        // members of the list / line frames that the scripts also call
        // through the `EmptyFrame` fallback or on plain frames
        // (`AchievementLine:clearLine()`, the works lists' `setDealMsg`)
        "clearHistory" | "AddLine" | "AddStringToHistory" | "setDealMsg" | "clearLine" => Ok(Some(Vec::new())),
        "getDealMsg" => boolean(false),
        // `tex:ReleaseTexture(name)` frees a downloaded image texture before
        // replacing it; the renderer tracks textures itself, so it is a no-op
        "ReleaseTexture" => Ok(Some(Vec::new())),
        "extendRect" | "resizeRect" | "resizeText" | "removeRelFrames" | "AddRelFrame" => Ok(None),
        "SetAlpha" => {
            let v = a.f32(0).clamp(0.0, 1.0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.alpha = v;
            }
            Ok(Some(Vec::new()))
        }
        "GetAlpha" => floats(vec![e.ui.frame(f).map(|x| x.alpha).unwrap_or(1.0)]),
        "SetAngle" | "GetAngle" => Ok(None),
        // tooltip texture of a help box (shown by the native tooltip system)
        "setTipsTex" => Ok(Some(Vec::new())),
        "SetText" => {
            let ok = e.ui.set_text(f, &a.str(0));
            // rich text labels take the text colour along:
            // `SetText(text, r, g, b, a)` (bytes) or `SetText(text, "#rrggbb")`
            if a.len() >= 4 && matches!(a.get(1), Some(v) if v.is_number()) {
                e.ui.set_text_color(f, crate::ogre::math::Color::new(a.f32(1) / 255.0, a.f32(2) / 255.0, a.f32(3) / 255.0, 1.0));
            }
            boolean(ok)
        }
        "GetText" => match e.ui.get_text(f) {
            Some(t) => string(lua, &t),
            None => Ok(None),
        },
        "AddText" => {
            let t = format!("{}{}", e.ui.get_text(f).unwrap_or_default(), a.str(0));
            e.ui.set_text(f, &t);
            Ok(Some(Vec::new()))
        }
        "Clear" => {
            e.ui.set_text(f, "");
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

/// `Frame`-only methods.
fn frame(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(f) = frame_of(e, this) else { return Ok(None) };
    match m {
        "RegisterEvent" => boolean(e.ui.register_event(f, &a.str(0))),
        "UnRegisterEvent" => boolean(e.ui.unregister_event(f, &a.str(0))),
        "SetFrameLevel" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.frame_level = a.i32(0);
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "GetFrameLevel" => integer(e.ui.frame(f).map(|x| x.frame_level).unwrap_or(0)),
        "AddLevelRecursive" => {
            let d = a.i32(0);
            let ids: Vec<_> = e.ui.frames.iter().filter(|x| x.parent == Some(f) || x.id == f).map(|x| x.id).collect();
            for id in ids {
                if let Some(x) = e.ui.frame_mut(id) {
                    x.frame_level += d;
                }
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "SetFrameStrataInt" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.strata = a.i32(0);
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "SetClientID" | "SetClientUserData" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.client_id = a.i32(0);
            }
            Ok(Some(Vec::new()))
        }
        "GetClientID" | "GetClientUserData" => integer(e.ui.frame(f).map(|x| x.client_id).unwrap_or(0)),
        "SetClientUserDataLL" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.client_id = a.int(0) as i32;
            }
            Ok(Some(Vec::new()))
        }
        "GetClientUserDataLL" => integer(e.ui.frame(f).map(|x| x.client_id).unwrap_or(0)),
        "SetClientString" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.client_string = a.str(0);
            }
            Ok(Some(Vec::new()))
        }
        "GetClientString" => string(lua, &e.ui.frame(f).map(|x| x.client_string.clone()).unwrap_or_default()),
        "SetBackDropColor" | "SetBackDropAttr" => {
            let c = colour_arg(a, 0);
            if let Some(x) = e.ui.frame_mut(f) {
                let bd = x.backdrop.get_or_insert_with(Default::default);
                bd.color = Some(c);
            }
            Ok(Some(Vec::new()))
        }
        "SetBackDropEdgeTex" | "SetBackDropBorderTex" => {
            let tex = a.str(0);
            if let Some(x) = e.ui.frame_mut(f) {
                let bd = x.backdrop.get_or_insert_with(Default::default);
                if m == "SetBackDropEdgeTex" {
                    bd.edge_file = tex;
                } else {
                    bd.border_file = tex;
                }
            }
            Ok(Some(Vec::new()))
        }
        "GetBackDropBlendAlpha" | "GetBackDropColor" => floats(vec![0.0]),
        "SetBackDropBlendAlpha" | "SetBlendAlpha" => Ok(None),
        "SetClipByParentState" | "SetClipState" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.clipped = a.bool(0);
            }
            Ok(Some(Vec::new()))
        }
        "MoveFrame" => {
            let (dx, dy) = (a.f32(0), a.f32(1));
            if let Some(x) = e.ui.frame_mut(f) {
                for an in &mut x.anchors {
                    an.x += dx;
                    an.y += dy;
                }
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "EndMoveFrame" => Ok(None),
        "IsRehide" | "IsReshow" => boolean(false),
        "setDisable" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.enabled = !a.bool(0);
            }
            Ok(Some(Vec::new()))
        }
        "setUpdateTime" => boolean(e.ui.set_update_time(f, a.f32(0))),
        _ => Ok(None),
    }
}

/// `Button` methods.
fn button(_lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(f) = frame_of(e, this) else { return Ok(None) };
    match m {
        // `this:GetParentFrame():GetClientID()` on template-instantiated rows
        // (personal centre photo / works lists)
        "GetParentFrame" => match e.ui.frame(f).and_then(|x| x.parent) {
            Some(p) => handle(_lua, e, handles::frame(p)),
            None => Ok(None),
        },
        "Enable" | "Disable" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.enabled = m == "Enable";
            }
            Ok(Some(Vec::new()))
        }
        "IsEnable" => boolean(e.ui.frame(f).map(|x| x.enabled).unwrap_or(true)),
        "Checked" | "DisChecked" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.checked = m == "Checked";
            }
            Ok(Some(Vec::new()))
        }
        "IsChecked" => boolean(e.ui.frame(f).map(|x| x.checked).unwrap_or(false)),
        "Highlight" | "DisHighlight" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.highlighted = m == "Highlight";
            }
            Ok(Some(Vec::new()))
        }
        "IsHighlight" => boolean(e.ui.frame(f).map(|x| x.highlighted).unwrap_or(false)),
        "SetPushedState" | "OnMouseDown" | "OnMouseUp" => {
            let on = match m {
                "OnMouseDown" => true,
                "OnMouseUp" => false,
                _ => a.bool(0),
            };
            // releasing a pushed button from a script (`press_btn`) fires
            // its handlers like a real click: decide before clearing the flag
            let calls = if m == "OnMouseUp" { e.ui.release_calls(f) } else { Vec::new() };
            if let Some(x) = e.ui.frame_mut(f) {
                x.pushed = on;
            }
            e.pending_ui_calls.extend(calls);
            Ok(Some(Vec::new()))
        }
        "GetPushedState" => boolean(e.ui.frame(f).map(|x| x.pushed).unwrap_or(false)),
        "IsCooldown" => boolean(false),
        "GetCoolStart" | "GetCoolTotal" => integer(0),
        "SetCooldownTextureRect" | "SetCooldownTimer" | "CopyCooldownMembers" | "SwapCooldownMembers" | "ClearPushState" => Ok(None),
        _ => Ok(None),
    }
}

/// `EditBox` methods.
/// `ListViewFrame`: a table view whose cells come from the Lua data source
/// (`<name>_tableCellAtIndex(view, idx)`). The callbacks run Lua, so they are
/// issued by the engine's drain (`FrameManager::list_requests`), not here:
/// `cellAtIndex` records the request and answers `nil` until the cell exists.
fn list_view(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(f) = frame_of(e, this) else { return Ok(None) };
    if e.ui.frame(f).is_some_and(|x| x.list.is_none()) {
        return Ok(None);
    }
    match m {
        "initData" => {
            // (width, height, padding, columns [, flag])
            let (w, h) = (a.f32(0), a.f32(1));
            let columns = a.f32(3).max(1.0) as u32;
            if let Some(x) = e.ui.frame_mut(f) {
                x.size = crate::game::ui::Size::fixed(w.max(0.0), h.max(0.0));
                if let Some(l) = x.list.as_mut() {
                    l.columns = columns;
                    l.inited = true;
                    l.cells.clear();
                    l.pending.clear();
                    l.reload = true;
                }
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "dequeueCell" => {
            let (recycled, idx) = e
                .ui
                .frame_mut(f)
                .and_then(|x| x.list.as_mut())
                .map(|l| {
                    let n = l.seq;
                    l.seq = l.seq.wrapping_add(1);
                    (l.recycled.pop(), n)
                })
                .unwrap_or((None, 0));
            match recycled {
                Some(name) => {
                    let cell = e.ui.find(&name);
                    let mut out = Vec::new();
                    let v = cell.and_then(|cell| handle(lua, e, handles::frame(cell)).ok().flatten()).and_then(|v| v.into_iter().next()).unwrap_or(Value::Nil);
                    out.push(v);
                    out.push(super::number(idx as f64));
                    Ok(Some(out))
                }
                None => Ok(Some(vec![Value::Nil, super::number(idx as f64)])),
            }
        }
        "cellAtIndex" | "getDirCellAtIndex" => {
            let idx = usize::try_from(a.int(0)).unwrap_or(usize::MAX);
            let (name, known, in_range) = {
                let Some(l) = e.ui.frame(f).and_then(|x| x.list.as_ref()) else { return Ok(None) };
                (l.cells.get(idx).cloned().flatten(), idx < l.cells.len(), idx < l.count)
            };
            // beyond the data source's count there is no cell (as in the
            // original); the Lua callback must not run for it
            if !known && in_range {
                if let Some(l) = e.ui.frame_mut(f).and_then(|x| x.list.as_mut()) {
                    if !l.pending.contains(&idx) {
                        l.pending.push(idx);
                    }
                }
            }
            match name.and_then(|n| e.ui.find(&n)) {
                Some(cell) => handle(lua, e, handles::frame(cell)),
                None => one(Value::Nil),
            }
        }
        "updateCellAtIndex" => {
            let idx = usize::try_from(a.int(0)).unwrap_or(usize::MAX);
            // the data source gets the existing cell back through dequeueCell
            if let Some(l) = e.ui.frame_mut(f).and_then(|x| x.list.as_mut()) {
                if let Some(Some(name)) = l.cells.get(idx).cloned() {
                    l.cells[idx] = None;
                    l.recycled.push(name);
                }
                if !l.pending.contains(&idx) {
                    l.pending.push(idx);
                }
            }
            Ok(Some(Vec::new()))
        }
        "removeCellAtIndex" => {
            let idx = usize::try_from(a.int(0)).unwrap_or(usize::MAX);
            if let Some(l) = e.ui.frame_mut(f).and_then(|x| x.list.as_mut()) {
                if idx < l.cells.len() {
                    l.cells.remove(idx);
                }
            }
            Ok(Some(Vec::new()))
        }
        "insertCellAtIndex" => {
            let idx = usize::try_from(a.int(0)).unwrap_or(usize::MAX);
            if let Some(l) = e.ui.frame_mut(f).and_then(|x| x.list.as_mut()) {
                if idx <= l.cells.len() {
                    l.cells.insert(idx, None);
                }
                l.pending.push(idx);
            }
            Ok(Some(Vec::new()))
        }
        "setCurOffsetY" => {
            let y = a.f32(0);
            e.ui.list_set_offset(f, y);
            Ok(Some(Vec::new()))
        }
        "getCurOffsetY" => floats(vec![e.ui.frame(f).and_then(|x| x.list.as_ref()).map(|l| l.offset_y).unwrap_or(0.0)]),
        "setPaddingY" => {
            let y = a.f32(0);
            if let Some(l) = e.ui.frame_mut(f).and_then(|x| x.list.as_mut()) {
                l.pad.1 = y;
            }
            Ok(Some(Vec::new()))
        }
        "scrollTo" => {
            let y = a.f32(a.values().len().saturating_sub(1));
            e.ui.list_set_offset(f, y);
            Ok(Some(Vec::new()))
        }
        "scrollToTop" => {
            e.ui.list_set_offset(f, 0.0);
            Ok(Some(Vec::new()))
        }
        "scrollToBottom" => {
            let bottom = e.ui.frame(f).and_then(|x| x.list.as_ref()).map(|l| (l.cells.len() as u32 / l.columns.max(1)) as f32 * l.pitch.1).unwrap_or(0.0);
            e.ui.list_set_offset(f, bottom);
            Ok(Some(Vec::new()))
        }
        // touch handling of the list itself, paging: not simulated
        "setDealMsg" | "setDirection" | "TileLayout" | "setBounceable" | "setTouchEnabled" => Ok(Some(Vec::new())),
        "GetCurPageIndex" => integer(0),
        _ => Ok(None),
    }
}

fn edit_box(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(f) = frame_of(e, this) else { return Ok(None) };
    match m {
        "SetDefaultText" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.default_text = a.str(0);
            }
            Ok(Some(Vec::new()))
        }
        "GetDefaultText" => string(lua, &e.ui.frame(f).map(|x| x.default_text.clone()).unwrap_or_default()),
        "SetPassword" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.password = a.bool(0);
            }
            Ok(Some(Vec::new()))
        }
        "GetPassWord" => boolean(e.ui.frame(f).map(|x| x.password).unwrap_or(false)),
        "SetMaxChar" | "setMaxChar" | "setMaxWordCount" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.max_chars = a.i32(0);
            }
            Ok(Some(Vec::new()))
        }
        "setMaxChar2" => Ok(None),
        "setCursorPos" => {
            let p = a.i32(0).max(0) as usize;
            if let Some(x) = e.ui.frame_mut(f) {
                x.cursor = p.min(x.text.chars().count());
            }
            Ok(Some(Vec::new()))
        }
        "getCursorPos" => integer(e.ui.frame(f).map(|x| x.cursor).unwrap_or(0)),
        "getSelBegin" | "getSelctTexLen" => integer(0),
        "IsAnyTextSelect" => boolean(false),
        "SelectAllText" => Ok(None),
        "enableEdit" => boolean(true),
        "enableIME" => {
            let want = a.bool(0);
            if want {
                let (content, _) = e.input.open_ime(crate::ogre::input::ImeType::Text);
                e.input.request_ime(&content, crate::ogre::input::ImeType::Text);
            } else {
                e.input.close_ime();
            }
            boolean(want)
        }
        "GetCursorColor" => floats(vec![0.0, 0.0, 0.0]),
        "SetCursorColor" => Ok(None),
        "AddStringToHistory" => {
            let line = a.str(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.history.push(line);
            }
            Ok(Some(Vec::new()))
        }
        "clearHistory" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.history.clear();
            }
            Ok(Some(Vec::new()))
        }
        "ReplaceSelectText" => {
            let t = a.str(0);
            e.ui.set_text(f, &t);
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

/// `FontString` methods.
fn font_string(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(r) = region_of(e, this) else { return Ok(None) };
    match m {
        "Setfilterstring" | "setFilterString" => Ok(Some(Vec::new())),
        "SetText" => {
            let t = a.str(0);
            e.ui.set_region_text(r, &t);
            Ok(Some(Vec::new()))
        }
        "GetText" => match e.ui.region_text(r) {
            Some(t) => string(lua, &t),
            None => Ok(None),
        },
        "GetScale" => floats(vec![e.ui.region(r).map(|x| match &x.kind {
            RegionKind::FontString(fs) => fs.scale,
            _ => 1.0,
        }).unwrap_or(1.0)]),
        "SetScale" => {
            let s = a.f32(0).max(0.1);
            if let Some(RegionKind::FontString(fs)) = e.ui.region_mut(r).map(|x| &mut x.kind) {
                fs.scale = s;
            }
            Ok(Some(Vec::new()))
        }
        "SetScrollNumber" | "SetScrollNumberWithUint" => {
            let t = crate::util::number_to_string(a.f64(0));
            e.ui.set_region_text(r, &t);
            Ok(Some(Vec::new()))
        }
        "GetTextExtentWidth" => {
            let (text, font, px) = text_metrics(e, r);
            // same argument-measuring semantics as the region above
            let measured = a.opt_str(0).filter(|s| !s.is_empty()).unwrap_or(text);
            floats(vec![measure_text(e, &font, &measured, px)])
        }
        _ => region_call(lua, e, r, m, a),
    }
}

/// `ScrollFrame` / `SlidingFrame` methods.
fn scroll_frame(_lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(f) = frame_of(e, this) else { return Ok(None) };
    match m {
        "SetVerticalScroll" | "setCurOffsetY" => boolean(e.ui.set_scroll(f, None, Some(a.f32(0)))),
        "SetHorizonalScroll" | "setCurOffsetX" => boolean(e.ui.set_scroll(f, Some(a.f32(0)), None)),
        "GetVerticalScroll" | "getCurOffsetY" => floats(vec![e.ui.frame(f).map(|x| x.scroll_y).unwrap_or(0.0)]),
        "GetHorizonalOffset" | "getCurOffsetX" => floats(vec![e.ui.frame(f).map(|x| x.scroll_x).unwrap_or(0.0)]),
        "GetVerticalScrollRange" => floats(vec![e.ui.frame(f).map(|x| x.scroll_range_y).unwrap_or(0.0)]),
        "GetHorizonalScrollRange" => floats(vec![e.ui.frame(f).map(|x| x.scroll_range_x).unwrap_or(0.0)]),
        "SetVerticalScrollRange" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.scroll_range_y = a.f32(0).max(0.0);
            }
            Ok(Some(Vec::new()))
        }
        "SetHorizonalScrollRange" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.scroll_range_x = a.f32(0).max(0.0);
            }
            Ok(Some(Vec::new()))
        }
        "IncreaseVerticalScroll" => {
            let d = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.scroll_y -= d;
                x.scroll_y = x.scroll_y.clamp(-x.scroll_range_y, x.scroll_range_y);
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "IncreaseHorizonalScroll" => {
            let d = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.scroll_x -= d;
                x.scroll_x = x.scroll_x.clamp(-x.scroll_range_x, x.scroll_range_x);
            }
            e.ui.layout_dirty = true;
            Ok(Some(Vec::new()))
        }
        "SetValueStep" | "GetValueStep" => {
            if m == "SetValueStep" {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.scroll_step = a.f32(0);
                }
                Ok(None)
            } else {
                floats(vec![e.ui.frame(f).map(|x| x.scroll_step).unwrap_or(0.0)])
            }
        }
        "CalVerticalScrollRange" | "CalHorizonalScrollRange" => {
            // range = child extent − own size
            let (own, kids): (crate::ogre::render::IntRect, Vec<crate::ogre::render::IntRect>) = match e.ui.frame(f) {
                Some(x) => (x.rect, x.children.iter().filter_map(|c| e.ui.frame(*c).map(|c| c.rect)).collect()),
                None => return Ok(None),
            };
            let max_y = kids.iter().map(|r| r.bottom()).max().unwrap_or(0) - own.y;
            let max_x = kids.iter().map(|r| r.right()).max().unwrap_or(0) - own.x;
            if let Some(x) = e.ui.frame_mut(f) {
                x.scroll_range_y = (max_y - own.h).max(0) as f32;
                x.scroll_range_x = (max_x - own.w).max(0) as f32;
            }
            Ok(Some(Vec::new()))
        }
        "ResetChildAnchor" | "IncreaseScrollChildRect" | "SetScrollChildRect" => Ok(None),
        "getCanMoveTopDistance" => floats(vec![e.ui.frame(f).map(|x| x.scroll_range_y + x.scroll_y).unwrap_or(0.0)]),
        "getCanMoveBottomDistance" => floats(vec![e.ui.frame(f).map(|x| x.scroll_range_y - x.scroll_y).unwrap_or(0.0)]),
        "setSlidingPlaneSize" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.slide_plane = (a.f32(0), a.f32(1));
            }
            Ok(Some(Vec::new()))
        }
        // whether the frame itself consumes wheel messages (scroll parents
        // forward them otherwise); the host routes the wheel by geometry
        "setDealMsg" => Ok(Some(Vec::new())),
        "setSlidingX" | "setSlidingY" => {
            let on = a.bool(0);
            if let Some(x) = e.ui.frame_mut(f) {
                if m == "setSlidingX" {
                    x.sliding_x = on;
                } else {
                    x.sliding_y = on;
                }
            }
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

/// `Slider` / `ProgressBar` methods.
fn slider(_lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(f) = frame_of(e, this) else { return Ok(None) };
    match m {
        "GetValue" => floats(vec![e.ui.frame(f).map(|x| x.slider_value).unwrap_or(0.0)]),
        "SetValue" => {
            let v = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.slider_value = v;
            }
            e.queue_call("__slider__", vec![crate::ogre::script_vm::PendingValue::Int(f as i64), crate::ogre::script_vm::PendingValue::Num(v as f64)]);
            Ok(Some(Vec::new()))
        }
        "GetMinValue" => floats(vec![e.ui.frame(f).map(|x| x.slider_min).unwrap_or(0.0)]),
        "GetMaxValue" => floats(vec![e.ui.frame(f).map(|x| x.slider_max).unwrap_or(0.0)]),
        "SetMinValue" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.slider_min = a.f32(0);
            }
            Ok(Some(Vec::new()))
        }
        "SetMaxValue" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.slider_max = a.f32(0);
            }
            Ok(Some(Vec::new()))
        }
        // the sensor GUI swaps the bar's background for the "reversed"
        // range (`ExchangeBkgWithPro`); the swapped look is not drawn
        "isExchangedBkgWithPro" => boolean(false),
        "ExchangeBkgWithPro" => Ok(Some(Vec::new())),
        "GetValueStep" => floats(vec![e.ui.frame(f).map(|x| x.slider_step).unwrap_or(1.0)]),
        "GetLastValue" => floats(vec![e.ui.frame(f).map(|x| x.slider_value).unwrap_or(0.0)]),
        "SetValue1" | "SetValue2" => Ok(None),
        _ => Ok(None),
    }
}

// ---- properties -------------------------------------------------------------

pub fn var_get(lua: &Lua, e: &mut Engine, class: &str, member: &str, this: Option<&Value>) -> crate::lua_bindings::R<Option<Value>> {
    let h = this.and_then(ScriptVm::take_handle);
    match (class, member, h.and_then(|h| e.object(h).cloned())) {
        ("LuaColorRGBA", "r", Some(crate::ogre::engine::Object::Colour(c))) => Ok(Some(Value::Number(c.r as f64))),
        ("LuaColorRGBA", "g", Some(crate::ogre::engine::Object::Colour(c))) => Ok(Some(Value::Number(c.g as f64))),
        ("LuaColorRGBA", "b", Some(crate::ogre::engine::Object::Colour(c))) => Ok(Some(Value::Number(c.b as f64))),
        ("LuaColorRGBA", "a", Some(crate::ogre::engine::Object::Colour(c))) => Ok(Some(Value::Number(c.a as f64))),
        ("ContactPerson", "name", _) | ("ContactPerson", "phone", _) => Ok(Some(Value::String(lua.create_string("")?))),
        ("tagRect_ToLua", m, Some(crate::ogre::engine::Object::Rect { left, top, right, bottom })) => {
            let v = match m {
                "m_nLeft" => left,
                "m_nTop" => top,
                "m_nRight" => right,
                "m_nBottom" => bottom,
                _ => return Ok(None),
            };
            Ok(Some(Value::Number(v as f64)))
        }
        _ => Ok(None),
    }
}

pub fn var_set(_lua: &Lua, e: &mut Engine, _class: &str, member: &str, this: Option<&Value>, value: &Value) -> bool {
    let Some(h) = this.and_then(ScriptVm::take_handle) else { return false };
    let num = match value {
        Value::Integer(i) => *i as f32,
        Value::Number(n) => *n as f32,
        _ => return false,
    };
    match e.object(h).cloned() {
        Some(crate::ogre::engine::Object::Colour(c)) => {
            let mut c = c;
            match member {
                "r" => c.r = num / 255.0,
                "g" => c.g = num / 255.0,
                "b" => c.b = num / 255.0,
                "a" => c.a = num / 255.0,
                _ => return false,
            }
            if let Some(slot) = e.objects.get_mut(h) {
                *slot = crate::ogre::engine::Object::Colour(c);
            }
            true
        }
        _ => false,
    }
}

/// Resolved text metrics of a RichText frame (its implicit font string).
fn rich_text_metrics(e: &mut Engine, f: crate::game::ui::FrameId) -> (f32, f32) {
    let fallback = e.ui.frame(f).map(|x| (x.rect.w as f32, x.rect.h as f32)).unwrap_or((0.0, 0.0));
    let Some(rid) = e.ui.frame(f).and_then(|x| x.regions.first().copied()) else { return fallback };
    let (text, font) = match e.ui.region(rid) {
        Some(crate::game::ui::Region { kind: crate::game::ui::RegionKind::FontString(fs), .. }) => (fs.text.clone(), fs.font.clone()),
        _ => return fallback,
    };
    let text = e.ui.resolve_text(&text, &e.defs).into_owned();
    let Some((font_id, px)) = e.ui.font(&mut e.fs, &font) else { return fallback };
    let w = e.ui.font_mgr.measure(font_id, &text, px);
    // wrap into the frame width to estimate lines and height
    let box_w = fallback.0.max(1.0);
    let lines = (w / box_w).ceil().max(1.0);
    (w.min(box_w), lines * px as f32)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::ui::{parse_color_str, Texture};

    #[test]
    fn colour_strings() {
        assert_eq!(parse_color_str("FF8000").to_rgba8(), [255, 128, 0, 255]);
        let a = Args::new(mlua::MultiValue::from_vec(vec![Value::Number(1.0), Value::Number(0.5), Value::Number(0.0), Value::Number(1.0)]));
        assert_eq!(colour_arg(&a, 0).to_rgba8(), [255, 128, 0, 255]);
    }

    #[test]
    fn texture_spec_parsing() {
        let mut e = crate::ogre::engine::Engine::new(std::path::Path::new("assets"), &std::env::temp_dir().join("mw-ui-impl"), true, true);
        let f = e.ui.create_frame("Frame", "ImplFrame", None, 10.0, 10.0, 0.0, 0.0);
        let r = e.ui.create_region(f, "ImplFrameTex", RegionKind::Texture(Texture::default()));
        set_texture(&mut e, r, "ui/mobile/texture/uitex2.xml", "x.png").unwrap();
        match &e.ui.region(r).unwrap().kind {
            RegionKind::Texture(t) => {
                assert_eq!((t.file.as_str(), t.uvname.as_str()), ("ui/mobile/texture/uitex2.xml", "x.png"));
            }
            _ => panic!(),
        }
        set_texture(&mut e, r, "ui/a.xml#b", "").unwrap();
        match &e.ui.region(r).unwrap().kind {
            RegionKind::Texture(t) => assert_eq!((t.file.as_str(), t.uvname.as_str()), ("ui/a.xml", "b")),
            _ => panic!(),
        }
        set_texture(&mut e, r, "items/icon1.png", "").unwrap();
        match &e.ui.region(r).unwrap().kind {
            RegionKind::Texture(t) => assert_eq!((t.file.as_str(), t.uvname.as_str()), ("items/icon1.png", "")),
            _ => panic!(),
        }
        assert!(frame_of(&e, Some(handles::frame(f))) == Some(f));
        assert!(region_of(&e, Some(handles::region(r))) == Some(r));
        assert!(frame_of(&e, Some(handles::region(r))).is_none());
        assert!(region_of(&e, Some(handles::frame(f))).is_none() && frame_of(&e, None).is_none());
        assert_eq!(FONT_DEFAULT, "BlackFont");
    }
}
