//! Argument / return helpers shared by the hand-written bindings.

use mlua::{LightUserData, MultiValue, Value};

use crate::game::event::EventValue;
use crate::ogre::math::{Color, Vec3};

/// Result type of every binding.
pub type R<T> = mlua::Result<T>;

/// Lua string → Rust string (lossless UTF-8, empty on error).
pub fn lua_string(s: &mlua::String) -> String {
    s.to_str().map(|b| b.to_string()).unwrap_or_default()
}

/// Anything that converts to a Lua integer (used by the `integer` helper).
pub trait ToI64 {
    fn to_i64(self) -> i64;
}
macro_rules! to_i64 {
    ($($t:ty),*) => { $( impl ToI64 for $t { fn to_i64(self) -> i64 { self as i64 } } )* };
}
to_i64!(i8, i16, i32, i64, isize, u8, u16, u32, u64, usize);
impl ToI64 for bool {
    fn to_i64(self) -> i64 {
        self as i64
    }
}

/// Arguments of one native call (`this` already removed).
pub struct Args {
    v: Vec<Value>,
}

impl Args {
    pub fn new(m: MultiValue) -> Args {
        Args { v: m.into_iter().collect() }
    }
    pub fn len(&self) -> usize {
        self.v.len()
    }
    pub fn get(&self, i: usize) -> Option<&Value> {
        self.v.get(i)
    }
    pub fn opt_int(&self, i: usize) -> Option<i64> {
        match self.v.get(i) {
            Some(Value::Integer(n)) => Some(*n),
            Some(Value::Number(n)) => Some(*n as i64),
            Some(Value::String(s)) => s.to_str().ok().and_then(|s| s.trim().parse().ok()),
            Some(Value::Boolean(b)) => Some(*b as i64),
            _ => None,
        }
    }
    pub fn int(&self, i: usize) -> i64 {
        self.opt_int(i).unwrap_or(0)
    }
    pub fn i32(&self, i: usize) -> i32 {
        self.int(i) as i32
    }
    pub fn f64(&self, i: usize) -> f64 {
        match self.v.get(i) {
            Some(Value::Integer(n)) => *n as f64,
            Some(Value::Number(n)) => *n,
            Some(Value::String(s)) => lua_string(s).trim().parse().unwrap_or(0.0),
            _ => 0.0,
        }
    }
    pub fn f32(&self, i: usize) -> f32 {
        self.f64(i) as f32
    }
    pub fn str(&self, i: usize) -> String {
        match self.v.get(i) {
            Some(Value::String(s)) => lua_string(s),
            Some(Value::Integer(n)) => n.to_string(),
            Some(Value::Number(n)) => crate::util::number_to_string(*n),
            Some(Value::Boolean(b)) => b.to_string(),
            Some(Value::Table(_)) => "table".to_string(),
            Some(Value::LightUserData(p)) => format!("userdata: {:p}", p.0),
            _ => String::new(),
        }
    }
    pub fn opt_str(&self, i: usize) -> Option<String> {
        match self.v.get(i) {
            None | Some(Value::Nil) => None,
            Some(Value::String(s)) => Some(lua_string(&s)),
            _ => Some(self.str(i)),
        }
    }
    pub fn bool(&self, i: usize) -> bool {
        match self.v.get(i) {
            Some(Value::Boolean(b)) => *b,
            Some(Value::Integer(n)) => *n != 0,
            Some(Value::Number(n)) => *n != 0.0,
            Some(Value::String(s)) => !s.to_str().map(|b| b.is_empty() || b == "false").unwrap_or(true),
            _ => false,
        }
    }
    pub fn handle(&self, i: usize) -> Option<u64> {
        match self.v.get(i) {
            Some(Value::LightUserData(LightUserData(p))) => Some(*p as usize as u64),
            _ => None,
        }
    }
    /// A table argument (records such as `WorldDesc`).
    pub fn table(&self, i: usize) -> Option<mlua::Table> {
        match self.v.get(i) {
            Some(Value::Table(t)) => Some(t.clone()),
            _ => None,
        }
    }
    /// `Ogre::Vector3` handle or three numbers.
    pub fn vec3(&self, i: usize) -> Option<Vec3> {
        match (self.v.get(i), self.v.get(i + 1), self.v.get(i + 2)) {
            (Some(Value::Integer(_)) | Some(Value::Number(_)), _, _) => Some(Vec3::new(self.f32(i), self.f32(i + 1), self.f32(i + 2))),
            (Some(Value::LightUserData(_)), _, _) => None, // resolved by the caller through the engine
            _ => None,
        }
    }
    pub fn values(&self) -> &[Value] {
        &self.v
    }
    pub fn event_values(&self) -> Vec<EventValue> {
        self.v.iter().map(value_to_event).collect()
    }
}

