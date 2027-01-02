//! Bindings of the catalog's long tail: members of the client, account,
//! mod, custom-model, mob, player, UI and record classes that the first three
//! groups (`game_impls`, `system_impls`, `ui_impls`) do not handle.
//!
//! Every function returns `Ok(None)` when the member is not handled; the
//! dispatcher then records the stub. Members whose native behaviour depends
//! on a server, an SDK or a renderer feature this build does not have keep
//! a faithful *state* (what the script set can be read back) and report the
//! offline answer (`false` / `0` / `nil`), so the script flows complete.
//!
//! * root `ModelView` functions (`setActorPosition`, `setCameraLookAt`, …)
//!   are called on `<ModelView>` frames; the parameters live on the frame.
//! * `ClientMob:addAiTask*` records the task on the actor; the task behaviour
//!   itself is not simulated (see `ai::AiState::tasks`).
//! * `ModEditorManager:getXxxDefById` answer from the loaded `csvdef` tables;
//!   the editor's `add*` / `copy*` / `request*` members are offline no-ops.

use mlua::{Lua, Table, Value};

use super::system_impls::world_desc_record;
use super::values::{def_table_of_class, table_num, table_str, Args};
use super::{handle_value, new_record, Registry};
use crate::game::actor::ai::MobState;
use crate::game::event::EventValue;
use crate::game::ui::handles;
use crate::ogre::engine::{Engine, Object};
use crate::ogre::math::Vec3;
use crate::ogre::script_vm::ScriptVm;

pub type Out = std::result::Result<Option<Vec<Value>>, mlua::Error>;

// ---- helpers ----------------------------------------------------------------

fn one(v: Value) -> Out {
    Ok(Some(vec![v]))
}
fn ints(v: Vec<i32>) -> Out {
    Ok(Some(v.into_iter().map(|x| Value::Integer(x as i64)).collect()))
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
/// Nothing (a `void` native member).
fn noop() -> Out {
    Ok(Some(Vec::new()))
}
/// An empty Lua table (an empty native list).
fn empty_table(lua: &Lua) -> Out {
    one(Value::Table(lua.create_table()?))
}
/// `nil` — the native member returns no object in this state.
fn nil() -> Out {
    one(Value::Nil)
}
fn handle(lua: &Lua, e: &mut Engine, class: &'static str, obj: Object) -> Out {
    let h = e.alloc(class, obj);
    one(handle_value(lua, h)?)
}
/// A `csvdef` row object of `class` (`ItemDef`, `MonsterDef`, …).
fn def_row(lua: &Lua, e: &mut Engine, class: &'static str, id: i32) -> Out {
    match def_table_of_class(class) {
        Some(table) if e.defs.has_table(table) && e.defs.table(table).is_some_and(|t| t.exists(id)) => handle(lua, e, class, Object::DefRow { table, id }),
        _ => nil(),
    }
}
fn frame_of(e: &Engine, this: Option<u64>) -> Option<crate::game::ui::FrameId> {
    let h = this?;
    handles::frame_of(h).or(match e.object(h) {
        Some(Object::Frame(id)) => Some(*id),
        _ => None,
    })
}
fn region_of(e: &Engine, this: Option<u64>) -> Option<crate::game::ui::RegionId> {
    let h = this?;
    handles::region_of(h).or(match e.object(h) {
        Some(Object::Region(id)) => Some(*id),
        _ => None,
    })
}
/// The actor id of an `Object::Actor` handle; the `CurMainPlayer`
/// singleton (`Object::Player`) addresses the main player's actor.
fn actor_of(e: &Engine, this: Option<u64>) -> Option<u32> {
    match this.and_then(|h| e.object(h)) {
        Some(Object::Actor(id)) => Some(*id),
        Some(Object::Player) | Some(Object::Class("PlayerAttrib")) => e.actors.main_player().map(|p| p.id),
        _ => None,
    }
}
/// Record table (`this` of a data class such as `BuddyInfo`).
fn record_of(this: Option<&Value>) -> Option<Table> {
    match this {
        Some(Value::Table(t)) => Some(t.clone()),
        _ => None,
    }
}
#[allow(dead_code)]
fn rect_values(lua: &Lua, r: &crate::ogre::render::IntRect) -> mlua::Result<Value> {
    let t = lua.create_table()?;
    t.raw_set("left", r.x)?;
    t.raw_set("top", r.y)?;
    t.raw_set("right", r.x + r.w)?;
    t.raw_set("bottom", r.y + r.h)?;
    Ok(Value::Table(t))
}

// ---- entry point ------------------------------------------------------------

pub fn call(lua: &Lua, e: &mut Engine, module: &str, member: &str, this: Option<&Value>, args: &Args) -> Out {
    let this_h = this.and_then(ScriptVm::take_handle);
    // `body:attachUIModelView(view, slot, …)` / `body:detachUIModelView(view)` are
    // answered the same way for every body class: the view frame remembers the
    // attachment, and the preview draws the player model into it
    // (`Engine::draw_model_views`)
    if matches!(member, "attachUIModelView" | "detachUIModelView") {
        if let Some(f) = frame_of(e, args.handle(0).or(this_h)) {
            if let Some(x) = e.ui.frame_mut(f) {
                if member == "attachUIModelView" {
                    x.model.attached.push(u64::MAX);
                } else {
                    x.model.attached.clear();
                }
            }
            return boolean(true);
        }
    }
    match module {
        "" | "(root)" => root(lua, e, this_h, member, args),
        "ClientManager" => client_manager(lua, e, member, args),
        "ClientAccountMgr" => account(lua, e, member, args),
        "AccountData" => account_data(lua, e, member, args),
        "BuddyInfo" => buddy_info(lua, record_of(this), member),
        "ClientBuddyMgr" => buddies(lua, e, member, args),
        "ClientCSOWorld" => ow_world(lua, e, member, args),
        "ClientCSMgr" => cs(lua, e, member, args),
        "PlatformSdkManager" => sdk(lua, e, member, args),
        "GVoiceManager" => voice(lua, e, member, args),
        "HttpFileUpDownMgr" => http_updown(lua, e, member, args),
        "ModEditorManager" => mod_editor(lua, e, member, args),
        "ModManager" => mods(lua, e, member, args),
        "CustomModelMgr" => custom_models(lua, e, member, args),
        "DefManager" => defs(lua, e, member, args),
        "ClientMob" | "ActorHorse" | "ActorGiant" | "ActorHalfGiant" | "ActorBall" | "ActorBoat" | "ActorRocket" | "ActorTrainCar" | "ActorRiverLantern" | "ActorBoss" | "ActorBuff" | "ActorContainerMob" | "ActorLocoMotion" | "ActorTrader" | "ActorVision" => {
            match actor_of(e, this_h) {
                Some(id) => mob(lua, e, id, module, member, args),
                None => Ok(None),
            }
        }
        "ActorBody" | "UIActorBodyMgr" => actor_body(lua, e, member, args),
        "ClientActor" | "ActorLiving" | "ActorAttrib" | "LivingAttrib" | "PlayerAttrib" | "MobAttrib" => match actor_of(e, this_h) {
            Some(id) => actor_extra(lua, e, id, module, member, args),
            // the lobby has no actor yet: the body members answer like an
            // empty preview body instead of a stub
            None if matches!(member, "attachUIModelView" | "detachUIModelView" | "getBody" | "getUIViewBody" | "playBodyEffect" | "stopBodyEffect" | "playParticles" | "playAvatarParticles" | "dropItem" | "findFarBlock" | "findNearestBlockFast") => actor_body(lua, e, member, args),
            None => Ok(None),
        },
        "ClientPlayer" | "PlayerControl" => player_extra(lua, e, module, member, args),
        "BackPack" => backpack(lua, e, member, args),
        "WorldFurnace" | "WorldFurnaceOxy" => match member {
            "getHeatPercent" | "getMeltTicksPercent" | "getOxyPercent" => floats(vec![0.0]),
            _ => Ok(None),
        },
        "ClientWorldContainer" | "WorldContainer" => match member {
            "getText" => string(lua, ""),
            _ => Ok(None),
        },
        "SurviveGame" | "ClientGame" | "MainMenuStage" | "SimpleLoadingStage" => game(lua, e, member, args),
        "GameEventQue" => events(lua, e, member, args),
        "CutScenesMgr" => match member {
            "playCutScene" | "setCameraTransform" | "translateCamera" | "moveActor" => noop(),
            "lerpCamera" => boolean(true),
            "spawnNoAIMob" => {
                let def = args.i32(0);
                let pos = Vec3::new(args.f32(1), args.f32(2), args.f32(3));
                let id = e.actors.spawn_monster(def, &format!("actor {}", def), pos, &e.defs);
                if let Some(x) = e.actors.get_mut(id) {
                    x.ai.enabled = false;
                }
                handle(lua, e, "ClientMob", Object::Actor(id))
            }
            _ => Ok(None),
        },
        "ClientActorMgr" => match member {
            "throwItemMotion" => noop(),
            _ => Ok(None),
        },
        "World" => world(lua, e, member, args),
        "WorldManager" => world_manager(lua, e, member, args),
        "WorldRenderer" | "TerrainPrewView" | "TerrainMonsterPreview" => world_renderer(lua, e, member, args),
        "LuaInterface" => lua_interface(lua, e, this_h, member, args),
        "RecordPkgManager" => record(lua, e, member, args),
        "SnapshotMgr" | "SnapshotForPC" | "SnapshotForShare" => snapshot(lua, e, this_h, module, member, args),
        "MapMarkingMgr" => map_marks(lua, e, member, args),
        "DebugDataMgr" => debug(lua, e, member, args),
        "CameraConfig" => camera_config(lua, e, this_h, member, args),
        "HomeChest" => home_chest(lua, e, member, args),
        "QRCode" | "TApmManager" => match member {
            "EncodeStringToPngFile" | "markLevelLoad" => boolean(true),
            _ => Ok(None),
        },
        "NpcPlotDef" | "NpcPlotDef::ConditionDef" | "DialogueDef" | "AnswerDef" | "NpcTaskDef" | "NpcTaskDef::TaskContentDef" | "NpcTaskDef::TaskRewardDef" | "ItemDef" | "ItemSkillDef" | "ItemSkillDef::SkillFuncionsDef" | "HorseDef" | "MonsterDef" | "TaskInfo" | "VipInfo" | "TaskContent" | "EnchantDef" | "ChestTreeInfo" | "WorldBackupInfo" => {
            record_methods(lua, e, module, record_of(this), this_h, member, args)
        }
        // UI: everything that is not a region or frame method of its own class
        "Frame" | "LayoutFrame" | "UIObject" | "Button" | "CheckButton" | "Slider" | "ScrollFrame" | "SlidingFrame" | "ListViewFrame" | "MultiEditBox" | "EditBox" | "LineShape" | "LineFrame" | "ListBox" | "IconBar" | "HollowShade" | "Texture" | "FrameManager" | "UIFrameMgr" | "Model" | "ModelView" | "DoubleSlider" | "DrawLineFrame" | "SlidingScaleFrame" | "RichText" | "ProgressBar" | "StatusBar" => ui(lua, e, this_h, module, member, args),
        _ => Ok(None),
    }
}

// ---- root functions -----------------------------------------------------------

fn root(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    // `<ModelView>` frames: the preview parameters live on the frame
    if let Some(f) = frame_of(e, this) {
        let r: Out = match m {
            "setActorPosition" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.actor_pos = (a.f32(0), a.f32(1), a.f32(2));
                }
                noop()
            }
            "getActorPosition" => match e.ui.frame(f) {
                Some(x) => floats(vec![x.model.actor_pos.0, x.model.actor_pos.1, x.model.actor_pos.2]),
                None => Ok(None),
            },
            "setCameraLookAt" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.camera_pos = (a.f32(0), a.f32(1), a.f32(2));
                    x.model.look_at = (a.f32(3), a.f32(4), a.f32(5));
                }
                noop()
            }
            "setCameraPosition" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.camera_pos = (a.f32(0), a.f32(1), a.f32(2));
                }
                noop()
            }
            "setCameraWidthFov" | "setWidthFov" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.width_fov = a.f32(0);
                }
                noop()
            }
            "getCameraWidthFov" => match e.ui.frame(f) {
                Some(x) => floats(vec![x.model.width_fov]),
                None => Ok(None),
            },
            "setRotateAngle" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.rotate_angle = a.f32(0);
                }
                noop()
            }
            "setScale" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    let s = a.f32(0);
                    x.model.scale = (s, if a.len() > 1 { a.f32(1) } else { s }, if a.len() > 2 { a.f32(2) } else { s });
                }
                noop()
            }
            "attachUIModelView" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.attached.push(a.int(0).max(0) as u64);
                }
                boolean(true)
            }
            "detachUIModelView" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.attached.clear();
                }
                noop()
            }
            "playActorAnim" | "setAnim" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.anim = a.str(0);
                }
                noop()
            }
            "stopActorAnim" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.anim.clear();
                }
                noop()
            }
            "addBackgroundEffect" | "playEffect" | "playEffectInRoleFront" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.model.effects.push(a.str(0));
                }
                integer(e.ui.frame(f).map(|x| x.model.effects.len()).unwrap_or(0) as i32)
            }
            "stopEffect" | "removeEffect" | "removeBackgroundEffect" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    let name = a.opt_str(0);
                    if name.as_deref().is_none_or(|n| n.is_empty()) {
                        x.model.effects.clear();
                    } else if let Some(n) = name {
                        x.model.effects.retain(|e| *e != n);
                    }
                }
                noop()
            }
            "getModelView" | "GetModelView" => integer(1),
            // `view:getActorbody()` — the preview body attached to a
            // `<ModelView>` frame (skin editor, lobby role view, shop). The
            // offline body is the shared empty ActorBody object.
            "getActorbody" | "getUIViewBody" => handle(lua, e, "ActorBody", Object::Class("ActorBody")),
            // display offset of the frame (drag feedback of sliding lists)
            "SetDispPos" | "setDispPos" => {
                if let Some(x) = e.ui.frame_mut(f) {
                    x.disp = (a.f32(0), a.f32(1));
                    x.rect_dirty = true;
                }
                noop()
            }
            "GetStartDispPos" | "getStartDispPos" => match e.ui.frame(f) {
                Some(x) => floats(vec![x.disp.0, x.disp.1]),
                None => Ok(None),
            },
            "GetAccurateViewLines" | "getAccurateViewLines" => integer(1),
            // relayout of one frame (`LayoutFrame:UpdateLayout()`), drag feedback
            "UpdateLayout" | "CalAbsRect" => {
                e.ui.mark_frame_dirty(f);
                e.ui.layout_dirty = true;
                noop()
            }
            "UIEndDrag" | "UIStartDrag" | "UIDragging" => noop(),
            // slider-style setters the scripts call on a "root" receiver that
            // has no frame in this state (the works pages' page sliders)
            "SetValue1" | "SetValue2" => noop(),
            _ => Ok(None),
        };
        if r.is_ok_and_some() {
            return r;
        }
    }
    // frame-level text helpers the scripts also call on frames
    if let Some(f) = frame_of(e, this) {
        let r = frame_text(lua, e, f, m, a)?;
        if r {
            return noop();
        }
    }
    // the remaining frame members (`SetAngle`, `SetValueStep`, …)
    if this.is_some() {
        let out = ui(lua, e, this, "(root)", m, a)?;
        if out.is_some() {
            return Ok(out);
        }
    }
    match m {
        // world camera helpers without an object
        "setCameraLookAt" => {
            let (x, y, z) = (a.f32(0), a.f32(1), a.f32(2));
            e.camera.target = Vec3::new(x, y, z);
            noop()
        }
        "setCameraWidthFov" => {
            e.camera.config.fov = a.f32(0);
            noop()
        }
        "setCameraPosition" => {
            let p = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            let d = p - e.camera.target;
            let len = d.length();
            if len > 0.01 {
                // inverse of `Vec3::from_yaw_pitch` (yaw around Y, pitch up)
                let yaw = d.x.atan2(d.z).to_degrees();
                let pitch = (d.y / len).clamp(-1.0, 1.0).asin().to_degrees();
                e.camera.set_yaw(yaw);
                e.camera.set_pitch(pitch);
                e.camera.set_distance(len);
            }
            noop()
        }
        "UIEndDrag" | "UIStartDrag" | "UIDragging" | "UpdateLayout" => noop(),
        // effects: rendered by the particle system (world or screen space)
        "playEffect" | "addBackgroundEffect" | "addGlobalEffect" | "removeGlobalEffect" | "playBlockBreakParticles" | "playBlockHitParticles" | "playRain" | "playSnow" | "stopRain" | "stopSnow" | "removeEffect" => {
            let nums: Vec<f32> = (0..a.len()).filter(|&i| a.opt_str(i).is_none()).map(|i| a.f32(i)).collect();
            let name = (0..a.len()).find_map(|i| a.opt_str(i));
            let kind = match m {
                "playEffect" => "world",
                "playBlockBreakParticles" => "break",
                "playBlockHitParticles" => "hit",
                "playRain" | "playSnow" | "stopRain" | "stopSnow" => "weather",
                "addBackgroundEffect" => "screen",
                "addGlobalEffect" => "fog",
                _ => "none",
            };
            if kind == "weather" {
                let weather = if m == "playRain" { Some("rain") } else if m == "playSnow" { Some("snow") } else { None };
                e.effect("weather", &[], weather);
            } else if kind != "none" {
                e.effect(kind, &nums, name.as_deref());
            }
            noop()
        }
        _ => Ok(None),
    }
}

