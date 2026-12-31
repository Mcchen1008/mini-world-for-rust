//! Circuit blocks (电能) — the port of the original's block power system.
//!
//! The original dispatches everything through `BlockMaterial` virtuals:
//! `canProvidePower`, `outputWeakEnergy(world, pos, dir)`,
//! `outputStrongEnergy(world, pos, dir)`, `onNotify` (a neighbour changed),
//! `blockTick` (a scheduled tick came due, `BlockTickMgr`) and `onTrigger` (a
//! player clicked the block).  The world-level queries are
//! `World::getIndirectPowerLevelTo` (the power a block hands into direction
//! `dir`; `0` for "normal" cubes, i.e. opaque cubes that do not provide
//! power), `World::isBlockIndirectlyGettingPowered` (some neighbour hands
//! power into this block) and `World::getStrongestIndirectPower` (the maximum
//! of those, capped at 15).  This module mirrors that structure; the block
//! data layouts are the original's (4 bits per block):
//!
//! * wire (`hardwire`): the power level 0..15
//! * lever: bits 0-2 the direction of the block it is attached to, bit 3 "on"
//! * button: bits 0-1 the attachment direction, bit 2 "pressed"
//! * pressure plate: bit 0 "pressed"
//! * repeater / comparator: bits 0-1 the input side, bit 3 "output on"; the
//!   repeater keeps its delay (0..3) in bits 2-3, the comparator its mode
//!   (0 compare / 1 random) in bit 2
//! * piston / emitter: bits 0-2 the facing, bit 3 "extended" / "emitting"
//! * sensor: bits 0-1 the output side, bit 2 "triggered"
//!
//! Direction indices are the original's `g_DirectionCoord` order
//! (`DIRS`); the opposite of `d` is `d ^ 1`.

use std::collections::{BTreeMap, HashMap, HashSet, VecDeque};

use crate::ogre::math::IVec3;

use super::{World, WORLD_HEIGHT};
use crate::game::def::DefManager;

/// `g_DirectionCoord`: -x, +x, -z, +z, -y, +y.
pub const DIRS: [[i32; 3]; 6] = [[-1, 0, 0], [1, 0, 0], [0, 0, -1], [0, 0, 1], [0, -1, 0], [0, 1, 0]];
pub const D_WEST: i32 = 0;
pub const D_EAST: i32 = 1;
pub const D_NORTH: i32 = 2;
pub const D_SOUTH: i32 = 3;
pub const D_DOWN: i32 = 4;
pub const D_UP: i32 = 5;

#[inline]
pub fn dir_vec(d: i32) -> IVec3 {
    let v = DIRS[(d as usize) & 7];
    IVec3::new(v[0], v[1], v[2])
}

/// The direction opposite to `d`.
#[inline]
pub fn opp(d: i32) -> i32 {
    d ^ 1
}

// block kinds (`CircuitInfo::kind`)
pub const K_NONE: u8 = 0;
pub const K_POWER: u8 = 1;
pub const K_LEVER: u8 = 2;
pub const K_BUTTON: u8 = 3;
pub const K_PRESSURE: u8 = 4;
pub const K_WIRE: u8 = 5;
pub const K_REPEATER: u8 = 6;
pub const K_COMPARATOR: u8 = 7;
pub const K_LAMP: u8 = 8;
pub const K_GENERATOR: u8 = 9;
pub const K_BANGALORE: u8 = 10;
pub const K_BOMB: u8 = 11;
pub const K_PISTON: u8 = 12;
pub const K_PISTON_HEAD: u8 = 13;
pub const K_PISTON_MOVING: u8 = 14;
pub const K_RANGE_PISTON: u8 = 15;
pub const K_SPRING: u8 = 16;
pub const K_EMITTER: u8 = 17;
pub const K_SENSOR: u8 = 18;
pub const K_DOOR: u8 = 19;
pub const K_TRAPDOOR: u8 = 20;
pub const K_WINDOW: u8 = 21;
/// not computed yet (cache filler)
pub const K_UNSET: u8 = 0xff;

// scheduled tick kinds
const T_BUTTON: u8 = 1;
const T_PLATE: u8 = 2;
const T_LAMP: u8 = 3;
const T_REPEATER_ON: u8 = 4;
const T_REPEATER_OFF: u8 = 5;
const T_EMITTER: u8 = 6;
const T_SENSOR: u8 = 7;
const T_SENSOR_OFF: u8 = 8;
const T_SPRING: u8 = 9;
const T_BOMB: u8 = 10;

const BLUE_CABLE: i32 = 706;
const RED_CABLE: i32 = 1009;
const REPEATER_IDLE: i32 = 702;
const REPEATER_ACTIVE: i32 = 703;
/// `BlockButton::getTickInterval`: 20 ticks, the touch button 30.
const BUTTON_TICKS: u64 = 20;
const TOUCH_BUTTON_TICKS: u64 = 30;
/// `BlockPressurePlate::getTickInterval`.
const PLATE_TICKS: u64 = 20;
/// `BlockTickMgr` delay of a lamp / emitter that lost / got power.
const LAMP_TICKS: u64 = 4;
/// `BlockSensor::blockTick` re-checks every 10 ticks.
const SENSOR_TICKS: u64 = 10;
/// `ActorBomb` fuse the bangalore spawns with (0x50).
const BANGALORE_FUSE: u64 = 80;
/// explosion radius in blocks (bangalore / X-bomb).
const BANGALORE_RADIUS: i32 = 4;
/// `BlockHydarmBase::updateState` moves at most 13 blocks.
const PISTON_REACH: usize = 13;

/// Circuit properties of a block id (`DefManager::circuit_info`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct CircuitInfo {
    pub kind: u8,
    /// `PowerState` column: this is the powered form of `convert_id`.
    pub powered: bool,
    /// `ConvertID` column (the unpowered form of a powered block).
    pub convert_id: i32,
    /// A piston that pulls its head back together with the block in front
    /// (`Push-pullArm`, 718).
    pub sticky: bool,
}

impl Default for CircuitInfo {
    fn default() -> CircuitInfo {
        CircuitInfo { kind: K_NONE, powered: false, convert_id: 0, sticky: false }
    }
}

impl CircuitInfo {
    pub fn from_type(ty: &str, key: &str, powered: bool, convert_id: i32) -> CircuitInfo {
        let kind = match ty {
            "powerbasic" => K_POWER,
            "lever" => K_LEVER,
            "button" => K_BUTTON,
            "pressure" => K_PRESSURE,
            "hardwire" => K_WIRE,
            "repeater" => K_REPEATER,
            "comparator" => K_COMPARATOR,
            "elight" => K_LAMP,
            "egenerator" => K_GENERATOR,
            "bangalore" => K_BANGALORE,
            "bomb" => K_BOMB,
            "piston" => K_PISTON,
            "rangepiston" => K_RANGE_PISTON,
            "pistonexten" => K_PISTON_HEAD,
            "pistonmoving" => K_PISTON_MOVING,
            "spring" => K_SPRING,
            "emitter" => K_EMITTER,
            "sensorblock" => K_SENSOR,
            "door" => K_DOOR,
            "trapdoor" => K_TRAPDOOR,
            "windows" => K_WINDOW,
            _ => K_NONE,
        };
        CircuitInfo { kind, powered, convert_id, sticky: kind == K_PISTON && key == "Push-pullArm" }
    }

    /// `BlockMaterial::canProvidePower`.
    #[inline]
    pub fn provides_power(&self) -> bool {
        matches!(self.kind, K_POWER | K_LEVER | K_BUTTON | K_PRESSURE | K_WIRE | K_COMPARATOR | K_GENERATOR | K_SENSOR)
            || (self.kind == K_REPEATER && self.powered)
    }

    /// `BlockMaterial::canOutputQuantityEnergy`: the block outputs a level
    /// rather than just "on" (wires, emitters).
    #[inline]
    pub fn quantity(&self) -> bool {
        matches!(self.kind, K_WIRE | K_EMITTER)
    }
}