/// Lua value → event value (tables become nested tables, lists become lists).
pub fn value_to_event(v: &Value) -> EventValue {
    match v {
        Value::Nil => EventValue::Int(0),
        Value::Boolean(b) => EventValue::Bool(*b),
        Value::LightUserData(_) => EventValue::Int(0),
        Value::Integer(i) => EventValue::Int(*i),
        Value::Number(n) => EventValue::Num(*n),
        Value::String(s) => EventValue::Str(lua_string(s)),
        Value::Table(t) => {
            let mut pairs = Vec::new();
            for kv in t.clone().pairs::<Value, Value>() {
                let Ok((k, val)) = kv else { break };
                match k {
                    Value::Integer(_) | Value::Number(_) => pairs.push((crate::ogre::script_vm::lua_tostring(&k), value_to_event(&val))),
                    Value::String(s) => pairs.push((lua_string(&s), value_to_event(&val))),
                    _ => {}
                }
            }
            let list_like = !pairs.is_empty() && pairs.iter().enumerate().all(|(i, (k, _))| k == &(i + 1).to_string());
            if list_like {
                EventValue::List(pairs.into_iter().map(|(_, v)| v).collect())
            } else {
                EventValue::Table(pairs)
            }
        }
        other => EventValue::Str(format!("{:?}", other)),
    }
}

/// A handle as an event value (for globals set by bindings).
pub fn handle_event(h: u64) -> EventValue {
    EventValue::Handle(h)
}

/// Event value → Lua value.
pub fn event_to_value(lua: &mlua::Lua, e: &EventValue) -> mlua::Result<Value> {
    Ok(match e {
        EventValue::Int(i) => Value::Integer(*i),
        EventValue::Num(n) => Value::Number(*n),
        EventValue::Str(s) => Value::String(lua.create_string(s)?),
        EventValue::Bool(b) => Value::Boolean(*b),
        EventValue::Pos(x, y, z) => {
            let t = lua.create_table()?;
            t.raw_set(1, *x)?;
            t.raw_set(2, *y)?;
            t.raw_set(3, *z)?;
            Value::Table(t)
        }
        EventValue::List(l) => {
            let t = lua.create_table()?;
            for (i, v) in l.iter().enumerate() {
                t.raw_set(i + 1, event_to_value(lua, v)?)?;
            }
            Value::Table(t)
        }
        EventValue::Table(pairs) => {
            let t = lua.create_table()?;
            for (k, v) in pairs {
                t.raw_set(k.as_str(), event_to_value(lua, v)?)?;
            }
            Value::Table(t)
        }
        EventValue::Handle(h) => handle_value(lua, *h)?,
    })
}

/// Push a handle as a Lua value.
pub fn handle_value(_lua: &mlua::Lua, h: u64) -> mlua::Result<Value> {
    Ok(Value::LightUserData(LightUserData(h as usize as *mut std::ffi::c_void)))
}

/// Return value list → multi value (empty = one nil, as tolua returns).
pub fn ret(v: Vec<Value>) -> MultiValue {
    if v.is_empty() {
        MultiValue::from_vec(vec![Value::Nil])
    } else {
        MultiValue::from_vec(v)
    }
}

/// `Ogre::ColourValue(r, g, b, a)` — numbers 0..1 or a table `{r=,g=,b=,a=}`.
///
/// The client's UI API passes 0-255 integers (`SetTextColor(255, 109, 37)`,
/// 616 of its 617 calls), so components above 1 are read as 0-255; a value
/// set that stays within 0..1 is taken literally.
pub fn colour_arg(args: &Args, i: usize) -> Color {
    let mut alpha_given = true;
    let (r, g, b, mut a) = if let Some(Value::Table(t)) = args.get(i) {
        let g = |k: &str| t.get::<Option<f64>>(k).ok().flatten().unwrap_or(0.0);
        let a = t.get::<Option<f64>>("a").ok().flatten().unwrap_or(1.0);
        alpha_given = t.get::<Option<f64>>("a").ok().flatten().is_some();
        (g("r") as f32, g("g") as f32, g("b") as f32, a as f32)
    } else {
        alpha_given = args.get(i + 3).is_some();
        (args.f32(i), args.f32(i + 1), args.f32(i + 2), if args.get(i + 3).is_none() { 1.0 } else { args.f32(i + 3) })
    };
    if r > 1.0 || g > 1.0 || b > 1.0 || a > 1.0 {
        if !alpha_given {
            a = 255.0;
        }
        Color::new(r / 255.0, g / 255.0, b / 255.0, a / 255.0)
    } else {
        Color::new(r, g, b, a)
    }
}

