//! Hand-written bindings of the game layer: `World`, `DefManager`,
//! `PlayerControl` / `ClientPlayer` / `ClientActor`, `BackPack`,
//! `GameEventQue` / `GameEvent`, game stages, containers, attributes, the
//! small managers and the value types (`ScriptIntArray`, `ConstAtLua`).
//!
//! Every function returns `Ok(None)` when the member is not handled; the
//! dispatcher then tries the next group and finally the logging stub.

use mlua::{Lua, Value};

use super::{event_to_value, handle_value, new_record, Registry, R};
use super::values::{def_table_of_class, table_num, value_to_event, Args};
use crate::game::actor::flag;
use crate::game::event::{body_field_of_post, class_vars, event_id, event_of_post, EventValue};
use crate::game::game::PlayerBriefInfo;
use crate::game::world::physics;
use crate::game::world::GameMode;
use crate::ogre::engine::{Engine, Object};
use crate::ogre::math::{coord_div_block, IVec3, Vec3};
use crate::ogre::script_vm::ScriptVm;

pub type Out = std::result::Result<Option<Vec<Value>>, mlua::Error>;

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
/// Allocate a handle and push it.
fn handle(lua: &Lua, e: &mut Engine, class: &'static str, obj: Object) -> Out {
    let h = e.alloc(class, obj);
    one(handle_value(lua, h)?)
}
fn list(lua: &Lua, v: EventValue) -> Out {
    one(event_to_value(lua, &v)?)
}
fn iv3(x: i32, y: i32, z: i32) -> IVec3 {
    IVec3::new(x, y, z)
}
fn ev(v: &Value) -> EventValue {
    value_to_event(v)
}
fn def_row(lua: &Lua, e: &mut Engine, class: &'static str, id: i32) -> Out {
    match def_table_of_class(class) {
        Some(table) => handle(lua, e, class, Object::DefRow { table, id }),
        None => Ok(None),
    }
}

/// Entry point of the group.
pub fn call(lua: &Lua, e: &mut Engine, module: &str, member: &str, this: Option<&Value>, args: &Args) -> Out {
    let this_h = this.and_then(ScriptVm::take_handle);
    let obj = this_h.and_then(|h| e.object(h).cloned());
    let actor = match &obj {
        Some(Object::Actor(id)) => Some(*id),
        _ => None,
    };
    match module {
        "World" => world(lua, e, member, args),
        "DefManager" => defs(lua, e, member, args),
        "BackPack" => backpack(lua, e, member, args),
        "BackPackGrid" => grid(lua, e, this_h, member, args),
        "WorldContainerMgr" => containers(lua, e, member, args),
        "GameEventQue" => event_que(lua, e, member, args),
        "ClientActorMgr" => actor_mgr(lua, e, member, args),
        "ClientGame" | "SurviveGame" | "MainMenuStage" | "SimpleLoadingStage" => game(lua, e, member, args),
        "WorldManager" => world_manager(lua, e, member, args),
        "WorldList" => world_list(lua, e, member, args),
        "ScriptIntArray" => int_array(lua, e, this_h, member, args),
        "CameraConfig" => camera_config(e, member, args),
        _ => match actor {
            Some(id) if matches!(module, "ClientActor" | "ActorLiving" | "ClientMob" | "ClientPlayer") => actor_call(lua, e, id, member, args),
            Some(id) if matches!(module, "ActorAttrib" | "LivingAttrib" | "PlayerAttrib" | "MobAttrib") => attrib(lua, e, id, member, args),
            // `CurMainPlayer` (the `PlayerControl` singleton) is `Object::Player`;
            // the other singletons of these classes (`MainPlayerAttrib` →
            // `Object::Class("PlayerAttrib")`) address the main player too
            // (`getPosition` and the other actor members resolve through the
            // base chain to `ClientActor`, so that path is accepted too)
            _ if matches!(module, "PlayerControl" | "ClientPlayer" | "ClientActor" | "ActorAttrib" | "LivingAttrib" | "PlayerAttrib") && matches!(obj, None | Some(Object::Player) | Some(Object::Class(_))) => player(lua, e, module, member, args),
            _ => match managers(lua, e, this_h, module, member, args) {
                Ok(None) => value_methods(lua, e, this_h, member, args),
                other => other,
            },
        },
    }
}

// ---- World ------------------------------------------------------------------

fn world(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let (x, y, z) = (a.i32(0), a.i32(1), a.i32(2));
    match m {
        // the map maker tool mode is not simulated
        "isGameMakerToolMode" => boolean(false),
        // the custom player model (an imported model uuid): none
        "getCustomModel" => one(Value::String(lua.create_string("")?)),
        "getBlockID" => integer(e.world.get_block_id(x, y, z, &e.defs)),
        "getBlockData" => integer(e.world.get_block_data(x, y, z, &e.defs)),
        "setBlockAll" => boolean(e.world.set_block_all(x, y, z, a.i32(3), a.i32(4), &e.defs)),
        "setBlockData" => boolean(e.world.set_block_data(x, y, z, a.i32(3), &e.defs)),
        "destroyBlock" => {
            let id = e.world.get_block_id(x, y, z, &e.defs);
            let destroyed = e.world.destroy_block(x, y, z, &e.defs);
            if destroyed && id > 0 {
                e.block_broken(x, y, z, id);
            }
            boolean(destroyed)
        }
        "isBlockAir" => boolean(e.world.is_block_air(x, y, z, &e.defs)),
        "isBlockLiquid" => boolean(e.world.is_block_liquid(x, y, z, &e.defs)),
        "isBlockSolid" => boolean(e.world.is_block_solid(x, y, z, &e.defs)),
        "isBlockNormalCube" => boolean(e.world.is_block_normal_cube(x, y, z, &e.defs)),
        // `getBlockPowerStatus(pos)`: the circuit state of the block
        "getBlockPowerStatus" => {
            let (px, py, pz) = match a.table(0) {
                Some(t) => (table_num(&t, "x") as i32, table_num(&t, "y") as i32, table_num(&t, "z") as i32),
                None => (x, y, z),
            };
            let mut circuit = std::mem::take(&mut e.world.circuit);
            let on = circuit.block_power_status(&mut e.world, &e.defs, crate::ogre::math::IVec3::new(px, py, pz));
            e.world.circuit = circuit;
            boolean(on)
        }
        "isBlockOpaqueCube" => boolean(e.world.is_block_opaque_cube(x, y, z, &e.defs)),
        "canPlaceBlockAt" => boolean(e.world.can_place_block_at(x, y, z, a.i32(3), &e.defs)),
        "canBlockSeeTheSky" => boolean(e.world.can_block_see_sky(x, y, z, &e.defs)),
        "fertilizeBlock" => boolean(e.world.fertilize_block(x, y, z, &e.defs)),
        "coordDivBlock" => integer(coord_div_block(Vec3::new(a.f32(0), a.f32(1), a.f32(2))).x),
        "getBlockNumInRange" => integer(e.world.count_block_in_range(iv3(a.i32(1), a.i32(2), a.i32(3)), iv3(a.i32(4), a.i32(5), a.i32(6)), a.i32(0), &e.defs)),
        "hasBlockInRange" => boolean(e.world.has_block_in_range(iv3(a.i32(1), a.i32(2), a.i32(3)), iv3(a.i32(4), a.i32(5), a.i32(6)), a.i32(0), &e.defs)),
        "findAllBlock" => {
            let found = e.world.find_block(iv3(a.i32(1), a.i32(2), a.i32(3)), iv3(a.i32(4), a.i32(5), a.i32(6)), a.i32(0), 256, &e.defs);
            let mut items = Vec::new();
            for p in found {
                items.push(EventValue::Table(vec![("x".into(), EventValue::Int(p.x as i64)), ("y".into(), EventValue::Int(p.y as i64)), ("z".into(), EventValue::Int(p.z as i64))]));
            }
            list(lua, EventValue::List(items))
        }
        "findBlockFast" => match e.world.find_block(iv3(x - 8, y - 8, z - 8), iv3(x + 8, y + 8, z + 8), a.i32(0), 1, &e.defs).first() {
            Some(p) => ints(vec![p.x, p.y, p.z]),
            None => Ok(None),
        },
        "genRandomInt" => {
            let (lo, hi) = (a.i32(0).min(a.i32(1)), a.i32(0).max(a.i32(1)));
            integer(e.seed_rand.range_i64(lo as i64, hi as i64 + 1))
        }
        "getActorMgr" => handle(lua, e, "ClientActorMgr", Object::Class("ClientActorMgr")),
        "getContainerMgr" => handle(lua, e, "WorldContainerMgr", Object::Class("WorldContainerMgr")),
        "getRenderer" => handle(lua, e, "WorldRenderer", Object::Class("WorldRenderer")),
        "getWorldProxy" => handle(lua, e, "WorldProxy", Object::Class("WorldProxy")),
        "getCurMapID" => integer(e.world.cur_map_id()),
        "getSeaLevel" => integer(crate::game::world::SEA_LEVEL),
        "getTimeInDay" | "getCustonGameTime" => integer(e.world.time_in_day()),
        "getHours" => integer(e.world.hours()),
        "isDaytime" => boolean(e.world.is_daytime()),
        "getOWID" => integer(e.world.desc.owid),
        "getGravity" => integer(100),
        "getBGMusicMode" => integer(0),
        "getReviveMode" => integer(e.world.rule_option_id(0)),
        "getRuleOptionID" => integer(e.world.rule_option_id(a.i32(0))),
        "setGameRule" => {
            let (rule, value) = (a.i32(0), a.i32(1));
            e.world.set_game_rule(rule, value);
            // rule 3 is `GMRULE_WEATHER` (`WEATHERSTATUS`: 1 shine, 2 rain):
            // rain falls as snow in the cold biomes
            if rule == 3 {
                let (bx, bz) = e.actors.main_player().map(|p| ((p.pos.x / 100.0) as i32, (p.pos.z / 100.0) as i32)).unwrap_or((0, 0));
                let (heat, _) = e.world.generator.climate(bx, bz);
                let weather = match value {
                    2 if heat < 25.0 => Some("snow"),
                    2 => Some("rain"),
                    _ => None,
                };
                e.effect("weather", &[], weather);
            }
            Ok(Some(Vec::new()))
        }
        "resetGameRuleOptions" => {
            e.world.reset_game_rules(&e.defs);
            Ok(Some(Vec::new()))
        }
        "getHeat" | "getHumidity" => {
            let (heat, humid) = e.world.generator.climate(a.i32(0), a.i32(1));
            integer((if m == "getHeat" { heat } else { humid }).round() as i64)
        }
        "getRangeXZ" => ints(vec![a.i32(0), a.i32(1), e.world.range_xz.max(1), e.world.range_xz.max(1)]),
        "getChunkProperSpawnPos" => {
            // scripts pass (chunkX, 0, chunkZ); answer in block coordinates
            let p = e.world.chunk_proper_spawn_pos(a.i32(0) * 16 + 8, a.i32(2) * 16 + 8, &e.defs);
            ints(vec![p.x, p.y + 1, p.z])
        }
        "getCameraEditState" => integer(e.camera.edit_state),
        "setCameraEditState" => {
            e.camera.set_edit_state(a.i32(0));
            Ok(Some(Vec::new()))
        }
        "getCustomCameraFov" => floats(vec![e.camera.config.fov]),
        "getCustomCameraPosition" => floats(vec![e.camera.config.position.x, e.camera.config.position.y, e.camera.config.position.z]),
        "getCustomCameraLookDir" => floats(vec![e.camera.config.look_dir.x, e.camera.config.look_dir.y, e.camera.config.look_dir.z]),
        "getCustomCameraOption" => floats(vec![e.camera.config.option(a.i32(0))]),
        "setCustomCameraFov" => {
            e.camera.config.fov = a.f32(0);
            Ok(Some(Vec::new()))
        }
        "setCustomCameraPosition" => {
            e.camera.config.position = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            Ok(Some(Vec::new()))
        }
        "setCustomCameraLookDir" => {
            e.camera.config.look_dir = Vec3::new(a.f32(0), a.f32(1), a.f32(2)).normalize();
            Ok(Some(Vec::new()))
        }
        "setCustomCameraOption" => {
            e.camera.config.set_option(a.i32(0), a.f32(1));
            Ok(Some(Vec::new()))
        }
        "isCreativeMode" => boolean(e.world.game_mode().is_creative()),
        "isSurviveMode" => boolean(e.world.game_mode() == GameMode::Survive),
        "isGodMode" => boolean(e.world.game_mode() == GameMode::God),
        "isFreeMode" => boolean(e.world.game_mode() == GameMode::Free),
        "isExtremityMode" => boolean(e.world.game_mode() == GameMode::Extremity),
        "isGameMakerMode" => boolean(e.world.game_mode() == GameMode::GameMaker),
        "isGameMakerRunMode" => boolean(false),
        "isCreateRunMode" | "isCustomGame" => boolean(false),
        "isUnlockItem" => boolean(e.player.is_item_unlocked(a.i32(0))),
        // real block light (sky light and torch light of the renderer's grids)
        "getBlockLightValue" => {
            let (sky, torch) = e.world_renderer.block_light(&e.world, &e.defs, x, y, z);
            integer(sky.max(torch) as i64)
        }
        "getFullBlockLightValue" => {
            let (sky, torch) = e.world_renderer.block_light(&e.world, &e.defs, x, y, z);
            let hour = e.world.time_in_day() as f32 * 24.0 / crate::game::world::DAY_TICKS as f32;
            let day = crate::ogre::render::world::WorldRenderer::day_factor(hour);
            integer(((sky as f32 * day).max(torch as f32).round()) as i64)
        }
        "getBlockSunIllum" => {
            let (sky, _) = e.world_renderer.block_light(&e.world, &e.defs, x, y, z);
            integer(sky as i64)
        }
        "getBlockTorchIllum" => {
            let (_, torch) = e.world_renderer.block_light(&e.world, &e.defs, x, y, z);
            integer(torch as i64)
        }
        "placeTree" => {
            let mut rng = crate::util::rng::RandomGenerator::from_seed((x as u32).wrapping_mul(31) ^ z as u32);
            let gen = e.world.generator.clone();
            gen.place_tree(&mut e.world, x, y, z, &e.defs, &mut rng);
            Ok(Some(Vec::new()))
        }
        "clearGmaeMakerEventScripts" | "ignoreSave" => Ok(None),
        _ => Ok(None),
    }
}

