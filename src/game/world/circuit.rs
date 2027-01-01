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
pub const K_SENSOR_DISTANCE: u8 = 22;
pub const K_SENSOR_VALUE: u8 = 23;
pub const K_RESIST: u8 = 24;
pub const K_CALC: u8 = 25;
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
const T_SENSOR_VALUE: u8 = 11;
const T_SENSOR_DIST: u8 = 12;
const T_ARM: u8 = 13;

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
/// ticks a piston arm takes to slide in or out (`WorldContainerHydarm`)
const ARM_TICKS: u64 = 4;
/// `WorldEmitterContainer` grids
const EMITTER_GRIDS: usize = 10;
/// default sensor setting (`getSensorValueDefaultValue` is not in the
/// resource scripts): the distance sensor's reach in blocks and the value
/// sensors' threshold
const SENSOR_DISTANCE_DEFAULT: i32 = 8;
/// the slider defaults of the sensor GUIs (`ContainerSensorValueCtrl`)
const SENSOR_LIGHT_DEFAULT: i32 = 8;
const SENSOR_HEIGHT_DEFAULT: i32 = 15;
const SENSOR_SPEED_DEFAULT: i32 = 50;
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
            "sensordistance" => K_SENSOR_DISTANCE,
            "sensorvalue" => K_SENSOR_VALUE,
            "eresist" => K_RESIST,
            "arithmatic" => K_CALC,
            _ => K_NONE,
        };
        CircuitInfo { kind, powered, convert_id, sticky: kind == K_PISTON && key == "Push-pullArm" }
    }

    /// `BlockMaterial::canProvidePower`.
    #[inline]
    pub fn provides_power(&self) -> bool {
        matches!(self.kind, K_POWER | K_LEVER | K_BUTTON | K_PRESSURE | K_WIRE | K_COMPARATOR | K_GENERATOR | K_SENSOR | K_SENSOR_DISTANCE | K_SENSOR_VALUE | K_RESIST | K_CALC)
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

/// A piston arm sliding in or out (`WorldContainerHydarm`): the head block
/// at `head` is a moving arm (`pistonmoving`) until `progress` reaches
/// `ARM_TICKS`; the renderer shifts it by the progress along `facing`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct MovingArm {
    pub head: IVec3,
    pub facing: i32,
    /// 0..=ARM_TICKS
    pub progress: u8,
    pub extending: bool,
    /// the block a sticky arm pulls back when it retracts: (position, id, data)
    pub pull: Option<(IVec3, i32, i32)>,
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
    /// piston arms in motion
    pub arms: Vec<MovingArm>,
    /// item stack sizes seen by `emitter_level` (item id → max stack)
    stack_max: HashMap<i32, i32>,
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
                // 840 / 841: the ids the original's `tryExtend` places (the
                // block table also lists a second, unused moving arm, 1025)
                K_PISTON_HEAD => {
                    self.pairs.entry(0).or_insert(id);
                }
                K_PISTON_MOVING => {
                    self.pairs.entry(1).or_insert(id);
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

    /// The arm in motion (`BlockHydramMoving`, 841).
    fn piston_moving(&mut self, defs: &DefManager) -> i32 {
        self.pairs(defs);
        self.pairs.get(&1).copied().unwrap_or(841)
    }

    /// Where the renderer draws a moving arm: its offset along the piston's
    /// facing in blocks (-1 = still inside the piston, 0 = arrived).
    /// Positions with a pending light-sensor tick: the engine samples their
    /// light before the tick (`tick_with`'s `light` callback).
    pub fn light_sensors(&self) -> impl Iterator<Item = IVec3> + '_ {
        self.scheduled.values().flatten().filter(|(_, k)| *k == T_SENSOR_VALUE).map(|(p, _)| *p)
    }
    pub fn arm_offset(&self, head: IVec3) -> Option<(i32, f32)> {
        let arm = self.arms.iter().find(|a| a.head == head)?;
        let t = (arm.progress as f32 / ARM_TICKS as f32).min(1.0);
        Some((arm.facing, if arm.extending { t - 1.0 } else { -t }))
    }

    /// One game tick: due scheduled ticks, then the neighbour notifications
    /// they and the block edits of the last tick queued.  `occupied` tells
    /// whether an actor's bounding box overlaps a block cell (pressure
    /// plates, sensors, springs) and `light` the light value of a cell
    /// (0..15).
    pub fn tick(&mut self, world: &mut World, defs: &DefManager, occupied: &dyn Fn(IVec3) -> bool, light: &dyn Fn(IVec3) -> i32) {
        if !self.enabled {
            self.pending.clear();
            world.circuit_dirty.clear();
            return;
        }
        self.tick += 1;
        let due = self.scheduled.remove(&self.tick).unwrap_or_default();
        for (pos, kind) in due {
            self.queued.remove(&(pos, kind));
            self.block_tick(world, defs, pos, kind, occupied, light);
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
            K_SENSOR_VALUE | K_SENSOR_DISTANCE => data & 8 != 0,
            K_RESIST => data & 7 != 0,
            K_CALC => data & 8 != 0,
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
            // the value sensors power everything when the value passes the
            // threshold, strongly toward the side they face
            K_SENSOR_VALUE => {
                if data & 8 == 0 {
                    0
                } else if strong && dir != (data & 7) {
                    0
                } else {
                    15
                }
            }
            // the distance sensor outputs through its back (opposite the beam)
            K_SENSOR_DISTANCE => {
                if data & 8 == 0 {
                    0
                } else if strong && dir != opp(data & 7) {
                    0
                } else {
                    15
                }
            }
            // the resistor keeps its output level (input / 2) in bits 0-2
            // and conducts along one axis (bit 3: z instead of x)
            K_RESIST => {
                let along = if data & 8 != 0 { (2..=3).contains(&dir) } else { (0..=1).contains(&dir) };
                if along {
                    data & 7
                } else {
                    0
                }
            }
            // the calculator outputs its result toward the front, like the comparator
            K_CALC => {
                if data & 8 != 0 && dir == opp(data & 3) {
                    (*self.signals.get(&pos).unwrap_or(&0) & 0xf) as i32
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
            // `CalculateItemsComparatorInput`: the fill ratio as a level, 1..15
            K_EMITTER => world.containers.get(&pos).map(|c| self.emitter_level(c, defs)).unwrap_or(0),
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
            K_SENSOR_VALUE => self.schedule(pos, T_SENSOR_VALUE, 1),
            K_SENSOR_DISTANCE => self.schedule(pos, T_SENSOR_DIST, 1),
            K_RESIST => self.resistor_update(world, defs, pos, data),
            K_CALC => self.calculator_change(world, defs, pos, data),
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

    /// `BlockElectricResist` propagation: the resistor conducts along one
    /// axis (bit 3 of its data picks z instead of x), reads the higher
    /// level its two neighbours hand it and keeps half of it (0..7) as its
    /// own output level.
    fn resistor_update(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, data: i32) {
        let (a, b) = if data & 8 != 0 { (D_SOUTH, D_NORTH) } else { (D_EAST, D_WEST) };
        let level = self.weak_power_to(world, defs, pos + dir_vec(a), opp(a)).max(self.weak_power_to(world, defs, pos + dir_vec(b), opp(b))).max(0);
        let out = (level >> 1) & 7;
        if out != (data & 7) {
            world.set_block_data(pos.x, pos.y, pos.z, (data & 8) | out, defs);
        }
    }

    /// `BlockArithmatic::calculateOutput` + `comparatorChange`: the
    /// calculator adds its back input and its side input (bit 2 of the data
    /// clear) or subtracts them, and outputs the result toward the front.
    fn calculator_change(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, data: i32) {
        // `BlockArithmatic::getInputStrength`: the quantity level of a wire
        // or emitter on the input side (also through one opaque cube)
        let input = self.comparator_input(world, defs, pos, data);
        let (side_a, side_b) = self.side_powers(world, defs, pos, data & 3);
        let side = side_a.max(side_b);
        let out = if data & 4 != 0 { (input - side).max(0) } else { (input + side).min(15) };
        self.signals.insert(pos, (out | ((input | (side_a << 4) | (side_b << 8)) << 4)) as u32);
        if out > 0 && data & 8 == 0 {
            world.set_block_data(pos.x, pos.y, pos.z, data | 8, defs);
        } else if out == 0 && data & 8 != 0 {
            world.set_block_data(pos.x, pos.y, pos.z, data & !8, defs);
        }
    }

    /// The setting of a sensor block (distance / threshold), kept in the
    /// block container's `sensor` attribute (`ClientWorldContainer:
    /// getSensorValue / setSensorValue`).
    fn sensor_setting(world: &mut World, defs: &DefManager, pos: IVec3, id: i32) -> i32 {
        let default = if defs.circuit_info(id).kind == K_SENSOR_DISTANCE {
            SENSOR_DISTANCE_DEFAULT
        } else {
            match id {
                1170 => SENSOR_HEIGHT_DEFAULT,
                1171 => SENSOR_SPEED_DEFAULT,
                _ => SENSOR_LIGHT_DEFAULT,
            }
        };
        let c = world.open_container(pos, "WorldSensor", 1);
        c.attrib.entry("sensor_rever".to_string()).or_insert(0);
        *c.attrib.entry("sensor".to_string()).or_insert(default)
    }

    /// `CalculateItemsComparatorInput`: the fill ratio of the emitter's
    /// container as a level: sum of num / stack_max over the grids, scaled
    /// to 14, plus 1 when anything is in it.
    fn emitter_level(&mut self, c: &crate::game::item::Container, defs: &DefManager) -> i32 {
        let n = c.grids.len() as i32;
        if n == 0 {
            return 0;
        }
        let mut sum = 0.0f32;
        let mut used = 0;
        for i in 0..n {
            let Some(g) = c.grids.grid(i) else { continue };
            if g.is_empty() {
                continue;
            }
            used += 1;
            let max = match self.stack_max.get(&g.item_id) {
                Some(m) => *m,
                None => {
                    let m = defs.item(g.item_id).map(|d| d.stack_max).filter(|m| *m > 0).unwrap_or(99);
                    self.stack_max.insert(g.item_id, m);
                    m
                }
            };
            sum += g.num as f32 / max as f32;
        }
        ((sum / n as f32 * 14.0) as i32) + (used > 0) as i32
    }

    /// `BlockSensorValue::blockTick`: the light sensor reads the light at
    /// its own cell, the height sensor its own height, the speed sensor the
    /// speed of the vehicle it is built into (never on in a plain world);
    /// "on" when the value passes the threshold of its container
    /// (`WorldValueSensorContainer`: `sensor`, and `isSensorRever` flips
    /// the comparison to `<=`).
    fn sensor_value_check(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, id: i32, light: &dyn Fn(IVec3) -> i32) {
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        let threshold = Self::sensor_setting(world, defs, pos, id);
        let rever = world.containers.get(&pos).and_then(|c| c.attrib.get("sensor_rever")).copied().unwrap_or(0) != 0;
        let value: i32 = match id {
            1169 => light(pos),
            1170 => pos.y,
            _ => 0,
        };
        let on = if rever { value <= threshold } else { value >= threshold };
        if (data & 8 != 0) != on {
            world.set_block_data(pos.x, pos.y, pos.z, (data & !8) | ((on as i32) << 3), defs);
        }
        self.schedule(pos, T_SENSOR_VALUE, SENSOR_TICKS);
    }

    /// `BlockSensorDistance::blockTick`: the beam reaches `sensor` blocks
    /// along the facing direction; an actor in the beam switches the output
    /// on (the comparator reads the distance to the nearest actor).
    fn sensor_distance_check(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, occupied: &dyn Fn(IVec3) -> bool) {
        let data = world.get_block_data(pos.x, pos.y, pos.z, defs);
        let facing = (data & 7) as i32;
        if facing > 5 {
            return;
        }
        let reach = Self::sensor_setting(world, defs, pos, 1168).clamp(1, 32);
        let mut hit = 0;
        let mut p = pos;
        for _ in 0..reach {
            p += dir_vec(facing);
            if world.get_block_id(p.x, p.y, p.z, defs) != 0 && world.is_block_solid(p.x, p.y, p.z, defs) {
                break;
            }
            if hit == 0 && occupied(p) {
                hit = 1;
            }
        }
        let on = hit != 0;
        if (data & 8 != 0) != on {
            world.set_block_data(pos.x, pos.y, pos.z, (data & !8) | ((on as i32) << 3), defs);
        }
        self.schedule(pos, T_SENSOR_DIST, SENSOR_TICKS);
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
        if self.repeater_locked(world, defs, pos, data & 3) {
            // locked: the pending change fires, then the repeater is idle
            self.cancel(pos, T_REPEATER_ON);
            if info.powered {
                self.schedule(pos, T_REPEATER_OFF, delay);
            } else {
                self.cancel(pos, T_REPEATER_OFF);
            }
            return;
        }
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

    /// `BlockElectricUnit::getTwoSidePower` / `getMaxSidePower`: the level
    /// the two blocks beside the unit (left, right) hand into it.
    fn side_powers(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, facing: i32) -> (i32, i32) {
        let (a, b) = if facing < 2 { (D_NORTH, D_SOUTH) } else { (D_WEST, D_EAST) };
        (self.side_power(world, defs, pos + dir_vec(a), a, false), self.side_power(world, defs, pos + dir_vec(b), b, false))
    }

    /// `BlockElectricUnit::getOneSideBlockPower`: what the block at `n`
    /// (`side` = unit → neighbour) outputs into the unit. Only blocks that
    /// can provide power count (`canSideBlockProvidePower`; a repeater only
    /// accepts an active repeater, which locks it): a wire hands its level,
    /// anything else its strong output toward the unit.
    fn side_power(&mut self, world: &mut World, defs: &DefManager, n: IVec3, side: i32, repeater: bool) -> i32 {
        if n.y < 0 || n.y >= WORLD_HEIGHT {
            return 0;
        }
        let id = world.get_block_id(n.x, n.y, n.z, defs);
        let info = defs.circuit_info(id);
        if repeater {
            if id != REPEATER_ACTIVE {
                return 0;
            }
        } else if !info.provides_power() {
            return 0;
        }
        let data = world.get_block_data(n.x, n.y, n.z, defs);
        if info.kind == K_WIRE {
            return data;
        }
        self.output(world, defs, n, id, info, data, opp(side), true)
    }

    /// `RepeaterMaterial::isPowerStateLocked`: an active repeater beside
    /// this one, outputting into its side, locks it (it drops to idle).
    fn repeater_locked(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, facing: i32) -> bool {
        let (a, b) = if facing < 2 { (D_NORTH, D_SOUTH) } else { (D_WEST, D_EAST) };
        self.side_power(world, defs, pos + dir_vec(a), a, true) > 0 || self.side_power(world, defs, pos + dir_vec(b), b, true) > 0
    }

    /// `BlockHydarmBase::isIndirectlyPowered`: any neighbour except the
    /// block in front hands power into the piston.
    fn piston_powered(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, facing: i32) -> bool {
        (0..6).filter(|d| *d != facing).any(|d| self.weak_power_to(world, defs, pos + dir_vec(d), opp(d)) > 0)
    }

    /// `BlockHydarmBase::updateState` + `tryExtend`: a powered piston pushes
    /// the row in front of it and slides its arm head into the freed cell
    /// (a moving arm for `ARM_TICKS` ticks, then the head block); without
    /// power the head slides back in and a sticky arm pulls the block along.
    fn piston_update(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, _id: i32, info: CircuitInfo, data: i32) {
        let facing = (data & 7) as i32;
        if facing > 5 {
            return;
        }
        let front = pos + dir_vec(facing);
        // an arm still in motion finishes first
        if self.arms.iter().any(|a| a.head == front) {
            return;
        }
        let powered = self.piston_powered(world, defs, pos, facing);
        let (head, moving) = (self.piston_head(defs), self.piston_moving(defs));
        if powered {
            if data & 8 != 0 {
                return;
            }
            let reach = if info.kind == K_RANGE_PISTON { self.strongest_indirect_power(world, defs, pos).max(1) as usize } else { 1 };
            let mut extended = false;
            for _ in 0..reach.min(PISTON_REACH) {
                if !self.piston_extend_once(world, defs, pos, facing, head) {
                    break;
                }
                extended = true;
            }
            if extended {
                world.set_block_data(pos.x, pos.y, pos.z, facing | 8, defs);
                if moving != head && world.get_block_id(front.x, front.y, front.z, defs) == head {
                    world.set_block_all(front.x, front.y, front.z, moving, facing, defs);
                    self.arms.push(MovingArm { head: front, facing, progress: 0, extending: true, pull: None });
                    self.schedule(front, T_ARM, 1);
                }
            }
        } else if data & 8 != 0 {
            world.set_block_data(pos.x, pos.y, pos.z, facing, defs);
            if world.get_block_id(front.x, front.y, front.z, defs) != head {
                return;
            }
            // the block a sticky arm pulls back (it leaves its cell now and
            // lands in front of the piston when the arm is in)
            let pull = if info.sticky {
                let ahead = front + dir_vec(facing);
                let bid = world.get_block_id(ahead.x, ahead.y, ahead.z, defs);
                let d = world.get_block_data(ahead.x, ahead.y, ahead.z, defs);
                self.pushable(defs, bid, d).then(|| {
                    world.set_block_all(ahead.x, ahead.y, ahead.z, 0, 0, defs);
                    (ahead, bid, d)
                })
            } else {
                None
            };
            if moving != head {
                world.set_block_all(front.x, front.y, front.z, moving, facing, defs);
                self.arms.push(MovingArm { head: front, facing, progress: 0, extending: false, pull });
                self.schedule(front, T_ARM, 1);
            } else {
                world.set_block_all(front.x, front.y, front.z, 0, 0, defs);
                if let Some((_, bid, d)) = pull {
                    world.set_block_all(front.x, front.y, front.z, bid, d, defs);
                }
            }
        }
    }

    /// One tick of a sliding arm: when it has arrived, the moving arm
    /// becomes the head (extending) or air plus the pulled block.
    fn arm_tick(&mut self, world: &mut World, defs: &DefManager, head: IVec3) {
        let Some(i) = self.arms.iter().position(|a| a.head == head) else { return };
        let arm = self.arms[i];
        if world.get_block_id(head.x, head.y, head.z, defs) != self.piston_moving(defs) {
            // the moving arm was replaced: forget the motion
            self.arms.remove(i);
            return;
        }
        self.arms[i].progress += 1;
        if arm.progress as u64 + 1 < ARM_TICKS {
            self.schedule(head, T_ARM, 1);
            return;
        }
        // the arm has arrived: the head block (or, retracting, the pulled
        // block / air) takes the cell
        self.arms.remove(i);
        if arm.extending {
            world.set_block_all(head.x, head.y, head.z, self.piston_head(defs), arm.facing, defs);
        } else {
            world.set_block_all(head.x, head.y, head.z, 0, 0, defs);
            if let Some((_, bid, d)) = arm.pull {
                world.set_block_all(head.x, head.y, head.z, bid, d, defs);
            }
        }
    }

    /// `canPushBlock`: blocks with a container (chests, furnaces, emitters,
    /// sensors), piston heads and extended piston bases cannot move.
    fn pushable(&self, defs: &DefManager, id: i32, data: i32) -> bool {
        let info = defs.circuit_info(id);
        match info.kind {
            K_PISTON_HEAD | K_PISTON_MOVING | K_EMITTER | K_SENSOR | K_SENSOR_DISTANCE | K_SENSOR_VALUE => return false,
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
        // the emitter's container exists as soon as the block is there
        world.open_container(pos, "WorldEmitter", EMITTER_GRIDS);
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
        world.open_container(pos, "WorldEmitter", EMITTER_GRIDS);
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

    fn block_tick(&mut self, world: &mut World, defs: &DefManager, pos: IVec3, kind: u8, occupied: &dyn Fn(IVec3) -> bool, light: &dyn Fn(IVec3) -> i32) {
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
                let want_on = input > 0 && !self.repeater_locked(world, defs, pos, data & 3);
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
            T_SENSOR_VALUE if info.kind == K_SENSOR_VALUE => self.sensor_value_check(world, defs, pos, id, light),
            T_SENSOR_DIST if info.kind == K_SENSOR_DISTANCE => self.sensor_distance_check(world, defs, pos, occupied),
            T_ARM => self.arm_tick(world, defs, pos),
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
            // a click on a value sensor cycles light → height → speed (`sensorBlockType`)
            K_SENSOR_VALUE => {
                let next = match id {
                    1169 => 1170,
                    1170 => 1171,
                    _ => 1169,
                };
                world.set_block_all(pos.x, pos.y, pos.z, next, data, defs);
                true
            }
            K_CALC => {
                world.set_block_data(pos.x, pos.y, pos.z, data ^ 4, defs);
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
    const EMITTER: i32 = 717;
    const CALC: i32 = 1033;
    const RESIST: i32 = 1034;
    const SENSOR_DIST: i32 = 1168;
    const SENSOR_LIGHT: i32 = 1169;
    const SENSOR_HEIGHT: i32 = 1170;
    const PISTON_MOVING: i32 = 841;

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
            w.tick_with(d, &|_| false, &|_| 0);
        }
    }

    fn settled(w: &mut World, d: &DefManager) {
        tick(w, d, 12);
    }

    fn tick_on(w: &mut World, d: &DefManager, n: usize, on: bool) {
        for _ in 0..n {
            w.tick_with(d, &|p| on && p == IVec3::new(0, 11, 0), &|_| 0);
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

    #[test]
    fn resistor_halves_the_level() {
        let d = defs();
        let mut w = world(&d);
        // power block | wire | resistor (x axis) | wire | lamp
        set(&mut w, &d, 0, 11, 0, POWER_BLOCK, 0);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, RESIST, 0);
        set(&mut w, &d, 3, 11, 0, WIRE, 0);
        set(&mut w, &d, 4, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 1, 11, 0), 15);
        assert_eq!(data(&mut w, &d, 2, 11, 0), 7, "half of 15");
        assert_eq!(data(&mut w, &d, 3, 11, 0), 7, "the wire next to it takes the level");
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP_ON);
        // turned to the z axis (bit 3) it no longer conducts along x
        set(&mut w, &d, 2, 11, 0, RESIST, 8);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 2, 11, 0), 8);
        assert_eq!(data(&mut w, &d, 3, 11, 0), 0);
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP);
        // ... but along z: wire(15) | resistor | wire | lamp from north to south
        set(&mut w, &d, 2, 11, -2, POWER_BLOCK, 0);
        set(&mut w, &d, 2, 11, -1, WIRE, 0);
        set(&mut w, &d, 2, 11, 1, WIRE, 0);
        set(&mut w, &d, 2, 11, 2, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 2, 11, -1), 15);
        assert_eq!(data(&mut w, &d, 2, 11, 0), 8 | 7);
        assert_eq!(data(&mut w, &d, 2, 11, 1), 7);
        assert_eq!(id(&mut w, &d, 2, 11, 2), LAMP_ON);
    }

    #[test]
    fn calculator_adds_and_subtracts() {
        let d = defs();
        let mut w = world(&d);
        // along z: power block | wire (15) | wire (14) | calculator (input north,
        // output south) | wire | lamp
        set(&mut w, &d, 3, 11, -3, POWER_BLOCK, 0);
        set(&mut w, &d, 3, 11, -2, WIRE, 0);
        set(&mut w, &d, 3, 11, -1, WIRE, 0);
        set(&mut w, &d, 3, 11, 0, CALC, 2);
        set(&mut w, &d, 3, 11, 1, WIRE, 0);
        set(&mut w, &d, 3, 11, 2, LAMP, 0);
        let signal = |w: &mut World| (w.circuit.signals.get(&IVec3::new(3, 11, 0)).copied().unwrap_or(0) & 0xf) as i32;
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 3, 11, -2), 15);
        assert_eq!(data(&mut w, &d, 3, 11, -1), 14);
        assert_eq!(signal(&mut w), 14, "14 + 0");
        assert_ne!(data(&mut w, &d, 3, 11, 0) & 8, 0, "output on");
        assert_eq!(data(&mut w, &d, 3, 11, 1), 14);
        assert_eq!(id(&mut w, &d, 3, 11, 2), LAMP_ON);
        // an active repeater east of it, outputting west into the calculator: 14 + 15 = 15
        set(&mut w, &d, 5, 11, 0, POWER_BLOCK, 0);
        set(&mut w, &d, 4, 11, 0, 703, 1);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 4, 11, 0), 703, "the side repeater stays on");
        assert_eq!(signal(&mut w), 15);
        // a click switches to subtracting: 14 - 15 = 0
        assert!(w.trigger_block(&d, IVec3::new(3, 11, 0)));
        assert_ne!(data(&mut w, &d, 3, 11, 0) & 4, 0, "subtract mode");
        settled(&mut w, &d);
        assert_eq!(signal(&mut w), 0);
        assert_eq!(data(&mut w, &d, 3, 11, 0) & 8, 0, "output off");
        assert_eq!(id(&mut w, &d, 3, 11, 2), LAMP);
        // a repeater that outputs elsewhere (north, fed by a red cable: the
        // blue wire next to it does not connect to it) is no side input: 14 - 0
        set(&mut w, &d, 4, 11, 0, 0, 0);
        set(&mut w, &d, 5, 11, 0, 0, 0);
        set(&mut w, &d, 4, 11, 2, POWER_BLOCK, 0);
        set(&mut w, &d, 4, 11, 1, 1009, 0);
        set(&mut w, &d, 4, 11, 0, 703, 3);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 4, 11, 0), 703, "still on");
        assert_eq!(signal(&mut w), 14);
        assert_eq!(data(&mut w, &d, 3, 11, 1), 14);
        assert_eq!(id(&mut w, &d, 3, 11, 2), LAMP_ON);
        // any power source beside it counts as a side input (a lever only
        // powers the block it is attached to strongly): a power block: 14 - 15 = 0
        set(&mut w, &d, 2, 11, 0, POWER_BLOCK, 0);
        settled(&mut w, &d);
        assert_eq!(signal(&mut w), 0, "14 - 15");
    }

    #[test]
    fn repeater_is_locked_by_a_side_repeater() {
        let d = defs();
        let mut w = world(&d);
        // power block | wire | repeater (input west) | wire | lamp
        set(&mut w, &d, 0, 11, 0, POWER_BLOCK, 0);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, 702, 0);
        set(&mut w, &d, 3, 11, 0, WIRE, 0);
        set(&mut w, &d, 4, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), 703);
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP_ON);
        // an active repeater north of it, outputting south into its side: locked
        set(&mut w, &d, 2, 11, -2, POWER_BLOCK, 0);
        set(&mut w, &d, 2, 11, -1, 703, 2);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, 0), 702, "locked repeaters are idle");
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP);
        // the lock gone, the input turns it on again
        set(&mut w, &d, 2, 11, -2, 0, 0);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 2, 11, -1), 702);
        assert_eq!(id(&mut w, &d, 2, 11, 0), 703);
        assert_eq!(id(&mut w, &d, 4, 11, 0), LAMP_ON);
    }

    #[test]
    fn sensors_switch_on_their_value() {
        let d = defs();
        let mut w = world(&d);
        // light sensor facing east (1), a wire east of it, a lamp
        set(&mut w, &d, 0, 11, 0, SENSOR_LIGHT, 1);
        set(&mut w, &d, 1, 11, 0, WIRE, 0);
        set(&mut w, &d, 2, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0) & 8, 0, "dark: off (threshold 8)");
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP);
        for _ in 0..12 {
            w.tick_with(&d, &|_| false, &|p| if p == IVec3::new(0, 11, 0) { 15 } else { 0 });
        }
        assert_ne!(data(&mut w, &d, 0, 11, 0) & 8, 0, "lit: on");
        assert_eq!(data(&mut w, &d, 1, 11, 0), 15, "the wire next to it takes the level");
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP_ON);
        // it keeps polling: dark again some ticks later
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0) & 8, 0);
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP);
        // a click cycles the sensor: light → height (its own height 11 ≥ 7: on)
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 0)));
        assert_eq!(id(&mut w, &d, 0, 11, 0), SENSOR_HEIGHT);
        settled(&mut w, &d);
        assert_ne!(data(&mut w, &d, 0, 11, 0) & 8, 0, "height sensor on");
        assert_eq!(id(&mut w, &d, 2, 11, 0), LAMP_ON);
        // the threshold lives in the block container's `sensor` attribute
        let c = w.containers.get(&IVec3::new(0, 11, 0)).expect("sensor container");
        assert_eq!(c.kind, "WorldSensor");
        assert_eq!(c.attrib.get("sensor"), Some(&8), "the light sensor's slider default");
        assert_eq!(c.attrib.get("sensor_rever"), Some(&0), "value >= threshold");
    }

    #[test]
    fn distance_sensor_sees_actors_in_its_beam() {
        let d = defs();
        let mut w = world(&d);
        // facing east (1): the beam runs along +x
        set(&mut w, &d, 0, 11, 0, SENSOR_DIST, 1);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0) & 8, 0, "nobody in the beam");
        for _ in 0..12 {
            w.tick_with(&d, &|p| p == IVec3::new(3, 11, 0), &|_| 0);
        }
        assert_ne!(data(&mut w, &d, 0, 11, 0) & 8, 0, "an actor three blocks ahead");
        // a stone in the way hides the actor
        set(&mut w, &d, 2, 11, 0, STONE, 0);
        for _ in 0..12 {
            w.tick_with(&d, &|p| p == IVec3::new(3, 11, 0), &|_| 0);
        }
        assert_eq!(data(&mut w, &d, 0, 11, 0) & 8, 0);
        // ... and an actor between the sensor and the stone is seen
        for _ in 0..12 {
            w.tick_with(&d, &|p| p == IVec3::new(1, 11, 0), &|_| 0);
        }
        assert_ne!(data(&mut w, &d, 0, 11, 0) & 8, 0);
    }

    #[test]
    fn emitter_fill_level_feeds_a_comparator() {
        let d = defs();
        let mut w = world(&d);
        // emitter | comparator (input west) | wire | lamp
        set(&mut w, &d, 0, 11, 0, EMITTER, 1);
        set(&mut w, &d, 1, 11, 0, 704, 0);
        set(&mut w, &d, 2, 11, 0, WIRE, 0);
        set(&mut w, &d, 3, 11, 0, LAMP, 0);
        settled(&mut w, &d);
        let signal = |w: &mut World| (w.circuit.signals.get(&IVec3::new(1, 11, 0)).copied().unwrap_or(0) & 0xf) as i32;
        assert_eq!(signal(&mut w), 0, "empty emitter");
        assert_eq!(w.containers.get(&IVec3::new(0, 11, 0)).map(|c| (c.kind.as_str(), c.grids.len())), Some(("WorldEmitter", 10)));
        let max = d.item(1).map(|i| i.stack_max).filter(|m| *m > 0).unwrap_or(99);
        let fill = |w: &mut World, grids: usize, num: i32| {
            let c = w.containers.get_mut(&IVec3::new(0, 11, 0)).unwrap();
            c.grids.clear();
            for i in 0..grids {
                let g = c.grids.grid_mut(i as i32).unwrap();
                g.item_id = 1;
                g.num = num;
            }
            // a neighbour notification (any edit of the emitter) re-reads it
            w.set_block_data(0, 11, 0, 1, &d);
            settled(w, &d);
        };
        fill(&mut w, 1, max / 2);
        assert_eq!(signal(&mut w), 1, "one half-full grid of ten: level 1");
        assert_eq!(id(&mut w, &d, 3, 11, 0), LAMP_ON);
        fill(&mut w, 10, max);
        assert_eq!(signal(&mut w), 15, "full: level 15");
        assert_eq!(data(&mut w, &d, 2, 11, 0), 15);
        fill(&mut w, 0, 0);
        assert_eq!(signal(&mut w), 0);
        assert_eq!(id(&mut w, &d, 3, 11, 0), LAMP);
    }

    #[test]
    fn piston_arm_moves_before_it_lands() {
        let d = defs();
        let mut w = world(&d);
        // facing east (1), a stone in front, a lever beside the piston
        set(&mut w, &d, 0, 11, 0, PISTON, 1);
        set(&mut w, &d, 1, 11, 0, STONE, 0);
        set(&mut w, &d, 0, 11, 1, LEVER, 4);
        settled(&mut w, &d);
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        tick(&mut w, &d, 1);
        assert_ne!(data(&mut w, &d, 0, 11, 0) & 8, 0, "extended");
        assert_eq!(id(&mut w, &d, 2, 11, 0), STONE, "the stone moved on at once");
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_MOVING, "the arm is still moving");
        let head = IVec3::new(1, 11, 0);
        let offset = |w: &World| w.circuit.arm_offset(head).map(|(f, t)| (f, (t * 4.0) as i32));
        assert_eq!(offset(&w), Some((1, -4)), "just started: still at the base");
        tick(&mut w, &d, 2);
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_MOVING);
        assert_eq!(offset(&w), Some((1, -2)), "half way");
        tick(&mut w, &d, 1);
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_MOVING);
        assert_eq!(offset(&w), Some((1, -1)));
        tick(&mut w, &d, 1);
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_HEAD, "landed");
        assert_eq!(offset(&w), None);
        // retract: the arm slides back, then the cell is air again
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        tick(&mut w, &d, 1);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1, "retracted");
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_MOVING);
        assert_eq!(offset(&w), Some((1, 0)), "starts at the front cell");
        tick(&mut w, &d, 2);
        assert_eq!(offset(&w), Some((1, -2)));
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_MOVING);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 1, 11, 0), STONE, "the sticky arm pulled the stone back");
        assert!(w.circuit.arms.is_empty());
        // a plain piston (719) leaves the cell empty instead: nothing is pulled
        set(&mut w, &d, 1, 11, 0, 0, 0);
        set(&mut w, &d, 2, 11, 0, STONE, 0);
        set(&mut w, &d, 0, 11, 0, 719, 1);
        settled(&mut w, &d);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1);
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_HEAD);
        assert!(w.trigger_block(&d, IVec3::new(0, 11, 1)));
        tick(&mut w, &d, 1);
        assert_eq!(data(&mut w, &d, 0, 11, 0), 1, "retracted");
        assert_eq!(id(&mut w, &d, 1, 11, 0), PISTON_MOVING);
        settled(&mut w, &d);
        assert_eq!(id(&mut w, &d, 1, 11, 0), 0);
        assert_eq!(id(&mut w, &d, 2, 11, 0), STONE, "nothing is pulled");
    }
}