/// A table field as number / string.
pub fn table_num(t: &mlua::Table, key: &str) -> f64 {
    match t.get::<Value>(key) {
        Ok(Value::Integer(n)) => n as f64,
        Ok(Value::Number(n)) => n,
        Ok(Value::String(s)) => lua_string(&s).trim().parse().unwrap_or(0.0),
        _ => 0.0,
    }
}
pub fn table_str(t: &mlua::Table, key: &str) -> String {
    match t.get::<Value>(key) {
        Ok(Value::String(s)) => lua_string(&s),
        Ok(Value::Nil) | Err(_) => String::new(),
        Ok(v) => crate::ogre::script_vm::lua_tostring(&v),
    }
}

/// Does `class` name a `csvdef` row object (`ItemDef`, `MonsterDef`, …)?
/// Returns the `DefManager` table key.
pub fn def_table_of_class(class: &str) -> Option<&'static str> {
    const ALIASES: &[(&str, &str)] = &[("filetoload", "filetoload"), ("modstoload", "modstoload"), ("anticrack", "anticrack"), ("modmodeldef", "modmodel"), ("randomnamedef", "randomname"), ("characterdef", "character")];
    fn key(k: &str) -> Option<&'static str> {
        crate::game::def::TABLES.iter().find(|(key, _)| *key == k).map(|(k, _)| *k)
    }
    let lower = class.to_ascii_lowercase();
    key(&lower)
        .or_else(|| key(lower.trim_end_matches("def")))
        .or_else(|| ALIASES.iter().find(|(k, _)| *k == lower || *k == lower.trim_end_matches("def")).and_then(|(_, v)| key(v)))
}