/// `SetTextColor` & co. on a frame: the frame text and every `FontString`
/// region of it take the value. Returns whether `m` was handled.
fn frame_text(lua: &Lua, e: &mut Engine, f: crate::game::ui::FrameId, m: &str, a: &Args) -> mlua::Result<bool> {
    match m {
        "SetTextColor" | "SetFontType" | "SetShadowColor" | "SetTextFont" | "SetFont" | "SetFontSize" | "SetLineWidth" | "SetLineHeight" | "SetWordWrap" | "SetJustH" | "SetJustV" | "SetLineSpacing" => {}
        _ => return Ok(false),
    }
    if m == "SetTextColor" {
        let c = super::values::colour_arg(a, 0);
        if let Some(x) = e.ui.frame_mut(f) {
            x.text_color = c;
            let regions = x.regions.clone();
            for r in regions {
                if let Some(reg) = e.ui.region_mut(r) {
                    if let crate::game::ui::RegionKind::FontString(fs) = &mut reg.kind {
                        fs.color = c;
                    }
                }
            }
        }
    } else if m == "SetFontType" {
        let name = a.str(0);
        if let Some(x) = e.ui.frame_mut(f) {
            let regions = x.regions.clone();
            for r in regions {
                if let Some(reg) = e.ui.region_mut(r) {
                    if let crate::game::ui::RegionKind::FontString(fs) = &mut reg.kind {
                        fs.font = name.clone();
                    }
                }
            }
        }
    }
    let _ = lua;
    Ok(true)
}

trait OkAndSome {
    fn is_ok_and_some(&self) -> bool;
}
impl OkAndSome for Out {
    fn is_ok_and_some(&self) -> bool {
        matches!(self, Ok(Some(_)))
    }
}

// ---- ClientManager ---------------------------------------------------------------

fn client_manager(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // the about page shows the build time of the native library
        "getClientBuildTime" => string(lua, ""),
        // statistics endpoints of the retired servers: counted, not sent
        "statisticsGameEvent" | "statisticsGamePurchaseMiniCoin" | "statisticsCreateRoom" | "statisticsGameChooseRole" | "statisticsJoinRoom" | "statisticsJoinRoomSucceed" | "statisticsMiniworksDownMap" | "statisticsOnChargeSuccess" | "AppsFlyerStatisticsGameEvent" | "postStatisticsData" | "sendStatistics" | "logFabric" | "clientLog" => {
            let text = a.values().iter().map(|v| crate::ogre::script_vm::lua_tostring(v)).collect::<Vec<_>>().join(" ");
            e.misc.statistics.push(format!("{} {}", m, text));
            if e.misc.statistics.len() > 256 {
                e.misc.statistics.remove(0);
            }
            e.log().debug("stats", format!("{} {}", m, text));
            noop()
        }
        "getStatistics" => string(lua, &e.misc.statistics.join("\n")),
        "playSound2D" | "playStoreSound2D" | "playSound" | "playUISound" => {
            let name = a.str(0);
            let crate::ogre::engine::Engine { sound, fs, .. } = &mut *e;
            let _ = sound.play_2d_loaded(fs, &name, a.bool(1), 1.0);
            noop()
        }
        "stopSound2D" => {
            e.sound.stop_all();
            noop()
        }
        "gameExit" => {
            e.log().info("ClientMgr", "gameExit requested by script");
            e.running = false;
            noop()
        }
        "clickCopy" => {
            e.misc.clipboard = a.str(0);
            boolean(true)
        }
        "getClipString" => string(lua, &e.misc.clipboard),
        // SDK: no SDK is linked, every call is a logged no-op
        "sdkLogin" | "sdkLogout" | "sdkSwitch" | "sdkForum" | "sdkGameCenter" | "sdkAdvertisementsOnClick" | "sdkAdvertisementsShow" | "InitAdvertisementsSDK" | "reqSdkAD" | "AdvertisementsPreLoad" | "AdvertisementsLoadStatus" | "OpenMyie" | "RequestReview" | "moreGameEgame" | "jumpToOppoGameCenter" | "startOnlineShare" | "pullTPApp" | "omletDeepLink" | "sdkAccountBinding" | "setSdkFloatMenu" | "timeAntiaddictionStartup" | "takeARCameraAvatar" | "showImagePicker" | "ScreenCaptureCallback" | "clearThumbFile" | "debugBreak" | "startUpdate" | "setDownloadStop" | "zipAndUploadSpecFile" | "BeginDownloadAllFile" | "DownLoadModFile" | "saveUserAccountInfo" | "setPayExtendParamsToSdk" | "setPayExtendParamsByQQ" | "setSdkRoleInfo" | "setStartingRoom" | "setIsARMode" | "setMinimapRenderMode" | "hideCameraBackground" | "getDataFiles" | "getShareLink" => {
            match m {
                "setDownloadStop" => e.misc.download_stop = a.bool(0),
                "setIsARMode" => e.misc.ar_mode = a.bool(0),
                "setMinimapRenderMode" => e.misc.minimap_render_mode = a.i32(0),
                "setStartingRoom" => e.misc.starting_room = a.bool(0),
                "setPayExtendParamsToSdk" | "setPayExtendParamsByQQ" => e.misc.pay_extend = a.str(0),
                _ => {}
            }
            e.log().debug("sdk", format!("{} (no SDK linked)", m));
            match m {
                "sdkLogin" | "sdkLogout" | "sdkSwitch" | "InitAdvertisementsSDK" | "reqSdkAD" | "AdvertisementsPreLoad" | "startOnlineShare" | "takeARCameraAvatar" | "showImagePicker" | "RequestReview" | "sdkForum" | "sdkGameCenter" | "OpenMyie" | "moreGameEgame" | "jumpToOppoGameCenter" | "pullTPApp" | "omletDeepLink" | "sdkAccountBinding" | "zipAndUploadSpecFile" | "BeginDownloadAllFile" | "DownLoadModFile" => boolean(true),
                "sdkAdvertisementsOnClick" | "sdkAdvertisementsShow" => integer(1001),
                "AdvertisementsLoadStatus" => integer(0),
                "getShareLink" => string(lua, ""),
                _ => noop(),
            }
        }
        "getImsi" | "getDeviceToken" | "getDeviceVender" => string(lua, ""),
        "getDeviceID" => string(lua, &e.device_id),
        "GetPCDesktopDir" | "getDesktopDir" => string(lua, &e.stdio_root),
        "IsAllFileDownloadComplete" | "IsLoadCompleted" | "isLoadCompleted" | "isSdkToStartGame" | "IsModExisted" | "CheckAppExist" => boolean(true),
        "IsNeedAntiAddictionTip" | "isActivationCodeRewardEnabled" | "isSharingOWorld" | "isShareEnabled" => boolean(false),
        "getAudit" | "getAdult" => integer(1),
        "getNoticeType" => integer(0),
        "getWorldidByIntentFromowid" => integer(0),
        "getGameHotkey" => integer(e.misc.game_hotkey),
        "setGameHotkey" => {
            e.misc.game_hotkey = a.i32(0);
            noop()
        }
        "getSdkAdvertisementsInfo" => {
            let t = lua.create_table()?;
            t.raw_set("adType", 0)?;
            t.raw_set("adId", "")?;
            one(Value::Table(t))
        }
        "WriteMemFile" => {
            let name = a.str(0);
            let data = match a.get(1) {
                Some(Value::String(s)) => s.as_bytes().to_vec(),
                Some(v) => crate::ogre::script_vm::lua_tostring(v).into_bytes(),
                None => Vec::new(),
            };
            e.mem_files.insert(name, data);
            boolean(true)
        }
        "ReadMemFile" => match e.mem_files.get(&a.str(0)) {
            Some(d) => one(Value::String(lua.create_string(d.as_slice())?)),
            None => nil(),
        },
        "getEnterParam" => string(lua, ""),
        "appalyGameSetData" | "applyGameSetData" | "EndTraceRoute" | "StartTraceRouteInfo" => noop(),
        "GetAllModFileSumSize" => integer(0),
        _ => Ok(None),
    }
}

// ---- account / buddies / rooms -----------------------------------------------

fn buddy_record(lua: &Lua, b: &crate::game::account::BuddyInfo, e: &Engine) -> mlua::Result<Value> {
    let t = new_record(lua, "BuddyInfo")?;
    t.raw_set("uin", b.uin)?;
    t.raw_set("nickname", b.nick.as_str())?;
    t.raw_set("online", b.online)?;
    t.raw_set("level", b.level)?;
    t.raw_set("vip", b.vip)?;
    t.raw_set("worldid", b.world_id)?;
    t.raw_set("model", e.account.role_model)?;
    t.raw_set("skin", e.account.data.skin)?;
    Ok(Value::Table(t))
}

fn room_record(lua: &Lua, r: &crate::game::account::RoomDesc) -> mlua::Result<Value> {
    let t = new_record(lua, "RoomDesc")?;
    t.raw_set("hostuin", r.host_uin)?;
    t.raw_set("hostnick", r.host_nick.as_str())?;
    t.raw_set("worldid", r.world_id)?;
    t.raw_set("worldname", r.world_name.as_str())?;
    t.raw_set("mapid", r.map_id)?;
    t.raw_set("playernum", r.players)?;
    t.raw_set("maxplayernum", r.max_players)?;
    t.raw_set("ping", r.ping)?;
    t.raw_set("createtime", r.create_time)?;
    t.raw_set("haspassword", r.has_password)?;
    t.raw_set("gameLabel", r.game_label)?;
    Ok(Value::Table(t))
}

