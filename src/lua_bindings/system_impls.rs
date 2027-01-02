//! Bindings of the client / host side: `ClientManager` (Lua `ClientMgr`),
//! `LuaInterface`, the root helper functions (`gFunc_*`, `DebugString`, …),
//! account, network-state managers and the SDK stubs.

use mlua::{Lua, Value};

use super::{event_to_value, handle_value, new_record};
use super::values::{table_str, Args};
use crate::game::event::EventValue;
use crate::game::manager::ClientManager;
use crate::ogre::engine::{Engine, Object};
use crate::ogre::script_vm::ScriptVm;

type Out = std::result::Result<Option<Vec<Value>>, mlua::Error>;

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
fn handle(lua: &Lua, e: &mut Engine, class: &'static str, obj: Object) -> Out {
    let h = e.alloc(class, obj);
    one(handle_value(lua, h)?)
}
fn evv(lua: &Lua, v: &EventValue) -> Out {
    one(event_to_value(lua, v)?)
}
#[allow(dead_code)]
fn table(lua: &Lua, pairs: Vec<(String, EventValue)>) -> Out {
    evv(lua, &EventValue::Table(pairs))
}
fn iv(v: &Value) -> EventValue {
    super::values::value_to_event(v)
}

/// Entry point of the group.
/// A `WorldDesc` record as the scripts read it: identity and owner fields
/// of one of the account's own worlds (the original filled them from the
/// account server's world list).
pub(crate) fn world_desc_record(lua: &Lua, e: &Engine, d: &crate::game::world::WorldDesc) -> mlua::Result<mlua::Table> {
    let t = new_record(lua, "WorldDesc")?;
    t.raw_set("worldid", d.owid)?;
    t.raw_set("owid", d.owid)?;
    t.raw_set("worldname", d.name.as_str())?;
    t.raw_set("worldtype", d.map_id)?;
    t.raw_set("worldType", d.map_id)?;
    t.raw_set("owneruin", e.account.data.uin)?;
    t.raw_set("realowneruin", e.account.data.uin)?;
    t.raw_set("fromowid", 0)?;
    // `open` is numeric in the scripts (`worldInfo.open > 0` / `== 2`): the
    // share state of the map; 0 = not shared
    t.raw_set("open", 0)?;
    // 2 冒险 / 3 创造 / 0 开发者 (see the game_open statistics in lobby.lua)
    let game_label = match d.game_mode {
        crate::game::world::GameMode::Creative => 3,
        crate::game::world::GameMode::Survive => 2,
        _ => 0,
    };
    t.raw_set("openpushtype", 0)?;
    t.raw_set("openpushprocess", 0)?;
    t.raw_set("logintime", 0)?;
    // the archive list reads `TempType` (the temporary-map flag; 0 = normal)
    t.raw_set("TempType", 0)?;
    t.raw_set("gwid", 0)?;
    t.raw_set("pwid", 0)?;
    t.raw_set("gameLabel", game_label)?;
    t.raw_set("isOnlineBackup", false)?;
    t.raw_set("memo", "")?;
    t.raw_set("ownernick", e.account.data.nick.as_str())?;
    t.raw_set("realNickName", e.account.data.nick.as_str())?;
    t.raw_set("createtime", 0)?;
    t.raw_set("credit", 0)?;
    t.raw_set("downloadNum", 0)?;
    t.raw_set("fileSize", 0)?;
    t.raw_set("realModel", e.account.role_model)?;
    Ok(t)
}

pub fn call(lua: &Lua, e: &mut Engine, module: &str, member: &str, _this: Option<&Value>, args: &Args) -> Out {
    let this = _this.and_then(ScriptVm::take_handle);
    match module {
        "ClientManager" => client_manager(lua, e, member, args),
        "LuaInterface" => lua_interface(lua, e, this, member, args),
        "" => root(lua, e, member, args),
        "ClientAccountMgr" => account(lua, e, member, args),
        "AccountData" => account_data(lua, e, this, member, args),
        "ClientCSMgr" => cs(lua, e, member, args),
        "ClientCSOWorld" => ow_world(lua, e, member, args),
        "HttpDownloadMgr" => http(lua, e, member, args),
        "LuaWebSocket" => websocket(lua, e, this, member, args),
        "ClientBuddyMgr" => buddies(lua, e, member, args),
        "PlatformSdkManager" => sdk(lua, e, member, args),
        "UIActorBodyMgr" => match member {
            "getScreenColor" => ints(vec![0, 0, 0]),
            "changeHSBToRGB" => {
                let (r, g, b) = hsb_to_rgb(args.f32(0), args.f32(1), args.f32(2));
                ints(vec![r, g, b])
            }
            _ => Ok(None),
        },
        "GameModDesc" | "MachineLocation" | "RoomDesc" | "HotRoomDesc" | "NetInfo" | "WorldCreateData" => Ok(None),
        _ => Ok(None),
    }
}

// ---- ClientManager ----------------------------------------------------------