// ---- DefManager -------------------------------------------------------------

/// Class of a `getXDef…` getter (`getItemDefByIndex` → `ItemDef`).
fn def_class(member: &str) -> Option<&'static str> {
    let base = member.strip_prefix("get")?;
    let class = base.trim_end_matches("ByIndex").trim_end_matches("ByID").trim_end_matches("ByKey");
    let reg = Registry::get();
    reg.class_named(class).or_else(|| reg.class_named(&format!("{}Def", class)))
}

fn defs(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let id = a.i32(0);
    match m {
        "getStringDef" => match e.defs.get_string(id) {
            Some(s) => one(Value::String(lua.create_string(s)?)),
            None => Ok(None),
        },
        "setLanguage" => {
            e.defs.set_language(&a.str(0));
            e.const_language = a.str(0);
            // UI XML elements are created for this `lang_ver` code
            let code = a.str(0).to_ascii_lowercase();
            e.ui.set_language(if code.contains("tw") { "tw" } else if code.contains("en") { "en" } else { "cn" });
            Ok(Some(Vec::new()))
        }
        "getKeyName" => match e.defs.table("itemdef").map(|t| t.get(id, "Key").to_string()).filter(|s| !s.is_empty()) {
            Some(k) => one(Value::String(lua.create_string(k)?)),
            None => Ok(None),
        },
        "getRandomName" => one(Value::String(lua.create_string(e.defs.random_name(&mut e.seed_rand).unwrap_or_default())?)),
        "filterString" => one(Value::String(lua.create_string(a.str(0))?)),
        // no word blacklist in this build: nothing is ever filtered (the
        // original returned true only for blacklisted input, and an empty
        // name was always fine)
        "checkFilterString" => boolean(false),
        // no physics material table in this build
        "getPhysicsMaterialDefNum" => integer(0),
        "getPhysicsMaterialDef" | "getPhysicsMaterialDefByIndex" => Ok(Some(Vec::new())),
        "isNpcTrade" => boolean(e.defs.table("npctradedef").map(|t| t.exists(id)).unwrap_or(false)),
        "getCurAccordEnchantDef" => match e.accord_enchants.first().map(|(i, _)| *i) {
            Some(eid) => def_row(lua, e, "EnchantDef", eid),
            None => Ok(None),
        },
        "getCurAccordEnchantsNum" => integer(e.accord_enchants.len()),
        "setCurAccordEnchants" => {
            e.accord_enchants = vec![(id, a.i32(1))];
            Ok(Some(Vec::new()))
        }
        "getRoleSkinByIndex" | "getStorePropByID" | "getStorePropByIndex" | "getStoreHorseByID" | "getStoreHorseByIndex" => {
            let class = if m.starts_with("getRoleSkin") { "RoleSkinDef" } else if m.starts_with("getStoreProp") { "StorePropDef" } else { "StoreHorseDef" };
            let table = match def_table_of_class(class) {
                Some(t) => t,
                None => return Ok(None),
            };
            let real = if m.ends_with("ByIndex") { e.defs.id_by_index(table, id) } else { Some(id) };
            match real {
                Some(rid) => handle(lua, e, class, Object::DefRow { table, id: rid }),
                None => Ok(None),
            }
        }
        _ => {
            if let Some(base) = m.strip_prefix("get").and_then(|b| b.strip_suffix("Num").or_else(|| b.strip_suffix("Count"))) {
                let reg = Registry::get();
                if let Some(class) = reg.class_named(&format!("{}Def", base)).or_else(|| reg.class_named(base)) {
                    if let Some(table) = def_table_of_class(class) {
                        return integer(e.defs.num(table));
                    }
                }
            }
            let Some(class) = def_class(m) else { return Ok(None) };
            let Some(table) = def_table_of_class(class) else { return Ok(None) };
            let real = if m.ends_with("ByIndex") { e.defs.id_by_index(table, id) } else { Some(id) };
            match real {
                Some(rid) => handle(lua, e, class, Object::DefRow { table, id: rid }),
                None => Ok(None),
            }
        }
    }
}

// ---- BackPack ---------------------------------------------------------------

fn stack_max(e: &Engine, item: i32) -> i32 {
    e.defs.item(item).map(|d| d.stack_max).filter(|n| *n > 0).unwrap_or(64)
}

/// Tell the GUIs the backpack / the opened container changed
/// (`GE_BACKPACK_CHANGE`, `grid_index` −1 = every grid): the storage box
/// redraws both sides.
fn backpack_changed(e: &mut Engine) {
    use crate::game::event::EventValue as V;
    if let Some(id) = crate::game::event::event_id("GE_BACKPACK_CHANGE") {
        e.post_event(id, vec![("backpack".to_string(), V::Table(vec![("grid_index".to_string(), V::Int(-1))]))]);
    }
}

/// The slot a UI grid index refers to: the backpack (`BACKPACK_START_INDEX`,
/// the shortcut bar `SHORTCUT_START_INDEX` + i is the same grid) or, for the
/// container bases (storage 3000, furnace 9000, emitter 20000, sensors
/// 22000, ...; the grid is the index modulo 1000), the container the player
/// opened last (`OpenContainer`).
pub enum Slot {
    Pack(i32),
    Container(IVec3, i32),
}

fn slot(e: &Engine, index: i32) -> Option<Slot> {
    if index < 0 {
        return None;
    }
    if index < 2000 {
        return Some(Slot::Pack(index % 1000));
    }
    // the craft table's matrix is the backpack's own craft grids
    if (4000..5000).contains(&index) {
        return Some(Slot::Pack(-1));
    }
    e.open_container.map(|pos| Slot::Container(pos, index % 1000))
}

/// Read a slot (a copy of its grid).
fn slot_grid(e: &Engine, index: i32) -> Option<crate::game::item::BackPackGrid> {
    match slot(e, index)? {
        Slot::Pack(i) => e.backpack.grid(i).cloned(),
        Slot::Container(pos, i) => e.world.containers.get(&pos).and_then(|c| c.grids.grid(i)).cloned(),
    }
}

/// Change a slot; container edits mark the container dirty and notify the
/// circuit block (an emitter's fill level feeds a comparator).
fn slot_edit<R>(e: &mut Engine, index: i32, f: impl FnOnce(&mut crate::game::item::BackPackGrid) -> R) -> Option<R> {
    match slot(e, index)? {
        Slot::Pack(i) => e.backpack.grid_mut(i).map(f),
        Slot::Container(pos, i) => {
            let g = e.world.container_at(pos).and_then(|c| c.grids.grid_mut(i)).map(f);
            if let Some(c) = e.world.container_at(pos) {
                c.dirty = true;
            }
            let id = e.world.get_block_id(pos.x, pos.y, pos.z, &e.defs);
            crate::game::world::circuit::Circuit::block_changed(&e.world.chunks, &mut e.world.circuit_dirty, &e.defs, pos, id);
            g
        }
    }
}