/// What the circuit did in a tick; the engine plays the sounds, spawns the
/// items and applies the explosions.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum CircuitEvent {
    /// `EffectManager::playSound` bank at the block centre (`misc.click`, `misc.fuse`).
    Sound(&'static str, IVec3),
    /// A fuse burned down: explode at the block centre, radius in blocks.
    Explode(IVec3, i32),
    /// The emitter at `pos` shot one item along `dir` (`thrower`: the
    /// `ThrowingDevice` throws the item instead of launching it).
    Launch { pos: IVec3, dir: IVec3, item: i32, num: i32, thrower: bool },
    /// A lever / button / plate lost its support and popped off as an item.
    Drop(IVec3, i32),
    /// A powered spring pushes the actors standing on it.
    Push(IVec3),
}

/// Scheduled ticks, neighbour notifications and the state the circuit
/// blocks keep outside the chunk arrays.
#[derive(Default)]
pub struct Circuit {
    /// Master switch (`world.circuit.enabled`): off while a world is loaded.
    pub enabled: bool,
    pub tick: u64,
    /// due tick → (block, tick kind)
    scheduled: BTreeMap<u64, Vec<(IVec3, u8)>>,
    /// `BlockTickMgr::isBlockTickToScheduled`
    queued: HashSet<(IVec3, u8)>,
    /// neighbour notifications of the current flush (`World::notifyBlock`)
    pending: VecDeque<IVec3>,
    seen: HashSet<IVec3>,
    /// comparator state (the original keeps it in a value container): bits
    /// 0-3 the output level, bits 4+ the packed inputs it was computed from
    pub signals: HashMap<IVec3, u32>,
    /// burning fuses: block → explosion radius
    radii: HashMap<IVec3, i32>,
    /// unpowered id → powered id (lamps, repeaters) and the piston head id
    pairs: HashMap<i32, i32>,
    pairs_ready: bool,
    /// `BlockHardwire::m_ProvidePower`: wires output 0 while a level is computed
    providing: bool,
    /// block updates one tick may process (the rest waits for the next tick)
    pub budget: usize,
    /// notifications processed since the world was entered (tests, stats)
    pub updates: u64,
    pub events: Vec<CircuitEvent>,
}

impl Circuit {
    pub fn new() -> Circuit {
        Circuit { enabled: true, budget: 4096, ..Default::default() }
    }

    /// `BlockTickMgr::scheduleBlockUpdate(pos, id, data, delay)`: run the
    /// block's `blockTick` in `delay` ticks (once per block and kind).
    pub fn schedule(&mut self, pos: IVec3, kind: u8, delay: u64) {
        if !self.queued.insert((pos, kind)) {
            return;
        }
        self.scheduled.entry(self.tick + delay.max(1)).or_default().push((pos, kind));
    }

    /// Cancel a scheduled tick (the state changed before it came due).
    pub fn cancel(&mut self, pos: IVec3, kind: u8) {
        if self.queued.remove(&(pos, kind)) {
            if let Some(v) = self.scheduled.get_mut(&self.tick) {
                v.retain(|&(p, k)| !(p == pos && k == kind));
            }
            for v in self.scheduled.values_mut() {
                v.retain(|&(p, k)| !(p == pos && k == kind));
            }
        }
    }

    /// Forget everything of a block (it was removed).
    pub fn forget(&mut self, pos: IVec3) {
        self.signals.remove(&pos);
    }

    fn notify(&mut self, pos: IVec3) {
        if self.pending.len() < 65_536 {
            self.pending.push_back(pos);
        }
    }

    /// A block was set at `pos`: notify it and its neighbours
    /// (`BlockMaterial::onBlockAdded` / `World::notifyBlockSides`).  Blocks
    /// without circuit properties only notify the circuit blocks around
    /// them, so bulk terrain edits stay cheap.  The positions go into the
    /// world's `circuit_dirty` buffer, which the next circuit flush picks
    /// up (the circuit itself is borrowed while it edits blocks, so the
    /// hooks cannot reach it).  Only loaded chunks are looked at: a hook
    /// must never make the generator run.
    pub fn block_changed(chunks: &HashMap<(i32, i32), super::Chunk>, dirty: &mut Vec<IVec3>, defs: &DefManager, pos: IVec3, id: i32) {
        if dirty.len() >= 65_536 {
            return;
        }
        if defs.circuit_info(id).kind != K_NONE {
            dirty.push(pos);
            for d in 0..6 {
                dirty.push(pos + dir_vec(d));
            }
            return;
        }
        for d in 0..6 {
            let n = pos + dir_vec(d);
            if loaded_block_id(chunks, n).is_some_and(|nid| defs.circuit_info(nid).kind != K_NONE) {
                dirty.push(n);
            }
        }
    }

    fn pairs(&mut self, defs: &DefManager) {
        if self.pairs_ready {
            return;
        }
        self.pairs_ready = true;
        let Some(t) = defs.table("blockdef") else { return };
        for id in t.ids() {
            let info = defs.circuit_info(id);
            if info.kind == K_UNSET {
                continue;
            }
            match info.kind {
                K_LAMP | K_REPEATER if info.powered && info.convert_id > 0 => {
                    self.pairs.insert(info.convert_id, id);
                }
                K_PISTON_HEAD => {
                    self.pairs.insert(0, id);
                }
                _ => {}
            }
        }
    }

    /// The powered form of a lamp / repeater (`EnergyLightMaterial::ACTIVE_ID`).
    pub fn active_id(&mut self, defs: &DefManager, id: i32) -> i32 {
        self.pairs(defs);
        self.pairs.get(&id).copied().unwrap_or(id)
    }

    /// The unpowered form of a powered lamp / repeater (`IDLE_ID`).
    pub fn idle_id(&self, defs: &DefManager, id: i32) -> i32 {
        let info = defs.circuit_info(id);
        if info.convert_id > 0 {
            info.convert_id
        } else {
            id
        }
    }

    fn piston_head(&mut self, defs: &DefManager) -> i32 {
        self.pairs(defs);
        self.pairs.get(&0).copied().unwrap_or(840)
    }

    /// One game tick: due scheduled ticks, then the neighbour notifications
    /// they and the block edits of the last tick queued.  `occupied` tells
    /// whether an actor's bounding box overlaps a block cell (pressure
    /// plates, sensors, springs).
    pub fn tick(&mut self, world: &mut World, defs: &DefManager, occupied: &dyn Fn(IVec3) -> bool) {
        if !self.enabled {
            self.pending.clear();
            world.circuit_dirty.clear();
            return;
        }
        self.tick += 1;
        let due = self.scheduled.remove(&self.tick).unwrap_or_default();
        for (pos, kind) in due {
            self.queued.remove(&(pos, kind));
            self.block_tick(world, defs, pos, kind, occupied);
        }
        self.flush(world, defs);
    }

    /// Process the queued neighbour notifications in rounds: a round takes
    /// the whole queue, every block is visited once per round, and the
    /// edits of a round start the next one (bounded, the rest waits for
    /// the next tick).
    fn flush(&mut self, world: &mut World, defs: &DefManager) {
        let mut budget = self.budget;
        for _round in 0..64 {
            self.pending.extend(world.circuit_dirty.drain(..));
            if self.pending.is_empty() {
                return;
            }
            let batch: Vec<IVec3> = self.pending.drain(..).collect();
            self.seen.clear();
            let mut deferred = Vec::new();
            for pos in batch {
                if !self.seen.insert(pos) {
                    continue;
                }
                if budget == 0 {
                    deferred.push(pos);
                    continue;
                }
                budget -= 1;
                self.updates += 1;
                self.on_notify(world, defs, pos);
            }
            self.pending.extend(deferred);
        }
    }

    // ---- power queries -----------------------------------------------------

    /// `BlockMaterial::isNormalCube`: an opaque cube that does not provide
    /// power (the power block itself is a cube, but powers its neighbours).
    pub fn is_normal_cube(&self, world: &mut World, defs: &DefManager, pos: IVec3) -> bool {
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        if id == 0 || defs.circuit_info(id).provides_power() {
            return false;
        }
        world.is_block_normal_cube(pos.x, pos.y, pos.z, defs)
    }

    /// `World::getIndirectPowerLevelTo(pos, dir)`: the power the block at
    /// `pos` hands into direction `dir`.
    pub fn weak_power_to(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, dir: i32) -> i32 {
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        if id == 0 {
            return 0;
        }
        let info = defs.circuit_info(id);
        if info.kind == K_NONE {
            return 0;
        }
        if self.is_normal_cube(world, defs, pos) {
            return 0;
        }
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        self.output(world, defs, pos, id, info, data, dir, false)
    }