fn client_manager(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let cm: &mut ClientManager = &mut e.manager;
    match m {
        "mode" => integer(cm.mode),
        "clientVersion" => integer(crate::CLIENT_VERSION),
        "clientVersionStr" => string(lua, crate::ENGINE_VERSION),
        "clientVersionToStr" => {
            let v = a.int(0);
            string(lua, &format!("{}.{}.{}", v / 256 / 256, (v / 256) % 256, v % 256))
        }
        "clientVersionFromStr" => {
            let parts: Vec<i64> = a.str(0).split('.').map(|p| p.parse().unwrap_or(0)).collect();
            integer(parts.iter().take(3).enumerate().map(|(i, p)| p << (8 * (2 - i))).sum::<i64>())
        }
        "getFps" => floats(vec![e.root.timer.fps()]),
        "frameCount" => integer(cm.frame_count),
        "frameDeltaTime" => floats(vec![e.root.timer.frame_delta_secs()]),
        "getCurTick" => integer(cm.cur_tick),
        "getPartialTick" => floats(vec![cm.partial_tick]),
        "getPlatform" => integer(cm.platform),
        "getPlatformStr" => string(lua, cm.platform_name()),
        "isMobile" => boolean(cm.is_mobile),
        "isPC" => boolean(cm.is_pc),
        "isFullscreen" => boolean(cm.fullscreen),
        "isAppFront" => boolean(cm.is_app_front),
        "isPureServer" | "isQQGamePcApi" | "hasTPPay" | "isStartingRoom" => boolean(false),
        // marker line the scripts write to the Android logcat while tracing
        "testForLogcat" => {
            e.log().info("Logcat", &a.str(0));
            boolean(true)
        }
        "setFullscreen" => {
            cm.fullscreen = a.bool(0);
            boolean(cm.fullscreen)
        }
        "getContrlMode" => integer(cm.settings.view),
        "setFullscreen2" => boolean(false),
        // scheme the app was started with (Android intent data): none here
        "getSchemeJson" => string(lua, "{}"),
        "getGameData" => integer(cm.game_data(&a.str(0))),
        "setGameData" => {
            cm.set_game_data(&a.str(0), a.int(1));
            Ok(Some(Vec::new()))
        }
        "getGameDataPath" => string(lua, &cm.game_data_path),
        "setGameDataPath" => {
            cm.game_data_path = a.str(0);
            Ok(Some(Vec::new()))
        }
        "getDataDir" => string(lua, &cm.data_dir),
        "setDataDir" => {
            cm.data_dir = a.str(0);
            let dir = std::path::PathBuf::from(&cm.data_dir);
            if dir.exists() {
                e.fs.set_data_dir(dir);
            }
            Ok(Some(Vec::new()))
        }
        "getGameVar" => match cm.game_var(&a.str(0)) {
            Some(v) => evv(lua, v),
            None => Ok(None),
        },
        "setGameVar" => {
            let name = a.str(0);
            cm.set_game_var(&name, iv(a.values().get(1).unwrap_or(&Value::Nil)));
            e.set_lua_global(&name, iv(a.values().get(1).unwrap_or(&Value::Nil)));
            Ok(Some(Vec::new()))
        }
        "getGameHotkey" => match cm.game_var_int("gamehotkey") {
            Some(v) => integer(v),
            None => Ok(None),
        },
        "setGameHotkey" => {
            cm.set_game_var("gamehotkey", EventValue::Int(a.int(0)));
            Ok(Some(Vec::new()))
        }
        "getHotkeyName" => string(lua, ""),
        "getNoticeCode" => integer(cm.notice_code),
        "setNoticeCode" => {
            cm.notice_code = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getCaptainNoticeCode" => integer(cm.captain_notice_code),
        "setCaptainNoticeCode" => {
            cm.captain_notice_code = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "setAdult" | "setAdult2" => {
            cm.adult = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "setPause" => {
            e.pause(a.bool(0));
            Ok(Some(Vec::new()))
        }
        "getVersionParamInt" | "getVersionParamIntNoCheck" => {
            // `getVersionParamInt(name, default)`: the fallback counts when
            // the server params do not carry the name (`FeedBack` toggles the
            // settings menu feedback buttons)
            let v = cm.version_param(&a.str(0));
            let parsed = match &v {
                EventValue::Str(s) if s.trim().is_empty() => None,
                EventValue::Str(s) => s.trim().parse::<i64>().ok(),
                other => Some(other.as_i64()),
            };
            integer(parsed.unwrap_or_else(|| if a.len() > 1 { a.int(1) } else { 0 }))
        }
        "getVersionParamStr" | "getVersionParamStrNoCheck" => {
            let v = cm.version_param(&a.str(0));
            let s = match &v {
                EventValue::Str(s) if s.trim().is_empty() && a.len() > 1 => a.str(1),
                other => other.as_str(),
            };
            string(lua, &s)
        }
        "setVersionParam" => {
            let name = a.str(0);
            cm.set_version_param(&name, iv(a.values().get(1).unwrap_or(&Value::Nil)));
            Ok(Some(Vec::new()))
        }
        "hasVersionParamsLoaded" => boolean(cm.version_params_loaded),
        "getApiId" => integer(cm.api_id),
        "setApiId" => {
            cm.api_id = a.int(0);
            Ok(Some(Vec::new()))
        }
        "getFcmRate" => integer(cm.fcm_rate),
        "setFcmRate" => {
            cm.fcm_rate = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getEnterParam" => string(lua, &cm.enter_param),
        "setEnterParam" => {
            cm.enter_param = a.str(0);
            Ok(Some(Vec::new()))
        }
        "getHashParam" => string(lua, &cm.hash_param),
        "setHashParam" => {
            cm.hash_param = a.str(0);
            Ok(Some(Vec::new()))
        }
        "setIsARMode" => Ok(None),
        // the TP (Tencent) real-name / anti-addiction SDK is not part of the port
        "useTpRealNameAuth" | "sdkRealNameAuth" | "isNeedAntiAddictionTip" => boolean(false),
        "gotoGame" => {
            let name = a.str(0);
            // stage callbacks (`MainMenuStage_Enter`, `SurviveGame_Quit`, …)
            // are queued by the engine, like the original's native switch
            let ok = e.switch_stage(&name);
            if ok {
                let stage = e.game.type_name().to_string();
                // `result` is read by the login flow (`ge.body.entergame.result`:
                // 0 = success, negative = the account error code index)
                e.post_event(17, vec![("entergame".into(), EventValue::Table(vec![("stage".into(), EventValue::Str(stage)), ("result".into(), EventValue::Int(0))]))]);
            }
            boolean(ok)
        }
        // dynamic UI loading of 0.53.15 (`EnableDynamicLoadFile`): the XML
        // documents are parsed on demand; loading runs Lua, so it is queued
        // and executed by `App::drain` once the VM is released
        "parseUIInXml" => {
            let path = a.str(0);
            if !path.is_empty() {
                // frames synchronously (a `getglobal` follows at once), the
                // handlers at the next drain — see `Engine::pending_onload`
                let mut fs = std::mem::take(&mut e.fs);
                let r = e.ui.load_xml(&mut fs, &path);
                e.fs = fs;
                match r {
                    Ok(load) => e.pending_onload.push_back((path, load)),
                    Err(err) => e.log().error("ui", format!("parseUIInXml {path}: {err}")),
                }
            }
            Ok(Some(Vec::new()))
        }
        "parseLuaFileInXml" => {
            let path = a.str(0);
            if !path.is_empty() {
                e.pending_xml.push_back(path);
            }
            Ok(Some(Vec::new()))
        }
        // device id of the (retired) statistics endpoints and the educational
        // edition flag: a stable offline id, never the "lite" edition
        "getDeviceID" => one(Value::String(lua.create_string("offline-device")?)),
        "isEducationLiteGame" => boolean(false),
        // the release build: no development-only reporting / tooling
        "IsDevBuild" | "isDevBuild" => boolean(false),
        // the asset pack is the Android channel (2)
        "getMobileType" => integer(2),
        // no room server offline (`ROOM_SERVER_NONE`)
        "getRoomHostType" => integer(0),
        "setAccount" => {
            let (uin, nick) = (a.int(0), a.str(1));
            e.account.data.uin = uin;
            e.account.data.nick = nick.clone();
            e.account.nickname = nick.clone();
            e.player.uin = uin;
            e.player.nick = nick.clone();
            cm.sdk.uin = uin;
            // called on the "login succeeded" path (`isLogin()` is asked
            // before any account data is synced)
            e.account.logged_in = true;
            Ok(Some(Vec::new()))
        }
        "setAccountEx" => {
            let (uin, nick) = (a.int(0), a.str(1));
            e.account.data.uin = uin;
            e.account.data.nick = nick.clone();
            e.account.nickname = nick;
            e.account.logged_in = true;
            e.player.uin = uin;
            Ok(Some(Vec::new()))
        }
        "getUserAccountInfo" => string(lua, &e.account.nick_name()),
        "setBlockedLogLevel" => {
            cm.blocked_log_level = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "timeSinceStartup" => floats(vec![cm.time_since_startup(e.time_secs) as f32]),
        "getNetworkState" => integer(cm.net_state as i32),
        "getIsIpv6Env" => boolean(cm.net_ipv6),
        "getDataTransferState" => integer(0),
        "checkCmd" => boolean(false),
        "clientLog" => {
            e.log().info("ClientMgr", a.str(0));
            Ok(Some(Vec::new()))
        }
        "setClickEffectEnabled" => {
            cm.click_effect = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "getClickEffectEnabled" => boolean(cm.click_effect),
        "setOneKeyBindCode" => {
            cm.one_key_bind_code = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "setMusicVolume" => {
            e.sound.music_volume = a.f32(0).clamp(0.0, 1.0);
            Ok(Some(Vec::new()))
        }
        "playSound2D" | "playSound2DControl" | "playStoreSound2D" => {
            let name = a.str(0);
            let crate::ogre::engine::Engine { sound, fs, .. } = &mut *e;
            let _ = sound.play_2d_loaded(fs, &name, a.bool(1), 1.0);
            Ok(None)
        }
        "playMusic" => {
            let name = a.str(0);
            let crate::ogre::engine::Engine { sound, fs, .. } = &mut *e;
            let _ = sound.play_music_loaded(fs, &name, 1.0);
            Ok(Some(Vec::new()))
        }
        "stopMusic" => {
            e.sound.stop_music();
            Ok(Some(Vec::new()))
        }
        // no icon: an empty grid draws its slot background only (`ui2.png` is
        // a sprite sheet — without a sub-rectangle the whole sheet showed up)
        "getNullItemIcon" => string(lua, ""),
        // `getItemIcon(id, u, v, w, h, r, g, b)` → (texture, uv…): the item's
        // `Icon` cell names the art — `[name` a block texture, `%liconN` an
        // extra icon sheet, a plain name an item texture. `iconNNNN` ids
        // belong to the hot-update icon atlas, which the base pack lacks
        // (the texture then resolves to the placeholder).
        "getItemIcon" | "getRealItemIcon" => {
            let icon = e.defs.item(a.i32(0)).map(|d| d.icon).filter(|s| !s.is_empty()).unwrap_or_default();
            let path = if let Some(name) = icon.strip_prefix('[') {
                format!("blocks/{name}.png")
            } else if let Some(n) = icon.strip_prefix("%licon") {
                format!("ui/itemexticons/{n}.png")
            } else if icon.is_empty() {
                String::new()
            } else {
                format!("items/{icon}.png")
            };
            Ok(Some(vec![
                Value::String(lua.create_string(path.as_bytes())?),
                Value::Number(0.0),
                Value::Number(0.0),
                Value::Number(0.0),
                Value::Number(0.0),
                Value::Number(255.0),
                Value::Number(255.0),
                Value::Number(255.0),
            ]))
        }
        "getStatistics" | "setStatistics" => {
            let key = a.str(0);
            match m {
                "getStatistics" => integer(e.achievements.statistic(&key)),
                _ => {
                    e.achievements.statistics.insert(key, a.int(1));
                    Ok(Some(Vec::new()))
                }
            }
        }
        "getGameNoiceBrief" | "getGameNoticeContent" => string(lua, ""),
        "getGameHotkey2" => Ok(None),
        "gameExit" | "appalyGameSetData" | "loadGameCfgXml" | "initGameDataStep" | "setDownloadOrder" | "setDownloadStop" => Ok(None),
        // loads the developer games list for the mail page (offline: nothing)
        "loadDeveloperGame" => Ok(Some(Vec::new())),
        "isDebug" => boolean(cm.is_debug),
        "gFunc_setAppMode2" => Ok(None),
        _ => Ok(None),
    }
}

// ---- LuaInterface -----------------------------------------------------------

fn lua_interface(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let _ = this;
    match m {
        "log" => {
            e.log().info("Lua", a.str(0));
            Ok(Some(Vec::new()))
        }
        "getStdioRoot" => string(lua, &e.stdio_root),
        "geturl" => string(lua, &e.url),
        "getCltVersion" => integer(crate::CLIENT_VERSION),
        "getCltTye" => string(lua, &e.clt_type),
        "getDeviceID" => string(lua, &e.device_id),
        "getUin" => integer(e.account.data.uin),
        "getAccountName" => string(lua, &e.account_name),
        "getPasswd" => string(lua, &e.account_passwd),
        "getOpenString" => string(lua, &e.cs.open_string),
        "getBindedEmailWithEncryption" => string(lua, ""),
        "getRoleInfo" | "getRoleInfoWithAvatarSkin" => string(lua, &e.role_info),
        "setRoleInfo" | "setRoleInfoWithAvatarSkin" => {
            e.role_info = a.str(0);
            Ok(Some(Vec::new()))
        }
        "getLantitude" => floats(vec![e.cs.latitude as f32]),
        "getLongtitude" => floats(vec![e.cs.longitude as f32]),
        "getApiId" => integer(e.manager.api_id),
        "random" => {
            let (lo, hi) = (a.int(0), a.int(1));
            if hi > lo {
                integer(e.seed_rand.range_i64(lo, hi + 1))
            } else {
                floats(vec![e.seed_rand.next_f64() as f32])
            }
        }
        "randomseed" => {
            let s = a.int(0) as u32;
            e.seed_rand = crate::util::rng::RandomGenerator::from_seed(s);
            Ok(Some(Vec::new()))
        }
        "band" => integer(a.int(0) & a.int(1)),
        "bor" => integer(a.int(0) | a.int(1)),
        "bnot" => integer(!a.int(0)),
        "lshift" => integer(a.int(0) << a.int(1)),
        "rshift" => integer(a.int(0) >> a.int(1)),
        "isdebug" => boolean(e.manager.is_debug),
        "ispc" => boolean(e.manager.is_pc),
        "get_lua_const" => one(game_const(lua, &a.str(0))),
        "io_dir_exsit" => boolean(e.fs.is_dir(&a.str(0))),
        "os_mkdir" => {
            let _ = e.fs.mkdirs(&a.str(0));
            Ok(Some(Vec::new()))
        }
        "getAccountName2" => Ok(None),
        _ => Ok(None),
    }
}

/// `ConstAtLua` values (same table as [`crate::lua_bindings::game_impls`]).
fn game_const(lua: &Lua, name: &str) -> Value {
    crate::lua_bindings::game_impls::const_at_lua(lua, name)
}

// ---- root functions ---------------------------------------------------------

fn root(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let path = a.str(0);
    match m {
        // a missing file reads as "" (the scripts test `if s_ == "" then`)
        "gFunc_readTxtFile" | "gFunc_getSmallFileTxt" => match e.fs.read_text(&path) {
            Some(t) => string(lua, &t),
            None => string(lua, ""),
        },
        "gFunc_writeTxtFile" => boolean(e.fs.write_text(&path, &a.str(1)).is_ok()),
        "gFunc_isFileExist" | "gFunc_isStdioFileExist" | "gFunc_isNot404" => boolean(e.fs.exists(&path)),
        "gFunc_isStdioDirExist" => boolean(e.fs.is_dir(&path)),
        "gFunc_getStdioFileSize" => match e.fs.file_size(&path) {
            Some(n) => integer(n as i64),
            None => integer(-1),
        },
        "gFunc_getStdioFilepath" => string(lua, &path),
        "gFunc_makeStdioDir" => boolean(e.fs.mkdirs(&path).is_ok()),
        "gFunc_deleteStdioFile" => boolean(e.fs.remove(&path).is_ok()),
        "gFunc_renameStdioPath" => boolean(e.fs.rename(&path, &a.str(1)).is_ok()),
        "gFunc_getSmallFileMd5" | "gFunc_getBigFileMd5" => match e.fs.read_bytes(&path) {
            Some(b) => string(lua, &crate::util::md5::md5_hex(&b)),
            None => Ok(None),
        },
        "gFunc_getmd5" => string(lua, &crate::util::md5::md5_hex(a.str(0).as_bytes())),
        "gFunc_getCountry" => string(lua, "CN"),
        "gFunc_setCountry" => Ok(None),
        "gFunc_getImageFileFormat" => string(lua, crate::util::text::extension(&path)),
        "gFunc_getOperatorAndNetworkType" => integer(0),
        "gFunc_jpg2pngFile" => boolean(false),
        "gFunc_openWebp" | "gFunc_openBrowserUrl" => Ok(None),
        "gFunc_reloadGameUI" | "gFunc_reloadLUA" | "gFunc_reloadXML" => {
            e.set_lua_global("__mw_reload_request", EventValue::Str(m.to_string()));
            Ok(Some(Vec::new()))
        }
        "gFunc_setAppMode" => {
            e.manager.mode = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "gFunc_setGzipFlag" => {
            e.manager.gzip_flag = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "gFunc_urlEscape" => string(lua, &crate::util::text::url_escape(&a.str(0))),
        "DebugString" => {
            e.log().debug("DebugString", a.str(0));
            Ok(Some(Vec::new()))
        }
        "CheckModeDynamicLib" => boolean(false),
        "IsGridIndexType" => boolean((1000..2000).contains(&a.int(0))),
        "MobAddBreedingItem" => {
            e.actors.breeding_items.push((a.i32(0), a.i32(1), a.i32(2)));
            Ok(Some(Vec::new()))
        }
        "GEOHASH_get_disance" | "GEOHASH_get_distance2" => {
            let d = haversine(a.f64(0), a.f64(1), a.f64(2), a.f64(3));
            floats(vec![d as f32])
        }
        _ => Ok(None),
    }
}

fn haversine(lat1: f64, lon1: f64, lat2: f64, lon2: f64) -> f64 {
    let (p1, p2) = (lat1.to_radians(), lat2.to_radians());
    let dp = p2 - p1;
    let dl = (lon2 - lon1).to_radians();
    let h = (dp / 2.0).sin().powi(2) + p1.cos() * p2.cos() * (dl / 2.0).sin().powi(2);
    2.0 * 6_371_000.0 * h.sqrt().asin()
}

fn hsb_to_rgb(h: f32, s: f32, b: f32) -> (i32, i32, i32) {
    let (h, s, b) = if h > 1.0 { (h / 360.0, s, b) } else { (h, s, b) };
    let (s, b) = (s.clamp(0.0, 1.0), b.clamp(0.0, 1.0));
    let (r, g, bl) = match ((h * 6.0).rem_euclid(6.0)) as u32 % 6 {
        0 => (b, b * (1.0 - s * (1.0 - (h * 6.0).rem_euclid(1.0))), b * (1.0 - s)),
        1 => (b * (1.0 - s * (h * 6.0).rem_euclid(1.0)), b, b * (1.0 - s)),
        2 => (b * (1.0 - s), b, b * (1.0 - s * (1.0 - (h * 6.0).rem_euclid(1.0)))),
        3 => (b * (1.0 - s), b * (1.0 - s * (h * 6.0).rem_euclid(1.0)), b),
        4 => (b * (1.0 - s * (1.0 - (h * 6.0).rem_euclid(1.0))), b * (1.0 - s), b),
        _ => (b, b * (1.0 - s), b * (1.0 - s * (h * 6.0).rem_euclid(1.0))),
    };
    ((r * 255.0).round() as i32, (g * 255.0).round() as i32, (bl * 255.0).round() as i32)
}

// ---- account ----------------------------------------------------------------

fn account(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let uin = e.account.data.uin;
    let acc = &mut e.account;
    match m {
        "getAccountData" => handle(lua, e, "AccountData", Object::Class("AccountData")),
        "getUin" => integer(acc.uin()),
        "getNickName" => string(lua, &acc.nick_name()),
        "getAccountName" => string(lua, &e.account_name),
        "isLogin" => boolean(acc.logged_in),
        "isBindAccount" | "isBindTPAccount" => boolean(acc.bind_account),
        "getCurWorldId" => integer(acc.cur_world_id()),
        "getCurWorldSeed" => integer(acc.cur_world_seed()),
        "getCurWorldDesc" => match acc.cur_world_desc() {
            Some(d) => {
                let t = new_record(lua, "WorldDesc")?;
                t.raw_set("worldid", d.owid)?;
                t.raw_set("worldname", d.name.as_str())?;
                t.raw_set("worldtype", d.map_id)?;
                one(Value::Table(t))
            }
            None => Ok(None),
        },
        // the original returns a `WorldList` object with methods
        // (`getNumWorld`, `getWorldDesc`, …), not a plain table
        "getMyWorldList" => handle(lua, e, "WorldList", Object::Class("WorldList")),
        "getMyCreateWorldNum" => integer(acc.my_create_world_num()),
        "getNumOpenWorld" => integer(acc.num_open_world()),
        "getBuddyNum" => integer(acc.buddy_num()),
        "getSvrTime" => integer(acc.svr_time(e.root.now_ms())),
        "getCurGuideLevel" => integer(acc.guide_level),
        "setCurGuideLevel" => {
            acc.guide_level = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getCurGuideStep" => integer(acc.guide_step),
        "setCurGuideStep" => {
            acc.guide_step = a.i32(0);
            Ok(Some(Vec::new()))
        }
        // string keyed flags: `getNoviceGuideState("guidekey")`
        // 0 = single player (no room server offline)
        "getMultiPlayer" => integer(0),
        // share gifts are an account-server feature; nothing to request offline
        "requestShareGiftInfo" => boolean(true),
        "getRoleModel" => integer(acc.role_model.max(1)),
        // prefix of the nickname for VIP accounts (none offline)
        "getBlueVipIconStr" => string(lua, ""),
        "setRoleModel" => {
            acc.role_model = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getRoleSkinModel" => integer(acc.role_skin),
        "setRoleSkinModel" => {
            acc.role_skin = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getRoleIcon" => integer(acc.role_icon),
        "getNoviceGuideState" => {
            let key = a.str(0);
            integer(if key.is_empty() { acc.guide_state } else { acc.novice_state(&key) })
        }
        "setNoviceGuideState" => {
            let key = a.str(0);
            if key.is_empty() {
                acc.guide_state = a.i32(1);
            } else {
                acc.set_novice_state(&key, if a.bool(1) { 1 } else { 0 });
            }
            Ok(Some(Vec::new()))
        }
        "getNoviceGuideStateInt" => integer(acc.novice_state(&a.str(0))),
        "setNoviceGuideStateInt" => {
            let key = a.str(0);
            acc.set_novice_state(&key, a.i32(1));
            Ok(Some(Vec::new()))
        }
        "getCurNoviceGuideTask" => integer(acc.novice_task),
        "setCurNoviceGuideTask" => {
            acc.novice_task = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getCurWorldRecordButton" => integer(acc.cur_record_button),
        "setCurWorldRecordButton" => {
            acc.cur_record_button = a.i32(0);
            Ok(Some(Vec::new()))
        }
        // avatar decorations (head frames): recorded, nothing is drawn
        "setHeadFrameId" => {
            acc.head_frame_id = a.i32(0);
            Ok(Some(Vec::new()))
        }
        // custom skin seats (a shop feature): none in use offline
        "avatar_seat_current" => integer(0),
        "avatar_seat_info" => integer(0),
        "avatar_seat_list" | "avatar_free_seat_list" => {
            let t = lua.create_table()?;
            Ok(Some(vec![Value::Integer(0), Value::Table(t)]))
        }
        "avatar_seat_cfg" => one(Value::Table(lua.create_table()?)),
        // number of owned avatar skins / parts: the offline account owns none
        "avatar_skin_count" => integer(0),
        // account age (days since first login): the offline account is new
        "get_active_days" => integer(1),
        // every skin of the shipped table is usable offline
        "skin_can_show" => boolean(true),
        "isAttentionWorld" => boolean(acc.is_attention_world(a.int(0))),
        "isInMyWorld" => boolean(acc.is_in_my_world(a.int(0))),
        "createNewbieWorld" => {
            let d = acc.create_newbie_world(a.i32(0), a.i32(1), &a.str(2), uin);
            let t = world_desc_record(lua, e, &d)?;
            e.world.desc = d;
            one(Value::Table(t))
        }
        "requestCreateWorld" => {
            // positional form: (worldType, worldName, terraitType, seedName,
            // roleModel, …, needCopyMod); some scripts pass a desc table
            let mut d = crate::game::world::WorldDesc::default();
            if a.values().first().is_some_and(|v| matches!(v, Value::Table(_))) {
                if let Some(t) = a.table(0) {
                    d.name = table_str(&t, "worldname");
                    d.map_id = super::values::table_num(&t, "worldtype") as i32;
                }
            } else {
                let world_type = a.i32(0);
                d.name = a.str(1);
                // 0 生存 / 1 创造 / 6 自由 all start on the ground map
                d.map_id = crate::game::map_id::GROUND;
                d.game_mode = crate::game::world::GameMode::from_code(if world_type == 1 { 1 } else { 0 }).unwrap_or_default();
                let seed_name = a.str(3);
                d.seed_str = seed_name.clone();
                // an empty seed used to be random; a fixed default keeps the demo world
                // (spawn props, aim) reproducible — a typed 地形码 (digits or the
                // game's base-36 codes) drives the original engine's terrain
                // (12345, 6789) is a seed whose origin is a forest in the original's biome map
                let (s1, s2) = if seed_name.trim().is_empty() { (12345u32, 6789u32) } else { crate::game::world::terrgen::terrain_code_seeds(&seed_name) };
                d.seed = s1 as i32;
                d.seed2 = s2 as i32;
            }
            d.owid = 1_000_000 + e.account.my_worlds.len() as i64 * 7;
            d.creator = e.account.nick_name();
            e.account.my_worlds.push(crate::game::account::WorldEntry { desc: d.clone(), downloaded: true, ..Default::default() });
            e.enter_world(&d);
            integer(d.owid)
        }
        "requestDeleteWorld" => {
            let wid = a.int(0);
            let n = e.account.my_worlds.len();
            e.account.my_worlds.retain(|w| w.desc.owid != wid);
            boolean(n != e.account.my_worlds.len())
        }
        "requestEnterWorld" | "requestEnterGame2New" | "enterGame2New" => {
            let wid = a.int(0);
            let ok = e.account.set_cur_world(wid);
            if ok {
                let desc = e.account.cur_world_desc().cloned();
                if let Some(desc) = desc {
                    e.enter_world(&desc);
                }
            }
            boolean(ok)
        }
        "requestOpenOWorld" => boolean(false),
        "requestLoadWorld" => {
            let wid = a.int(0);
            let ok = e.account.set_cur_world(wid);
            if ok {
                let desc = e.account.cur_world_desc().cloned();
                if let Some(desc) = desc {
                    e.enter_world(&desc);
                }
            }
            boolean(ok)
        }
        // the login request of the original went to the account server over
        // HTTP; no transport is ported, so the request is refused. The login
        // flow itself is bypassed in Lua (`ui/mobile/login.lua: EnterGame`)
        "requestEnterGame" | "requestEnterGameByOpenstring" => {
            e.log().warn("Account", &format!("{}: account server transport not ported, request refused", m));
            boolean(false)
        }
        "checkLoadWorld" => boolean(e.account.cur_world.is_some()),
        "logout" | "logoutRoomServer" => {
            acc.logged_in = false;
            Ok(Some(Vec::new()))
        }
        "isFreeze" | "isOWSnapLocked" | "isMultiPlayer" | "isSameDay" | "isSameWeek" => boolean(false),
        "getNetIsp" => string(lua, &acc.net_isp),
        "getNetProvince" => string(lua, &acc.net_province),
        "getWater" => integer(acc.data.wallet.water),
        "getWorms" => integer(acc.data.wallet.worms),
        "addWater" | "addWorms" => {
            let n = a.i32(0);
            if m == "addWater" {
                acc.data.wallet.water += n;
            } else {
                acc.data.wallet.worms += n;
            }
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

fn account_data(_lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let _ = this;
    let d = &mut e.account.data;
    match m {
        "getUin" => integer(d.uin),
        "getMiniCoin" => integer(d.wallet.mini_coin),
        "getMiniBean" => integer(d.wallet.mini_bean),
        "getDiamond" => integer(d.wallet.diamond),
        "getFlower" => integer(d.wallet.flower),
        "getWater" => integer(d.wallet.water),
        "getWorms" => integer(d.wallet.worms),
        "getVipLevel" => integer(d.vip_level),
        // mounts are account items from the server; the offline account owns none
        "getHorseNum" | "getHorseCount" => integer(0),
        "getVipType" => integer(d.vip_type),
        "getGenuisLv" => integer(d.genius_level),
        "getBagSize" => integer(d.bag_size),
        "getNickModify" => integer(d.nick_modify_count),
        "getAccountItemNum" => integer(d.item_num(a.i32(0))),
        "getAccountItem" => integer(d.item_num(a.i32(0))),
        "isItemUnlock" => boolean(d.is_item_unlocked(a.i32(0))),
        "isCollectUin" => boolean(d.collected.contains(&a.int(0))),
        "getCollectUinNum" => integer(d.collected.len()),
        "getOWScore" => integer(d.wallet.ow_score),
        "getSkinTime" => integer(d.skins.get(&a.i32(0)).copied().unwrap_or(0) as i64),
        "setMiniCoin" => {
            d.wallet.mini_coin = a.int(0).max(0);
            Ok(Some(Vec::new()))
        }
        "addMiniCoin" | "addMiniBean" | "addDiamond" | "addFlower" | "addOWScore" => {
            let n = a.int(0);
            match m {
                "addMiniCoin" => d.add_mini_coin(n),
                "addMiniBean" => d.add_mini_bean(n),
                "addDiamond" => d.wallet.diamond = (d.wallet.diamond + n).max(0),
                "addFlower" => d.wallet.flower = (d.wallet.flower + n).max(0),
                _ => d.add_ow_score(n),
            }
            Ok(Some(Vec::new()))
        }
        "addAccountItem" => {
            d.add_item(a.i32(0), a.i32(1));
            Ok(Some(Vec::new()))
        }
        "OperationUnlockItemFlag" => boolean(d.unlock_item(a.i32(0))),
        "OperationUnlockRole" => boolean(d.unlock_role(a.i32(0))),
        "OperationUnlockHorse" => boolean(d.unlock_horse(a.i32(0))),
        "addCollectUin" | "delCollectUin" => {
            let uin = a.int(0);
            if m == "addCollectUin" {
                d.collected.push(uin);
            } else {
                d.collected.retain(|u| *u != uin);
            }
            Ok(Some(Vec::new()))
        }
        "addNickModify" => {
            d.nick_modify_count += a.i32(0);
            Ok(Some(Vec::new()))
        }
        "setNickModify" => {
            d.nick_modify_count = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "clearAccountData" => {
            d.clear();
            Ok(Some(Vec::new()))
        }
        "setPayExtendParamsToServer" | "notifyServerClearCharge" | "upgradeGenuisLv" | "isPaying" => Ok(None),
        "isItemSeriesAward" => boolean(false),
        "getSevenDayGiftFlag" => integer(0),
        _ => Ok(None),
    }
}

// ---- network state ----------------------------------------------------------

fn cs(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // sign-check salt of the (retired) HTTP file servers; offline there
        // is nothing to check against
        "getHttpCheckStringServer" => one(Value::String(lua.create_string("")?)),
        "getDeviceID" => string(lua, &e.cs.device_id),
        "getOpenString" => string(lua, &e.cs.open_string),
        "getPasswd" => string(lua, &e.cs.password),
        "getCltTye" => integer(e.cs.client_type),
        "getLatitude" => floats(vec![e.cs.latitude as f32]),
        "getLongtitude" => floats(vec![e.cs.longitude as f32]),
        "getHttpServer" => string(lua, &e.cs.http_server("http")),
        "getHttpMapServer" => string(lua, &e.cs.http_server("map")),
        "getHttpFriendServer" => string(lua, &e.cs.http_server("friend")),
        "getHttpMailServer" => string(lua, &e.cs.http_server("mail")),
        "getResolveDnsInfo" | "getResolveDnsFriendip" | "getResolveDnsRoomip" => string(lua, "127.0.0.1"),
        "getAccountCreateTime" => integer(e.cs.account_create_time),
        "init" => boolean(true),
        "onLogin" => {
            e.cs.device_id = a.str(0);
            e.cs.open_string = a.str(1);
            boolean(e.cs.on_login())
        }
        "blockcmd" => string(lua, &e.cs.blockcmd(&a.str(0))),
        "calcWorldSig" => string(lua, &format!("{:x}", crate::util::xxtea::key_from_bytes(a.str(0).as_bytes())[0])),
        "CheckWorldSig" => boolean(false),
        "createWorldRecord" => {
            e.cs.world_record = true;
            Ok(Some(Vec::new()))
        }
        "isWorldRecordHaveCamera" => boolean(e.cs.world_record_camera),
        "startGameRecord" => {
            e.cs.world_record = true;
            Ok(Some(Vec::new()))
        }
        "stopGameRecord" => {
            e.cs.world_record = false;
            Ok(Some(Vec::new()))
        }
        // returns the `LuaWebSocket` object itself (the scripts call
        // `s:setLuaCallback` / `CSMgr:closeLuaWebSocket(s)` on it)
        "openLuaWebSocket" => {
            let idx = e.cs.open_websocket(&a.str(0));
            let h = e.alloc("LuaWebSocket", Object::WebSocket(idx));
            e.cs.ws[idx].handle = h;
            one(handle_value(lua, h)?)
        }
        "closeLuaWebSocket" => match a.handle(0) {
            Some(h) => {
                if let Some(Object::WebSocket(idx)) = e.object(h).cloned() {
                    e.ws_close(idx);
                }
                Ok(Some(Vec::new()))
            }
            None => {
                for idx in 0..e.cs.ws.len() {
                    e.ws_close(idx);
                }
                Ok(Some(Vec::new()))
            }
        },
        "onSwitchAccountSucceed" | "beforeSwitchAccount" | "getWorldType" => Ok(None),
        _ => Ok(None),
    }
}

fn ow_world(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getDownloadServerNum" => integer(e.ow_world.download_server_num()),
        "isDownloading" => boolean(e.ow_world.is_downloading()),
        "getDownWorldBtnState" => integer(e.ow_world.transfer.button_state()),
        "isGmCommandsEnabled" => boolean(e.ow_world.gm_commands),
        "getMapServer" => string(lua, &e.ow_world.map_server),
        "setMapServer" => {
            e.ow_world.map_server = a.str(0);
            Ok(Some(Vec::new()))
        }
        "setS2" => {
            e.ow_world.s2 = a.str(0);
            Ok(Some(Vec::new()))
        }
        "getS2" => string(lua, &e.ow_world.s2),
        "reqDownload" | "reqPreUpload" | "reqUpload" | "reqPostUpload" => {
            let wid = a.int(0);
            e.ow_world.req_download(wid);
            e.post_event(40, vec![("downloadWorld".into(), EventValue::Table(vec![("worldid".into(), EventValue::Int(wid))]))]);
            boolean(false)
        }
        "reqStopDownload" | "reqStopUpload" | "reqDeleteUpload" => {
            e.ow_world.cleanup();
            Ok(Some(Vec::new()))
        }
        "reqSetMapBlack" | "reqSetMapChosen" => Ok(None),
        "getWorldBackupInfoNum" | "getWorldOrdinaryBackupInfoNum" => integer(e.ow_world.backup_num()),
        "deleteWorldAllBackups" => boolean(e.ow_world.delete_all_backups()),
        "getWorldBackupInfo" => match e.ow_world.backup_info(a.i32(0)) {
            Some(v) => evv(lua, &v),
            None => Ok(None),
        },
        _ => Ok(None),
    }
}

fn http(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // both go through the same worker; `https://` reports "no TLS" as a
        // failed task, which the scripts treat like an unreachable host
        "downloadHttpFile" | "downloadHttpFileHttps" => integer(e.http_download(&a.str(0), &a.str(1))),
        "getDownloadHttpProgress" => integer(e.http.progress_of(a.i32(0))),
        "getHttpContentSize" => integer(e.http.content_size(a.i32(0))),
        "getHttpContentStr" => string(lua, &e.http.content_str(a.i32(0))),
        "getFileName" => string(lua, &e.http.file_name),
        "httpPost" => integer(e.http_post(&a.str(0), &a.str(1))),
        "rpc" | "report" | "reportPost" => string(lua, &e.http.post(&a.str(0))),
        _ => Ok(None),
    }
}

fn websocket(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    use crate::game::net::{WS_CLOSED, WS_OPEN};
    let idx = this.and_then(|h| e.object(h).cloned()).and_then(|o| match o {
        Object::WebSocket(i) => Some(i),
        _ => None,
    });
    let Some(idx) = idx else {
        return match m {
            "open" | "send" => boolean(false),
            "getState" => integer(WS_CLOSED),
            _ => Ok(None),
        };
    };
    match m {
        "open" => boolean(e.ws_open(idx)),
        "getState" => integer(e.cs.ws.get(idx).map(|w| w.state).unwrap_or(WS_CLOSED)),
        "send" => boolean(e.ws_send(idx, &a.str(0))),
        "close" => {
            e.ws_close(idx);
            Ok(None)
        }
        // both take the name of a global function
        "setLuaCallback" => {
            if let Some(w) = e.cs.ws.get_mut(idx) {
                w.callback = a.str(0);
            }
            Ok(None)
        }
        "setLuaStateCallback" => {
            if let Some(w) = e.cs.ws.get_mut(idx) {
                w.state_callback = a.str(0);
            }
            Ok(None)
        }
        // the engine pumps every socket once per frame
        "tick" => {
            let _ = (lua, WS_OPEN);
            Ok(None)
        }
        _ => Ok(None),
    }
}

fn buddies(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getBuddyNum" => integer(e.account.buddy_num()),
        "getBuddy" | "getBuddyInfo" => match e.account.buddy(a.int(0)) {
            Some(b) => {
                let t = new_record(lua, "BuddyInfo")?;
                t.raw_set("uin", b.uin)?;
                t.raw_set("nickname", b.nick.as_str())?;
                t.raw_set("online", b.online)?;
                t.raw_set("level", b.level)?;
                t.raw_set("vip", b.vip)?;
                one(Value::Table(t))
            }
            None => Ok(None),
        },
        "getIthBuddy" => match e.account.buddies.get(usize::try_from(a.i32(0)).unwrap_or(usize::MAX)) {
            Some(b) => {
                let t = new_record(lua, "BuddyInfo")?;
                t.raw_set("uin", b.uin)?;
                t.raw_set("nickname", b.nick.as_str())?;
                one(Value::Table(t))
            }
            None => Ok(None),
        },
        "addBuddy" => {
            let b = crate::game::account::BuddyInfo { uin: a.int(0), nick: a.str(1), online: a.bool(2), ..Default::default() };
            boolean(e.account.add_buddy(b))
        }
        "removeBuddy" => boolean(e.account.remove_buddy(a.int(0))),
        "isBuddy" => boolean(e.account.buddy(a.int(0)).is_some()),
        "clearBuddy" => {
            e.account.buddies.clear();
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

fn sdk(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let _ = a;
    match m {
        "getMachineLocation" => {
            let t = new_record(lua, "MachineLocation")?;
            t.raw_set("country", "CN")?;
            t.raw_set("province", "")?;
            t.raw_set("city", "")?;
            t.raw_set("isp", e.account.net_isp.as_str())?;
            one(Value::Table(t))
        }
        "checkQQLogin" => boolean(false),
        "payResult" => integer(e.manager.sdk.pay_result),
        "getTpLoginAccount" => string(lua, &e.manager.sdk.account),
        // foldable-screen detection (the shop rearranges a few panels on
        // such devices); the desktop build is a regular screen
        "isCollapsableDevice" => boolean(false),
        "getQQUserInfo" => Ok(None),
        "showShareEnabled" => boolean(e.manager.sdk.share_enabled),
        "getApplePayTransactId" => string(lua, ""),
        "setApplePayTransactId" => Ok(None),
        _ => Ok(None),
    }
}

// ---- properties -------------------------------------------------------------

pub fn var_get(lua: &Lua, e: &mut Engine, class: &str, member: &str, this: Option<&Value>) -> crate::lua_bindings::R<Option<Value>> {
    let h = this.and_then(ScriptVm::take_handle);
    match (class, member, h.and_then(|h| e.object(h).cloned())) {
        ("AccountItem", "itemId", _) | ("AccountItem", "num", _) => Ok(None),
        ("PlatformSdkManager", "getMachineLocation", _) => Ok(None),
        ("MachineLocation", "country", _) => Ok(Some(Value::String(lua.create_string("CN")?))),
        ("MachineLocation", "isp", _) => Ok(Some(Value::String(lua.create_string(&e.account.net_isp)?))),
        _ => Ok(None),
    }
}

pub fn var_set(_lua: &Lua, _e: &mut Engine, _class: &str, _member: &str, _this: Option<&Value>, _value: &Value) -> bool {
    false
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::manager::{MODE_API, PLATFORM_ANDROID, PLATFORM_APPLE, PLATFORM_LINUXPC, PLATFORM_WIN32};
    use crate::lua_bindings::Registry;

    #[test]
    fn distances_and_colours() {
        // Paris → London ≈ 343 km
        let d = haversine(48.8566, 2.3522, 51.5074, -0.1278);
        assert!((d - 343_000.0).abs() < 3_000.0, "{}", d);
        assert!(haversine(0.0, 0.0, 0.0, 0.0).abs() < 1e-6);
        assert_eq!(hsb_to_rgb(0.0, 0.0, 1.0), (255, 255, 255));
        assert_eq!(hsb_to_rgb(0.0, 1.0, 1.0), (255, 0, 0));
        let (_, g, _) = hsb_to_rgb(120.0, 1.0, 1.0);
        assert_eq!(g, 255, "hue 120° is green");
        let (_, _, b) = hsb_to_rgb(240.0, 1.0, 1.0);
        assert_eq!(b, 255, "hue 240° is blue");
        assert_eq!(hsb_to_rgb(0.5, 1.0, 1.0), (0, 255, 255), "cyan");
        assert_eq!(hsb_to_rgb(0.0, 1.0, 2.0), (255, 0, 0), "brightness clamps");
    }

    #[test]
    fn version_strings() {
        let parts = |v: i64| format!("{}.{}.{}", v / 256 / 256, (v / 256) % 256, v % 256);
        assert_eq!(parts(7680), "0.30.0");
        let parse = |s: &str| s.split('.').map(|p| p.parse::<i64>().unwrap_or(0)).take(3).enumerate().map(|(i, p)| p << (8 * (2 - i))).sum::<i64>();
        assert_eq!(parse("0.30.0"), 7680);
    }

    #[test]
    fn manager_constants() {
        assert_eq!(MODE_API, 0);
        assert_eq!(PLATFORM_LINUXPC, 4);
        assert_eq!(PLATFORM_ANDROID, 2);
        assert_eq!(PLATFORM_APPLE, 3);
        assert_eq!(PLATFORM_WIN32, 1);
        let r = Registry::get();
        assert!(r.class_named("LuaInterface").is_some());
        assert!(r.lookup("ClientManager", "gotoGame").is_some());
        assert!(r.lookup("Nope", "x").is_none());
    }
}