fn backpack(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let (id, n) = (a.i32(0), a.i32(1));
    match m {
        // the grid count of an index range: the backpack's, or the open
        // container's for a container base
        "getGridCount" => {
            let n = if id >= 2000 && !(4000..5000).contains(&id) {
                e.open_container.and_then(|pos| e.world.containers.get(&pos)).map(|c| c.grids.len() as i32).unwrap_or(0)
            } else {
                e.backpack.get_grid_count()
            };
            integer(n)
        }
        "addItem" | "addCraftProduct" => {
            let ok = e.backpack.add_item(id, n.max(1), stack_max(e, id));
            boolean(ok)
        }
        "removeItem" | "removeItemInNormalPack" => boolean(e.backpack.remove_item(id, n.max(1))),
        "clearPack" => {
            e.backpack.clear();
            Ok(Some(Vec::new()))
        }
        "consumeOneMaterial" => boolean(e.backpack.consume_one(id)),
        "index2Grid" => {
            let idx = e.backpack.index2_grid(id);
            if idx < 0 {
                Ok(None)
            } else {
                handle(lua, e, "BackPackGrid", Object::Grid(idx))
            }
        }
        // item id of a grid, 0 when empty (the scripts compare it:
        // `if ClientBackpack:getGridItem(i) > 0`)
        "getGridItem" => integer(slot_grid(e, id).map(|g| g.item_id).unwrap_or(0)),
        "getGridItemName" => match slot_grid(e, id).filter(|g| g.item_id != 0) {
            Some(g) => one(Value::String(lua.create_string(e.defs.item(g.item_id).map(|d| d.name).unwrap_or_default())?)),
            None => one(Value::String(lua.create_string("")?)),
        },
        "getGridNum" => integer(slot_grid(e, id).map(|g| g.num).unwrap_or(0)),
        "getGridMaxStack" => integer(slot_grid(e, id).map(|g| stack_max(e, g.item_id)).unwrap_or(0)),
        "getGridDuration" => integer(slot_grid(e, id).map(|g| g.durability).unwrap_or(0)),
        "getGridMaxDuration" => integer(slot_grid(e, id).map(|g| g.max_durability).unwrap_or(0)),
        "getGridToolType" => integer(slot_grid(e, id).map(|g| e.defs.item(g.item_id).map(|d| d.tool_type).unwrap_or(0)).unwrap_or(0)),
        "getGridSortId" => integer(slot_grid(e, id).map(|g| e.defs.item(g.item_id).map(|d| d.sort_id).unwrap_or(0)).unwrap_or(0)),
        "getGridUserdataStr" => one(Value::String(lua.create_string(slot_grid(e, id).map(|g| g.user_data.clone()).unwrap_or_default())?)),
        "getGridEnough" => boolean(e.backpack.count_of(id) >= n),
        "canPutItem" | "enoughGridForItem" => {
            let free = e.backpack.pack.grids.iter().filter(|g| g.is_empty()).count();
            boolean(free > 0 || e.backpack.count_of(id) > 0)
        }
        "setItem" => {
            let ok = if id >= 2000 { slot_edit(e, id, |g| g.set_item(a.i32(1), a.i32(2))).is_some() } else { e.backpack.set_item(id, a.i32(1), a.i32(2)) };
            if ok {
                backpack_changed(e);
            }
            boolean(ok)
        }
        // `placeItem`: move `num` items of grid `from` into grid `to`
        "placeItem" => {
            let ok = move_items(e, id, n, a.i32(2));
            if ok {
                backpack_changed(e);
            }
            boolean(ok)
        }
        "swapItem" | "moveItem" | "shiftMoveItem" => boolean(e.backpack.swap_item(id, n)),
        "sortPack" | "sortStorageBox" => {
            e.backpack.sort();
            Ok(Some(Vec::new()))
        }
        "setCurShortcut" => boolean(e.player.set_cur_shortcut(id)),
        "getCurCraftIdsNum" => integer(e.backpack.cur_craft_ids.len()),
        "setBackPackData" | "addBackPackData" => {
            // "id,num,id,num" inventory sync blob
            let parts: Vec<i64> = a.str(0).split(|c: char| !c.is_ascii_digit() && c != '-').filter(|p| !p.is_empty()).map(|p| p.parse().unwrap_or(0)).collect();
            e.backpack.pack.clear();
            for pair in parts.chunks(2) {
                if pair.len() == 2 && pair[0] != 0 {
                    e.backpack.pack.add(pair[0] as i32, pair[1].max(1) as i32, 0, 64);
                }
            }
            e.backpack.data_index += 1;
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

fn grid(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let Some(Object::Grid(idx)) = this.and_then(|h| e.object(h).cloned()) else { return Ok(None) };
    match m {
        "getItemID" => integer(e.backpack.grid(idx).map(|g| g.item_id).unwrap_or(0)),
        "getNum" => integer(e.backpack.grid(idx).map(|g| g.num).unwrap_or(0)),
        "getSrcItemID" => integer(e.backpack.grid(idx).map(|g| g.item_id).unwrap_or(0)),
        "getUserdataStr" => one(Value::String(lua.create_string(e.backpack.grid(idx).map(|g| g.user_data.clone()).unwrap_or_default())?)),
        "setItem" => {
            if let Some(g) = e.backpack.grid_mut(idx) {
                g.set_item(a.i32(0), a.i32(1));
            }
            Ok(Some(Vec::new()))
        }
        "setUserdataStr" => {
            if let Some(g) = e.backpack.grid_mut(idx) {
                g.user_data = a.str(0);
            }
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

// ---- containers -------------------------------------------------------------

fn containers(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    let pos = iv3(a.i32(0), a.i32(1), a.i32(2));
    match m {
        "getStorageBox" => handle(lua, e, "WorldStorageBox", Object::Container(pos)),
        "getFurnace" => handle(lua, e, "WorldFurnace", Object::Container(pos)),
        "addFurnace" | "addStorageBox" => {
            e.world.open_container(pos, m, crate::game::item::CONTAINER_SIZE);
            Ok(Some(Vec::new()))
        }
        "removeFurnace" | "removeStorageBox" => {
            e.world.containers.remove(&pos);
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

/// Container object methods; the handle's `this` is passed through `with_container`.
fn with_container(e: &mut Engine, h: Option<u64>, f: impl FnOnce(&mut Engine, IVec3) -> Out) -> Out {
    match h.and_then(|h| e.object(h).cloned()) {
        Some(Object::Container(pos)) => f(e, pos),
        _ => Ok(None),
    }
}

// ---- events -----------------------------------------------------------------

fn event_que(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getCurEvent" => handle(lua, e, "GameEvent", Object::Class("GameEvent")),
        // Lua-to-Lua notification of the lobby entry: no receiver offline
        "postEnterMiniLobbyFrame" => Ok(Some(Vec::new())),
        "postSimpleEvent" => {
            let name = a.str(0);
            match event_id(&name) {
                Some(id) => {
                    let rest = a.values().get(1).cloned().unwrap_or(Value::Nil);
                    e.post_event(id, vec![("gameevent".into(), EventValue::Table(vec![("msg".into(), ev(&rest))]))]);
                }
                None => e.post_event(a.int(0) as i32, vec![]),
            }
            Ok(Some(Vec::new()))
        }
        _ => {
            let Some(suffix) = m.strip_prefix("post") else { return Ok(None) };
            let Some((id, _)) = event_of_post(suffix) else { return Ok(None) };
            let field = body_field_of_post(suffix);
            let mut fields = Vec::new();
            for (i, var) in class_vars(&format!("GE{}", suffix)).iter().enumerate() {
                let v = a.values().get(i).cloned().unwrap_or(Value::Nil);
                fields.push((var.to_string(), ev(&v)));
            }
            if fields.is_empty() {
                for (i, v) in a.values().iter().enumerate() {
                    fields.push((format!("arg{}", i + 1), ev(v)));
                }
            }
            e.post_event(id, vec![(field, EventValue::Table(fields))]);
            Ok(Some(Vec::new()))
        }
    }
}

// ---- actors -----------------------------------------------------------------

fn actor_mgr(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getNumPlayer" => integer(e.actors.num_players()),
        "getIthPlayer" => match e.actors.ith_player(a.i32(0)) {
            Some(p) => handle(lua, e, "ClientPlayer", Object::Actor(p.id)),
            None => Ok(None),
        },
        "spawnActor" | "spawnMonster" => {
            let def = a.i32(0);
            let pos = Vec3::new(a.f32(1), a.f32(2), a.f32(3));
            let name = e.defs.prop_str("monsterdef", def, "Name");
            let id = e.actors.spawn_monster(def, &name, pos, &e.defs);
            if let Some(a) = e.actors.get_mut(id) {
                a.ai.home = pos;
            }
            // the script's behaviour for this mob (`F<def>_SetAi`)
            let mob = e.alloc("ClientMob", Object::Actor(id));
            e.queue_call(&format!("F{def}_SetAi"), vec![crate::ogre::script_vm::PendingValue::Handle(mob)]);
            handle(lua, e, "ClientActor", Object::Actor(id))
        }
        "clearMobs" => {
            e.actors.clear_mobs();
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

fn actor_call(lua: &Lua, e: &mut Engine, id: u32, m: &str, a: &Args) -> Out {
    if e.actors.get(id).is_none() {
        return Ok(None);
    }
    let p = e.actors.get(id).unwrap().pos;
    let _ = p;
    match m {
        "getPosition" => floats(vec![p.x, p.y, p.z]),
        "getBlockX" => integer(e.actors.get(id).unwrap().block_pos().x),
        "getBlockY" => integer(e.actors.get(id).unwrap().block_pos().y),
        "getBlockZ" => integer(e.actors.get(id).unwrap().block_pos().z),
        "getAttrib" | "getLivingAttrib" => handle(lua, e, if m == "getAttrib" { "ActorAttrib" } else { "LivingAttrib" }, Object::Actor(id)),
        "getFaceDir" => integer(physics::Dir::from_yaw(e.actors.get(id).unwrap().yaw) as i32),
        "playAnim" => {
            let seq = a.str(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.play_anim(&seq);
            }
            Ok(Some(Vec::new()))
        }
        "getAge" | "getLivingTicks" => integer(e.actors.get(id).unwrap().ticks_lived),
        "getFlagBit" => {
            let bit = e.actors.get(id).unwrap().flags & (1u32 << a.i32(0).clamp(0, 31)) != 0;
            boolean(bit)
        }
        "setFlagBit" => {
            let on = a.bool(1);
            let bit = 1u32 << a.i32(0).clamp(0, 31);
            if let Some(x) = e.actors.get_mut(id) {
                x.set_flag(bit, on);
            }
            Ok(Some(Vec::new()))
        }
        "kill" => {
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.hp = 0;
            }
            Ok(Some(Vec::new()))
        }
        "getTeam" => integer(e.actors.get(id).unwrap().attrib.team),
        "setTeam" => {
            let team = a.i32(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.team = team;
            }
            Ok(Some(Vec::new()))
        }
        "getCanFly" | "getFlying" => boolean(e.actors.get(id).unwrap().has_flag(flag::FLY)),
        "setCanFly" | "setFlying" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.set_flag(flag::FLY, on);
            }
            Ok(Some(Vec::new()))
        }
        "getRun" => boolean(e.actors.get(id).unwrap().has_flag(flag::RUN)),
        "setRun" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.set_flag(flag::RUN, on);
            }
            Ok(Some(Vec::new()))
        }
        "getSitting" => boolean(e.actors.get(id).unwrap().has_flag(flag::SIT)),
        "setSitting" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.set_flag(flag::SIT, on);
            }
            Ok(Some(Vec::new()))
        }
        "getSneaking" => boolean(e.actors.get(id).unwrap().has_flag(flag::SNEAK)),
        "setSneaking" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.set_flag(flag::SNEAK, on);
            }
            Ok(Some(Vec::new()))
        }
        "isBurning" => boolean(e.actors.get(id).unwrap().fire_ticks > 0),
        "setFire" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.fire_ticks = if on { 200 } else { 0 };
            }
            Ok(Some(Vec::new()))
        }
        "getNickname" => one(Value::String(lua.create_string(&e.actors.get(id).unwrap().name)?)),
        "getUin" => integer(e.actors.get(id).unwrap().player_uin),
        _ => Ok(None),
    }
}