fn account(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // language of the current archive (a hot-update era setting); offline
        // it falls back to the configured game language
        "getArchiveLang" => integer(e.manager.game_data.get("lang").copied().unwrap_or(0)),
        // the world being played right now (replay theater / archive pages)
        "getCurWorldDesc" => {
            let d = e.account.find_world_desc(e.world.desc.owid).cloned().unwrap_or_else(|| e.world.desc.clone());
            let t = world_desc_record(lua, e, &d)?;
            one(Value::Table(t))
        }
        // the nearby-players switch of the room list (no nearby list offline)
        "setNearbySwitch" => noop(),
        "getNearbySwitch" => boolean(false),
        // a world description of one of the account's own worlds
        "findWorldDesc" | "getAttentionWorldDesc" | "getWarchOwDesc" => match e.account.find_world_desc(a.int(0)) {
            Some(d) => {
                let t = world_desc_record(lua, e, d)?;
                one(Value::Table(t))
            }
            None => nil(),
        },
        "getIthRoom" => match e.account.ith_room(a.i32(0)) {
            Some(r) => {
                let v = room_record(lua, r)?;
                one(v)
            }
            None => nil(),
        },
        "getNumRoom" => integer(e.account.num_room()),
        "getNumHotRoom" => integer(e.account.num_hot_room()),
        "getHotRoomDesc" => nil(),
        "getCurHostRoom" => integer(0),
        "getForeRoomUin" => integer(0),
        "setForeRoomUin" => {
            e.account.fore_room_uin = a.int(0);
            noop()
        }
        "clearRoomList" | "clearHotRoomList" | "clearWatchOW" | "clearAttentionOW" | "clearExceptOW" => noop(),
        "delRoom" => boolean(e.account.del_room(a.int(0))),
        "createRoom" => {
            let r = crate::game::account::RoomDesc { host_uin: e.account.data.uin, host_nick: e.account.data.nick.clone(), world_id: a.int(1), world_name: a.str(2), ..Default::default() };
            e.account.add_room(r);
            boolean(true)
        }
        // room / world server requests: no server answers offline
        "requestRoomList" | "requestRoomListByUin" | "requestRoomListByCollect" | "requestHotRoomList" | "requestJoinWorld" | "requestConnectWorld" | "requestDownWorld" | "requestAbortOpenWorld" | "requestContinueOpenWorld" | "requestPauseOpenWorld" | "requestLockOWorld" | "requestRoomKickPlayer" | "sendToClientKickInfo" | "loginRoomServer" | "logoutRoomServer" | "ReqReEnterRoom" | "requestEnterGame" | "requestEnterGame2New" | "requestEnterGameByOpenstring" | "requestEnterWorld" | "requestLoadWorld" | "requestOpenOWorld" | "requestMemoOWorld" | "requestChangeOWorldName" | "requestDeleteWorld" | "pauseDownloadWorld" | "continueDownloadWorld" | "requestShareGiftInfo" | "uniAchievementFinish" | "onRoomModsUploaded" | "onRoomThumbnailUploaded" | "uploadRoomMods" | "uploadRoomThumbnail" | "performResumeUpdateMyWorldList" | "addLoadWorldData" | "delLoadWorldData" | "onSyncMyWorldFromServer" | "onSyncMyWorldFromServerFinish" | "addOWScore" | "addFeedBack" | "delOwComment" | "removeFans" | "addAttentionIds" | "removeAttentionIds" | "respSearchMap" | "requestBuddyChg" | "sendPrivateChat" => {
            e.log().debug("account", format!("{} (offline: no server)", m));
            match m {
                "loginRoomServer" | "logoutRoomServer" | "checkRoomServerLogin" | "tryRoomServerLoginHttp" => boolean(false),
                "requestRoomList" | "requestRoomListByUin" | "requestRoomListByCollect" | "requestHotRoomList" => integer(0),
                _ => noop(),
            }
        }
        "checkRoomServerLogin" | "tryRoomServerLoginHttp" => boolean(false),
        "isExistMod" | "canEditMod" | "needGetRoomPic" | "isOWSnapLocked" => boolean(false),
        "setOWSnapLock" => noop(),
        "getModDescByUUID" => nil(),
        "GetNotDefaultModMaterialUUID" => string(lua, ""),
        "getFansInfo" => empty_table(lua),
        "getFansNum" | "getFansMsgNum" | "getAchievementPoints" | "getAchievementFinishNum" | "getNumOwCommentList" | "getOffsetOwComment" | "getAttentionOwNum" | "getWatchOwNum" | "getSearchedMapNum" | "getSearchMapResult" | "getRoomListEarliestCreateTime" | "getSelfPing" => integer(0),
        "getFeedBack" | "getOwCommentInfo" | "getWatchOWOffset" => nil(),
        "getRSLatestVersion" | "getRSMaxVersion" | "getRSMinVersion" => integer(crate::CLIENT_VERSION),
        "isGradeOW" | "isSearchMapFinished" | "isSameDay" | "isSameWeek" => boolean(false),
        "initHistoryData" | "addMyChat" => noop(),
        "findRoom" => nil(),
        "parseUIInXml" => {
            let path = a.str(0);
            if !path.is_empty() {
                let mut fs = std::mem::take(&mut e.fs);
                let r = e.ui.load_xml(&mut fs, &path);
                e.fs = fs;
                match r {
                    Ok(load) => {
                        e.pending_onload.push_back((path, load));
                    }
                    Err(err) => e.log().error("xml", format!("{}: {}", path, err)),
                }
            }
            noop()
        }
        "parseLuaFileInXml" => {
            let path = a.str(0);
            if !path.is_empty() {
                e.pending_xml.push_back(path);
            }
            noop()
        }
        _ => Ok(None),
    }
}

fn account_data(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let d = &mut e.account.data;
    match m {
        "getHorseLevel" => integer(0),
        "getVipInfo" => {
            let t = new_record(lua, "VipInfo")?;
            t.raw_set("vipLevel", d.vip_level)?;
            t.raw_set("vipType", d.vip_type)?;
            t.raw_set("vipExp", 0)?;
            one(Value::Table(t))
        }
        "getAlreadyBuyNum" => integer(e.misc.already_buy.get(&a.str(0)).copied().unwrap_or(0)),
        "addAlreadyBuyNum" => {
            let k = a.str(0);
            *e.misc.already_buy.entry(k).or_insert(0) += a.i32(1).max(1);
            noop()
        }
        "isPaying" => boolean(d.is_paying),
        "getNickModifyCost" => integer(e.misc.nick_modify_cost),
        "getFirstSeventDayGift" => boolean(a.i32(0) >= 0 && (a.i32(0) as usize) < d.first_seven_day.len() && d.first_seven_day[a.i32(0) as usize] > 0),
        "getFirstSeventDayTimeGift" => integer(0),
        "getActivityGift" | "getActivityGiftTime" => integer(0),
        "isActivity" => boolean(false),
        "setMiniBean" => {
            d.wallet.mini_bean = a.int(0);
            noop()
        }
        "getOWHighestScore" => integer(d.wallet.ow_score),
        "notifyServerClearCharge" | "setPayExtendParamsToServer" | "OperationAccountItem" | "OperationVipInfo" => noop(),
        _ => Ok(None),
    }
}

/// Methods of a `BuddyInfo` record (`this` is the record table).
fn buddy_info(lua: &Lua, this: Option<Table>, m: &str) -> Out {
    let Some(t) = this else { return nil() };
    match m {
        "getUin" => integer(table_num(&t, "uin") as i64),
        "getNickName" | "getNickname" => string(lua, &table_str(&t, "nickname")),
        "getWorldDesc" => match t.raw_get::<Option<Table>>("worlddesc")? {
            Some(w) => one(Value::Table(w)),
            None => nil(),
        },
        "getWorldNum" => integer(0),
        "getModel" => integer(table_num(&t, "model") as i64),
        "getSkinMode" | "getSkinModel" => integer(table_num(&t, "skin") as i64),
        "getOnline" => boolean(table_num(&t, "online") != 0.0),
        "getLevel" => integer(table_num(&t, "level") as i64),
        "getVip" => integer(table_num(&t, "vip") as i64),
        "delete" => noop(),
        _ => Ok(None),
    }
}

fn buddies(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // no chat cache offline (the login flow calls it on entering the lobby)
        "getOfflineChat" => nil(),
        // the friend list request: (code, data) — empty list offline; the
        // callers reset `friendservice.myfrienduins` right after
        "query_friend_list" => {
            // (code, data): the callers concatenate `code` and iterate `data`
            let t = lua.create_table()?;
            Ok(Some(vec![Value::Integer(200), Value::Table(t)]))
        }
        // new-chat poll: (code, uin list) — nothing new offline
        "friend_check_newchat" => {
            let t = lua.create_table()?;
            Ok(Some(vec![Value::Integer(0), Value::Table(t)]))
        }
        "getBuddyDetail" | "getBuddyDetailByUin" => match e.account.buddy(a.int(0)) {
            Some(b) => {
                let v = buddy_record(lua, b, e)?;
                one(v)
            }
            None => nil(),
        },
        "getBuddyDetailByYvID" | "getWatchBuddyInfo" | "getBuddyFindInfo" | "getCloseBuddy" | "getNormalBuddy" => nil(),
        "getNumCloseBuddy" | "getNumNormalBuddy" | "getBuddyFindNum" | "getChatMsgNum" | "getChatMsgNumForUin" | "getChatNoReadMsgNumForUin" | "getCreditNumToday" | "getNewChatType" => integer(0),
        "isNewChatUin" => boolean(false),
        "removeNewChatUin" | "ClearWatchBuddy" | "clearCurChatBuddyNoReadNum" | "clearNoReadMsgForUin" | "answerAddBuddy" | "addFriendChat" => noop(),
        "getFriendChat" | "getChatMsg" => empty_table(lua),
        _ => Ok(None),
    }
}

fn ow_world(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let _: (&Lua, &mut Engine) = (&*lua, &mut *e);
    match m {
        "onGameEvent" => noop(),
        "getWorldBackupInfo" | "loadWorldBackupInfos" => nil(),
        "checkWorldHasBackup" | "createWorldBackup" | "deleteWorldBackup" | "resotreWorldBackup" | "restoreWorldBackup" => boolean(false),
        "DownloadMap" | "ContinueDownloadMap" | "PauseDownloadMap" | "addDownloadServer" | "reqSetMapBlack" | "reqSetMapChosen" | "onSyncMyWorldFromServer" | "onSyncMyWorldFromServerFinish" => {
            let _ = a;
            boolean(false)
        }
        _ => Ok(None),
    }
}

fn cs(lua: &Lua, e: &mut Engine, m: &str, _a: &Args) -> Out {
    match m {
        "onSwitchAccountSucceed" => noop(),
        "beforeSwitchAccount" => boolean(true),
        "getWorldType" => integer(0),
        _ => {
            let _ = (lua, e);
            Ok(None)
        }
    }
}

fn sdk(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "BrowserShowWebpage" | "openWebpage" => {
            e.log().info("sdk", format!("open webpage {} (no browser offline)", a.str(0)));
            boolean(false)
        }
        "getTpLoginAccountParams" => string(lua, ""),
        "shareToQQ" | "shareToWechat" | "shareToSina" | "shareToQQZone" | "shareToGooglePlus" | "shareToFacebook" | "shareToTwitter" | "openQQBuLuo" | "addQQFriend" | "openQQVip" | "payToNew" | "payToNew2" | "showShareUI" => {
            e.log().debug("sdk", format!("{} (no SDK linked)", m));
            boolean(false)
        }
        "GetContactPerson" => nil(),
        "QueryContactPersons" => empty_table(lua),
        "ShowCameraQRScanner" | "scanQRCode" => boolean(false),
        // foldable-screen detection (the shop rearranges a few panels on
        // such devices); the desktop build is a regular screen
        "isCollapsableDevice" => boolean(false),
        _ => Ok(None),
    }
}

fn voice(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let _: (&Lua, &mut Engine, &Args) = (&*lua, &mut *e, a);
    match m {
        "init" | "joinVoiceRoom" | "changeNationalRole" | "sendToHostVoice" | "sendToClientChangeRole" => boolean(false),
        "isJoinRoom" | "isInit" | "isNationalVoice" => boolean(false),
        "quitRoom" => noop(),
        _ => Ok(None),
    }
}

fn http_updown(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let _ = (lua, e);
    match m {
        "downloadFile" | "uploadFile" => {
            let _ = a;
            integer(-1)
        }
        "setDownloadSpeed" | "stopTask" => noop(),
        "getTaskProgress" => integer(0),
        "getTaskRespCode" => integer(0),
        "getTaskRespString" => string(lua, ""),
        _ => Ok(None),
    }
}

// ---- mods / custom models / defs ---------------------------------------------

/// The def class a `ModEditorManager:getXxxDefById` / `DefManager:getXxxDef`
/// member names, or `None` when it does not name one.
fn def_class_of(member: &str) -> Option<&'static str> {
    let base = member.strip_prefix("get")?;
    let base = base.strip_suffix("ById").or_else(|| base.strip_suffix("ByID")).or_else(|| base.strip_suffix("ByIndex")).or_else(|| base.strip_suffix("ByUUID")).unwrap_or(base);
    let reg = Registry::get();
    reg.class_named(base)
        .or_else(|| reg.class_named(&format!("{}Def", base)))
        .or_else(|| reg.class_named(&format!("{}Def", base.trim_end_matches("Def"))))
}

/// A def row by native class name (`"ItemDef"`) — `nil` when the table or
/// the row does not exist.
fn def_by_class(lua: &Lua, e: &mut Engine, class: &str, id: i32) -> Out {
    def_row(lua, e, Registry::get().class_named(class).unwrap_or_else(|| Box::leak(class.to_string().into_boxed_str())), id)
}