    /// `World::isBlockIndirectlyGettingPowered(pos)`.
    pub fn is_indirectly_powered(&mut self, world: &mut World, defs: &DefManager, pos: IVec3) -> bool {
        self.strongest_indirect_power(world, defs, pos) > 0
    }

    /// `World::getStrongestIndirectPower(pos)`: the maximum the six
    /// neighbours hand into this block, capped at 15.
    pub fn strongest_indirect_power(&mut self, world: &mut World, defs: &DefManager, pos: IVec3) -> i32 {
        let mut best = 0;
        for d in 0..6 {
            let n = pos + dir_vec(d);
            if n.y < 0 || n.y >= WORLD_HEIGHT {
                continue;
            }
            let v = self.weak_power_to(world, defs, n, opp(d));
            if v > best {
                best = v;
            }
        }
        best.min(15)
    }

    /// `World:getBlockPowerStatus(pos)`: the block is powered — either
    /// something feeds power into it or it is an active source itself.
    pub fn block_power_status(&mut self, world: &mut World, defs: &DefManager, pos: IVec3) -> bool {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return false;
        }
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        if id == 0 {
            return false;
        }
        let info = defs.circuit_info(id);
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        let active = match info.kind {
            K_POWER => true,
            K_LEVER => data & 8 != 0,
            K_BUTTON => data & 4 != 0,
            K_PRESSURE => data & 1 != 0,
            K_WIRE => data > 0,
            K_LAMP | K_REPEATER => info.powered,
            K_COMPARATOR | K_EMITTER | K_SPRING => data & 8 != 0,
            K_SENSOR => data & 4 != 0,
            _ => false,
        };
        active || self.is_indirectly_powered(world, defs, pos)
    }

    /// `World::getBlockPowerInput(pos)`: some neighbour outputs strong
    /// power into this block.
    pub fn block_power_input(&mut self, world: &mut World, defs: &DefManager, pos: IVec3) -> bool {
        for d in 0..6 {
            let n = pos + dir_vec(d);
            if n.y < 0 || n.y >= WORLD_HEIGHT {
                continue;
            }
            let id = world.get_block_id(n.x, n.y, n.z, defs);
            if id == 0 {
                continue;
            }
            let info = defs.circuit_info(id);
            if info.kind == K_NONE {
                continue;
            }
            let data = world.get_block_data(n.x, n.y, n.z, defs);
            if self.output(world, defs, n, id, info, data, opp(d), true) > 0 {
                return true;
            }
        }
        false
    }

    /// `BlockMaterial::outputWeakEnergy` / `outputStrongEnergy` of the
    /// block at `pos` into direction `dir`.
    fn output(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32, info: CircuitInfo, data: i32, dir: i32, strong: bool) -> i32 {
        match info.kind {
            K_POWER => 15,
            K_LEVER => {
                if data & 8 == 0 {
                    0
                } else if strong && dir != attach_dir(data, 7) {
                    0
                } else {
                    15
                }
            }
            K_BUTTON => {
                if data & 4 == 0 {
                    0
                } else if strong && dir != (data & 3) {
                    0
                } else {
                    15
                }
            }
            K_PRESSURE => {
                if data & 1 == 0 {
                    0
                } else if strong && dir < D_DOWN {
                    // plates power up and down only (a weighted plate hands 2 sideways)
                    (data & 2) as i32
                } else {
                    15
                }
            }
            K_GENERATOR => {
                if dir == (data & 7) {
                    0
                } else {
                    15
                }
            }
            K_WIRE => self.wire_output(world, defs, pos, id, data, dir),
            K_REPEATER => {
                if info.powered && dir == opp(data & 3) {
                    15
                } else {
                    0
                }
            }
            K_COMPARATOR => {
                if data & 8 != 0 && dir == opp(data & 3) {
                    (*self.signals.get(&pos).unwrap_or(&0) & 0xf) as i32
                } else {
                    0
                }
            }
            K_SENSOR => {
                if dir == (data & 3) && data & 4 != 0 {
                    15
                } else {
                    0
                }
            }
            _ => 0,
        }
    }

    /// `BlockMaterial::outputQuantityEnergy`: the level a quantity block
    /// outputs into `dir` (wires: their level toward that side, emitters:
    /// the number of items they hold).
    fn quantity_energy(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, dir: i32) -> i32 {
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        let info = defs.circuit_info(id);
        match info.kind {
            K_WIRE => {
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                self.wire_output(world, defs, pos, id, data, dir)
            }
            K_EMITTER => world.containers.get(&pos).map(|c| c.grids.len() as i32).unwrap_or(0),
            _ => 0,
        }
    }

    // ---- wires (`BlockHardwire`) ------------------------------------------

    /// `BlockHardwire::calculateCurEnergy`: recompute the level of the wire
    /// at `pos` from its neighbours (the level rises at once and falls by
    /// one per update, never below the power it receives directly).
    fn wire_calculate(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32) {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return;
        }
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        self.providing = false;
        let strongest = self.strongest_indirect_power(world, defs, pos);
        self.providing = true;
        let mut level = data.max(strongest);
        let mut around = 0;
        for d in 0..4 {
            let n = pos + dir_vec(d);
            around = around.max(self.wire_level_at(world, defs, n, id));
            // the wire above the neighbour, unless a cube covers the neighbour
            let above = n + dir_vec(D_UP);
            if !self.is_normal_cube(world, defs, above) {
                around = around.max(self.wire_level_at(world, defs, above, id));
            }
            // the wire below the neighbour, unless a cube covers this wire
            if !self.is_normal_cube(world, defs, pos + dir_vec(D_UP)) {
                around = around.max(self.wire_level_at(world, defs, n + dir_vec(D_DOWN), id));
            }
        }
        level = if level < around { around - 1 } else { level - (level > 0) as i32 };
        let new = level.max(strongest).clamp(0, 15);
        if new != data {
            world.set_block_data(pos.x, pos.y, pos.z, new, defs);
        }
    }

    fn wire_level_at(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32) -> i32 {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return 0;
        }
        if world.get_block_id(pos.x, pos.y, pos.z, defs) == id {
            world.get_block_data(pos.x, pos.y, pos.z, defs)
        } else {
            0
        }
    }

    /// The wire connection helper of `BlockHardwire::outputWeakEnergy`:
    /// what the block at `pos` connects the wire to (0 = no connection):
    /// a wire of the same kind (its level + 1), a repeater along its axis,
    /// or — unless `wire_only` — any block that provides power.
    fn connects(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, dir: i32, id: i32, wire_only: bool) -> i32 {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return 0;
        }
        let nid = world.get_block_id(pos.x, pos.y, pos.z, defs);
        if nid == id {
            return (world.get_block_data(pos.x, pos.y, pos.z, defs) + 1).max(1);
        }
        if nid == 0 || nid == if id == BLUE_CABLE { RED_CABLE } else { BLUE_CABLE } {
            return 0;
        }
        if nid == REPEATER_IDLE || nid == REPEATER_ACTIVE {
            let axis = world.get_block_data(pos.x, pos.y, pos.z, defs) & 3;
            if dir == axis {
                return 1;
            }
            return ((dir == opp(axis)) && dir >= 0) as i32;
        }
        if wire_only || dir < 0 {
            return 0;
        }
        defs.circuit_info(nid).provides_power() as i32
    }

    /// `BlockHardwire::outputWeakEnergy`: a wire powers the sides its
    /// connections point to (`dir_connected`), with its own level; never
    /// downward.
    fn wire_output(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32, data: i32, dir: i32) -> i32 {
        if !self.providing || data == 0 || dir == D_DOWN {
            return 0;
        }
        let mut conn = [0i32; 6];
        for d in 0..6 {
            conn[d] = self.connects(world, defs, pos + dir_vec(d as i32), d as i32, id, false);
        }
        let up = pos + dir_vec(D_UP);
        // a wire that connects to one side only also connects to the wire
        // diagonally below the other sides when those are not covered
        if conn[D_WEST as usize] != 0 {
            if conn[D_EAST as usize] != 0 {
                if conn[D_NORTH as usize] != 0 {
                    if conn[D_SOUTH as usize] == 0 && !self.is_normal_cube(world, defs, up) {
                        conn[D_SOUTH as usize] = self.connects(world, defs, pos + dir_vec(D_SOUTH) + dir_vec(D_DOWN), D_SOUTH, id, true);
                    }
                } else if !self.is_normal_cube(world, defs, up) {
                    conn[D_NORTH as usize] = self.connects(world, defs, pos + dir_vec(D_NORTH) + dir_vec(D_DOWN), D_NORTH, id, true);
                }
            } else if !self.is_normal_cube(world, defs, pos + dir_vec(D_EAST) + dir_vec(D_UP)) {
                conn[D_EAST as usize] = self.connects(world, defs, pos + dir_vec(D_EAST) + dir_vec(D_DOWN), D_EAST, id, true);
            }
        } else if !self.is_normal_cube(world, defs, pos + dir_vec(D_WEST) + dir_vec(D_UP)) {
            conn[D_WEST as usize] = self.connects(world, defs, pos + dir_vec(D_WEST) + dir_vec(D_DOWN), D_WEST, id, true);
        }
        if !self.is_normal_cube(world, defs, up) {
            for d in [D_WEST, D_EAST, D_NORTH, D_SOUTH] {
                if conn[d as usize] == 0 {
                    conn[d as usize] = self.connects(world, defs, pos + dir_vec(d) + dir_vec(D_DOWN), d, id, true);
                }
            }
        }
        if dir_connected(&conn, dir) {
            data
        } else {
            0
        }
    }

    // ---- notifications (`BlockMaterial::onNotify` / `onBlockAdded`) -------

    fn on_notify(&mut self, world: &mut World, defs: &DefManager, pos: IVec3) {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return;
        }
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        if id == 0 {
            return;
        }
        let info = defs.circuit_info(id);
        if info.kind == K_NONE {
            return;
        }
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        match info.kind {
            K_WIRE => {
                self.wire_calculate(world, defs, pos, id);
                // `notifyWireBlockAndSides`: the wire's neighbours and their sides
                for d in 0..6 {
                    let n = pos + dir_vec(d);
                    self.notify(n);
                    for e in 0..6 {
                        self.notify(n + dir_vec(e));
                    }
                }
            }
            K_LEVER | K_BUTTON => {
                let mask = if info.kind == K_LEVER { 7 } else { 3 };
                let support = pos + dir_vec(attach_dir(data, mask));
                if !world.is_block_normal_cube(support.x, support.y, support.z, defs) {
                    world.set_block_all(pos.x, pos.y, pos.z, 0, 0, defs);
                    self.events.push(CircuitEvent::Drop(pos, id));
                }
            }
            K_PRESSURE => {
                if !world.is_block_solid(pos.x, pos.y - 1, pos.z, defs) {
                    world.set_block_all(pos.x, pos.y, pos.z, 0, 0, defs);
                    self.events.push(CircuitEvent::Drop(pos, id));
                } else {
                    self.schedule(pos, T_PLATE, 1);
                }
            }
            K_LAMP => {
                let powered = self.is_indirectly_powered(world, defs, pos);
                if info.powered {
                    if !powered {
                        self.schedule(pos, T_LAMP, LAMP_TICKS);
                    } else {
                        self.cancel(pos, T_LAMP);
                    }
                } else if powered {
                    let active = self.active_id(defs, id);
                    world.set_block_all(pos.x, pos.y, pos.z, active, 0, defs);
                }
            }
            K_REPEATER => self.repeater_update(world, defs, pos, id, info, data),
            K_COMPARATOR => self.comparator_change(world, defs, pos, id, data),
            K_PISTON | K_RANGE_PISTON => self.piston_update(world, defs, pos, id, info, data),
            K_BANGALORE => {
                if data & 8 == 0 && self.is_indirectly_powered(world, defs, pos) {
                    self.ignite(world, defs, pos, BANGALORE_FUSE, BANGALORE_RADIUS);
                }
            }
            K_BOMB => self.ignite(world, defs, pos, BANGALORE_FUSE, BANGALORE_RADIUS),
            K_EMITTER => self.emitter_notify(world, defs, pos, data),
            K_SENSOR => {
                if world.get_block_id(pos.x, pos.y, pos.z, defs) != 0 {
                    self.schedule(pos, T_SENSOR, 1);
                }
            }
            K_SPRING => self.schedule(pos, T_SPRING, 2),
            K_DOOR => {
                // both halves share the state; either half may touch the source
                let base = if world.get_block_id(pos.x, pos.y - 1, pos.z, defs) == id { IVec3::new(pos.x, pos.y - 1, pos.z) } else { pos };
                let top = base + dir_vec(D_UP);
                let powered = self.is_indirectly_powered(world, defs, base) || (world.get_block_id(top.x, top.y, top.z, defs) == id && self.is_indirectly_powered(world, defs, top));
                let open = world.get_block_data(base.x, base.y, base.z, defs) & 8 != 0;
                if open != powered {
                    let d = world.get_block_data(base.x, base.y, base.z, defs);
                    self.set_open(world, defs, base, id, d, powered);
                }
            }
            K_TRAPDOOR | K_WINDOW => {
                let open = data & 8 != 0;
                let powered = self.is_indirectly_powered(world, defs, pos);
                if open != powered {
                    self.set_open(world, defs, pos, id, data, powered);
                }
            }
            _ => {}
        }
    }

    /// Doors, trapdoors and windows keep "open" in bit 3 (`DoorMaterial::
    /// onPoweredBlockChange`); the two halves of a door share the state.
    fn set_open(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32, data: i32, open: bool) {
        let new = if open { data | 8 } else { data & !8 };
        world.set_block_data(pos.x, pos.y, pos.z, new, defs);
        if defs.circuit_info(id).kind == K_DOOR {
            for dy in [1, -1] {
                let other = IVec3::new(pos.x, pos.y + dy, pos.z);
                if world.get_block_id(other.x, other.y, other.z, defs) == id {
                    let d = world.get_block_data(other.x, other.y, other.z, defs);
                    let new = if open { d | 8 } else { d & !8 };
                    world.set_block_data(other.x, other.y, other.z, new, defs);
                }
            }
        }
    }

    /// `BlockBangalore::checkExplode`: the block becomes a bomb actor with
    /// a burning fuse (the explosion is a scheduled tick here).
    fn ignite(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, fuse: u64, radius: i32) {
        self.forget(pos);
        world.set_block_all(pos.x, pos.y, pos.z, 0, 0, defs);
        // the fuse carries the radius in the tick kind's place: one entry per block
        self.scheduled.entry(self.tick + fuse).or_default().push((pos, T_BOMB));
        self.radii.insert(pos, radius);
        self.events.push(CircuitEvent::Sound("misc.fuse", pos));
    }

    /// `BlockElectricUnit::getInputStrength`: what the block on the input
    /// side hands into the unit (a wire's level counts as-is).
    fn unit_input(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, data: i32) -> i32 {
        let d = data & 3;
        let n = pos + dir_vec(d);
        if n.y < 0 || n.y >= WORLD_HEIGHT {
            return 0;
        }
        let mut v = self.weak_power_to(world, defs, n, opp(d));
        if v > 14 {
            return v;
        }
        let nid = world.get_block_id(n.x, n.y, n.z, defs);
        if defs.circuit_info(nid).quantity() {
            v = v.max(world.get_block_data(n.x, n.y, n.z, defs));
        }
        v
    }

    fn repeater_update(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, _id: i32, info: CircuitInfo, data: i32) {
        let delay = (((data >> 2) & 3) + 1) as u64 * 2;
        let input = self.unit_input(world, defs, pos, data);
        if info.powered {
            self.cancel(pos, T_REPEATER_ON);
            if input == 0 {
                self.schedule(pos, T_REPEATER_OFF, delay);
            } else {
                self.cancel(pos, T_REPEATER_OFF);
            }
        } else {
            self.cancel(pos, T_REPEATER_OFF);
            if input > 0 {
                self.schedule(pos, T_REPEATER_ON, delay);
            } else {
                self.cancel(pos, T_REPEATER_ON);
            }
        }
    }

    /// `ComparatorMaterial::checkInputOutputChange` + `comparatorChange`.
    fn comparator_change(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, _id: i32, data: i32) {
        let mode = (data >> 2) & 1;
        let input = self.comparator_input(world, defs, pos, data);
        let (side_a, side_b) = self.side_powers(world, defs, pos, data & 3);
        let packed = (input | (side_a << 4) | (side_b << 8)) as u32;
        let stored = *self.signals.get(&pos).unwrap_or(&0);
        let out: i32 = if mode == 0 {
            // compare: pass the input on when it is not weaker than the sides
            if input >= side_a.max(side_b) {
                input
            } else {
                0
            }
        } else {
            let keep = stored >> 4;
            if input == 0 {
                0
            } else if keep == packed {
                (stored & 0xf) as i32
            } else {
                // random mode: one of the three inputs, picked at random
                let r = match (side_a > 0, side_b > 0) {
                    (false, false) => between(world, 0, input),
                    (true, true) => [input, side_a, side_b][(world.seed_rand.below(3)) as usize],
                    (true, false) => between(world, input.min(side_a), input.max(side_a)),
                    (false, true) => between(world, input.min(side_b), input.max(side_b)),
                };
                r
            }
        };
        self.signals.insert(pos, out as u32 | (packed << 4));
        if out > 0 && data & 8 == 0 {
            world.set_block_data(pos.x, pos.y, pos.z, data | 8, defs);
        } else if out == 0 && data & 8 != 0 {
            world.set_block_data(pos.x, pos.y, pos.z, data & !8, defs);
        }
    }

    /// `ComparatorMaterial::getInputStrength`: the quantity level of a
    /// wire / emitter on the input side (also through one opaque cube),
    /// else the power the block there hands into the comparator.
    fn comparator_input(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, data: i32) -> i32 {
        let d = data & 3;
        let n = pos + dir_vec(d);
        if n.y < 0 || n.y >= WORLD_HEIGHT {
            return 0;
        }
        let nid = world.get_block_id(n.x, n.y, n.z, defs);
        if defs.circuit_info(nid).quantity() {
            return self.quantity_energy(world, defs, n, opp(d));
        }
        let base = self.unit_input(world, defs, pos, data);
        if base > 14 {
            return base;
        }
        if self.is_normal_cube(world, defs, n) {
            let n2 = n + dir_vec(d);
            let id2 = world.get_block_id(n2.x, n2.y, n2.z, defs);
            if defs.circuit_info(id2).quantity() {
                return self.quantity_energy(world, defs, n2, opp(d));
            }
        }
        base
    }

    /// `BlockElectricUnit::getTwoSidePower`: the active repeaters beside
    /// the unit (left, right) that output toward their side.
    fn side_powers(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, facing: i32) -> (i32, i32) {
        let (a, b) = if facing < 2 { (D_NORTH, D_SOUTH) } else { (D_WEST, D_EAST) };
        (self.side_power(world, defs, pos + dir_vec(a), a), self.side_power(world, defs, pos + dir_vec(b), b))
    }

    fn side_power(&mut self, world: &mut World, defs: &DefManager, n: IVec3, side: i32) -> i32 {
        if n.y < 0 || n.y >= WORLD_HEIGHT {
            return 0;
        }
        let id = world.get_block_id(n.x, n.y, n.z, defs);
        if id != REPEATER_ACTIVE {
            return 0;
        }
        let data = world.get_block_data(n.x, n.y, n.z, defs);
        if opp(data & 3) == side {
            15
        } else {
            0
        }
    }

    /// `BlockHydarmBase::isIndirectlyPowered`: any neighbour except the
    /// block in front hands power into the piston.
    fn piston_powered(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, facing: i32) -> bool {
        (0..6).filter(|d| *d != facing).any(|d| self.weak_power_to(world, defs, pos + dir_vec(d), opp(d)) > 0)
    }

    /// `BlockHydarmBase::updateState` + `tryExtend` (without the moving
    /// animation): a powered piston pushes the row in front of it and puts
    /// its arm head into the freed cell; without power the head goes back
    /// and a sticky arm pulls the block along.
    fn piston_update(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, _id: i32, info: CircuitInfo, data: i32) {
        let facing = (data & 7) as i32;
        if facing > 5 {
            return;
        }
        let powered = self.piston_powered(world, defs, pos, facing);
        if powered {
            if data & 8 != 0 {
                return;
            }
            let reach = if info.kind == K_RANGE_PISTON { self.strongest_indirect_power(world, defs, pos).max(1) as usize } else { 1 };
            let head = self.piston_head(defs);
            let mut extended = false;
            for _ in 0..reach.min(PISTON_REACH) {
                if !self.piston_extend_once(world, defs, pos, facing, head) {
                    break;
                }
                extended = true;
            }
            if extended {
                world.set_block_data(pos.x, pos.y, pos.z, facing | 8, defs);
            }
        } else if data & 8 != 0 {
            let front = pos + dir_vec(facing);
            let head = self.piston_head(defs);
            let pull = if info.sticky {
                let ahead = front + dir_vec(facing);
                let bid = world.get_block_id(ahead.x, ahead.y, ahead.z, defs);
                self.pushable(defs, bid, world.get_block_data(ahead.x, ahead.y, ahead.z, defs)).then_some((ahead, bid))
            } else {
                None
            };
            if world.get_block_id(front.x, front.y, front.z, defs) == head {
                world.set_block_all(front.x, front.y, front.z, 0, 0, defs);
            }
            if let Some((ahead, bid)) = pull {
                let d = world.get_block_data(ahead.x, ahead.y, ahead.z, defs);
                world.set_block_all(ahead.x, ahead.y, ahead.z, 0, 0, defs);
                world.set_block_all(front.x, front.y, front.z, bid, d, defs);
            }
            world.set_block_data(pos.x, pos.y, pos.z, facing, defs);
        }
    }

    /// `canPushBlock`: blocks with a container (chests, furnaces, emitters,
    /// sensors), piston heads and extended piston bases cannot move.
    fn pushable(&self, defs: &DefManager, id: i32, data: i32) -> bool {
        let info = defs.circuit_info(id);
        match info.kind {
            K_PISTON_HEAD | K_PISTON_MOVING | K_EMITTER | K_SENSOR => return false,
            K_PISTON | K_RANGE_PISTON => return data & 8 == 0,
            _ => {}
        }
        !matches!(id, 800 | 801 | 802 | 730 | 734 | 845 | 846 | 9000 | 1055 | 1056)
    }

    /// Push the row in front of the piston by one and place the head;
    /// `false` when the row cannot move.
    fn piston_extend_once(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, facing: i32, head: i32) -> bool {
        let front = pos + dir_vec(facing);
        if front.y < 1 || front.y > 254 {
            return false;
        }
        let fid = world.get_block_id(front.x, front.y, front.z, defs);
        let free = |id: i32| id == 0 || (defs.block_or_air(id).replaceable != 0 && id != head);
        if !free(fid) {
            // collect the row of pushable blocks
            let mut row = Vec::new();
            let mut p = front;
            for _ in 0..PISTON_REACH {
                let bid = world.get_block_id(p.x, p.y, p.z, defs);
                if bid == 0 || (defs.block_or_air(bid).replaceable != 0 && bid != head) {
                    break;
                }
                if !self.pushable(defs, bid, world.get_block_data(p.x, p.y, p.z, defs)) {
                    return false;
                }
                row.push((p, bid));
                p += dir_vec(facing);
            }
            if row.len() >= PISTON_REACH {
                return false;
            }
            for (p, bid) in row.into_iter().rev() {
                let d = world.get_block_data(p.x, p.y, p.z, defs);
                let to = p + dir_vec(facing);
                world.set_block_all(to.x, to.y, to.z, bid, d, defs);
                world.set_block_all(p.x, p.y, p.z, 0, 0, defs);
            }
        }
        world.set_block_all(front.x, front.y, front.z, head, facing, defs);
        true
    }

    /// `BlockEmitter::onNotify`: a powered emitter fires once (`blockTick`
    /// → `doEmit`) and stays "emitting" until the power goes away.
    fn emitter_notify(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, data: i32) {
        let powered = self.is_indirectly_powered(world, defs, pos);
        if powered {
            if data & 8 == 0 {
                world.set_block_data(pos.x, pos.y, pos.z, data | 8, defs);
                self.schedule(pos, T_EMITTER, LAMP_TICKS);
            }
        } else if data & 8 != 0 && !self.is_indirectly_powered(world, defs, pos + dir_vec(D_UP)) {
            world.set_block_data(pos.x, pos.y, pos.z, data & !8, defs);
        }
    }

    /// `BlockEmitter::doEmit`: shoot the first item of the emitter's
    /// container along its facing.
    fn emitter_emit(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32) {
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        let facing = (data & 7) as i32;
        if facing > 5 {
            return;
        }
        let thrower = defs.circuit_info(id).convert_id == 717;
        world.open_container(pos, "WorldEmitter", 9);
        let Some(c) = world.containers.get_mut(&pos) else { return };
        let mut shot = None;
        for i in 0..c.grids.len() {
            if let Some(g) = c.grids.grid_mut(i as i32) {
                if !g.is_empty() {
                    let (item, num) = (g.get_item_id(), g.get_num());
                    g.set_item(0, 0);
                    shot = Some((item, num));
                    break;
                }
            }
        }
        if let Some((item, num)) = shot {
            c.dirty = true;
            self.events.push(CircuitEvent::Launch { pos, dir: dir_vec(facing), item, num, thrower });
        }
    }

    /// `BlockPressurePlate::setStateIfMobInteractsWithPlate`: bit 0 is set
    /// while something stands on the plate.  The original re-checks on
    /// actor collisions; here the plate polls (every 4 ticks while free,
    /// every 20 while pressed).
    fn plate_check(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, occupied: &dyn Fn(IVec3) -> bool) {
        let pressed = occupied(pos) || occupied(pos + dir_vec(D_UP));
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        if id == 0 {
            return;
        }
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        if (data & 1 != 0) != pressed {
            world.set_block_data(pos.x, pos.y, pos.z, (data & !1) | pressed as i32, defs);
            self.events.push(CircuitEvent::Sound("misc.click", pos));
            // the block below is powered strongly too
            self.notify(pos + dir_vec(D_DOWN));
        }
        self.schedule(pos, T_PLATE, if pressed { PLATE_TICKS } else { 4 });
    }

    // ---- scheduled ticks (`BlockMaterial::blockTick`) ---------------------

    fn block_tick(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, kind: u8, occupied: &dyn Fn(IVec3) -> bool) {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return;
        }
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        let info = defs.circuit_info(id);
        match kind {
            T_BOMB => {
                let radius = self.radii.remove(&pos).unwrap_or(BANGALORE_RADIUS);
                self.events.push(CircuitEvent::Explode(pos, radius));
            }
            T_BUTTON if info.kind == K_BUTTON => {
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                let touch = defs.circuit_info(id).convert_id != 717 && id == 715;
                let held = touch && (occupied(pos) || occupied(pos + dir_vec(D_UP)));
                if data & 4 != 0 && !held {
                    world.set_block_data(pos.x, pos.y, pos.z, data & !4, defs);
                    self.events.push(CircuitEvent::Sound("misc.click", pos));
                } else if held {
                    self.schedule(pos, T_BUTTON, TOUCH_BUTTON_TICKS);
                }
            }
            T_PLATE if info.kind == K_PRESSURE => self.plate_check(world, defs, pos, occupied),
            T_LAMP if info.kind == K_LAMP => {
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                let idle = self.idle_id(defs, id);
                let _ = data;
                if idle != id && !self.is_indirectly_powered(world, defs, pos) {
                    world.set_block_all(pos.x, pos.y, pos.z, idle, 0, defs);
                }
            }
            T_REPEATER_ON | T_REPEATER_OFF if info.kind == K_REPEATER => {
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                let input = self.unit_input(world, defs, pos, data);
                let want_on = input > 0;
                if want_on != info.powered {
                    let new_id = if want_on { self.active_id(defs, id) } else { self.idle_id(defs, id) };
                    world.set_block_all(pos.x, pos.y, pos.z, new_id, data, defs);
                }
            }
            T_EMITTER if info.kind == K_EMITTER => self.emitter_emit(world, defs, pos, id),
            T_SENSOR if info.kind == K_SENSOR => {
                let mut trip = false;
                for dx in -3..=3 {
                    for dy in -3..=3 {
                        for dz in -3..=3 {
                            if occupied(pos + IVec3::new(dx, dy, dz)) {
                                trip = true;
                            }
                        }
                    }
                }
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                if trip && data & 4 == 0 {
                    world.set_block_data(pos.x, pos.y, pos.z, data | 4, defs);
                    self.schedule(pos, T_SENSOR_OFF, SENSOR_TICKS);
                }
                self.schedule(pos, T_SENSOR, SENSOR_TICKS);
            }
            T_SENSOR_OFF if info.kind == K_SENSOR => {
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                if data & 4 != 0 {
                    world.set_block_data(pos.x, pos.y, pos.z, data & !4, defs);
                }
            }
            T_SPRING if info.kind == K_SPRING => {
                let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
                let above = pos + dir_vec(D_UP);
                if self.is_indirectly_powered(world, defs, pos) && data & 8 == 0 {
                    world.set_block_data(pos.x, pos.y, pos.z, data | 8, defs);
                    if occupied(above) {
                        self.events.push(CircuitEvent::Push(pos));
                    }
                } else if data & 8 != 0 && !self.is_indirectly_powered(world, defs, pos) {
                    world.set_block_data(pos.x, pos.y, pos.z, data & !8, defs);
                } else if data & 8 != 0 && occupied(above) {
                    self.events.push(CircuitEvent::Push(pos));
                }
                self.schedule(pos, T_SPRING, 2);
            }
            _ => {}
        }
    }

    // ---- player interaction (`BlockMaterial::onTrigger`) ------------------

    /// A click on the block at `pos`: `false` when the block has no
    /// circuit interaction (the caller digs it instead).
    pub fn trigger(&mut self, world: &mut World, defs: &DefManager, pos: IVec3) -> bool {
        if pos.y < 0 || pos.y >= WORLD_HEIGHT {
            return false;
        }
        let id = world.get_block_id(pos.x, pos.y, pos.z, defs);
        let info = defs.circuit_info(id);
        if info.kind == K_NONE {
            return false;
        }
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        match info.kind {
            K_LEVER => {
                world.set_block_data(pos.x, pos.y, pos.z, data ^ 8, defs);
                self.events.push(CircuitEvent::Sound("misc.click", pos));
                // the block the lever is attached to gets its power strongly
                let support = pos + dir_vec(attach_dir(data, 7));
                for d in 0..6 {
                    self.notify(support + dir_vec(d));
                }
                true
            }
            K_BUTTON => {
                if data & 4 == 0 {
                    world.set_block_data(pos.x, pos.y, pos.z, data | 4, defs);
                    let touch = id == 715;
                    self.schedule(pos, T_BUTTON, if touch { TOUCH_BUTTON_TICKS } else { BUTTON_TICKS });
                    self.events.push(CircuitEvent::Sound("misc.click", pos));
                }
                true
            }
            K_COMPARATOR => {
                world.set_block_data(pos.x, pos.y, pos.z, data ^ 4, defs);
                true
            }
            K_REPEATER => {
                let delay = ((data >> 2) + 1) & 3;
                world.set_block_data(pos.x, pos.y, pos.z, (data & 3) | (delay << 2), defs);
                true
            }
            K_DOOR | K_TRAPDOOR | K_WINDOW => {
                self.set_open(world, defs, pos, id, data, data & 8 == 0);
                true
            }
            K_EMITTER => {
                self.emitter_emit(world, defs, pos, id);
                true
            }
            K_BANGALORE | K_BOMB => {
                self.ignite(world, defs, pos, BANGALORE_FUSE, BANGALORE_RADIUS);
                true
            }
            _ => false,
        }
    }
}