/// Attributes (`LivingAttrib`, `PlayerAttrib`); `this` is an actor handle.
fn attrib(lua: &Lua, e: &mut Engine, id: u32, m: &str, a: &Args) -> Out {
    if e.actors.get(id).is_none() {
        return Ok(None);
    }
    match m {
        "addHP" => {
            let n = a.i32(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.add_hp(n);
            }
            Ok(Some(Vec::new()))
        }
        "getHP" => integer(e.actors.get(id).unwrap().attrib.hp),
        "getMaxHP" => integer(e.actors.get(id).unwrap().attrib.max_hp),
        "immuneToFire" => {
            let on = a.bool(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.invulnerable = !on;
            }
            Ok(Some(Vec::new()))
        }
        "addBuff" | "addBuffOnLoad" => {
            let (bid, ticks) = (a.i32(0), a.int(1).max(1));
            let nature = e.defs.prop_i32("buffdef", bid, "Nature");
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.add_buff(bid, ticks, nature);
            }
            Ok(Some(Vec::new()))
        }
        "addBuffTimeExtended" => {
            let (bid, extra) = (a.i32(0), a.int(1));
            if let Some(x) = e.actors.get_mut(id) {
                if let Some(b) = x.attrib.buffs.iter_mut().find(|b| b.id == bid) {
                    b.ticks += extra;
                }
            }
            Ok(Some(Vec::new()))
        }
        "removeBuff" | "clearBuff" | "removeBuffByNature" | "removeBuffByNature2" => {
            let bid = a.i32(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.remove_buff(bid);
            }
            Ok(Some(Vec::new()))
        }
        "clearAllBadBuff" | "clearRandomBadBuff" | "clearRandomBuff" => {
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.buffs.clear();
            }
            Ok(Some(Vec::new()))
        }
        "getBuffNum" => integer(e.actors.get(id).unwrap().attrib.buff_num()),
        "getBuffIndex" => {
            let target = a.i32(0);
            integer(e.actors.get(id).unwrap().attrib.buffs.iter().position(|b| b.id == target).map(|i| i as i64).unwrap_or(-1))
        }
        "hasBuff" | "hasBuffByNature" => boolean(e.actors.get(id).unwrap().attrib.has_buff(a.i32(0))),
        "getOxygen" => integer(e.actors.get(id).unwrap().attrib.oxygen),
        "addOxygen" => {
            let n = a.i32(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.oxygen = (x.attrib.oxygen + n).clamp(0, x.attrib.max_oxygen);
            }
            Ok(Some(Vec::new()))
        }
        "staminaUsed" => {
            let cost = a.i32(0);
            let ok = e.actors.get(id).unwrap().attrib.stamina >= cost;
            if ok {
                if let Some(x) = e.actors.get_mut(id) {
                    x.attrib.stamina -= cost;
                }
            }
            boolean(ok)
        }
        "getModAttrib" => integer(0),
        "getTeam" => integer(e.actors.get(id).unwrap().attrib.team),
        "getFoodLevel" => integer(e.actors.get(id).unwrap().attrib.food_level),
        "getFoodSatLevel" => integer(e.actors.get(id).unwrap().attrib.food_sat),
        "getExp" => integer(e.actors.get(id).unwrap().attrib.exp),
        "addExp" => {
            let n = a.i32(0);
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.exp = x.attrib.exp.saturating_add(n).max(0);
            }
            Ok(Some(Vec::new()))
        }
        "eatFood" => {
            let (l, s) = (a.i32(0), a.i32(1));
            if let Some(x) = e.actors.get_mut(id) {
                x.attrib.food_level = (x.attrib.food_level + l).clamp(0, 100);
                x.attrib.food_sat = (x.attrib.food_sat + s).clamp(0, 5);
            }
            Ok(Some(Vec::new()))
        }
        "getArmorPointLua" => integer(e.actors.get(id).unwrap().attrib.armor),
        "getBuffInfo" => {
            let buffs = e.actors.get(id).unwrap().attrib.buffs.clone();
            list(lua, EventValue::List(buffs.iter().map(|b| EventValue::Table(vec![("id".into(), EventValue::Int(b.id as i64)), ("ticks".into(), EventValue::Int(b.ticks))])).collect()))
        }
        "useStamina" => {
            let cost = a.i32(0);
            let ok = e.actors.get(id).unwrap().attrib.stamina >= cost;
            if ok {
                if let Some(x) = e.actors.get_mut(id) {
                    x.attrib.stamina -= cost;
                }
            }
            boolean(ok)
        }
        _ => Ok(None),
    }
}

// ---- player -----------------------------------------------------------------

/// `ClientPlayer::storeItem(grid, num)`: put up to `num` items of backpack
/// grid `grid` into the opened container (stacking onto the same item
/// first, then the empty grids).
fn store_items(e: &mut Engine, grid: i32, num: i32) -> bool {
    let Some(pos) = e.open_container else { return false };
    let Some(src) = slot_grid(e, grid) else { return false };
    if src.is_empty() {
        return false;
    }
    let mut left = num.min(src.num).max(0);
    let max = stack_max(e, src.item_id);
    let count = e.world.containers.get(&pos).map(|c| c.grids.len()).unwrap_or(0);
    for pass in 0..2 {
        for i in 0..count {
            if left == 0 {
                break;
            }
            let free = e.world.containers.get(&pos).and_then(|c| c.grids.grid(i as i32)).map(|g| if pass == 0 && g.item_id == src.item_id { (max - g.num).max(0) } else if pass == 1 && g.is_empty() { max } else { 0 }).unwrap_or(0);
            if free == 0 {
                continue;
            }
            let take = free.min(left);
            slot_edit(e, 20000 + i as i32, |g| {
                if g.is_empty() {
                    g.set_item(src.item_id, take);
                } else {
                    g.num += take;
                }
            });
            left -= take;
        }
    }
    let moved = num.min(src.num) - left;
    if moved > 0 {
        slot_edit(e, grid, |g| {
            g.num -= moved;
            if g.num <= 0 {
                g.set_item(0, 0);
            }
        });
    }
    moved > 0
}

/// `ClientPlayer::lootItem(grid, num)`: take up to `num` items of container
/// grid `grid` into the backpack.
fn loot_items(e: &mut Engine, grid: i32, num: i32) -> bool {
    let Some(src) = slot_grid(e, grid) else { return false };
    if src.is_empty() {
        return false;
    }
    let take = num.min(src.num).max(0);
    if !e.backpack.add_item(src.item_id, take, stack_max(e, src.item_id)) {
        return false;
    }
    slot_edit(e, grid, |g| {
        g.num -= take;
        if g.num <= 0 {
            g.set_item(0, 0);
        }
    });
    true
}

/// Move up to `num` items from grid `from` into grid `to` (both may be
/// backpack or container grids); returns whether anything moved.
fn move_items(e: &mut Engine, from: i32, to: i32, num: i32) -> bool {
    let (Some(src), Some(dst)) = (slot_grid(e, from), slot_grid(e, to)) else { return false };
    if src.is_empty() {
        return false;
    }
    let max = stack_max(e, src.item_id);
    let room = if dst.is_empty() || dst.item_id == src.item_id { (max - dst.num).max(0) } else { 0 };
    let take = room.min(num.min(src.num)).max(0);
    if take == 0 {
        return false;
    }
    slot_edit(e, to, |g| {
        if g.is_empty() {
            g.set_item(src.item_id, take);
        } else {
            g.num += take;
        }
    });
    slot_edit(e, from, |g| {
        g.num -= take;
        if g.num <= 0 {
            g.set_item(0, 0);
        }
    });
    true
}