fn mod_editor(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    // `getXxxDefById(id)` / `getXxxDef(id)` answer from the loaded tables
    if let Some(class) = def_class_of(m) {
        if m.contains("Def") && (m.ends_with("ById") || m.ends_with("ByID") || m.ends_with("ByIndex")) {
            let id = a.i32(0);
            return def_by_class(lua, e, class, id);
        }
    }
    match m {
        "getItemDefById" | "getBlockItemDefById" | "getMonsterDefById" | "getToolDefById" | "getBlockDefById" | "getProjectileDefById" | "getGunDefById" | "getFoodDefById" | "getCraftingDefById" | "getFurnaceDefById" | "getNpcPlotDefById" | "getNpcTaskDefById" | "getOreDefById" | "getBuffDefById" => {
            let id = a.i32(0);
            let class = def_class_of(m).unwrap_or("ItemDef");
            def_by_class(lua, e, class, id)
        }
        // keys of a def row: the CSV `Key`-like column, else the id
        "getItemKey" | "getBlockKey" | "getCraftingKey" | "getActorKey" | "getNpcPlotKey" | "getNpcTaskKey" | "getBlockItemKey" | "getToolKey" | "getFurnaceKey" | "getGunKey" | "getProjectileKey" | "getFoodKey" | "getMonsterKey" => {
            let id = a.i32(0);
            let table = match m {
                "getBlockKey" | "getBlockItemKey" => "blockdef",
                "getCraftingKey" => "craftingdef",
                "getActorKey" | "getMonsterKey" => "monsterdef",
                "getNpcPlotKey" => "npcplotdef",
                "getNpcTaskKey" => "npctaskdef",
                "getToolKey" => "tooldef",
                "getFurnaceKey" => "furnacedef",
                "getGunKey" => "gundef",
                "getProjectileKey" => "projectiledef",
                "getFoodKey" => "fooddef",
                _ => "itemdef",
            };
            let key = ["Key", "key", "Name", "name", "ItemName", "BlockName"].iter().find_map(|c| {
                let t = e.defs.table(table)?;
                let v = t.get(id, c);
                (!v.is_empty()).then(|| v.to_string())
            });
            string(lua, &key.unwrap_or_else(|| id.to_string()))
        }
        "getItemAllSkillString" | "getMonsterAllAIString" => string(lua, ""),
        "getMonsterAIString" => string(lua, ""),
        "getMonsterAINum" => integer(0),
        "getCustomBlockCount" | "getCustomItemCount" | "getCustomMonsterCount" | "getCustomCraftingCount" | "getCustomNpcPlotCount" | "getCustomNpcTaskCount" | "getCustomFurnaceCount" | "getCustomFoodCount" | "getCustomToolCount" | "getCustomGunCount" | "getCustomProjectileCount" => integer(0),
        "getCurrentEditMod" | "getCurrentEditModDesc" | "getCurrentEditModPath" => nil(),
        "checkFileExit" | "checkFileExist" => boolean(e.fs.exists(&a.str(0))),
        "isModEditing" => boolean(false),
        "modVersionToStr" => string(lua, &a.int(0).to_string()),
        // the editor: no mod is being edited offline, every edit is refused
        "requestCreateBiome" | "requestCreateItem" | "requestCreateBlock" | "requestCreateActor" | "requestCreateCrafting" | "requestCreateFurnace" | "requestCreateMod" | "requestCreateOre" | "requestCreatePlot" | "requestCreateTask" | "requestCreateTempMapMod" | "requestEditMod" | "requestChooseModIcon" | "requestReplaceModIcon" | "requestSaveModSetting" | "requestSaveTempMapModSetting" | "requestSaveUserModAllocatedId" | "retriveTempBiomeDef" | "retriveTempOreDef" => boolean(false),
        "addFoodDef" | "addToolDef" | "addBlockDef" | "addBlockItemDef" | "addGunDef" | "addItemDef" | "addMonsterDef" | "addProjectileDef" | "addCraftingDef" | "addFurnaceDef" | "addNpcPlotDef" | "addNpcTaskDef" | "addBiomeDef" | "addOreDef" | "addBuffDef" => nil(),
        "copyTask" | "copyActor" | "copyBlock" | "copyCrafting" | "copyFurnace" | "copyItem" | "copyPlot" | "copyMonster" | "copyTool" | "copyGun" | "copyProjectile" | "copyFood" | "copyNpcTask" => boolean(false),
        "clearItemSkillID" | "clearMonsterAIID" | "clearBiomeDef" | "saveItemSkillID" | "saveMonsterAIID" | "ensureMapHasDefualtMod" | "resetCurrentEditMod" | "onleaveEditCurrentMod" | "delModSlotFileById" | "ReLoadNpcPlotMod" | "ReLoadNpcTaskMod" => noop(),
        "setActorForeignId" | "setItemForeignId" | "setBlockForeignId" | "setCraftingForeignId" | "setFurnaceForeignId" | "setNpcPlotForeignId" | "setNpcTaskForeignId" => noop(),
        "getActorForeignIds" | "getItemForeignIds" | "getBlockForeignIds" | "getCraftingForeignIds" | "getFurnaceForeignIds" | "getNpcPlotForeignIds" | "getNpcTaskForeignIds" => empty_table(lua),
        "getFurnaceDefByMaterialID" | "getFurnaceDefByMaterial" => {
            let mat = a.i32(0);
            let t = e.defs.table("furnacedef");
            let id = t.and_then(|t| t.ids().into_iter().find(|&id| t.get_i32(id, "Material") == mat));
            match id {
                Some(id) => def_by_class(lua, e, "FurnaceDef", id),
                None => nil(),
            }
        }
        _ => Ok(None),
    }
}

fn mods(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // mob-egg item icons: the monster of the egg, nil when the id is not
        // a monster (`SetItemIcon` falls back to the item icon then)
        "tryGetMonsterDef" => match e.defs.table("monsterdef").and_then(|t| t.row_of(a.i32(0))) {
            Some(_) => def_row(lua, e, "MonsterDef", a.i32(0)),
            None => nil(),
        },
        // default (built-in) mods: the offline client has none
        "getMapDefaultModUUID" | "getUserDefaultModUUID" | "getSurvivalMapDefaultModUUID" | "GetNotDefaultModMaterialUUID" => string(lua, ""),
        "getMapModByUUID" | "findModFromLibrary" | "getMapModByIndex" => {
            let found = if m == "getMapModByIndex" {
                e.mods.mods.get(usize::try_from(a.i32(0)).unwrap_or(usize::MAX))
            } else {
                e.mods.find(&a.str(0))
            };
            match found {
                Some(g) => {
                    let t = new_record(lua, "GameModDesc")?;
                    t.raw_set("uuid", g.uuid.as_str())?;
                    t.raw_set("name", g.name.as_str())?;
                    t.raw_set("author", g.author.as_str())?;
                    t.raw_set("version", g.version)?;
                    t.raw_set("path", g.path.as_str())?;
                    t.raw_set("enabled", g.enabled)?;
                    one(Value::Table(t))
                }
                None => nil(),
            }
        }
        "getGameModBlockCount" | "getGameModItemCount" | "getGameModActorCount" | "getGameModCraftCount" | "getGameModFurnaceCount" | "getGameModNpcPlotCount" | "getGameModNpcTaskCount" => integer(0),
        "tryGetItemDefByIndex" | "tryGetBlockDefByIndex" => nil(),
        "getCurUserModVersion" => integer(0),
        "loadWorldMods" | "unLoadCurMods" | "updateModList" | "copyModFromLibraryToWorld" | "requestDeleteModByPath" | "deleteModByPath" | "markForAddMod" | "clearDisableWorldMods" | "enableClearMapDefaultOreWorld" | "flushMods" | "SetBiomeChunkArrayValByIndex" | "SetBiomeMonsterValByID" | "resetAllocatedIdBase" => noop(),
        _ => Ok(None),
    }
}

fn custom_models(lua: &Lua, e: &mut Engine, m: &str, _a: &Args) -> Out {
    match m {
        // the 3D preview body of a custom actor (not rendered offline)
        "getActorBody" => handle(lua, e, "ActorBody", Object::Class("ActorBody")),
        // `getCustomAvatarModelData(bone, i)` returns nil when there is no
        // part: the avatar editor's loop breaks on nil (a number would be
        // indexed and crash)
        "getCustomModelNum" | "getCustomItemNum" | "getCustomActorModelNum" | "getCustomModelClassNum" | "getCustomActorSubModelNum" | "getFreeId" | "getCustomActorSubModelCostomModelNum" => integer(0),
        "getCustomAvatarModelData" => nil(),
        "getCustomModel" | "getCustomItem" | "getCustomModelByIndex" | "getModelIcon" | "getCustomModelClassInfo" | "getCustomActorModelData" | "getCurEditActorModelType" | "getCurEditActorSkinDisplay" | "getCurEditActorTemplateInfo" | "getResNameByResId" | "getResNameByResIdEx" | "getCustomActorSubModelCostomModelNameByIndex" | "findCustomActorModelData" | "getOrCreateCurEditActorBody" => nil(),
        "isDownloadCM" | "isSecondaryCreationByEditActor" | "checkExistRes" | "checkSyncCustomModelData" => boolean(false),
        "setCurEditActorSkinDisplay" | "setCurEditActorOverlayColor" => noop(),
        "update" | "tick" | "leaveWorld" | "closeEditActorModel" | "moveModelClass" | "addModelClass" | "delModelClass" | "delCustomAvatar" | "removeCustomModel" | "replaceCustomAvatar" | "modifyModelClassName" | "syncClassInfoToClient" | "setResourceId" | "setResourceStatus" | "setResourceStatusEx" | "bindCustomAvatar" | "createResourceImage" | "copyModelFileByMod" | "copyModelFileByModDir" | "copyEquipCustomModel2StudioPath" | "loadEquipCustomModel" | "loadResCustomModel" | "loadEditableCustomActorModel" | "loadMapCustomModelData" | "convertCMBySmallRoutine" | "exportSTL" | "addServerRecordResToLocal" | "onSwitchAccountSucceed" => noop(),
        _ => Ok(None),
    }
}

fn defs(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getHorseDef" => def_by_class(lua, e, "StoreHorseDef", a.i32(0)),
        "getHorseAbilityDef" => def_by_class(lua, e, "HorseAbilityDef", a.i32(0)),
        "getEnchantMentDef" | "getEnchantDef" => def_by_class(lua, e, "EnchantDef", a.i32(0)),
        "getBiomeDefId" => integer(e.defs.prop_i32("biomedef", a.i32(0), "ID")),
        "getOriginalBiomeDefById" => def_by_class(lua, e, "BiomeDef", a.i32(0)),
        "getOriginalBiomeArrayVal" => integer(0),
        "getDialogueNum" | "getAnswerNum" => integer(0),
        "getDialogueDef" | "getAnswerDefByDialogue" | "getAnswerDef" => nil(),
        "getBookDefByItemID" => {
            let item = a.i32(0);
            let id = e.defs.table("bookdef").and_then(|t| t.ids().into_iter().find(|&id| t.get_i32(id, "ItemID") == item));
            match id {
                Some(id) => def_by_class(lua, e, "BookDef", id),
                None => nil(),
            }
        }
        "findCrafting" | "getCraftingDefByProduct" => {
            let product = a.i32(0);
            let id = e
                .defs
                .table("craftingdef")
                .and_then(|t| t.ids().into_iter().find(|&id| (1..=4).any(|k| t.get_i32(id, &format!("Product{}", k)) == product)));
            match id {
                Some(id) => def_by_class(lua, e, "CraftingDef", id),
                None => nil(),
            }
        }
        "getCurAccordEnchantDef" => match e.accord_enchants.first().copied() {
            Some((id, _)) => def_by_class(lua, e, "EnchantDef", id),
            None => nil(),
        },
        "getOriginBlockDef" => def_by_class(lua, e, "BlockDef", a.i32(0)),
        "getOriginalOreDefById" => def_by_class(lua, e, "OreDef", a.i32(0)),
        "getFurnaceDefByMaterialID" => {
            let mat = a.i32(0);
            let id = e.defs.table("furnacedef").and_then(|t| t.ids().into_iter().find(|&id| t.get_i32(id, "Material") == mat));
            match id {
                Some(id) => def_by_class(lua, e, "FurnaceDef", id),
                None => nil(),
            }
        }
        _ => Ok(None),
    }
}

// ---- actors ------------------------------------------------------------------

fn with_mob<R>(e: &mut Engine, id: u32, f: impl FnOnce(&mut MobState) -> R) -> Option<R> {
    e.actors.get_mut(id).map(|x| f(&mut x.ai.mob))
}