/// Column of a `*Def` var for its table: Lua names are the CSV headers.
pub fn def_column(var: &str) -> String {
    var.to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn lua() -> mlua::Lua {
        mlua::Lua::new()
    }

    #[test]
    fn args_conversion() {
        let lua = lua();
        let t = lua.create_table().unwrap();
        t.raw_set("a", 1).unwrap();
        let m = mlua::MultiValue::from_vec(vec![Value::Integer(7), Value::Number(2.5), Value::String(lua.create_string("12").unwrap()), Value::Boolean(true), Value::Table(t)]);
        let a = Args::new(m);
        assert_eq!(a.len(), 5);
        assert_eq!(a.i32(0), 7);
        assert_eq!(a.f32(1), 2.5);
        assert_eq!(a.int(2), 12, "numeric strings parse");
        assert_eq!(a.int(3), 1);
        assert_eq!(a.str(0), "7");
        assert_eq!(a.str(1), "2.5");
        assert_eq!(a.str(2), "12");
        assert_eq!(a.bool(3), true);
        assert!(a.bool(0) && !a.bool(9), "numbers are truthy in Lua");
        assert_eq!(a.f64(9), 0.0);
        assert!(a.opt_int(9).is_none());
        assert_eq!(a.str(4), "table");
        assert!(a.opt_str(9).is_none());
        assert_eq!(a.opt_str(1).as_deref(), Some("2.5"));
        assert!(a.table(4).is_some() && a.table(0).is_none());
        assert!(a.handle(0).is_none());
        assert_eq!(a.vec3(0), Some(Vec3::new(7.0, 2.5, 12.0)));
        assert!(a.vec3(3).is_none());
        assert_eq!(a.values().len(), 5);
        assert_eq!(a.event_values().len(), 5);
        assert!(Args::new(MultiValue::new()).len() == 0);
    }

    #[test]
    fn event_values_round_trip() {
        let lua = lua();
        let e = EventValue::Table(vec![("a".into(), EventValue::Int(1)), ("l".into(), EventValue::List(vec![EventValue::Str("x".into()), EventValue::Bool(false)])), ("p".into(), EventValue::Pos(1, 2, 3))]);
        let v = event_to_value(&lua, &e).unwrap();
        let back = value_to_event(&v);
        assert_eq!(back.path(&["a"]), Some(&EventValue::Int(1)));
        assert_eq!(back.path(&["l"]), Some(&EventValue::List(vec![EventValue::Str("x".into()), EventValue::Bool(false)])));
        assert_eq!(back.path(&["p"]), Some(&EventValue::List(vec![EventValue::Int(1), EventValue::Int(2), EventValue::Int(3)])), "positions travel as x,y,z tables");
        drop(e);
        let l = event_to_value(&lua, &EventValue::List(vec![EventValue::Int(5)])).unwrap();
        match l {
            Value::Table(t) => assert_eq!(t.raw_get::<i64>(1).unwrap(), 5),
            _ => panic!(),
        }
        assert_eq!(value_to_event(&Value::Nil), EventValue::Int(0));
        assert_eq!(value_to_event(&Value::String(lua.create_string("s").unwrap())), EventValue::Str("s".into()));
        assert!(!EventValue::Bool(false).is_truthy());
        assert_eq!(EventValue::Pos(1, 2, 3).as_str(), "1,2,3");
        let r = ret(Vec::new());
        assert_eq!(r.into_iter().count(), 1);
        let r = ret(vec![Value::Integer(1), Value::Integer(2)]);
        assert_eq!(r.into_iter().count(), 2);
        let h = handle_value(&lua, 42).unwrap();
        assert_eq!(crate::ogre::script_vm::ScriptVm::take_handle(&h), Some(42));
    }

    #[test]
    fn colours_tables_and_def_tables() {
        let a = Args::new(mlua::MultiValue::from_vec(vec![Value::Number(0.1), Value::Number(0.2), Value::Number(0.3)]));
        let c = colour_arg(&a, 0);
        assert!((c.r - 0.1).abs() < 1e-6 && c.a == 1.0);
        let lua = lua();
        let t = lua.create_table().unwrap();
        t.raw_set("r", 255).unwrap();
        t.raw_set("g", "7").unwrap();
        let a = Args::new(mlua::MultiValue::from_vec(vec![Value::Table(t.clone())]));
        let c = colour_arg(&a, 0);
        // 0-255 components are normalised; an omitted alpha stays opaque
        assert_eq!((c.r, c.g, c.b, c.a), (1.0, 7.0 / 255.0, 0.0, 1.0));
        let a = Args::new(mlua::MultiValue::from_vec(vec![Value::Integer(255), Value::Integer(109), Value::Integer(37)]));
        assert_eq!(colour_arg(&a, 0).to_rgba8(), [255, 109, 37, 255], "SetTextColor(255, 109, 37)");
        let a = Args::new(mlua::MultiValue::from_vec(vec![Value::Integer(0), Value::Integer(0), Value::Integer(0), Value::Integer(128)]));
        assert_eq!(colour_arg(&a, 0).to_rgba8(), [0, 0, 0, 128]);
        let a = Args::new(mlua::MultiValue::from_vec(vec![Value::Number(1.0), Value::Number(0.5), Value::Number(0.25), Value::Number(1.0)]));
        assert_eq!(colour_arg(&a, 0).to_rgba8(), [255, 128, 64, 255], "0..1 floats are taken literally");
        assert_eq!(table_num(&t, "r"), 255.0);
        assert_eq!(table_str(&t, "g"), "7");
        assert_eq!(table_num(&t, "zz"), 0.0);
        assert_eq!(table_str(&t, "zz"), "");
        assert_eq!(def_table_of_class("ItemDef"), Some("itemdef"));
        assert_eq!(def_table_of_class("MonsterDef"), Some("monsterdef"));
        assert_eq!(def_table_of_class("BlockDef"), Some("blockdef"));
        assert_eq!(def_table_of_class("FurnaceDef"), Some("furnacedef"));
        assert_eq!(def_table_of_class("FileToLoad"), Some("filetoload"));
        assert_eq!(def_table_of_class("AntiCrack"), Some("anticrack"));
        assert_eq!(def_table_of_class("ModModelDef"), Some("modmodel"));
        assert!(def_table_of_class("World").is_none());
        assert!(def_table_of_class("Item").is_none());
        assert!(def_table_of_class("InteractFuncDef").is_none());
        assert_eq!(def_column("Name"), "Name");
    }
}