fn player(lua: &Lua, e: &mut Engine, module: &str, m: &str, a: &Args) -> Out {
    if matches!(module, "ActorAttrib" | "LivingAttrib" | "PlayerAttrib") {
        return player_attrib(e, m, a);
    }
    let pos = e.actors.main_player().map(|x| x.pos).unwrap_or_default();
    let block = e.actors.main_player().map(|x| x.block_pos()).unwrap_or_default();
    match m {
        "getBlockX" => integer(block.x),
        "getBlockY" => integer(block.y),
        "getBlockZ" => integer(block.z),
        "getPosition" => floats(vec![pos.x, pos.y, pos.z]),
        "getSkinID" => integer(e.account.data.skin),
        // no shape shift (skin transform) state is simulated
        "isShapeShift" => boolean(false),
        "isVehicleController" => boolean(false),
        "isGameMakerToolMode" => boolean(false),
        "getPlayerYaw" => floats(vec![e.actors.main_player().map(|x| x.yaw).unwrap_or(0.0)]),
        "getCurToolID" => integer(e.player.cur_item),
        "getCurItemSkillID" => integer(e.player.skill_id),
        "setCurItemSkillID" => {
            e.player.skill_id = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "setCurShortcut" => {
            e.player.cur_slot = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getCurShortcut" => integer(e.player.cur_slot),
        "getCurWorldMapId" => integer(e.world.cur_map_id()),
        "getNickname" => one(Value::String(lua.create_string(&e.player.nick)?)),
        "getUin" => integer(e.player.uin),
        "getOPWay" => integer(0),
        "getGameResults" => integer(e.player.results),
        "getGameScore" => integer(e.player.score),
        "getGameRanking" => integer(1),
        "setGameResults" => {
            e.player.results = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "setGameScore" => {
            e.player.score = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "isHost" => boolean(e.game.host_uin == e.player.uin && e.player.uin != 0),
        "getLeftLifeNum" => integer(e.player.attrib.hp),
        "getDieTimes" => integer(e.player.die_times),
        "getSurviveDay" => integer(e.player.survive_day),
        "getViewMode" => integer(e.player.view_mode),
        "getViewModeNum" => integer(e.player.get_view_mode_num()),
        "setViewMode" => boolean(e.player.set_view_mode(a.i32(0))),
        "changeGameMode" => {
            if e.player.change_game_mode(a.i32(0)) {
                e.world.desc.game_mode = e.player.game_mode;
            }
            Ok(Some(Vec::new()))
        }
        "getMountType" => integer(e.player.mount),
        "setMountType" => {
            e.player.set_mount(a.i32(0));
            Ok(Some(Vec::new()))
        }
        // no mounts / vehicles are simulated: nil, but `getMountType` keeps
        // the state the scripts set (`setMountType`); the scripts test the
        // riders for truthiness and call `ride:getMobAttrib()` on a non-nil
        // result
        "getDrivingVehicle" | "getRidingHorse" | "getRidingRocket" => Ok(Some(vec![Value::Nil])),
        "isSightMode" => boolean(e.player.sight_mode),
        "setSightMode" => {
            e.player.sight_mode = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "hasSightingTelescope" => boolean(e.player.telescope),
        "setSightingTelescope" => {
            e.player.telescope = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "getSpectatorMode" => integer(e.player.spectator_mode),
        "getSpectatorType" => integer(e.player.spectator_type),
        "getSpectatorUin" => integer(e.player.spectator_uin),
        "getToSpectatorPlayerUin" => integer(e.player.spectator_uin),
        "isInSpectatorMode" => boolean(e.player.is_in_spectator_mode()),
        "setSpectatorMode" => {
            e.player.set_spectator(a.i32(0));
            Ok(Some(Vec::new()))
        }
        "setSpectatorType" => {
            e.player.set_spectator_type(a.i32(0));
            Ok(Some(Vec::new()))
        }
        "setSpectatorUin" | "setToSpectatorPlayerUin" => {
            e.player.spectator_uin = a.int(0);
            Ok(Some(Vec::new()))
        }
        "setUIHide" => {
            e.player.ui_hidden = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "setMoveUp" => {
            e.player.move_up = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "setBobbingByRocket" => {
            e.player.bobbing = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "getBobbingByRocket" => boolean(e.player.bobbing),
        "setTraceBlockState" => {
            e.player.trace_block = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "setAccumulatorState" => {
            e.player.accumulator = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "setMoveInputActive" | "setActionInputActive" | "setInputActive" => {
            e.player.set_action_input(a.bool(0));
            Ok(Some(Vec::new()))
        }
        "clearAllInputState" => {
            e.player.clear_all_input_state();
            Ok(Some(Vec::new()))
        }
        "setSelectedColor" => {
            e.player.selected_color = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "getSelectedColor" => integer(e.player.selected_color),
        "setScale" => {
            e.player.scale = a.f32(0);
            Ok(Some(Vec::new()))
        }
        "setItem" => boolean(e.player.set_item(a.i32(0))),
        "getBackPack" => handle(lua, e, "BackPack", Object::BackPack),
        // backpack ↔ the opened container (`storeItem` puts `num` items of a
        // backpack grid into it, `lootItem` takes `num` items of a container
        // grid out, `moveItem` moves between two grids, `discardItem` drops)
        "storeItem" | "lootItem" | "moveItem" | "discardItem" => {
            let (id, n) = (a.i32(0), a.i32(1));
            let moved = match m {
                "storeItem" => store_items(e, id, n),
                "lootItem" => loot_items(e, id, n),
                "moveItem" => move_items(e, id, n, a.i32(2)),
                _ => {
                    slot_edit(e, id, |g| {
                        g.num = (g.num - n).max(0);
                        if g.num == 0 {
                            g.set_item(0, 0);
                        }
                    });
                    true
                }
            };
            if moved {
                e.backpack.data_index += 1;
                backpack_changed(e);
            }
            if m == "discardItem" {
                Ok(Some(Vec::new()))
            } else {
                boolean(moved)
            }
        }
        "getCurCameraConfig" => handle(lua, e, "CameraConfig", Object::CameraConfig),
        "getCameraConfigFov" => floats(vec![e.camera.config.fov]),
        "getCameraConfigPosition" => floats(vec![e.camera.config.position.x, e.camera.config.position.y, e.camera.config.position.z]),
        "getCameraConfigLookDir" => floats(vec![e.camera.config.look_dir.x, e.camera.config.look_dir.y, e.camera.config.look_dir.z]),
        "getCameraConfigOption" => floats(vec![e.camera.config.option(a.i32(0))]),
        "setCameraConfigFov" => {
            e.camera.config.fov = a.f32(0);
            Ok(Some(Vec::new()))
        }
        "setCameraConfigPosition" => {
            e.camera.config.position = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            Ok(Some(Vec::new()))
        }
        "setCameraConfigLookDir" => {
            e.camera.config.look_dir = Vec3::new(a.f32(0), a.f32(1), a.f32(2)).normalize();
            Ok(Some(Vec::new()))
        }
        "setCameraConfigOption" => {
            e.camera.config.set_option(a.i32(0), a.f32(1));
            Ok(Some(Vec::new()))
        }
        "applyCurCameraConfig" => {
            e.camera.update();
            Ok(Some(Vec::new()))
        }
        "resetCameraPos" => {
            e.camera.set_yaw(0.0);
            e.camera.set_pitch(20.0);
            e.camera.update();
            Ok(Some(Vec::new()))
        }
        "resetCurCameraConfig" => {
            e.camera.config = crate::game::camera::CameraConfig::default();
            Ok(Some(Vec::new()))
        }
        "setCameraRotate" => {
            e.camera.set_yaw(a.f32(0));
            e.camera.set_pitch(a.f32(1));
            e.camera.update();
            Ok(Some(Vec::new()))
        }
        "teleportHome" => {
            let p = e.world.chunk_proper_spawn_pos(0, 0, &e.defs);
            let pos = crate::ogre::math::block_center(p);
            if let Some(x) = e.actors.main_player_mut() {
                x.pos = pos;
            }
            Ok(Some(Vec::new()))
        }
        "setWorldTime" => {
            e.world.set_time_ticks(a.int(0));
            Ok(Some(Vec::new()))
        }
        "setJumping" => {
            e.player.jumping = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "isFlying" => boolean(e.player.flying),
        "isChargeWalkSlow" => boolean(false),
        "isPlayerControl" => boolean(true),
        "getDistanceToPos" => floats(vec![pos.distance(Vec3::new(a.f32(0), a.f32(1), a.f32(2)))]),
        "getTaskNum" => integer(e.player.tasks.len()),
        "addTask" => boolean(e.player.add_task(a.i32(0))),
        "removeTask" => boolean(e.player.remove_task(a.i32(0))),
        "hasTask" => boolean(e.player.has_task(a.i32(0))),
        "isUnlockItem" | "isUnlockItemById" => boolean(e.player.is_item_unlocked(a.i32(0))),
        "sortPack" => {
            e.backpack.sort();
            Ok(Some(Vec::new()))
        }
        "removeBackpackItem" => boolean(e.backpack.remove_item(a.i32(0), a.i32(1).max(1))),
        "removeItemInNormalPack" => boolean(e.backpack.remove_item(a.i32(0), a.i32(1).max(1))),
        "gainItems" | "gainItemsByIndex" => {
            let (id, n) = (a.i32(0), a.i32(1).max(1));
            e.backpack.add_item(id, n, stack_max(e, id));
            e.post_event(1, vec![("backpack".into(), EventValue::Table(vec![("itemnum".into(), EventValue::Int(n as i64)), ("grid_index".into(), EventValue::Int(-1))]))]);
            Ok(Some(Vec::new()))
        }
        "getSkillCD" | "getTotalSkillCD" => integer(e.player.skill_cooldown(a.i32(0))),
        "setUserDataStr" => {
            e.user_data_str = a.str(0);
            Ok(Some(Vec::new()))
        }
        "getUserDataStr" => one(Value::String(lua.create_string(&e.user_data_str)?)),
        "setAccountHorseEquip" | "setActorSkin" | "setMainPlayerAttrib" | "setNickname" | "setToWorldPos" => Ok(None),
        "placeBlock" => boolean(e.world.set_block_all(a.i32(0), a.i32(1), a.i32(2), a.i32(3), a.i32(4), &e.defs)),
        "playAct" => {
            if let Some(x) = e.actors.main_player_mut() {
                x.play_anim(&a.str(0));
            }
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

/// `MainPlayerAttrib`/`PlayerAttrib` without an actor: the controller state.
fn player_attrib(e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // the player level / experience system is not simulated
        "getCurLevelExp" | "getCurExp" | "getLevelExp" => integer(0),
        // armour points: no equipment is simulated
        "getArmorPointLua" | "getArmorPoint" => integer(0),
        "getCurLevel" => integer(1),
        "getMaxLevel" => integer(1),
        "getHP" => integer(e.player.attrib.hp),
        "getMaxHP" => integer(e.player.attrib.max_hp),
        "addHP" => {
            e.player.attrib.add_hp(a.i32(0));
            Ok(Some(Vec::new()))
        }
        "getExp" => integer(e.player.attrib.exp),
        "addExp" => integer(e.player.add_exp(a.i32(0))),
        "useStamina" => boolean(e.player.use_stamina(a.i32(0))),
        "getFoodLevel" => integer(e.player.attrib.food_level),
        "getFoodSatLevel" => integer(e.player.attrib.food_sat),
        "eatFood" => {
            e.player.eat_food(a.i32(0), a.i32(1));
            Ok(Some(Vec::new()))
        }
        "getCurShotcut" => integer(e.player.cur_slot),
        "removeBuff" | "clearBuff" => {
            e.player.attrib.remove_buff(a.i32(0));
            Ok(Some(Vec::new()))
        }
        "getBuffNum" => integer(e.player.attrib.buff_num()),
        "hasBuff" => boolean(e.player.attrib.has_buff(a.i32(0))),
        "getOxygen" => integer(e.player.attrib.oxygen),
        "getTeam" => integer(e.player.attrib.team),
        "setTeam" => {
            e.player.attrib.team = a.i32(0);
            Ok(Some(Vec::new()))
        }
        "addBuff" => {
            e.player.attrib.add_buff(a.i32(0), a.int(1).max(1), 0);
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

// ---- game stages ------------------------------------------------------------

fn game(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "isInGame" => boolean(e.game.stage.is_in_game()),
        // in-game operation UI (touch controls); used by the message box,
        // palette, brewing stand and role attribute panels
        "setOperateUI" => {
            e.game.operable = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "getTypeName" | "getName" => one(Value::String(lua.create_string(e.game.type_name())?)),
        "getNumTeam" => integer(e.game.num_team()),
        "getMaxPlayerNum" => integer(e.game.max_player_num()),
        "getTeamResults" | "getTeamScore" => integer(e.game.team_score(a.i32(0))),
        "setTeamScore" => {
            e.game.team_scores.insert(a.i32(0), a.i32(1));
            Ok(Some(Vec::new()))
        }
        "setTeamResults" | "setPlayersResults" => {
            e.game.team_results.insert(a.i32(0), a.i32(1));
            Ok(Some(Vec::new()))
        }
        "getIthPlayerInArray" => match e.game.ith_player(a.i32(0)) {
            Some(p) => brief(lua, p),
            None => Ok(None),
        },
        "getNumPlayers" | "getNumPlayerBriefInfo" => integer(e.game.num_players()),
        "getPlayerByUin" | "getPlayerBriefInfo" => match e.game.player(a.int(0)) {
            Some(p) => brief(lua, p),
            None => Ok(None),
        },
        "getHostUin" => integer(e.game.host_uin),
        "isHost" => boolean(e.game.is_host(a.int(0))),
        "getHaveJudge" => boolean(e.game.judge_uin != 0),
        "getJudgeUin" => integer(e.game.judge_uin),
        "getRuleOptionVal" => integer(e.game.rule_value(a.i32(0))),
        "resetGameRuleData" => {
            e.game.reset_rules();
            Ok(Some(Vec::new()))
        }
        "sendChat" => {
            let msg = a.values().first().cloned().unwrap_or(Value::Nil);
            let body = vec![("chat".into(), EventValue::Table(vec![("msg".into(), ev(&msg)), ("nickname".into(), EventValue::Str(e.player.nick.clone()))]))];
            e.post_event(15, body);
            Ok(Some(Vec::new()))
        }
        "world2RadarPos" => {
            let p = e.actors.main_player().map(|x| x.pos).unwrap_or_default();
            floats(vec![a.f32(0) - p.x, a.f32(1) - p.z])
        }
        "world2RadarDist" => floats(vec![a.f32(0)]),
        "setCameraDepth" => {
            e.camera.depth_start = a.f32(0).max(0.1);
            e.camera.depth_end = a.f32(1).max(e.camera.depth_start + 1.0);
            Ok(Some(Vec::new()))
        }
        "enableMinimap" => {
            e.game.minimap_enabled = a.bool(0);
            Ok(Some(Vec::new()))
        }
        "isOperateUI" => boolean(e.game.operable),
        "getMainPlayer" => handle(lua, e, "PlayerControl", Object::Player),
        "getGameTimeHour" => integer(e.world.hours()),
        "getGameTimeMinute" => integer((e.world.time_in_day() % 1000) * 60 / 1000),
        _ => Ok(None),
    }
}

/// A `PlayerBriefInfo` record with the row's fields.
fn brief(lua: &Lua, p: &PlayerBriefInfo) -> Out {
    let t = new_record(lua, "PlayerBriefInfo")?;
    t.raw_set("uin", p.uin)?;
    t.raw_set("nickname", p.nick.as_str())?;
    t.raw_set("teamid", p.team)?;
    t.raw_set("hp", p.score)?;
    t.raw_set("inSpectator", !p.alive)?;
    one(Value::Table(t))
}

// ---- small managers ---------------------------------------------------------

fn world_manager(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        // worlds are not downloaded from a server offline: no source world id
        "getFromWorldID" => integer(0),
        // the per-world base settings (level mode etc.) are not modelled
        "getBaseSettingManager" => one(Value::Nil),
        "getScriptVar" => floats(vec![e.script_vars[clamp_slot(a.i32(0))] as f32]),
        "setScriptVar" => {
            e.script_vars[clamp_slot(a.i32(0))] = a.f64(1);
            Ok(Some(Vec::new()))
        }
        "getWorldTime" => integer(e.world.time_in_day()),
        "getSpawnPoint" => {
            let p = e.world.chunk_proper_spawn_pos(0, 0, &e.defs);
            ints(vec![p.x, p.y + 1, p.z])
        }
        "getSurviveGameConfig" => one(Value::Table(new_record(lua, "SurviveGameConfig")?)),
        "getTotemPointNum" => integer(e.totem_points.len()),
        "addTotemPoint" => {
            e.totem_points.push((a.f32(0), a.f32(1)));
            Ok(Some(Vec::new()))
        }
        "addBluePrint" => {
            e.blueprints.push((a.str(0), Vec::new()));
            Ok(Some(Vec::new()))
        }
        "getMaterialNumByBP" => integer(0),
        _ => Ok(None),
    }
}

fn clamp_slot(i: i32) -> usize {
    usize::try_from(i).unwrap_or(0).min(15)
}

fn world_list(lua: &Lua, e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getNumWorld" | "getMyCreateWorldNum" => integer(e.account.my_worlds.len()),
        "getDownWorldNum" | "getDownRecordNum" | "getMyCreateRecordNum" => integer(e.account.my_worlds.iter().filter(|w| w.downloaded).count()),
        "getNumOpenWorld" => integer(e.account.attention_worlds.len()),
        "getWorldGameLabel" => integer(0),
        "getWorldDesc" | "findWorldDesc" => {
            let wid = a.int(0);
            let found: Option<crate::game::world::WorldDesc> = e
                .account
                .find_world_desc(wid)
                .cloned()
                .or_else(|| e.account.cur_world_desc().cloned())
                .or_else(|| e.account.my_worlds.get(usize::try_from(wid.max(0)).unwrap_or(usize::MAX)).map(|w| w.desc.clone()));
            match found {
                Some(d) => {
                    let t = super::system_impls::world_desc_record(lua, e, &d)?;
                    one(Value::Table(t))
                }
                None => Ok(Some(vec![Value::Nil])),
            }
        }
        _ => Ok(None),
    }
}

fn int_array(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let _ = lua;
    let Some(h) = this else { return Ok(None) };
    let Some(Object::IntArray(v)) = e.object(h).cloned() else { return Ok(None) };
    match m {
        "pushBack" => {
            if let Some(Object::IntArray(v)) = e.objects.get_mut(h) {
                v.push(a.i32(0));
            }
            Ok(Some(Vec::new()))
        }
        "num" => integer(v.len()),
        "get" => integer(v.get(usize::try_from(a.i32(0)).unwrap_or(usize::MAX)).copied().unwrap_or(0)),
        "clear" => {
            if let Some(Object::IntArray(v)) = e.objects.get_mut(h) {
                v.clear();
            }
            Ok(Some(Vec::new()))
        }
        _ => Ok(None),
    }
}

fn camera_config(e: &mut Engine, m: &str, a: &Args) -> Out {
    match m {
        "getFov" => floats(vec![e.camera.config.fov]),
        "getCameraPosition" => floats(vec![e.camera.config.position.x, e.camera.config.position.y, e.camera.config.position.z]),
        "getCameraLookDir" => floats(vec![e.camera.config.look_dir.x, e.camera.config.look_dir.y, e.camera.config.look_dir.z]),
        "getOption" => floats(vec![e.camera.config.option(a.i32(0))]),
        "setFov" => {
            e.camera.config.fov = a.f32(0);
            Ok(Some(Vec::new()))
        }
        "setCameraPosition" => {
            e.camera.config.position = Vec3::new(a.f32(0), a.f32(1), a.f32(2));
            Ok(Some(Vec::new()))
        }
        "setCameraLookDir" => {
            e.camera.config.look_dir = Vec3::new(a.f32(0), a.f32(1), a.f32(2)).normalize();
            Ok(Some(Vec::new()))
        }
        "setOption" => {
            e.camera.config.set_option(a.i32(0), a.f32(1));
            Ok(Some(Vec::new()))
        }
        "isEqual" => boolean(false),
        _ => Ok(None),
    }
}

/// Managers reached through their singleton handles (or class tables).
fn managers(lua: &Lua, e: &mut Engine, this: Option<u64>, module: &str, m: &str, a: &Args) -> Out {
    let class = this.and_then(|h| e.class_of(h)).unwrap_or(module);
    let class = match class {
        "Ogre::Singleton<RecordPkgManager>" => "RecordPkgManager",
        "Ogre::Singleton<CutScenesMgr>" => "CutScenesMgr",
        "Ogre::Singleton<DebugDataMgr>" => "DebugDataMgr",
        "Ogre::Singleton<ModManager>" => "ModManager",
        "Ogre::Singleton<ModEditorManager>" => "ModEditorManager",
        other => other,
    };
    match class {
        // the 3D preview bodies (avatar head, chat share models) are not
        // rendered offline: hand out an `ActorBody` object whose members are
        // no-ops so the loading flows complete
        "UIActorBodyMgr" if m.starts_with("get") || m.starts_with("new") => handle(lua, e, "ActorBody", Object::Class("ActorBody")),
        "RecordPkgManager" => match m {
            "isRecordVideo" => boolean(false),
            "setCameraPos" => integer(e.record.set_camera_pos(a.f32(0), a.f32(1), a.f32(2), a.f32(3), a.f32(4))),
            "getCameraNum" => integer(e.record.get_camera_num()),
            "getCharacterNum" => integer(e.record.get_character_num()),
            "getSoundNum" => integer(e.record.get_sound_num()),
            "getPatchNum" => integer(e.record.get_patch_num()),
            "getCurrentTime" => floats(vec![e.record.get_current_time()]),
            "getTotalTime" => floats(vec![e.record.get_total_time()]),
            "getSpeed" => floats(vec![e.record.get_speed()]),
            "setSpeed" => {
                e.record.set_speed(a.f32(0));
                Ok(Some(Vec::new()))
            }
            "getCameraNodeByIndex" => match e.record.get_camera_node_by_index(a.i32(0)) {
                Some(_) => handle(lua, e, "CameraNodeLua", Object::CameraNode(usize::try_from(a.i32(0)).unwrap_or(usize::MAX))),
                None => Ok(None),
            },
            "getCameraCurrentNode" => {
                let n = e.record.camera_nodes.len();
                if n == 0 {
                    Ok(None)
                } else {
                    handle(lua, e, "CameraNodeLua", Object::CameraNode(n - 1))
                }
            }
            "setPosToThisCamera" => {
                e.record.set_pos_to_this_camera(a.i32(0));
                Ok(Some(Vec::new()))
            }
            "executePkgToTick" => boolean(e.record.execute_to_tick(a.f32(0))),
            "isRecordStarted" => boolean(e.record.started),
            "isRecordPlaying" => boolean(e.record.playing),
            "isPause" => boolean(e.record.paused),
            "isEdit" => boolean(e.record.editing),
            "setPause" => {
                e.record.set_pause(a.bool(0));
                Ok(Some(Vec::new()))
            }
            "setEdit" => {
                e.record.set_edit(a.bool(0));
                Ok(Some(Vec::new()))
            }
            "addPatchNum" => {
                e.record.add_patch_num();
                Ok(Some(Vec::new()))
            }
            _ => Ok(None),
        },
        "CutScenesMgr" => match m {
            "enableInput" => {
                e.cutscenes.enable_input();
                Ok(Some(Vec::new()))
            }
            "disableInput" => {
                e.cutscenes.disable_input();
                Ok(Some(Vec::new()))
            }
            "startTimer" => {
                e.cutscenes.start_timer(a.int(0));
                Ok(Some(Vec::new()))
            }
            "stopTimer" => {
                e.cutscenes.stop_timer();
                Ok(Some(Vec::new()))
            }
            "getTimer" => integer(e.cutscenes.get_timer()),
            "reset" => {
                e.cutscenes.reset();
                Ok(Some(Vec::new()))
            }
            _ => Ok(None),
        },
        "DebugDataMgr" => match m {
            // physics debug overlay of the original renderer: nothing to draw
            "setRenderInfoPhysx" | "setRenderInfoPhysX" => Ok(Some(Vec::new())),
            "getCameraFov" => floats(vec![e.camera.config.fov]),
            "pause" => {
                e.debug.pause();
                Ok(Some(Vec::new()))
            }
            "play" => {
                e.debug.pause = false;
                Ok(Some(Vec::new()))
            }
            "speedUp" => floats(vec![e.debug.speed_up()]),
            "speedDown" => floats(vec![e.debug.speed_down()]),
            "step" => {
                e.debug.step();
                Ok(Some(Vec::new()))
            }
            "toggleRenderDraw" => {
                e.debug.debug_draw = !e.debug.debug_draw;
                boolean(e.debug.debug_draw)
            }
            "toggleDebugMenu" => boolean(e.debug.toggle_menu()),
            "renderInfoSwitchFPS" => {
                e.debug.show_render_info = !e.debug.show_render_info;
                boolean(e.debug.show_render_info)
            }
            "setRenderInfoFPS" => {
                e.debug.render_info_fps = a.i32(0).max(1);
                Ok(Some(Vec::new()))
            }
            "switchCameraControlType" => {
                e.debug.camera_type = a.i32(0);
                Ok(Some(Vec::new()))
            }
            "closePanel" => {
                e.debug.menu_open = false;
                Ok(Some(Vec::new()))
            }
            _ => Ok(None),
        },
        "PermitsManager" => match m {
            "setGuestMode" => {
                e.permits.set_guest_mode(a.i32(0));
                Ok(Some(Vec::new()))
            }
            "getGuestMode" => integer(e.permits.get_guest_mode()),
            "setBanAttackMode" => {
                e.permits.set_ban_attack_mode(a.i32(0));
                Ok(Some(Vec::new()))
            }
            "getBanAttackMode" => integer(e.permits.get_ban_attack_mode()),
            "setBanDangerMode" => {
                e.permits.set_ban_danger_mode(a.i32(0));
                Ok(Some(Vec::new()))
            }
            "getBanDangerMode" => integer(e.permits.get_ban_danger_mode()),
            "setRandSpawnMode" => {
                e.permits.set_rand_spawn_mode(a.i32(0));
                Ok(Some(Vec::new()))
            }
            "getRandSpawnMode" => integer(e.permits.get_rand_spawn_mode()),
            "banItem" => {
                e.permits.ban_item(a.i32(0), a.bool(1));
                Ok(Some(Vec::new()))
            }
            "isItemBan" => boolean(e.permits.is_item_ban(a.i32(0))),
            "canUseItem" => boolean(e.permits.can_use_item(a.int(0) as u32, a.i32(1))),
            "canInteractorActor" => boolean(e.permits.can_interactor_actor(a.int(0) as u32, a.i32(1))),
            "canInteractorBlock" => boolean(e.permits.can_interactor_block(a.int(0) as u32, a.i32(1))),
            "getPlayerPermits" => integer(e.permits.get_player_permits(a.int(0) as u32)),
            "setPlayerPermits" => {
                e.permits.set_player_permits(a.int(0) as u32, a.i32(1));
                Ok(Some(Vec::new()))
            }
            "sendPermitMsg" => boolean(e.permits.send_permit_msg(a.int(0) as u32, &a.str(1))),
            _ => Ok(None),
        },
        "MapMarkingMgr" => match m {
            "newShape" => integer(e.mapmarks.new_shape(a.i32(0))),
            "deleteShape" => boolean(e.mapmarks.delete_shape(a.i32(0))),
            "setLine" => boolean(e.mapmarks.set_line(a.i32(0), a.f32(1), a.f32(2), a.f32(3), a.f32(4))),
            "setCircle" => boolean(e.mapmarks.set_circle(a.i32(0), a.f32(1), a.f32(2), a.f32(3))),
            "setRectangle" => boolean(e.mapmarks.set_rectangle(a.i32(0), a.f32(1), a.f32(2), a.f32(3), a.f32(4))),
            "setColor" => boolean(e.mapmarks.set_color(a.i32(0), a.int(1) as u32)),
            "showShape" => boolean(e.mapmarks.show_shape(a.i32(0), a.bool(1))),
            _ => Ok(None),
        },
        "AchievementManager" => match m {
            "getAchievementState" => integer(e.achievements.state(a.i32(0))),
            "setAchievementState" => {
                e.achievements.set_state(a.i32(0), a.i32(1));
                Ok(Some(Vec::new()))
            }
            "getAchievementArryNum" => integer(e.achievements.array_num(a.i32(0))),
            "setAchievementArryNum" => {
                e.achievements.set_array_num(a.i32(0), a.i32(1));
                Ok(Some(Vec::new()))
            }
            "getAchievementSize" => integer(e.defs.num("achievementdef")),
            "getAchievementDef" => def_row(lua, e, "AchievementDef", a.i32(0)),
            "getCurTrackID" => integer(e.achievements.track_id),
            "setCurTrackID" => {
                e.achievements.track_id = a.i32(0);
                Ok(Some(Vec::new()))
            }
            "getTotalGameStatistics" => integer(e.achievements.statistic(&a.str(0))),
            "setTotalGameStatistics" => {
                e.achievements.statistics.insert(a.str(0), a.int(1));
                Ok(Some(Vec::new()))
            }
            "initAchievementState" => {
                e.achievements.clear();
                Ok(Some(Vec::new()))
            }
            "getAchievementRewardState" => integer(e.achievements.reward_state(a.i32(0))),
            "setAchievementRewardState" => {
                e.achievements.set_reward_state(a.i32(0), a.i32(1));
                Ok(Some(Vec::new()))
            }
            _ => Ok(None),
        },
        // the mod editor reads the same definition tables as `DefMgr`
        // (`ModEditorMgr:getMonsterDefById` …); unknown members stay stubs
        // the create-world page asks for a temporary map mod and keeps its
        // uuid in the map's mod list; offline that is a fixed placeholder
        "ModEditorManager" if m == "requestCreateTempMapMod" => boolean(true),
        "ModEditorManager" if m == "getCurrentEditModUuid" => one(Value::String(lua.create_string("offline-default-map-mod")?)),
        "ModEditorManager" if m.starts_with("get") && m.contains("Def") => defs(lua, e, m, a),
        "ModManager" => match m {
            // the user mod folder is scanned at startup: nothing to do offline
            "checkUserModDir" => boolean(false),
            "getAllModCount" | "getMapModCount" => integer(e.mods.count()),
            "foreignBlockId2InnerId" | "foreignItemId2InnerId" | "foreignCraftingId2InnerId" | "foreignFurnaceId2InnerId" | "foreignActorId2InnerId" | "foreignNpcPlotId2InnerId" | "foreignNpcTaskId2InnerId" => {
                let kind = m.trim_start_matches("foreign").trim_end_matches("Id2InnerId").to_ascii_lowercase();
                integer(e.mods.foreign_to_inner(&kind, a.i32(0)))
            }
            // only items of a mod (ids from `USER_MOD_NEWID_BASE` on) have a
            // mod definition; base game ids answer nil (`def.ModDescInfo`)
            "tryGetBlockDef" | "tryGetItemDef" if a.i32(0) < 100_000 => one(Value::Nil),
            "tryGetBlockDef" | "tryGetItemDef" => {
                let class = if m == "tryGetBlockDef" { "BlockDef" } else { "ItemDef" };
                match e.defs.id_by_index(def_table_of_class(class).unwrap_or("itemdef"), a.i32(0)) {
                    Some(id) => def_row(lua, e, class, id),
                    None => Ok(None),
                }
            }
            "isExistMod" => boolean(e.mods.find(&a.str(0)).is_some()),
            "getModDesc" | "getMapModDescByIndex" | "getMapModDescByUUID" | "getModDescByUUID" => one(Value::Table(new_record(lua, "GameModDesc")?)),
            "getSelecedMods" => list(lua, EventValue::List(e.mods.enabled().map(|g| EventValue::Str(g.uuid.clone())).collect())),
            "setDisableWorldMod" => {
                e.mods.set_enabled(&a.str(0), !a.bool(1));
                Ok(Some(Vec::new()))
            }
            _ => Ok(None),
        },
        // Home chest ("家园") gift boxes come from the account server; the
        // offline account has none, so every count is zero and every entry nil
        "HomeChest" => match m {
            "getChestInfosNum" | "getChestGiftItemsNum" | "getVisitInfosNum" => integer(0),
            "getChestInfo" | "getChestGiftInfo" | "getChestGiftItem" | "getVisitInfo" => Ok(Some(vec![Value::Nil])),
            "isFreeOpenGrowUp" => boolean(false),
            _ => Ok(None),
        },
        "SnapshotMgr" => match m {
            "getSnapshotTexture" | "isSnapshotTextureExist" => Ok(None),
            _ => Ok(None),
        },
        "WorldContainer" | "ClientWorldContainer" | "PackContainer" | "BaseContainer" | "WorldStorageBox" | "WorldFurnace" => with_container(e, this, |e, pos| {
            match m {
                "getAttrib" => integer(e.world.containers.get(&pos).and_then(|c| c.attrib.get(&a.str(0))).copied().unwrap_or(0)),
                // password-protected containers are a multiplayer feature;
                // the storage GUI asks before showing the lock button
                "needSetPassword" | "hasPassword" => boolean(false),
                "getPassword" => one(Value::String(lua.create_string("")?)),
                "setPassword" => Ok(Some(Vec::new())),
                "getBPDataStr" => one(Value::String(lua.create_string("")?)),
                "checkEmptyGrid" => boolean(e.world.containers.get(&pos).map(|c| c.grids.is_empty()).unwrap_or(true)),
                "setItem" => {
                    let ok = e.world.container_at(pos).and_then(|c| c.grids.grid_mut(a.i32(0)).map(|g| g.set_item(a.i32(1), a.i32(2))).map(|_| true)).unwrap_or(false);
                    boolean(ok)
                }
                "StartWorking" => {
                    if let Some(c) = e.world.container_at(pos) {
                        c.attrib.insert("working".into(), a.i32(0));
                    }
                    Ok(Some(Vec::new()))
                }
                // sensor settings (`WorldSensorContainer` / `WorldValueSensorContainer`):
                // the distance / threshold slider and the "reverse" switch
                "getSensorValue" => integer(e.world.container_at(pos).and_then(|c| c.attrib.get("sensor")).copied().unwrap_or(0)),
                "setSensorValue" => {
                    if let Some(c) = e.world.container_at(pos) {
                        c.attrib.insert("sensor".into(), a.i32(0).clamp(0, 256));
                    }
                    Ok(Some(Vec::new()))
                }
                "getIsSensorRever" => boolean(e.world.container_at(pos).and_then(|c| c.attrib.get("sensor_rever")).copied().unwrap_or(0) != 0),
                "setIsSensorRever" | "setSensorValueAndIsRever" => {
                    if let Some(c) = e.world.container_at(pos) {
                        if m == "setSensorValueAndIsRever" {
                            c.attrib.insert("sensor".into(), a.i32(0).clamp(0, 256));
                        }
                        c.attrib.insert("sensor_rever".into(), a.bool(1) as i32);
                    }
                    Ok(Some(Vec::new()))
                }
                _ => Ok(None),
            }
        }),
        "ScriptIntArray" => int_array(lua, e, this, m, a),
        _ => Ok(None),
    }
}

// ---- properties -------------------------------------------------------------

pub fn var_get(lua: &Lua, e: &mut Engine, _class: &str, member: &str, this: Option<&Value>) -> R<Option<Value>> {
    let h = this.and_then(ScriptVm::take_handle);
    let Some(h) = h else { return Ok(None) };
    let obj = e.object(h).cloned();
    match obj {
        Some(Object::EventRef(path)) => {
            let ev = e.events.get_cur_event().cloned();
            let mut keys: Vec<&str> = path.iter().map(String::as_str).collect();
            keys.push(member);
            match ev.and_then(|ev| ev.get(&keys).cloned()) {
                Some(v) => Ok(Some(event_to_value(lua, &v)?)),
                None => Ok(Some(Value::Nil)),
            }
        }
        Some(Object::Class("GameEvent")) => match member {
            "getype" => Ok(Some(Value::String(lua.create_string(e.events.get_cur_event().map(|ev| ev.name.clone()).unwrap_or_default())?))),
            "body" => {
                let h = e.alloc("GameEventBody", Object::EventRef(Vec::new()));
                Ok(Some(handle_value(lua, h)?))
            }
            _ => Ok(None),
        },
        Some(Object::CameraNode(idx)) => {
            let Some(n) = e.record.camera_nodes.get(idx) else { return Ok(None) };
            let v = match member {
                "x" => n.x,
                "y" => n.y,
                "z" => n.z,
                "yaw" => n.yaw,
                "pitch" => n.pitch,
                "speed" => n.speed,
                "start_time" => n.start_time,
                "relatenext" => return Ok(Some(Value::Boolean(n.relate_next))),
                _ => return Ok(None),
            };
            Ok(Some(Value::Number(v as f64)))
        }
        Some(Object::Colour(c)) => {
            let v = match member {
                "r" => c.r,
                "g" => c.g,
                "b" => c.b,
                "a" => c.a,
                _ => return Ok(None),
            };
            Ok(Some(Value::Number(v as f64)))
        }
        Some(Object::Rect { left, top, right, bottom }) => {
            let v = match member {
                "m_nLeft" => left,
                "m_nTop" => top,
                "m_nRight" => right,
                "m_nBottom" => bottom,
                _ => return Ok(None),
            };
            Ok(Some(Value::Number(v as f64)))
        }
        Some(Object::Vec3(v)) => {
            let v = match member {
                "x" => v.x,
                "y" => v.y,
                "z" => v.z,
                _ => return Ok(None),
            };
            Ok(Some(Value::Number(v as f64)))
        }
        Some(Object::Actor(id)) => match (member, e.actors.get(id)) {
            ("m_LiveTicks", Some(x)) => Ok(Some(Value::Integer(x.ticks_lived))),
            _ => Ok(None),
        },
        Some(Object::ConstAtLua) => Ok(Some(const_at_lua(lua, member))),
        _ => Ok(None),
    }
}

/// `ConstAtLua` — engine tuning constants with their default values.
pub fn const_at_lua(_lua: &Lua, name: &str) -> Value {
    let v: f64 = match name {
        "hpmax" => 100.0,
        "foodlevel" => 100.0,
        "tili_action_attack" => 4.0,
        "tili_action_destroyblock" => 3.0,
        "tili_action_food2hp" => 10.0,
        "tili_action_hurt" => 0.0,
        "tili_action_jump" => 1.0,
        "tili_action_sprint" => 3.0,
        "tili_action_sprintjump" => 2.0,
        "tili_action_swim" => 2.0,
        "tili_action_walk" => 1.0,
        _ => 1.0,
    };
    Value::Number(v)
}

pub fn var_set(lua: &Lua, e: &mut Engine, class: &str, member: &str, this: Option<&Value>, value: &Value) -> bool {
    let _ = (lua, class);
    let Some(h) = this.and_then(ScriptVm::take_handle) else { return false };
    let num = match value {
        Value::Integer(i) => *i as f32,
        Value::Number(n) => *n as f32,
        Value::Boolean(b) => *b as i32 as f32,
        _ => return false,
    };
    match e.object(h).cloned() {
        Some(Object::CameraNode(idx)) => {
            let Some(n) = e.record.camera_nodes.get_mut(idx) else { return false };
            match member {
                "x" => n.x = num,
                "y" => n.y = num,
                "z" => n.z = num,
                "yaw" => n.yaw = num,
                "pitch" => n.pitch = num,
                "speed" => n.speed = num,
                "start_time" => n.start_time = num,
                "relatenext" => n.relate_next = num != 0.0,
                _ => return false,
            }
            true
        }
        Some(Object::Rect { .. }) => {
            let Some(Object::Rect { left, top, right, bottom }) = e.objects.get_mut(h) else { return false };
            match member {
                "m_nLeft" => *left = num,
                "m_nTop" => *top = num,
                "m_nRight" => *right = num,
                "m_nBottom" => *bottom = num,
                _ => return false,
            }
            true
        }
        _ => false,
    }
}

/// Value-type methods reached through `managers`.
pub fn value_methods(lua: &Lua, e: &mut Engine, this: Option<u64>, m: &str, a: &Args) -> Out {
    let obj = this.and_then(|h| e.object(h).cloned());
    match obj {
        Some(Object::Rect { left, top, right, bottom }) => match m {
            "getWidth" => floats(vec![right - left]),
            "getHeight" => floats(vec![bottom - top]),
            "empty" => boolean(left >= right || top >= bottom),
            _ => Ok(None),
        },
        Some(Object::IntArray(_)) => int_array(lua, e, this, m, a),
        // `ItemDef:getClassificationTypeNum()` / `(i)`: the item's creative
        // backpack sub categories, stored as `[11,13]` in the csv column
        Some(Object::DefRow { table, id }) if m == "getClassificationTypeNum" || m == "getClassificationType" => {
            let raw = e.defs.table(table).map(|t| t.get(id, "ClassificationType").trim().trim_matches(['[', ']']).to_string()).unwrap_or_default();
            let types: Vec<i32> = raw.split(',').filter_map(|v| v.trim().parse().ok()).collect();
            if m == "getClassificationTypeNum" {
                integer(types.len())
            } else {
                integer(types.get(usize::try_from(a.i32(0)).unwrap_or(usize::MAX)).copied().unwrap_or(0))
            }
        }
        _ => Ok(None),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn def_class_resolution() {
        assert_eq!(def_class("getItemDef"), Some("ItemDef"));
        assert_eq!(def_class("getBlockDef"), Some("BlockDef"));
        assert_eq!(def_class("getMonsterDef"), Some("MonsterDef"));
        assert_eq!(def_class("getBuffDef"), Some("BuffDef"));
        assert_eq!(def_class("getItemDefByIndex"), Some("ItemDef"));
        assert_eq!(def_class("getHotkeyDefByKey"), Some("HotkeyDef"));
        assert!(def_class("getFurnaceDefByMaterialID").is_none());
        assert!(def_class("getStringDef").is_none());
        assert!(def_class("setLanguage").is_none());
    }

    #[test]
    fn constants() {
        let lua = mlua::Lua::new();
        assert_eq!(const_at_lua(&lua, "hpmax"), Value::Number(100.0));
        assert_eq!(const_at_lua(&lua, "tili_action_jump"), Value::Number(1.0));
        assert_eq!(const_at_lua(&lua, "unknown"), Value::Number(1.0));
    }


    /// The emitter's grids live at `EMITTER_START_INDEX + i` of the UI's
    /// `ClientBackpack` and refer to the container the player opened.
    #[test]
    fn emitter_container_grid_transfer() {
        let assets = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let data = std::env::temp_dir().join(format!("mw-container-{}", std::process::id()));
        let mut e = Engine::new(&assets, &data, true, true);
        let pos = IVec3::new(5, 20, 5);
        assert!(e.world.set_block_all(5, 20, 5, 717, 1, &e.defs));
        assert!(slot_grid(&e, 20000).is_none(), "nothing is open yet");
        let h = e.open_container_handle(pos).unwrap();
        assert!(matches!(e.object(h), Some(Object::Container(p)) if *p == pos));
        assert!(e.open_container.is_none() || e.open_container == Some(pos));
        e.open_container = Some(pos);
        assert!(slot_grid(&e, 20000).unwrap().is_empty());
        assert!(slot_grid(&e, 20009).is_some(), "10 emitter grids");
        assert!(slot_grid(&e, 20010).is_none());

        // store 20 of the 50 stones in backpack grid 0
        e.backpack.pack.grid_mut(0).unwrap().set_item(104, 50);
        assert!(store_items(&mut e, 0, 20));
        let g = e.world.containers.get(&pos).unwrap().grids.grid(0).unwrap().clone();
        assert_eq!((g.item_id, g.num), (104, 20));
        assert_eq!(e.backpack.pack.grid(0).unwrap().num, 30);
        // stacking onto the same grid, then the next ones
        assert!(store_items(&mut e, 0, 60));
        let c = e.world.containers.get(&pos).unwrap();
        let total: i32 = (0..10).map(|i| c.grids.grid(i).unwrap().num).sum();
        assert_eq!(total, 50, "all stones moved (the stack limit splits them)");
        assert_eq!(e.backpack.pack.grid(0).unwrap().item_id, 0);
        // the stone's stack limit decides whether the second store stacked
        // onto the first grid or spilled into the next one
        let max = stack_max(&e, 104);
        let first = max.min(50);
        assert_eq!(e.world.containers.get(&pos).unwrap().grids.grid(0).unwrap().num, first);
        // take 5 back into the backpack
        assert!(loot_items(&mut e, 20000, 5));
        assert_eq!(e.world.containers.get(&pos).unwrap().grids.grid(0).unwrap().num, first - 5);
        assert_eq!(e.backpack.count_of(104), 5);
        // move 10 of the container's first grid into backpack grid 3
        assert!(move_items(&mut e, 20000, 3, 10));
        assert_eq!(e.world.containers.get(&pos).unwrap().grids.grid(0).unwrap().num, first - 15);
        assert_eq!(e.backpack.pack.grid(3).unwrap().num, 10);
        // a full target takes nothing more
        let max = stack_max(&e, 104);
        e.backpack.pack.grid_mut(3).unwrap().set_item(104, max);
        assert!(!move_items(&mut e, 20000, 3, 10));
        // container edits notify the circuit (the comparator next to an emitter)
        assert!(e.world.circuit_dirty.contains(&pos));
    }
}