/// `ClientMob` and the actor sub-classes: AI task requests are recorded on
/// the actor, the mob flags live in `ai::MobState`.
fn mob(lua: &Lua, e: &mut Engine, id: u32, module: &str, m: &str, a: &Args) -> Out {
    let Some(actor) = e.actors.get(id) else { return nil() };
    let def_id = actor.def_id;
    match module {
        "ActorHorse" => {
            return match m {
                "getHorseDef" => def_by_class(lua, e, "StoreHorseDef", def_id),
                "hasHorseSkill" | "armorSlotOpen" | "isTired" => boolean(false),
                "getCurCharge" | "getEnergy" | "getHorseCanAgeTick" | "getMaxCharge" | "getMaxJumpHeight" | "getRiddenLandSpeed" => integer(0),
                "getHorseSkillList" => empty_table(lua),
                _ => Ok(None),
            }
        }
        "ActorGiant" | "ActorHalfGiant" | "ActorBoss" => {
            return match m {
                "setHP" => {
                    if let Some(x) = e.actors.get_mut(id) {
                        x.attrib.hp = a.i32(0);
                    }
                    noop()
                }
                "setSleep" | "setAttackCombo" | "setAttackLaser" | "setAttackNormal" | "setAttackRevengeroar" | "setAttackRockwave" | "setStun" | "setTotem" | "setTransformState" | "setBeatGround" | "setNormalState" => noop(),
                _ => Ok(None),
            }
        }
        "ActorBall" | "ActorBoat" | "ActorRocket" | "ActorTrainCar" | "ActorRiverLantern" => {
            return match m {
                "create" => {
                    let def = a.i32(0);
                    let pos = Vec3::new(a.f32(1), a.f32(2), a.f32(3));
                    let new_id = e.actors.spawn_monster(def, &format!("actor {}", def), pos, &e.defs);
                    let class: &'static str = match module {
                        "ActorBall" => "ActorBall",
                        "ActorBoat" => "ActorBoat",
                        "ActorRocket" => "ActorRocket",
                        "ActorTrainCar" => "ActorTrainCar",
                        _ => "ActorRiverLantern",
                    };
                    handle(lua, e, class, Object::Actor(new_id))
                }
                "teleportMap" => boolean(false),
                _ => Ok(None),
            }
        }
        _ => {}
    }
    // AI task requests (`addAiTask*`, `addAI*`, `addAiMate`, …)
    if m.starts_with("addAiTask") || m.starts_with("addAI") || m.starts_with("addAi") {
        // `addAiTask<Name>(priority, …)`: the behaviour runs in the engine's
        // task executor (`game::actor::tasks`)
        let name = m.trim_start_matches("addAiTask").trim_start_matches("addAI").trim_start_matches("addAi");
        let args: Vec<crate::game::actor::tasks::TaskArg> = (0..a.len())
            .map(|i| match a.get(i) {
                Some(Value::Boolean(b)) => crate::game::actor::tasks::TaskArg::Bool(*b),
                Some(Value::String(_)) => crate::game::actor::tasks::TaskArg::Str(a.str(i)),
                _ => crate::game::actor::tasks::TaskArg::Num(a.f64(i)),
            })
            .collect();
        if let Some(x) = e.actors.get_mut(id) {
            crate::game::actor::tasks::add(&mut x.ai, name, &args);
        }
        return boolean(true);
    }
    match m {
        "getMonsterDef" | "getDef" => def_by_class(lua, e, "MonsterDef", def_id),
        "getDefID" => integer(def_id),
        "getMobAttrib" => handle(lua, e, "MobAttrib", Object::Actor(id)),
        "getInteractDef" => nil(),
        "getInteractNum" => integer(0),
        "getCurToolID" => integer(e.actors.get(id).map(|x| x.ai.mob.cur_tool).unwrap_or(0)),
        "addCurToolDuration" => {
            let n = a.i32(0);
            with_mob(e, id, |s| s.cur_tool_duration += n);
            noop()
        }
        "getTamed" => boolean(e.actors.get(id).map(|x| x.ai.mob.tamed).unwrap_or(false)),
        "setTamed" | "mobTamed" => {
            let on = if m == "setTamed" { a.bool(0) } else { true };
            with_mob(e, id, |s| s.tamed = on);
            noop()
        }
        "getTamedOwner" => nil(),
        "getTamedOwnerID" | "getTamedOwnerUin" => integer(e.actors.get(id).map(|x| x.ai.owner).unwrap_or(0)),
        "setTamedOwnerID" | "setTamedOwnerUin" | "setTamedOwner" => {
            let u = a.int(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.ai.owner = u;
                if u != 0 {
                    x.ai.mob.tamed = true;
                }
            }
            noop()
        }
        "isAdult" => boolean(e.actors.get(id).map(|x| x.ai.mob.adult).unwrap_or(true)),
        "setAdult" => {
            with_mob(e, id, |s| s.adult = a.bool(0));
            noop()
        }
        "getAngry" => boolean(e.actors.get(id).map(|x| x.ai.mob.angry).unwrap_or(false)),
        "setAngry" => {
            with_mob(e, id, |s| s.angry = a.bool(0));
            noop()
        }
        "getSheared" => boolean(e.actors.get(id).map(|x| x.ai.mob.sheared).unwrap_or(false)),
        "setSheared" => {
            with_mob(e, id, |s| s.sheared = a.bool(0));
            noop()
        }
        "getPanic" => boolean(e.actors.get(id).map(|x| x.ai.mob.panic).unwrap_or(false)),
        "setPanic" => {
            with_mob(e, id, |s| s.panic = a.bool(0));
            noop()
        }
        "setGrowingAge" => {
            // babies grow up when their age passes the row's `GrowTime`
            let age = a.i32(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.ai.mob.growing_age = age;
                let grow = x.ai.profile.grow_time;
                if grow > 0 && age >= grow {
                    x.ai.mob.adult = true;
                }
            }
            noop()
        }
        "getGrowingAge" => integer(e.actors.get(id).map(|x| x.ai.mob.growing_age).unwrap_or(0)),
        "setOxygenNeed" => {
            with_mob(e, id, |s| s.oxygen_need = a.bool(0));
            noop()
        }
        "getOxygen" => integer(e.actors.get(id).map(|x| x.ai.mob.oxygen).unwrap_or(0)),
        "setOxygen" => {
            with_mob(e, id, |s| s.oxygen = a.i32(0));
            noop()
        }
        "setColor" => {
            with_mob(e, id, |s| s.color = a.i32(0));
            noop()
        }
        "getColor" => integer(e.actors.get(id).map(|x| x.ai.mob.color).unwrap_or(0)),
        "setCollarColor" => {
            with_mob(e, id, |s| s.collar_color = a.i32(0));
            noop()
        }
        "getCollarColor" => integer(e.actors.get(id).map(|x| x.ai.mob.collar_color).unwrap_or(0)),
        "setMilkingTimes" => {
            with_mob(e, id, |s| s.milking_times = a.i32(0));
            noop()
        }
        "getMilkingTimes" => integer(e.actors.get(id).map(|x| x.ai.mob.milking_times).unwrap_or(0)),
        "getAIToppleOver" => boolean(e.actors.get(id).map(|x| x.ai.mob.topple_over).unwrap_or(false)),
        "setAIToppleOver" => {
            with_mob(e, id, |s| s.topple_over = a.bool(0));
            noop()
        }
        "setAISitting" => {
            with_mob(e, id, |s| s.sitting = a.bool(0));
            noop()
        }
        "getAISitting" => boolean(e.actors.get(id).map(|x| x.ai.mob.sitting).unwrap_or(false)),
        "setAIActive" => {
            let on = a.bool(0);
            with_mob(e, id, |s| s.ai_active = on);
            if let Some(x) = e.actors.get_mut(id) {
                x.ai.enabled = on;
            }
            noop()
        }
        "setPersistance" => {
            with_mob(e, id, |s| s.persistence = a.bool(0));
            noop()
        }
        "setImmuneToFire" => {
            let on = a.bool(0);
            with_mob(e, id, |s| s.fire_immune = on);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.invulnerable = on;
            }
            noop()
        }
        "setCanPickUpLoot" => {
            with_mob(e, id, |s| s.can_pick_up_loot = a.bool(0));
            noop()
        }
        "setCanRideByPlayer" => {
            with_mob(e, id, |s| s.can_ride = a.bool(0));
            noop()
        }
        "setTimeSinceIgnited" => {
            with_mob(e, id, |s| s.time_since_ignited = a.i32(0));
            noop()
        }
        "getTimeSinceIgnited" => integer(e.actors.get(id).map(|x| x.ai.mob.time_since_ignited).unwrap_or(0)),
        "setAvoidWater" => {
            with_mob(e, id, |s| s.avoid_water = a.bool(0));
            noop()
        }
        "setAvoidSun" => {
            with_mob(e, id, |s| s.avoid_sun = a.bool(0));
            noop()
        }
        "setAvoidCloud" => {
            with_mob(e, id, |s| s.avoid_cloud = a.bool(0));
            noop()
        }
        "getAvoidWater" => boolean(e.actors.get(id).map(|x| x.ai.mob.avoid_water).unwrap_or(false)),
        "getAvoidSun" => boolean(e.actors.get(id).map(|x| x.ai.mob.avoid_sun).unwrap_or(false)),
        "getAvoidCloud" => boolean(e.actors.get(id).map(|x| x.ai.mob.avoid_cloud).unwrap_or(false)),
        "setPathHide" => {
            with_mob(e, id, |s| s.path_hidden = a.bool(0));
            noop()
        }
        "setSunHurt" => {
            with_mob(e, id, |s| s.sun_hurt = a.bool(0));
            noop()
        }
        "getSunHurt" => boolean(e.actors.get(id).map(|x| x.ai.mob.sun_hurt).unwrap_or(false)),
        "setAiInvulnerableProb" => {
            with_mob(e, id, |s| s.invulnerable_prob = a.f32(0));
            noop()
        }
        "mountActor" => {
            // the main player rides this mob
            e.player.riding = Some(id);
            e.player.set_mount(1);
            if let Some(eid) = crate::game::event::event_id("GE_RIDING_CHANGE") {
                e.post_event(eid, vec![("ridingchange".to_string(), EventValue::Table(vec![("objid".to_string(), EventValue::Int(id as i64)), ("isriding".to_string(), EventValue::Bool(true))]))]);
            }
            boolean(true)
        }
        "tryMoveToXYZ" => {
            let dest = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            let speed = a.f32(3).max(0.1);
            if let Some(x) = e.actors.get_mut(id) {
                x.ai.goto = Some((dest, speed));
            }
            boolean(true)
        }
        "setHome" => {
            let home = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            if let Some(x) = e.actors.get_mut(id) {
                x.ai.home = home;
            }
            noop()
        }
        "setInLove" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.ai.love_ticks = if on { 600 } else { 0 };
            }
            noop()
        }
        "isInLove" => boolean(e.actors.get(id).map(|x| x.ai.love_ticks > 0).unwrap_or(false)),
        "isBreedItem" | "canFeed" => {
            let item = a.i32(0);
            let def = e.actors.get(id).map(|x| x.def_id).unwrap_or(0);
            boolean(e.actors.breeding_items.iter().any(|(d, i, _)| *i == item && *d == def))
        }
        "onFeed" => {
            // feeding a breeding item puts the mob in love
            let item = a.i32(0);
            let def = e.actors.get(id).map(|x| x.def_id).unwrap_or(0);
            if e.actors.breeding_items.iter().any(|(d, i, _)| *i == item && *d == def) {
                if let Some(x) = e.actors.get_mut(id) {
                    x.ai.love_ticks = 600;
                }
            }
            noop()
        }
        "getNearbyMate" => {
            let me = e.actors.get(id).map(|x| (x.def_id, x.pos)).unwrap_or((0, Vec3::splat(0.0)));
            let mate = e.actors.actors.values().find(|x| x.id != id && x.def_id == me.0 && x.is_alive() && x.ai.love_ticks > 0 && x.pos.distance(me.1) < 1600.0).map(|x| x.id);
            match mate {
                Some(m) => handle(lua, e, "ClientMob", Object::Actor(m)),
                None => nil(),
            }
        }
        "ClearMob" | "destroyBlock" | "showSkin" | "removeItemInNormalPack" | "addInitEquip" | "shortcutItemUsed" | "setCanPassClosedWoodenDoors" | "setCanPassOpenWoodenDoors" | "setCanSwimming" | "setBodyType" | "changeBodyTex" | "notifyPlayAnim2Tracking" | "onHurtByActor" | "setVision" | "setLocoMotion" => noop(),
        "getEquipItem" => nil(),
        "playBlockPlaceSound" | "playBlockDigSound" | "playSound" | "playInteractionEffect" | "playTameEffect" | "playBodyEffect" | "stopBodyEffect" | "playParticles" | "playAvatarParticles" => {
            let name = a.str(0);
            if name.ends_with(".ogg") {
                let pos = e.actors.get(id).map(|x| x.pos).unwrap_or_default();
                let _ = e.sound.play_3d(&name, pos, false, 1.0);
            }
            noop()
        }
        _ => Ok(None),
    }
}

/// The 3D preview body (avatar / custom actor) — not rendered offline; the
/// members answer with the defaults of an empty body.
fn actor_body(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let _: (&Lua, &mut Engine, &Args) = (&*lua, &mut *e, a);
    match m {
        "attachUIModelView" => boolean(true),
        "detachUIModelView" | "setScale" | "addAnimModel" | "addAvatarPartModel" | "hideAvatarPartModel" | "resetAcotorTexture" | "exchangePartFace" | "alterAvatarPartColor" | "alterBodyStyle" | "setARTexPaht" | "setAnimSwitchIsCall" | "setBodyType" | "playAct" | "playAnim" | "playAnimBySeqId" | "setCurAnim" | "stopAnim" | "setCustomDiffuseTexture" | "lerpRotateTo" | "setHeadRotRange" | "rotateBodyTo" | "rotateTo" | "setAct" | "setHighlight" | "setBodyAmbient" | "setBodyComplexion" | "playEffectParticle" | "stopEffectParticle" | "releaseAvatarBody" | "releaseFriendChatShareBody" | "unAvatarResZip" | "addAvatarPlay" | "changeGeniusLv" => noop(),
        "getBodyType" | "getCurAnim" => string(lua, ""),
        // the offline bodies have no model: no part is shown and the shop's
        // "restore default parts" flow simply refills every slot
        "IsShowAvatar" => boolean(false),
        "getAvtBodyID" => integer(0),
        "getSkinID" | "getModelID" | "getGeniusLv" => integer(0),
        "getBodyScale" => floats(vec![1.0]),
        "isPlayer" | "isAvatarModel" => boolean(false),
        "getBindPointPos" => floats(vec![0.0, 0.0, 0.0]),
        _ => {
            let _ = (lua, e);
            Ok(None)
        }
    }
}