/// The block id at `pos` if its chunk is loaded.
pub fn loaded_block_id(chunks: &HashMap<(i32, i32), super::Chunk>, pos: IVec3) -> Option<i32> {
    if pos.y < 0 || pos.y >= WORLD_HEIGHT {
        return None;
    }
    let c = chunks.get(&(pos.x.div_euclid(super::CHUNK_SIZE), pos.z.div_euclid(super::CHUNK_SIZE)))?;
    Some(c.get(pos.x.rem_euclid(super::CHUNK_SIZE) as usize, pos.y as usize, pos.z.rem_euclid(super::CHUNK_SIZE) as usize) as i32)
}

/// Lever / button data: the direction of the block they are attached to
/// (`data & mask`; 6 and 7 denote 4 and 5).
#[inline]
fn attach_dir(data: i32, mask: i32) -> i32 {
    let d = data & mask;
    if d > 5 {
        d - 2
    } else {
        d
    }
}

fn between(world: &mut World, lo: i32, hi: i32) -> i32 {
    if hi <= lo {
        return hi.max(0);
    }
    lo + world.seed_rand.below((hi - lo + 1) as u32) as i32
}

/// The `f(conn, dir)` helper of `BlockHardwire::outputWeakEnergy`: which
/// sides a wire with the connections `conn` (per direction, > 0 = connected)
/// powers.  A wire without connections powers every horizontal side and up;
/// a straight line powers its two ends only; a corner powers its two open
/// sides; a T or cross powers nothing but the connected sides' consumers
/// (the original's truth table, verified against the emulated code).
pub fn dir_connected(conn: &[i32; 6], dir: i32) -> bool {
    let (w, e, n, s, d, u) = (conn[0], conn[1], conn[2], conn[3], conn[4], conn[5]);
    let sides_clear = d == 0 && u == 0;
    if dir == D_UP {
        return w == 0 && e == 0 && n == 0 && s == 0 && d > 0;
    }
    if w == 0 && e == 0 {
        if n == 0 && s == 0 {
            // isolated: every horizontal side (a wire climbing up keeps it)
            return u == 0 && d == 0;
        }
        // a line along z: north / south (and the way down)
        if dir == D_WEST || dir == D_EAST || !sides_clear {
            return false;
        }
        return if dir == D_NORTH { s > 0 } else { n > 0 };
    }
    let line = n == 0 && s == 0 && sides_clear;
    match dir {
        D_WEST => e > 0 && line,
        D_EAST => w > 0 && line,
        D_NORTH => s > 0 && w == 0 && e == 0 && sides_clear,
        _ => n > 0 && w == 0 && e == 0 && sides_clear,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::game::def::DefManager;
    use crate::ogre::filesystem::FileSystem;

    const LEVER: i32 = 724;
    const BUTTON: i32 = 716;
    const PLATE: i32 = 711;
    const WIRE: i32 = 706;
    const LAMP: i32 = 707;
    const LAMP_ON: i32 = 708;
    const POWER_BLOCK: i32 = 415;
    const STONE: i32 = 104;
    const PISTON: i32 = 718;
    const PISTON_HEAD: i32 = 840;
    const BANGALORE: i32 = 834;

    fn defs() -> DefManager {
        let mut d = DefManager::new();
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("assets");
        let mut fs = FileSystem::new(root, std::env::temp_dir().join("mw-circuit-data"));
        d.load_all(&mut fs);
        d
    }

    /// A flat test world: a stone floor at y = 10 around the origin.
    fn world(defs: &DefManager) -> World {
        let mut desc = super::super::WorldDesc::default();
        desc.seed = 7;
        let gen = super::super::ChunkGenerator::from_defs(defs, 7, &[]);
        let mut w = World::new(desc, gen);
        for x in -6..=6 {
            for z in -6..=6 {
                w.set_block_all(x, 10, z, STONE, 0, defs);
                for y in 11..=16 {
                    w.set_block_all(x, y, z, 0, 0, defs);
                }
            }
        }
        w.circuit_dirty.clear();
        w.circuit.enabled = true;
        w
    }

    fn tick(w: &mut World, d: &DefManager, n: usize) {
        for _ in 0..n {
            w.tick_with(d, &|_| false);
        }
    }

    fn settled(w: &mut World, d: &DefManager) {
        tick(w, d, 12);
    }

    fn tick_on(w: &mut World, d: &DefManager, n: usize, on: bool) {
        for _ in 0..n {
            w.tick_with(d, &|p| on && p == IVec3::new(0, 11, 0));
        }
    }

    fn set(w: &mut World, d: &DefManager, x: i32, y: i32, z: i32, id: i32, data: i32) {
        assert!(w.set_block_all(x, y, z, id, data, d));
    }

    fn id(w: &mut World, d: &DefManager, x: i32, y: i32, z: i32) -> i32 {
        w.get_block_id(x, y, z, d)
    }

    fn data(w: &mut World, d: &DefManager, x: i32, y: i32, z: i32) -> i32 {
        w.get_block_data(x, y, z, d)
    }

    /// The wire side table of the emulated original (`tools/re/circuit_oracle.py`).
    #[test]
    fn wire_dir_connected_matches_original() {
        let table: Vec<&str> = include_str!("../../../tools/re/wire_dir_connected.txt").lines().filter(|l| !l.starts_with('#')).collect();
        assert_eq!(table.len(), 64);
        for (mask, row) in table.iter().enumerate() {
            let mut conn = [0i32; 6];
            for i in 0..6 {
                conn[i] = ((mask >> i) & 1) as i32;
            }
            for dir in 0..6 {
                assert_eq!(dir_connected(&conn, dir), row.as_bytes()[dir as usize] == b'1', "pattern {mask:06b} dir {dir}");
            }
        }
    }

    #[test]
    fn circuit_kinds_from_the_tables() {
        let d = defs();
        assert_eq!(d.circuit_info(POWER_BLOCK).kind, K_POWER);
        assert_eq!(d.circuit_info(LEVER).kind, K_LEVER);
        assert_eq!(d.circuit_info(WIRE).kind, K_WIRE);
        assert_eq!(d.circuit_info(1009).kind, K_WIRE);
        assert_eq!(d.circuit_info(LAMP).kind, K_LAMP);
        assert!(!d.circuit_info(LAMP).powered);
        assert!(d.circuit_info(LAMP_ON).powered);
        assert_eq!(d.circuit_info(LAMP_ON).convert_id, LAMP);
        assert_eq!(d.circuit_info(704).kind, K_COMPARATOR);
        assert_eq!(d.circuit_info(702).kind, K_REPEATER);
        assert!(d.circuit_info(703).powered);
        assert_eq!(d.circuit_info(PISTON).kind, K_PISTON);
        assert!(d.circuit_info(PISTON).sticky);
        assert!(!d.circuit_info(719).sticky);
        assert_eq!(d.circuit_info(PISTON_HEAD).kind, K_PISTON_HEAD);
        assert_eq!(d.circuit_info(BANGALORE).kind, K_BANGALORE);
        assert_eq!(d.circuit_info(717).kind, K_EMITTER);
        assert_eq!(d.circuit_info(1032).kind, K_SENSOR);
        assert_eq!(d.circuit_info(812).kind, K_DOOR);
        assert_eq!(d.circuit_info(STONE).kind, K_NONE);
        assert!(!d.circuit_info(STONE).provides_power());
        assert!(d.circuit_info(POWER_BLOCK).provides_power());
        // the power block is an opaque cube, yet not a "normal" one
        let mut w = world(&d);
        let c = Circuit::new();
        assert!(c.is_normal_cube(&mut w, &d, IVec3::new(0, 10, 0)));
        set(&mut w, &d, 0, 11, 0, POWER_BLOCK, 0);
        assert!(!c.is_normal_cube(&mut w, &d, IVec3::new(0, 11, 0)));
    }

    /// Power block → wire → lamp: the wire carries 14, the lamp turns on;
    /// a lever between them switches the lamp.
    #[test]
    fn power_block_lights_a_lamp_through_a_wire() {
        let d = defs();
        let mut w = world(&d);
        set(&mut w, &d, 0, 11, 0, POWER_BLOCK, 0);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, WIRE, 0);
        set(&mut w, &d, 3, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 1, 11, 0), 15, "wire next to the power block");
        assert_eq!(data(&mut w, &d, 2, 11, 0), 14, "one further: one less");
        assert_eq!(id(&mut w, &d, 3, 11, 0), LAMP_ON);
        // the lamp does not light up without the source
        set(&mut w, &d, 0, 11, 0, STONE, 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 3, 11, 0), LAMP);
        assert_eq!(data(&mut w, &d, 1, 11, 0), 0);
        assert_eq!(data(&mut w, &d, 2, 11, 0), 0);
    }

    #[test]
    fn lever_switches_a_lamp() {
        let d = defs();
        let mut w = world(&d);
        // the lever sits on the floor, attached to it (direction 4 = down)
        set(&mut w, &d, 0, 11, 0, LEVER, 4);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP);
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 0)));
        assert_eq!(data(&mut w, &d, 0, 11, 0), 12, "bit 3 set, attachment kept");
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 1, 11, 0), 15);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP_ON);
        assert_eq!(w.circuit.events.iter().filter(|e| matches!(e, CircuitEvent::Sound("misc.click", _))).count(), 1);
        // a lever whose support is gone pops off
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 0)));
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP);
        w.set_block_all(0, 10, 0, 0, 0, &d);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 0, 11, 0), 0);
        assert!(w.circuit.events.iter().any(|e| matches!(e, CircuitEvent::Drop(p, LEVER) if *p == IVec3::new(0, 11, 0))));
    }

    #[test]
    fn button_presses_and_releases() {
        let d = defs();
        let mut w = world(&d);
        // attached to the block west of it (direction 0)
        set(&mut w, &d, 0, 11, 0, STONE, 0);
        set(&mut w, &d, 1, 11, 0, BUTTON, 0);
        set(&mut w, &d, 2, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP);
        assert!(w.trigger_block(&d, IVec3::new(1, 11, 0)));
        assert_eq!(data(&mut w, &d, 1, 11, 0), 4);
        tick(&mut w, &d, 2);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP_ON);
        tick(&mut w, &d, 19);
        assert_eq!(data(&mut w, &d, 1, 11, 0), 0, "released after 20 ticks");
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP);
        // pressing again while pressed does not stack
        assert!(w.trigger_block(&d, IVec3::new(1, 11, 0)));
        assert_eq!(data(&mut w, &d, 1, 11, 0), 4);
    }

    #[test]
    fn pressure_plate_follows_actors() {
        let d = defs();
        let mut w = world(&d);
        set(&mut w, &d, 0, 11, 0, PLATE, 0);
        set(&mut w, &d, 1, 11, 0, LAMP, 0);
        tick_on(&mut w, &d, 6, false);
        assert_eq!(id(&mut w, &d, 1, 11, 0), LAMP);
        tick_on(&mut w, &d, 5, true);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1);
        assert_eq!(id(&mut w, &d, 1, 11, 0), LAMP_ON);
        tick_on(&mut w, &d, 50, true);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1, "pressed while the actor stands on it");
        tick_on(&mut w, &d, 25, false);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 1, 11, 0), LAMP);
    }

    #[test]
    fn sticky_piston_pushes_and_pulls() {
        let d = defs();
        let mut w = world(&d);
        // facing east (1), a stone and a wire lamp in the row
        set(&mut w, &d, 0, 11, 0, PISTON, 1);
        set(&mut w, &d, 1, 11, 0, STONE, 0);
        set(&mut w, &d, 0, 11, 1, LEVER, 4);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1, "not extended");
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1 | 8, "extended");
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_HEAD);
        assert_eq!(id(&mut w, &d, 2, 11, 0), STONE, "the stone moved one block");
        assert_eq!(id(&mut w, &d, 3, 11, 0), 0);
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1, "retracted");
        assert_eq!(id(&mut w, &d, 1, 11, 0), STONE, "the sticky arm pulled the stone back");
        assert_eq!(id(&mut w, &d, 2, 11, 0), 0);
        // a row of 13 blocks cannot move: the piston stays in
        for i in 1..=13 {
            set(&mut w, &d, i, 11, 0, STONE, 0);
        }
        w.circuit.pending.clear();
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1);
        assert_eq!(id(&mut w, &d, 1, 11, 0), STONE);
    }

    #[test]
    fn bangalore_explodes_when_powered() {
        let d = defs();
        let mut w = world(&d);
        set(&mut w, &d, 0, 11, 0, BANGALORE, 0);
        set(&mut w, &d, 1, 11, 0, LEVER, 4);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 0, 11, 0), BANGALORE);
        assert!(w.trigger_block(&d, IVec3::new(1, 11, 0)));
        tick(&mut w, &d, 1);
        assert_eq!(id(&mut w, &d, 0, 11, 0), 0, "the block became a bomb");
        assert!(w.circuit.events.iter().any(|e| matches!(e, CircuitEvent::Sound("misc.fuse", _))));
        assert!(!w.circuit.events.iter().any(|e| matches!(e, CircuitEvent::Explode(..))));
        tick(&mut w, &d, 79);
        assert!(!w.circuit.events.iter().any(|e| matches!(e, CircuitEvent::Explode(..))));
        tick(&mut w, &d, 1);
        assert!(w.circuit.events.iter().any(|e| matches!(e, CircuitEvent::Explode(p, r) if *p == IVec3::new(0, 11, 0) && *r == 4)));
    }

    #[test]
    fn repeater_and_comparator_pass_power_on() {
        let d = defs();
        let mut w = world(&d);
        // power block | wire | repeater (input from the west) | wire | lamp
        set(&mut w, &d, 0, 11, 0, POWER_BLOCK, 0);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, 702, 0);
        set(&mut w, &d, 3, 11, 0, WIRE, 0);
        set(&mut w, &d, 4, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), 703, "the repeater switched on");
        assert_eq!(data(&mut w, &d, 3, 11, 0), 15);
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP_ON);
        // the repeater delays: switch the source off, it stays on for its delay
        set(&mut w, &d, 0, 11, 0, STONE, 0);
        tick(&mut w, &d, 1);
        assert_eq!(id(&mut w, &d, 2, 11, 0), 703);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), 702);
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP);

        // comparator: passes the input level on, outputs toward the east
        let mut w = world(&d);
        set(&mut w, &d, 0, 11, 0, POWER_BLOCK, 0);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, 704, 0);
        set(&mut w, &d, 3, 11, 0, WIRE, 0);
        set(&mut w, &d, 4, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_ne!(data(&mut w, &d, 2, 11, 0) & 8, 0, "output on");
        assert_eq!(w.circuit.signals.get(&IVec3::new(2, 11, 0)).copied().unwrap_or(0) & 0xf, 15);
        assert_eq!(data(&mut w, &d, 3, 11, 0), 15);
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP_ON);
        // a click switches the mode
        assert!(w.trigger_block(&d, IVec3::new(2, 11, 0)));
        assert_ne!(data(&mut w, &d, 2, 11, 0) & 4, 0);
    }

    #[test]
    fn doors_open_on_power() {
        let d = defs();
        let mut w = world(&d);
        set(&mut w, &d, 0, 12, 0, 812, 0);
        set(&mut w, &d, 0, 13, 0, 812, 0);
        set(&mut w, &d, 1, 12, 0, LEVER, 4);
        w.set_block_all(1, 11, 0, STONE, 0, &d);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 12, 0) & 8, 0);
        assert!(w.trigger_block(&d, IVec3::new(1, 12, 0)));
        settled(&mut w, &d);
        assert_ne!(data(&mut w, &d, 0, 12, 0) & 8, 0, "lower half open");
        assert_ne!(data(&mut w, &d, 0, 13, 0) & 8, 0, "upper half open");
        // a click toggles the door itself
        assert!(w.trigger_block(&d, IVec3::new(0, 13, 0)));
        assert_eq!(data(&mut w, &d, 0, 13, 0) & 8, 0);
    }

    #[test]
    fn quiet_world_stays_quiet() {
        let d = defs();
        let mut w = world(&d);
        let before = w.block_changes;
        tick(&mut w, &d, 5);
        assert_eq!(w.block_changes, before, "no circuit block, no edits");
        assert!(w.circuit.scheduled.is_empty());
        // an ordinary edit next to ordinary blocks notifies nothing
        w.set_block_all(4, 11, 4, STONE, 0, &d);
        tick(&mut w, &d, 1);
        tick(&mut w, &d, 1);
        assert!(w.circuit_dirty.is_empty());
        assert_eq!(w.circuit.updates, 0, "nothing to notify");
    }
}