/// Members of `ClientActor` / `ActorLiving` / the attribute classes that
/// `game_impls` does not serve.
fn actor_extra(lua: &Lua, e: &mut Engine, id: u32, module: &str, m: &str, a: &Args) -> Out {
    match module {
        "ClientActor" => match m {
            "setFlying" | "setCanFly" => {
                let on = a.bool(0);
                if let Some(x) = e.actors.get_mut(id) {
                    x.set_flag(crate::game::actor::flag::FLY, on);
                }
                noop()
            }
            "getFlying" | "getCanFly" => boolean(e.actors.get(id).is_some_and(|x| x.has_flag(crate::game::actor::flag::FLY))),
            "setSneaking" => {
                let on = a.bool(0);
                if let Some(x) = e.actors.get_mut(id) {
                    x.set_flag(crate::game::actor::flag::SNEAK, on);
                }
                noop()
            }
            "getSneaking" => boolean(e.actors.get(id).is_some_and(|x| x.has_flag(crate::game::actor::flag::SNEAK))),
            "setSitting" => {
                let on = a.bool(0);
                if let Some(x) = e.actors.get_mut(id) {
                    x.set_flag(crate::game::actor::flag::SIT, on);
                }
                noop()
            }
            "getSitting" => boolean(e.actors.get(id).is_some_and(|x| x.has_flag(crate::game::actor::flag::SIT))),
            "setAvoidWater" => {
                with_mob(e, id, |s| s.avoid_water = a.bool(0));
                noop()
            }
            "getAvoidWater" => boolean(e.actors.get(id).map(|x| x.ai.mob.avoid_water).unwrap_or(false)),
            "setAvoidSun" => {
                with_mob(e, id, |s| s.avoid_sun = a.bool(0));
                noop()
            }
            "getAvoidSun" => boolean(e.actors.get(id).map(|x| x.ai.mob.avoid_sun).unwrap_or(false)),
            "setAvoidCloud" => {
                with_mob(e, id, |s| s.avoid_cloud = a.bool(0));
                noop()
            }
            "getAvoidCloud" => boolean(e.actors.get(id).map(|x| x.ai.mob.avoid_cloud).unwrap_or(false)),
            "setSunHurt" => {
                with_mob(e, id, |s| s.sun_hurt = a.bool(0));
                noop()
            }
            "getSunHurt" => boolean(e.actors.get(id).map(|x| x.ai.mob.sun_hurt).unwrap_or(false)),
            "setPathHide" => {
                with_mob(e, id, |s| s.path_hidden = a.bool(0));
                noop()
            }
            "setAiInvulnerableProb" => {
                with_mob(e, id, |s| s.invulnerable_prob = a.f32(0));
                noop()
            }
            // the actor's 3D body object; `nil` while the actor has no model
            "getBody" => {
                if e.actors.get(id).is_some_and(|x| !x.body.is_empty()) {
                    handle(lua, e, "ActorBody", Object::Class("ActorBody"))
                } else {
                    nil()
                }
            }
            "getAttrib" => handle(lua, e, "ActorAttrib", Object::Actor(id)),
            "getLivingAttrib" => handle(lua, e, "LivingAttrib", Object::Actor(id)),
            "getCurPlaceDir" => integer(0),
            "jumpOnce" => {
                if let Some(x) = e.actors.get_mut(id) {
                    x.velocity.y = 8.0;
                }
                noop()
            }
            "playBodyEffect" | "stopBodyEffect" | "playParticles" | "playAvatarParticles" | "setCanPassClosedWoodenDoors" | "setCanPassOpenWoodenDoors" | "setCanSwimming" | "findFarBlock" | "findNearestBlockFast" => noop(),
            "dropItem" => {
                // `dropItem(itemId, num)`: the item appears at the actor and
                // waits to be picked up
                let (item, num) = (a.i32(0), a.i32(1).max(1));
                if let Some(pos) = e.actors.get(id).map(|x| x.pos) {
                    e.actors.drop_item(item, num, pos, &e.defs);
                }
                noop()
            }
            "playSound" => {
                let name = a.str(0);
                let pos = e.actors.get(id).map(|x| x.pos).unwrap_or_default();
                e.play_bank(&name, pos);
                noop()
            }
            _ => Ok(None),
        },
        "ActorLiving" => match m {
            "getLivingAttrib" => handle(lua, e, "LivingAttrib", Object::Actor(id)),
            "getUIViewBody" => handle(lua, e, "ActorBody", Object::Class("ActorBody")),
            "attachUIModelView" => boolean(true),
            "detachUIModelView" => noop(),
            _ => Ok(None),
        },
        "LivingAttrib" | "ActorAttrib" | "MobAttrib" => match m {
            "getBuffInfo" => {
                let i = usize::try_from(a.i32(0)).unwrap_or(usize::MAX);
                match e.actors.get(id).and_then(|x| x.attrib.buffs.get(i)) {
                    Some(b) => {
                        let t = lua.create_table()?;
                        t.raw_set("id", b.id)?;
                        t.raw_set("ticks", b.ticks)?;
                        t.raw_set("nature", b.nature)?;
                        one(Value::Table(t))
                    }
                    None => nil(),
                }
            }
            "getBuffIndex" => {
                let bid = a.i32(0);
                integer(e.actors.get(id).and_then(|x| x.attrib.buffs.iter().position(|b| b.id == bid)).map(|i| i as i32).unwrap_or(-1))
            }
            "clearAllBadBuff" => {
                if let Some(x) = e.actors.get_mut(id) {
                    x.attrib.buffs.retain(|b| b.nature >= 0);
                }
                noop()
            }
            "addEnchant" => {
                let (eid, lvl) = (a.i32(0), a.i32(1));
                e.accord_enchants.push((eid, lvl));
                noop()
            }
            "removeEnchant" => {
                let eid = a.i32(0);
                e.accord_enchants.retain(|(id, _)| *id != eid);
                noop()
            }
            "addOxygen" => {
                let n = a.i32(0);
                if let Some(x) = e.actors.get_mut(id) {
                    x.attrib.oxygen = (x.attrib.oxygen + n).clamp(0, x.attrib.max_oxygen.max(1));
                }
                noop()
            }
            "addModAttrib" => noop(),
            "getModAttrib" => integer(0),
            "staminaUsed" => {
                let n = a.i32(0);
                if let Some(x) = e.actors.get_mut(id) {
                    x.attrib.stamina = (x.attrib.stamina - n).max(0);
                }
                noop()
            }
            "attackedByBuff" => noop(),
            "getMoveSpeed" => {
                let speed = e.actors.get(id).map(|x| e.defs.prop_i32("monsterdef", x.def_id, "MoveSpeed")).unwrap_or(0);
                integer(speed)
            }
            _ => Ok(None),
        },
        _ => Ok(None),
    }
}

// ---- player / backpack -------------------------------------------------------

fn play_named_sound(e: &mut Engine, name: &str) {
    if name.ends_with(".ogg") {
        let crate::ogre::engine::Engine { sound, fs, .. } = &mut *e;
        let _ = sound.play_2d_loaded(fs, name, false, 1.0);
    }
}

fn player_extra(lua: &Lua, e: &mut Engine, module: &str, m: &str, a: &Args) -> Out {
    match m {
        "shortcutItemUsed" => noop(),
        "playBlockPlaceSound" | "playBlockDigSound" | "playCurToolSound" | "playGuideSound2D" => {
            let name = a.str(0);
            play_named_sound(e, &name);
            noop()
        }
        "moveItem" | "moveItemInner" => {
            let (from, to) = (a.i32(0), a.i32(1));
            boolean(e.backpack.move_item(from, to))
        }
        "swapItem" => boolean(e.backpack.swap_item(a.i32(0), a.i32(1))),
        "discardItem" | "throwBackpackItem" => {
            let (idx, num) = (a.i32(0), a.i32(1));
            let ok = match e.backpack.grid(idx) {
                Some(g) => {
                    let id = g.item_id;
                    e.backpack.grid_mut(idx).map(|g| g.num = (g.num - num.max(1)).max(0)).is_some() && {
                        if e.backpack.grid(idx).is_some_and(|g| g.num == 0) {
                            e.backpack.set_item(idx, 0, 0);
                        }
                        let _ = id;
                        true
                    }
                }
                None => false,
            };
            boolean(ok)
        }
        "storeItem" => {
            let (idx, num) = (a.i32(0), a.i32(1));
            // no storage box open: the items stay in the pack
            let _ = (idx, num);
            boolean(true)
        }
        "craftItem" | "enchant" | "enchantRandom" | "repair" | "useSpecialItem" | "updateTask" | "completeTask" | "createEnderEye" | "writeInstruction" | "writeLetters" | "npcTrade" | "summonAccountHorse" | "accountHorseEgg" | "throwBall" | "throwItem" | "createFirework" | "starConvert" | "changePlayerModel" | "sortStorageBox" | "setReloadMagazine" | "setAllKeyBindState" | "beginTraceBlock" | "cancelMoveUp" | "takeAccountItemsToHost" | "closePlotDialogue" | "dismountActor" | "postInfoTips" => noop(),
        "getCustomModel" | "getTaskInfo" | "getTaskInfoByPlot" | "getTaskInfoByIndex" | "getCacheMob" | "findNearOneClientItemPos" => nil(),
        "getTaskState" | "composePlayerIndex" | "getAccountHorseLiveAge" | "getToSpectatorUin" | "selectAllCacheMobsNum" => integer(0),
        "revive" => {
            if let Some(x) = e.actors.main_player_mut() {
                x.attrib.hp = x.attrib.max_hp;
            }
            e.player.attrib.hp = e.player.attrib.max_hp;
            noop()
        }
        "setActorSkin" => {
            e.account.role_skin = a.i32(0);
            noop()
        }
        "spawnItem" | "lootItem" => noop(),
        "mergeItem" => boolean(e.backpack.pack.swap_or_merge(a.i32(0), a.i32(1))),
        "isInsideNoOxygenBlock" => boolean(false),
        "isShowMoveDir" => boolean(false),
        "getPointToScreen" => {
            let p = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            let (w, h) = e.screen_size();
            let (sx, sy, _) = e.camera.basis().project(p, w, h);
            floats(vec![sx, sy])
        }
        "getOverLookAngleToScreen" => floats(vec![0.0, 0.0]),
        "lerpRotationTo" | "lerpRotateTo" => {
            let (yaw, pitch) = (a.f32(0), a.f32(1));
            e.camera.set_yaw(yaw);
            e.camera.set_pitch(pitch);
            noop()
        }
        "closeContainer" => {
            let base = a.i32(0);
            e.post_event(27, vec![("baseindex".into(), EventValue::Int(base as i64))]);
            noop()
        }
        "showUI" => {
            let name = a.str(0);
            match e.ui.find(&name) {
                Some(id) => {
                    e.ui.show(id, true);
                    e.queue_show_hide(id);
                    boolean(true)
                }
                None => boolean(false),
            }
        }
        _ => {
            let _ = (lua, module);
            Ok(None)
        }
    }
}

fn backpack(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getGridEnchantNum" | "getGridEnchantId" | "getGridEnchantColor" => integer(0),
        "getGridUserdata" => match e.backpack.grid(a.i32(0)) {
            Some(g) => string(lua, &g.user_data),
            None => nil(),
        },
        "updateProductContainer" | "setCreateModeShortCut" | "showRecipeProduct" => noop(),
        // `updateCraftContainer(productSortId, startIndex, enough)`: the
        // recipe grids of the product and the number of material kinds
        "updateCraftContainer" => {
            let (product, start, _enough) = (a.i32(0), a.i32(1), a.i32(2));
            e.backpack.craft.clear();
            e.backpack.cur_craft_ids.clear();
            let _ = start;
            if product == 0 {
                return integer(0);
            }
            let t = e.defs.table("craftingdef");
            let rows: Vec<(i32, Vec<(i32, i32)>)> = t
                .map(|t| {
                    t.ids()
                        .into_iter()
                        .filter_map(|id| {
                            let row = t.row_of(id)?;
                            let result = t.row_i32(row, "ResultID");
                            if result != product {
                                return None;
                            }
                            let mats = (1..=9)
                                .map(|k| (t.row_i32(row, &format!("MaterialID{}", k)), t.row_i32(row, &format!("MaterialCount{}", k))))
                                .filter(|(m, _)| *m != 0)
                                .collect::<Vec<_>>();
                            Some((id, mats))
                        })
                        .collect()
                })
                .unwrap_or_default();
            let mut stuff = 0;
            for (id, mats) in rows {
                e.backpack.cur_craft_ids.push(id);
                if stuff == 0 {
                    stuff = mats.len() as i32;
                    for (m, n) in mats {
                        e.backpack.craft.add(m, n.max(1), 0, 64);
                    }
                }
            }
            e.backpack.data_index += 1;
            integer(stuff)
        }
        "getCurCraftId" => ints(e.backpack.cur_craft_ids.clone()),
        "replaceItem" => boolean(e.backpack.swap_item(a.i32(0), a.i32(1))),
        _ => Ok(None),
    }
}

// ---- stages / events / world -------------------------------------------------

fn brief_of(lua: &Lua, e: &Engine, uin: i64) -> Out {
    match e.actors.player_by_uin(uin) {
        Some(p) => {
            let t = new_record(lua, "PlayerBriefInfo")?;
            t.raw_set("uin", p.player_uin)?;
            t.raw_set("nickname", p.name.as_str())?;
            t.raw_set("teamid", p.attrib.team)?;
            t.raw_set("hp", p.attrib.hp)?;
            t.raw_set("inSpectator", !p.is_alive())?;
            one(Value::Table(t))
        }
        None => nil(),
    }
}

fn game(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getPlayerByUin" => match e.actors.player_by_uin(a.int(0)) {
            Some(p) => handle(lua, e, "ClientPlayer", Object::Actor(p.id)),
            None => nil(),
        },
        "getPlayerBriefInfo" | "findPlayerInfoByUin" => brief_of(lua, e, a.int(0)),
        "requireArrayOfPlayers" => empty_table(lua),
        "getIthPlayerInArray" => match e.actors.ith_player(a.i32(0)) {
            Some(p) => handle(lua, e, "ClientPlayer", Object::Actor(p.id)),
            None => nil(),
        },
        "changePlayerTeam" => {
            let (uin, team) = (a.int(0), a.i32(1));
            if let Some(p) = e.actors.player_by_uin(uin).map(|p| p.id) {
                if let Some(x) = e.actors.get_mut(p) {
                    x.attrib.team = team;
                }
            }
            noop()
        }
        "showOperateUI" => {
            e.misc.operate_ui_shown = a.bool(0);
            noop()
        }
        "getGameStage" => string(lua, e.game.stage.type_name()),
        // the main player of every stage (`ClientCurGame:getMainPlayer()`)
        "getMainPlayer" => handle(lua, e, "PlayerControl", Object::Player),
        "getMainPlayerAttrib" => one(handle_value(lua, e.h_player_attrib)?),
        "setInSetting" => {
            e.misc.in_setting = a.bool(0);
            noop()
        }
        "isInSetting" => boolean(e.misc.in_setting),
        "setInModifyKey" => {
            e.misc.in_modify_key = a.bool(0);
            noop()
        }
        "isInModifyKey" => boolean(e.misc.in_modify_key),
        "replyApplyPermits" | "applyPermits" => noop(),
        "getSelectRoleIndex" => integer(e.misc.select_role_index),
        "setSelectRoleIndex" => {
            e.misc.select_role_index = a.i32(0);
            noop()
        }
        "setClickEffectEnabled" => {
            e.misc.click_effect_enabled = a.bool(0);
            noop()
        }
        "createClickPos" => {
            e.misc.click_pos = (a.f32(0), a.f32(1));
            noop()
        }
        "loadBGWorld" | "unloadBGWorld" => noop(),
        "playEffect" | "playEffectInRoleFront" | "stopEffect" | "addmob" | "summonAccountHorse" | "InviteJoinRoom" | "SetSigns" | "hostStartGame" => {
            if m == "addmob" {
                let def = a.i32(0);
                let pos = Vec3::new(a.f32(1), a.f32(2), a.f32(3));
                let id = e.actors.spawn_monster(def, &format!("actor {}", def), pos, &e.defs);
                return handle(lua, e, "ClientMob", Object::Actor(id));
            }
            e.log().debug("fx", format!("{} (not rendered in this build)", m));
            noop()
        }
        "getRandomPlayer" => match e.actors.players().first() {
            Some(p) => handle(lua, e, "ClientPlayer", Object::Actor(p.id)),
            None => nil(),
        },
        _ => Ok(None),
    }
}

fn events(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "postGasTimer" => {
            e.post_event(86, vec![("gastimer".into(), EventValue::Table(vec![("lefttime".into(), EventValue::Int(a.int(0))), ("totaltime".into(), EventValue::Int(a.int(1)))]))]);
            noop()
        }
        "postCurPlayerNum" => {
            e.post_event(87, vec![("playernum".into(), EventValue::Int(a.int(0)))]);
            noop()
        }
        "postGameResume" => {
            e.post_event(90, vec![]);
            noop()
        }
        _ => {
            let _ = (lua, e, m, a);
            Ok(None)
        }
    }
}

fn world(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "ignoreSave" | "clearGmaeMakerEventScripts" | "createActorFirework" => noop(),
        "shootProjectileAuto" | "shootArrowAuto" | "shootImpulseAuto" | "throwItemAuto" => {
            // (itemid?, posX, posY, posZ, dirX, dirY, dirZ, shooterHi, shooterLo)
            let (item, base) = if m == "shootProjectileAuto" { (a.i32(0), 1) } else { (0, 0) };
            let projectile = if item > 0 { e.projectile_for_item(item).unwrap_or(item) } else { 12051 };
            let origin = Vec3::new(a.f32(base), a.f32(base + 1), a.f32(base + 2));
            let dir = Vec3::new(a.f32(base + 3), a.f32(base + 4), a.f32(base + 5));
            let owner = e.actors.main_player;
            match crate::game::actor::projectile::launch(&mut e.actors, &e.defs, owner, origin, dir, projectile) {
                Some(id) => handle(lua, e, "ClientActor", Object::Actor(id)),
                None => nil(),
            }
        }
        "spawnItem" => {
            // (x, y, z, itemid, num) or (x, y, z)
            let pos = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            let (item, num) = (a.i32(3), a.i32(4).max(1));
            if item > 0 {
                let id = e.actors.drop_item(item, num, pos, &e.defs);
                handle(lua, e, "ClientActor", Object::Actor(id))
            } else {
                noop()
            }
        }
        "getCustomCameraConfig" => nil(),
        _ => {
            let _ = (lua, e, m, a);
            Ok(None)
        }
    }
}

fn world_manager(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "sendScriptVars2Client" => noop(),
        "getMaterialInfoByBP" => nil(),
        "resetRandSeed" => {
            let seed = a.int(0);
            e.seed_rand = crate::util::rng::RandomGenerator::from_seed(seed as u32);
            noop()
        }
        _ => {
            let _ = (lua, e, m, a);
            Ok(None)
        }
    }
}

fn world_renderer(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let _ = (lua, a);
    match m {
        "addGlobalEffect" | "removeGlobalEffect" | "setGlobalEffectPos" | "setGlobalEffectScale" | "setTempWorld" | "clearTempWorld" | "setCenter" | "setBiomeMonster" | "getNeedAddNumForShowOneMonster" => {
            e.log().debug("fx", format!("{} (not rendered in this build)", m));
            match m {
                "getNeedAddNumForShowOneMonster" => integer(0),
                _ => noop(),
            }
        }
        _ => Ok(None),
    }
}

// ---- scripting host / misc managers -----------------------------------------

fn lua_interface(lua: &Lua, e: &mut Engine, _this: Option<u64>, m: &str, a: &Args) -> Out {
    match m {
        "postUseStashExec" | "postUseStashPrepare" | "postUseStashSetItem" | "foo" | "loadpackage" => noop(),
        "dofile" => {
            let path = a.str(0);
            match e.read_asset(&path) {
                Some(bytes) => {
                    let code = String::from_utf8_lossy(&bytes).into_owned();
                    let r: mlua::Result<mlua::MultiValue> = (|| {
                        let f: mlua::Function = lua.load(&code).set_name(&path).into_function()?;
                        f.call(())
                    })();
                    match r {
                        Ok(v) => Ok(Some(v.into_iter().collect())),
                        Err(err) => Err(super::as_lua_error(err)),
                    }
                }
                None => Err(mlua::Error::RuntimeError(format!("dofile: {}: not found", path))),
            }
        }
        "readline" => string(lua, ""),
        // line oriented text files (`io_open(path, "r")` → handle,
        // `io_line(handle)` → next line, `io_close(handle)`)
        "io_open" => {
            let path = a.str(0);
            match e.read_asset(&path) {
                Some(bytes) => {
                    e.misc.io_next += 1;
                    let h = e.misc.io_next;
                    e.misc.io_files.insert(h, (String::from_utf8_lossy(&bytes).into_owned(), 0));
                    integer(h)
                }
                None => integer(-1),
            }
        }
        "io_line" => {
            let h = a.int(0);
            match e.misc.io_files.get_mut(&h) {
                Some((text, pos)) => {
                    let rest = &text[*pos..];
                    let line = match rest.find('\n') {
                        Some(i) => {
                            *pos += i + 1;
                            rest[..i].trim_end_matches('\r')
                        }
                        None => rest,
                    };
                    string(lua, line)
                }
                None => nil(),
            }
        }
        "io_close" => {
            let h = a.int(0);
            e.misc.io_files.remove(&h);
            boolean(true)
        }
        _ => Ok(None),
    }
}

fn record(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "setCharacter" => {
            let c = crate::game::record::RecordCharacter { uin: a.int(0), name: a.str(1), start_time: a.f32(2), end_time: a.f32(3), skin: a.i32(4) };
            let idx = e.record.set_character(c);
            integer(idx as i32)
        }
        "setCharacterByIndex" => {
            let c = crate::game::record::RecordCharacter { uin: a.int(1), name: a.str(2), start_time: a.f32(3), end_time: a.f32(4), skin: a.i32(5) };
            boolean(e.record.set_character_by_index(a.i32(0), c))
        }
        "getCharacterByIndex" => match e.record.get_character_by_index(a.i32(0)) {
            Some(c) => {
                let t = new_record(lua, "PlayInfoCharactorNode")?;
                t.raw_set("uin", c.uin)?;
                t.raw_set("name", c.name.as_str())?;
                t.raw_set("starttime", c.start_time)?;
                t.raw_set("endtime", c.end_time)?;
                t.raw_set("skin", c.skin)?;
                one(Value::Table(t))
            }
            None => nil(),
        },
        "delCharacter" => {
            e.record.del_character(a.int(0));
            noop()
        }
        "setSound" => {
            let s = crate::game::record::RecordSound { name: a.str(0), start_time: a.f32(1), duration: a.f32(2), volume: a.f32(3) };
            let idx = e.record.set_sound(s);
            integer(idx as i32)
        }
        "getSoundByIndex" => match e.record.get_sound_by_index(a.i32(0)) {
            Some(s) => {
                let t = new_record(lua, "PlayInfoSoundNode")?;
                t.raw_set("name", s.name.as_str())?;
                t.raw_set("starttime", s.start_time)?;
                t.raw_set("duration", s.duration)?;
                one(Value::Table(t))
            }
            None => nil(),
        },
        "delSound" => {
            e.record.del_sound(&a.str(0));
            noop()
        }
        "delCameraPos" => {
            e.record.del_camera_pos();
            noop()
        }
        "getCameraNodeByStartTime" => match e.record.get_camera_node_by_start_time(a.f32(0)) {
            Some(_) => handle(lua, e, "CameraNodeLua", Object::CameraNode(usize::try_from(a.i32(0)).unwrap_or(usize::MAX))),
            None => nil(),
        },
        "clearSound" => {
            e.record.clear_sound();
            noop()
        }
        _ => {
            let _ = (lua, e, m, a);
            Ok(None)
        }
    }
}

fn snapshot(lua: &Lua, e: &mut Engine, _this: Option<u64>, module: &str, m: &str, a: &Args) -> Out {
    match m {
        "getSnapshotTexture" | "loadMyWorldThumb" => nil(),
        "isSnapshotTextureExist" | "isSnapshotFinished" => boolean(false),
        "requestSnapshot" | "setParam" => noop(),
        "saveCurSnapshot" | "saveSnapshot" | "requestSaveSnapshot" => boolean(false),
        _ => {
            let _ = (lua, e, module, m, a);
            Ok(None)
        }
    }
}

fn map_marks(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "updateCircle" | "updateRectangle" | "updateLine" | "setShapeColor" | "clearShapes" => noop(),
        _ => {
            let _ = (lua, e, m, a);
            Ok(None)
        }
    }
}

fn debug(lua: &Lua, e: &mut Engine, m: &str, _a: &Args) -> Out {
    match m {
        "getCameraInfo" => {
            let t = lua.create_table()?;
            t.raw_set("x", e.camera.eye.x)?;
            t.raw_set("y", e.camera.eye.y)?;
            t.raw_set("z", e.camera.eye.z)?;
            t.raw_set("yaw", e.camera.yaw)?;
            t.raw_set("pitch", e.camera.pitch)?;
            t.raw_set("fov", e.camera.config.fov)?;
            one(Value::Table(t))
        }
        "screenshot" => noop(),
        _ => Ok(None),
    }
}

fn camera_config(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    match m {
        "copyFrom" => {
            if let Some(other) = a.handle(0).and_then(|h| e.object(h)) {
                if matches!(other, Object::CameraConfig) {
                    // both handles are the engine's single camera config
                    let _ = lua;
                    return noop();
                }
            }
            noop()
        }
        _ => {
            let _ = (e, this);
            Ok(None)
        }
    }
}

fn home_chest(lua: &Lua, e: &mut Engine, m: &str, _a: &Args) -> Out {
    match m {
        "getSelfChestTreeInfo" => empty_table(lua),
        "getBuddyChestTreeLevel" => integer(0),
        // server request (家园宝箱树)：offline the tree is the empty table above
        "requestChestTreeReq" => Ok(Some(Vec::new())),
        _ => {
            let _ = e;
            Ok(None)
        }
    }
}

/// Methods of def-row and info records (`NpcPlotDef`, `ItemDef`, `VipInfo`, …).
fn record_methods(lua: &Lua, e: &mut Engine, _module: &str, this: Option<Table>, this_h: Option<u64>, m: &str, a: &Args) -> Out {
    // a def-row handle: columns come from the csv table
    if let Some(Object::DefRow { table, id }) = this_h.and_then(|h| e.object(h).cloned()) {
        let count_of = |e: &Engine, col: &str| -> i64 { e.defs.table(table).map(|t| t.get(id, col).split(',').filter(|s| !s.trim().is_empty()).count() as i64).unwrap_or(0) };
        let nth = |e: &Engine, col: &str, i: usize| -> Option<i32> { e.defs.table(table).and_then(|t| t.get(id, col).split(',').nth(i).and_then(|s| s.trim().parse().ok())) };
        return match m {
            "getSkinID" | "getSkinIDNum" => integer(0),
            "getClassificationType" => integer(0),
            "getClassificationTypeNum" => integer(0),
            "getSkillFunction" => nil(),
            "getSkillFunctionNum" => integer(0),
            "getCreateTaskID" => integer(nth(e, "CreateTaskID", usize::try_from(a.i32(0)).unwrap_or(usize::MAX)).unwrap_or(0)),
            "getCreateTaskIDNum" => integer(count_of(e, "CreateTaskID")),
            "getDialogueNum" => integer(count_of(e, "DialogueID")),
            "getDialogueDef" | "getAnswerDef" | "getConditionDef" | "getTaskContentDef" | "getTaskRewardDef" | "GetTaskIDByIndex" => nil(),
            "getConditionNum" => integer(0),
            "GetTaskIDsNum" => integer(count_of(e, "TaskID")),
            "getTaskContentDeNum" | "getTaskRewardDeNum" => integer(0),
            _ => Ok(None),
        };
    }
    // plain records filled by Lua (`VipInfo`, `TaskInfo`, …)
    let Some(t) = this else { return Ok(None) };
    match m {
        "LoadFromBriefInfo" => noop(),
        "getTaskContent" => string(lua, &table_str(&t, "content")),
        "getSkinID" | "getSkinIDNum" | "getClassificationType" | "getClassificationTypeNum" | "getSkillFunctionNum" | "getCreateTaskID" | "getCreateTaskIDNum" | "getDialogueNum" | "getAnswerNum" | "getConditionNum" | "GetTaskIDsNum" | "getTaskContentDeNum" | "getTaskRewardDeNum" => integer(0),
        "getSkillFunction" | "getDialogueDef" | "getAnswerDef" | "getConditionDef" | "GetTaskIDByIndex" | "getTaskContentDef" | "getTaskRewardDef" => nil(),
        _ => Ok(None),
    }
}

// ---- UI ----------------------------------------------------------------------

/// Frame / region members of the UI classes that `ui_impls` leaves open.
fn ui(lua: &Lua, e: &mut Engine, this: Option<u64>, module: &str, m: &str, a: &Args) -> Out {
    if let Some(r) = region_of(e, this) {
        let out = match m {
            "SetShadowColor" => {
                let c = super::values::colour_arg(a, 0);
                if let Some(reg) = e.ui.region_mut(r) {
                    if let crate::game::ui::RegionKind::FontString(fs) = &mut reg.kind {
                        fs.shadow = Some(c);
                    }
                }
                noop()
            }
            "SetTextureTemplate" | "ChangeTextureTemplate" | "SetTemplate" | "SetCircle" | "SetLine" => noop(),
            _ => Ok(None),
        };
        if out.is_ok_and_some() {
            return out;
        }
    }
    let Some(f) = frame_of(e, this) else {
        // members of frame kinds without engine state (shade, lines, bars)
        if matches!(m, "SetShadeRect" | "SetColor" | "SetCircle" | "SetLine" | "AddLine" | "clearLine" | "SetCurValue" | "ShowSpecialIcon" | "AddGroup" | "SetTextureTemplate" | "ChangeTextureTemplate" | "SetAngle" | "SetShadowColor" | "SetFontType" | "SetTextColor" | "SetBlendAlpha" | "resizeRect" | "extendRect" | "SetValueStep" | "resetOffsetPos" | "SetChecked" | "ClearPushState" | "setRenderInfoPhysx" | "setRenderInfoPhysX" | "AddLevelRecursive" | "AddStringToHistory") {
            return noop();
        }
        return match (module, m) {
            ("FrameManager" | "UIFrameMgr", "BringFrameAboveFrame") => {
                let (a, b) = (a.handle(0).and_then(|h| frame_of(e, Some(h))), a.handle(1).and_then(|h| frame_of(e, Some(h))));
                match (a, b) {
                    (Some(a), Some(b)) => {
                        bring_above(&mut e.ui, a, b);
                        boolean(true)
                    }
                    _ => boolean(false),
                }
            }
            _ => Ok(None),
        };
    };
    let kind = e.ui.frame(f).map(|x| x.kind.clone()).unwrap_or_default();
    return match m {
        // sliders / scroll frames: step and offset
        "SetValueStep" | "SetStep" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.slider_step = a.f32(0).max(0.0);
                x.scroll_step = x.slider_step.max(1.0);
            }
            noop()
        }
        "GetValueStep" => floats(vec![e.ui.frame(f).map(|x| x.slider_step).unwrap_or(1.0)]),
        "SetSliderValue" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.slider_value = a.f32(0);
            }
            noop()
        }
        "resetOffsetPos" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.scroll_x = 0.0;
                x.scroll_y = 0.0;
                x.slide_plane = (0.0, 0.0);
                x.rect_dirty = true;
            }
            e.ui.layout_dirty = true;
            noop()
        }
        "getCanMoveLeftDistance" | "getCanMoveRightDistance" => {
            let x = e.ui.frame(f).map(|x| (x.scroll_x, x.scroll_range_x, x.rect.w as f32)).unwrap_or((0.0, 0.0, 0.0));
            let d = if m == "getCanMoveLeftDistance" { x.0 } else { x.1 - x.0 - x.2 };
            floats(vec![d.max(0.0)])
        }
        "getCanMoveTopDistance" => floats(vec![e.ui.frame(f).map(|x| x.scroll_y).unwrap_or(0.0).max(0.0)]),
        "getCanMoveBottomDistance" => floats(vec![0.0]),
        // button state
        "SetChecked" | "SetCheck" => {
            let on = if a.len() > 0 { a.bool(0) } else { true };
            if let Some(x) = e.ui.frame_mut(f) {
                x.checked = on;
            }
            noop()
        }
        "ClearPushState" | "clearPushed" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.pushed = false;
            }
            noop()
        }
        "SetPushedState" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.pushed = a.bool(0);
            }
            noop()
        }
        // frame blending / geometry
        "SetBlendAlpha" | "SetBackDropBlendAlpha" => {
            let v = a.f32(0).clamp(0.0, 1.0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.alpha = v;
            }
            noop()
        }
        "GetBlendAlpha" => floats(vec![e.ui.frame(f).map(|x| x.alpha).unwrap_or(1.0)]),
        "setRenderInfoPhysx" | "setRenderInfoPhysX" => noop(),
        "resizeRect" | "extendRect" => {
            let (w, h) = (a.f32(0), a.f32(1));
            if let Some(x) = e.ui.frame_mut(f) {
                x.size = crate::game::ui::Size::fixed(w, h);
            }
            e.ui.layout_dirty = true;
            noop()
        }
        "SetHeightEx" | "SetHeight" => {
            let h = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.size = crate::game::ui::Size::fixed(x.size.w, h);
            }
            e.ui.layout_dirty = true;
            noop()
        }
        "SetWidthEx" | "SetWidth" => {
            let w = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.size = crate::game::ui::Size::fixed(w, x.size.h);
            }
            e.ui.layout_dirty = true;
            noop()
        }
        "SetScale" => {
            let s = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.scale = s;
            }
            e.ui.layout_dirty = true;
            noop()
        }
        "Active" | "SetActive" => noop(),
        // `Button` owns `SetTextColor` / `SetAngle` in the catalog too
        "SetTextColor" => {
            frame_text(lua, e, f, "SetTextColor", a)?;
            noop()
        }
        "SetFontType" | "SetShadowColor" => {
            frame_text(lua, e, f, m, a)?;
            noop()
        }
        "SetAngle" => {
            let ang = a.f32(0);
            if let Some(x) = e.ui.frame_mut(f) {
                x.angle = ang;
                let regions = x.regions.clone();
                for r in regions {
                    if let Some(reg) = e.ui.region_mut(r) {
                        if let crate::game::ui::RegionKind::Texture(t) = &mut reg.kind {
                            t.angle = ang;
                        }
                    }
                }
            }
            noop()
        }
        // `ui_impls` routes `SetAngle` of a frame with a texture region to
        // that region: read the same value back
        "GetAngle" => {
            // same pick as `ui_impls::root`: the lowest-layer texture region owned by the frame
            let r = e.ui.regions.iter().filter(|r| r.owner == f).filter(|r| matches!(r.kind, crate::game::ui::RegionKind::Texture(_))).min_by_key(|r| (r.layer, r.id)).map(|r| r.id);
            let angle = match r {
                Some(r) => e.ui.region(r).map(|reg| match &reg.kind {
                    crate::game::ui::RegionKind::Texture(t) => t.angle,
                    _ => 0.0,
                }).unwrap_or(0.0),
                None => e.ui.frame(f).map(|x| x.angle).unwrap_or(0.0),
            };
            floats(vec![angle])
        }
        // text on frames (buttons / edit boxes carry the text)
        "SetText" if kind == "Button" || kind == "CheckButton" => {
            let text = a.str(0);
            e.ui.set_text(f, &text);
            noop()
        }
        "GetText" if kind == "Button" || kind == "CheckButton" => match e.ui.get_text(f) {
            Some(t) => string(lua, &t),
            None => string(lua, ""),
        },
        // lines / groups / bars: kept as state, nothing is drawn offline
        "AddLine" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.lines.push((a.f32(0), a.f32(1), a.f32(2), a.f32(3), a.i32(4).max(0) as u32));
            }
            noop()
        }
        "clearLine" | "ClearLine" => {
            if let Some(x) = e.ui.frame_mut(f) {
                x.lines.clear();
            }
            noop()
        }
        "GetLineNum" => integer(e.ui.frame(f).map(|x| x.lines.len()).unwrap_or(0)),
        "AddGroup" | "SetCurValue" | "ShowSpecialIcon" | "SetShadeRect" | "SetColor" | "SetCircle" | "SetLine" | "SetTextureTemplate" | "ChangeTextureTemplate" => noop(),
        // ListViewFrame data source bookkeeping the scripts drive themselves
        "setDealMsg" | "initData" | "setPaddingY" => noop(),
        "GetCurPageIndex" => integer(0),
        // wheel scrolling of scroll / list frames
        "ScrollDown" | "ScrollUp" | "ScrollLeft" | "ScrollRight" => {
            let step = if a.len() > 0 { a.f32(0) } else { e.ui.frame(f).map(|x| x.scroll_step).unwrap_or(10.0) };
            if let Some(x) = e.ui.frame_mut(f) {
                match m {
                    "ScrollDown" => x.scroll_y += step,
                    "ScrollUp" => x.scroll_y -= step,
                    "ScrollRight" => x.scroll_x += step,
                    _ => x.scroll_x -= step,
                }
                let (rx, ry) = (x.scroll_range_x, x.scroll_range_y);
                x.scroll_x = x.scroll_x.clamp(0.0, rx.max(0.0));
                x.scroll_y = x.scroll_y.clamp(0.0, ry.max(0.0));
            }
            e.ui.layout_dirty = true;
            noop()
        }
        _ => {
            let _ = (lua, module, kind);
            Ok(None)
        }
    };
}

/// Move frame `a` directly above frame `b` in the draw order.
fn bring_above(ui: &mut crate::game::ui::FrameManager, a: crate::game::ui::FrameId, b: crate::game::ui::FrameId) {
    let Some(pos_b) = ui.draw_order.iter().position(|&x| x == b) else { return };
    if let Some(pos_a) = ui.draw_order.iter().position(|&x| x == a) {
        ui.draw_order.remove(pos_a);
    }
    let pos_b = ui.draw_order.iter().position(|&x| x == b).unwrap_or(pos_b);
    ui.draw_order.insert(pos_b + 1, a);
}

// ---- properties of records ---------------------------------------------------

/// Default values of the record properties (`WorldDesc.realowneruin`,
/// `VipInfo.vipType`, …) for records the scripts built without them.
pub fn var_get(lua: &Lua, e: &mut Engine, class: &str, member: &str, this: Option<&Value>) -> super::R<Option<Value>> {
    let _ = lua;
    let t = match this {
        Some(Value::Table(t)) => Some(t.clone()),
        _ => None,
    };
    let num = |t: &Option<Table>, k: &str| t.as_ref().map(|t| table_num(t, k)).unwrap_or(0.0);
    match (class, member) {
        ("WorldDesc", "owneruin") | ("WorldDesc", "realowneruin") => Ok(Some(Value::Integer(if num(&t, "owneruin") != 0.0 { num(&t, "owneruin") as i64 } else { e.account.data.uin }))),
        ("WorldDesc", "fromowid") | ("WorldDesc", "gameLabel") | ("WorldDesc", "ownerIconFrame") | ("WorldDesc", "ownerIconParts") | ("WorldDesc", "shareVersion") | ("WorldDesc", "ownerCltVer") | ("WorldDesc", "curplayers") | ("WorldDesc", "credit") | ("WorldDesc", "creditfloat") | ("WorldDesc", "downloaduin") | ("WorldDesc", "flag") | ("WorldDesc", "openpushprocess") | ("WorldDesc", "openpushtype") | ("WorldDesc", "logintime") | ("WorldDesc", "createtime") | ("WorldDesc", "fileSize") | ("WorldDesc", "downloadNum") => Ok(Some(Value::Integer(num(&t, member) as i64))),
        ("WorldDesc", "realModel") => Ok(Some(Value::Integer(if num(&t, "realModel") != 0.0 { num(&t, "realModel") as i64 } else { e.account.role_model.max(1) as i64 }))),
        ("WorldDesc", "ownernick") | ("WorldDesc", "realNickName") => {
            let v = t.as_ref().map(|t| table_str(t, member)).unwrap_or_default();
            let v = if v.is_empty() { e.account.data.nick.clone() } else { v };
            Ok(Some(Value::String(lua.create_string(v)?)))
        }
        ("WorldDesc", "memo") => Ok(Some(Value::String(lua.create_string(t.as_ref().map(|t| table_str(t, "memo")).unwrap_or_default())?))),
        ("WorldDesc", "active") | ("WorldDesc", "canrecord") | ("WorldDesc", "isOnlineBackup") => Ok(Some(Value::Boolean(num(&t, member) != 0.0))),
        ("WorldDesc", "closepermits") | ("WorldDesc", "normalpermits") | ("WorldDesc", "otherpermits") => Ok(Some(Value::Integer(0))),
        ("WorldDesc", "createdata") => Ok(Some(Value::Nil)),
        ("VipInfo", "vipLevel") | ("VipInfo", "vipType") | ("VipInfo", "vipExp") => Ok(Some(Value::Integer(num(&t, member) as i64))),
        ("BuddyInfo", _) => {
            let v = t.as_ref().and_then(|t| t.raw_get::<Value>(member).ok());
            Ok(v)
        }
        _ => Ok(None),
    }
}
