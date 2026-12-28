//! `GameEvent` / `GameEventBody` / `GE_*` ids and `GameEventQue`.
//!
//! Event ids and names come from the `GE_*` / `GIE_*` / `TP_*` constants of
//! the original binding (see [`crate::lua_bindings::catalog::client::ROOT`]).
//! A `GameEventQue::postXxx(...)` call becomes a `GameEvent` whose body
//! holds a table per `GE*` class: `postLoadProgress(p)` produces
//! `ev.body.loadprogress.progress == p`, exactly what the UI scripts read.

use std::collections::VecDeque;

use crate::lua_bindings::catalog::{client, BindingModule, MemberKind};

/// A value carried by an event (numbers, strings, lists and sub-tables).
#[derive(Clone, Debug, PartialEq)]
pub enum EventValue {
    Int(i64),
    Num(f64),
    Str(String),
    Bool(bool),
    /// `(x, y, z)` block position.
    Pos(i32, i32, i32),
    List(Vec<EventValue>),
    Table(Vec<(String, EventValue)>),
    /// An engine object handle (pushed back to Lua as userdata).
    Handle(u64),
}

impl EventValue {
    pub fn as_i64(&self) -> i64 {
        match self {
            EventValue::Int(i) => *i,
            EventValue::Num(n) => *n as i64,
            EventValue::Str(s) => s.parse().unwrap_or(0),
            EventValue::Bool(b) => *b as i64,
            _ => 0,
        }
    }
    pub fn as_f64(&self) -> f64 {
        match self {
            EventValue::Int(i) => *i as f64,
            EventValue::Num(n) => *n,
            EventValue::Str(s) => s.parse().unwrap_or(0.0),
            EventValue::Bool(b) => *b as i64 as f64,
            _ => 0.0,
        }
    }
    pub fn as_str(&self) -> String {
        match self {
            EventValue::Int(i) => i.to_string(),
            EventValue::Num(n) => crate::util::number_to_string(*n),
            EventValue::Str(s) => s.clone(),
            EventValue::Bool(b) => b.to_string(),
            EventValue::Pos(x, y, z) => format!("{},{},{}", x, y, z),
            EventValue::List(_) | EventValue::Table(_) => "table".to_string(),
            EventValue::Handle(_) => "userdata".to_string(),
        }
    }
    pub fn is_truthy(&self) -> bool {
        match self {
            EventValue::Bool(b) => *b,
            EventValue::Int(i) => *i != 0,
            EventValue::Num(n) => *n != 0.0,
            EventValue::Handle(_) => true,
            _ => true,
        }
    }
    /// Look up `a.b.c` through nested tables.
    pub fn path(&self, keys: &[&str]) -> Option<&EventValue> {
        let mut cur = self;
        for k in keys {
            match cur {
                EventValue::Table(t) => cur = &t.iter().find(|(n, _)| n == k)?.1,
                _ => return None,
            }
        }
        Some(cur)
    }
}

/// One queued game event.
#[derive(Clone, Debug)]
pub struct GameEvent {
    pub id: i32,
    /// Lua name of the id (`GE_LOAD_PROGRESS`), empty for unnamed events.
    pub name: String,
    /// `GameEvent.getype`
    pub kind: String,
    /// Top-level body fields: `("loadprogress", Table([("progress", 40)]))`.
    pub body: Vec<(String, EventValue)>,
    /// Seconds since engine start when the event was posted.
    pub time: f64,
}

impl GameEvent {
    pub fn new(id: i32, body: Vec<(String, EventValue)>) -> GameEvent {
        let name = event_name(id).unwrap_or_default().to_string();
        GameEvent { id, name: name.clone(), kind: name, body, time: 0.0 }
    }
    pub fn get(&self, keys: &[&str]) -> Option<&EventValue> {
        let mut cur: Option<&EventValue> = None;
        for (i, k) in keys.iter().enumerate() {
            let table = if i == 0 { &self.body } else { match cur { Some(EventValue::Table(t)) => t, _ => return None } };
            cur = table.iter().find(|(n, _)| n == k).map(|(_, v)| v);
            cur?;
        }
        cur
    }
    pub fn field(&self, name: &str) -> Option<&EventValue> {
        self.body.iter().find(|(n, _)| n == name).map(|(_, v)| v)
    }
}

/// All `tolua_constant`s of the client root.
fn root_consts() -> &'static [(&'static str, f64)] {
    client::ROOT.consts
}

/// Is the constant an event id (`GE_*`, `GIE_*`, `TP_*`)?
fn is_event_const(name: &str) -> bool {
    (name.starts_with("GE_") || name.starts_with("GIE_") || name.starts_with("TP_") || name.starts_with("GIE"))
        && !name.starts_with("GE_HTTP")
        || matches!(name, "GE_HTTP_DOWNLOAD_PROGRESS" | "GE_HTTP_DOWNLOADFILE_PROGRESS" | "GE_HTTP_UPLOADFILE_PROGRESS")
}

/// Id of an event constant name (`"GE_LOAD_PROGRESS"` → 19).
pub fn event_id(name: &str) -> Option<i32> {
    root_consts().iter().find(|(n, _)| *n == name).map(|(_, v)| *v as i32)
}

/// Constant name of an event id (19 → `"GE_LOAD_PROGRESS"`).
pub fn event_name(id: i32) -> Option<&'static str> {
    root_consts()
        .iter()
        .find(|(n, v)| is_event_const(n) && *v as i32 == id)
        .map(|(n, _)| *n)
}

/// All event ids with names, sorted.
pub fn all_events() -> Vec<(i32, &'static str)> {
    let mut v: Vec<(i32, &'static str)> = root_consts().iter().filter(|(n, _)| is_event_const(n)).map(|(n, v)| (*v as i32, *n)).collect();
    v.sort();
    v
}

/// `GE_LOAD_PROGRESS` → `GELoadProgress` (the tolua class of the body).
pub fn class_of_const(name: &str) -> String {
    let rest = name.trim_start_matches("GIE_").trim_start_matches("GE_").trim_start_matches("TP_");
    let mut out = String::from("GE");
    for part in rest.split('_').filter(|p| !p.is_empty()) {
        let mut chars = part.chars();
        if let Some(f) = chars.next() {
            out.push(f.to_ascii_uppercase());
        }
        for c in chars {
            out.push(c.to_ascii_lowercase());
        }
    }
    out
}

/// `postXxx` suffix → body field: `"LoadProgress"` → `"loadprogress"`.
/// Returns the exact field name of `GameEventBody` when there is one.
pub fn body_field_of_post(suffix: &str) -> String {
    let full = format!("GE{}", suffix).to_ascii_lowercase();
    let stem = full.strip_prefix("ge").unwrap_or(&full).to_string();
    if let Some(m) = client::MODULES.iter().find(|m| m.path == "GameEventBody") {
        let members: Vec<(&str, MemberKind)> = m.members().collect();
        let lower = |v: &str| v.to_ascii_lowercase();
        if let Some((v, _)) = members.iter().find(|(v, _)| lower(v) == stem || lower(v) == full) {
            return v.to_string();
        }
        // prefix match: "BackpackChange" → "backpack"
        if let Some((v, _)) = members.iter().find(|(v, _)| lower(v).starts_with(&stem) || stem.starts_with(lower(v).as_str())) {
            return v.to_string();
        }
    }
    // no body field: the event carries an object of class `GE<Suffix>`
    if client::MODULES.iter().any(|m| m.path.to_ascii_lowercase() == full) {
        return full;
    }
    stem
}

/// Event id posted by `GameEventQue::post<Suffix>`.
pub fn event_of_post(suffix: &str) -> Option<(i32, &'static str)> {
    let snake = camel_to_snake(suffix);
    let cands = [format!("GE_{}", snake), format!("GIE_{}", snake), format!("GIE_{}", snake.trim_start_matches("GE_")), format!("TP_{}", snake)];
    for c in &cands {
        if let Some(id) = event_id(c) {
            return Some((id, event_name(id)?));
        }
    }
    if let Some((id, name)) = POST_ALIASES.iter().find(|(s, _)| *s == suffix).and_then(|(_, n)| event_id(n).map(|id| (id, *n))) {
        return Some((id, name));
    }
    // same letters in another word order: "GE_HIDE_UI" for "UIHide"
    let mut letters: Vec<char> = snake.chars().filter(|c| *c != '_').collect();
    letters.sort_unstable();
    root_consts()
        .iter()
        .filter(|(n, _)| is_event_const(n))
        .find(|(n, _)| {
            let mut l: Vec<char> = n.chars().skip(3).filter(|c| *c != '_').collect();
            l.sort_unstable();
            l == letters
        })
        .and_then(|(n, v)| Some((*v as i32, *n)))
}

/// `GameEventQue::postXxx` names whose constant is not the mechanical
/// `GE_<SNAKE>` form.
pub const POST_ALIASES: &[(&str, &str)] = &[
    ("HTTPFileDownloadProgress", "GE_HTTP_DOWNLOADFILE_PROGRESS"),
    ("HTTPFileUploadProgress", "GE_HTTP_UPLOADFILE_PROGRESS"),
    ("HttpDownloadProgress", "GE_HTTP_DOWNLOAD_PROGRESS"),
    ("OWWatchResult", "GIE_OWWATCH_RESULT"),
    ("RSConnect", "GIE_RSCONNECT_RESULT"),
    ("SetAccount", "GIE_SETACCOUNT_RESULT"),
    ("WorldDownComplete", "GIE_WORLD_DOWNLOAD_COMPLETE"),
    ("ScreenImageCapturer", "TP_SCREEN_IMAGE_CAPTURER"),
    ("BuddyFind", "GIE_BUDDY_FIND"),
    ("ClosePlotDialogue", "GIE_CLOSE_DIALOGUE"),
    ("OpenPlotDialogue", "GIE_OPEN_DIALOGUE"),
    ("OpenMeasureDistance", "GIE_OPEN_MEASURE_DISTANCE"),
    ("WorldOpenPush", "GIE_WORLD_OPENPUSH"),
    ("MiniCoinChange", "GIE_MINICOIN_CHANGE"),
    ("WorldListChange", "GE_WORLDLIST_CHANGE"),
    ("WorldChange", "GE_WORLD_CHANGE"),
];

/// `"LoadProgress"` → `"LOAD_PROGRESS"`.
pub fn camel_to_snake(s: &str) -> String {
    let mut out = String::new();
    for (i, c) in s.chars().enumerate() {
        if c.is_ascii_uppercase() {
            let prev_lower = i > 0 && s.as_bytes()[i - 1].is_ascii_lowercase();
            let next_lower = s.as_bytes().get(i + 1).map(|b| b.is_ascii_lowercase()).unwrap_or(false);
            if i > 0 && (prev_lower || (next_lower && !s.as_bytes()[i - 1].is_ascii_uppercase())) {
                out.push('_');
            }
            out.push(c);
        } else {
            out.push(c.to_ascii_uppercase());
        }
    }
    out
}

/// The catalog module of a body class (`"GELoadProgress"`).
pub fn class_module(class: &str) -> Option<&'static BindingModule> {
    client::MODULES.iter().find(|m| m.path == class).map(|m| &**m)
}

/// Variable names (in registration order) of a `GE*` body class.
pub fn class_vars(class: &str) -> Vec<&'static str> {
    class_module(class).map(|m| m.members().filter(|(_, k)| *k == MemberKind::Var).map(|(n, _)| n).collect()).unwrap_or_default()
}

/// `GameEventQue` — the FIFO between engine code, Lua `__event__` listeners
/// and UI frames that registered for an event name.
#[derive(Clone, Debug)]
pub struct GameEventQue {
    pub queue: VecDeque<GameEvent>,
    /// Event handed out by `getCurEvent()`.
    pub cur: Option<GameEvent>,
    /// Recent (time, id, name) for the debugger UI.
    pub log: VecDeque<(f64, i32, String)>,
    pub log_cap: usize,
    pub posted: u64,
    /// The last events posted, so that each can be made current again
    /// while it is delivered (UI handlers of one event and the Lua
    /// `__event__` hook of the next must not see each other's body).
    history: VecDeque<GameEvent>,
}

impl Default for GameEventQue {
    fn default() -> Self {
        GameEventQue { queue: VecDeque::new(), cur: None, log: VecDeque::new(), log_cap: 256, posted: 0, history: VecDeque::new() }
    }
}

impl GameEventQue {
    pub fn new() -> GameEventQue {
        GameEventQue::default()
    }
    /// Queue an event and make it the "current" event.
    pub fn post(&mut self, id: i32, body: Vec<(String, EventValue)>, now: f64) -> GameEvent {
        self.posted += 1;
        let mut ev = GameEvent::new(id, body);
        ev.time = now;
        self.log.push_back((now, ev.id, ev.name.clone()));
        while self.log.len() > self.log_cap {
            self.log.pop_front();
        }
        self.cur = Some(ev.clone());
        self.queue.push_back(ev.clone());
        self.history.push_back(ev.clone());
        while self.history.len() > 64 {
            self.history.pop_front();
        }
        ev
    }
    /// Make the event with this id the one `getCurEvent()` returns.
    pub fn set_cur_by_id(&mut self, id: i32) -> bool {
        if let Some(ev) = self.history.iter().rev().find(|e| e.id == id) {
            self.cur = Some(ev.clone());
            true
        } else {
            false
        }
    }
    /// Queue an event by constant name (`"GE_INFO_TIPS"`).
    pub fn post_named(&mut self, name: &str, body: Vec<(String, EventValue)>, now: f64) -> Option<GameEvent> {
        let id = event_id(name)?;
        Some(self.post(id, body, now))
    }
    pub fn get_cur_event(&self) -> Option<&GameEvent> {
        self.cur.as_ref()
    }
    pub fn take_cur_event(&mut self) -> Option<GameEvent> {
        self.cur.take()
    }
    /// Next event to dispatch.
    pub fn pop(&mut self) -> Option<GameEvent> {
        self.queue.pop_front()
    }
    /// Take every queued event (the host dispatches them to UI and Lua).
    pub fn drain_all(&mut self) -> Vec<GameEvent> {
        self.queue.drain(..).collect()
    }
    pub fn pending(&self) -> usize {
        self.queue.len()
    }
    pub fn clear(&mut self) {
        self.queue.clear();
        self.cur = None;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ids_and_names() {
        assert_eq!(event_id("GE_LOAD_PROGRESS"), Some(19));
        assert_eq!(event_id("GE_ENTER_GAME"), Some(17));
        assert_eq!(event_id("GE_BACKPACK_CHANGE"), Some(1));
        assert_eq!(event_id("GIE_INFO_TIPS"), Some(41));
        assert_eq!(event_name(19), Some("GE_LOAD_PROGRESS"));
        assert_eq!(event_name(32), Some("GE_HIDE_UI"));
        assert_eq!(event_id("NOPE"), None);
        let all = all_events();
        assert!(all.len() >= 90, "{} events", all.len());
        assert!(all.windows(2).all(|w| w[0].0 < w[1].0), "ids unique and sorted");
        assert!(all.iter().any(|(_, n)| *n == "TP_SCREEN_IMAGE_CAPTURER"));
    }

    #[test]
    fn naming_conversions() {
        assert_eq!(class_of_const("GE_LOAD_PROGRESS"), "GELoadProgress");
        assert_eq!(class_of_const("GIE_INFO_TIPS"), "GEInfoTips");
        assert_eq!(camel_to_snake("LoadProgress"), "LOAD_PROGRESS");
        assert_eq!(camel_to_snake("InfoTips"), "INFO_TIPS");
        assert_eq!(camel_to_snake("PlayerAttrChange"), "PLAYER_ATTR_CHANGE");
        assert_eq!(camel_to_snake("WorldListChange"), "WORLD_LIST_CHANGE");
        assert_eq!(camel_to_snake("HTTPFileDownloadProgress"), "HTTPFILE_DOWNLOAD_PROGRESS");
        assert_eq!(event_of_post("LoadProgress"), Some((19, "GE_LOAD_PROGRESS")));
        assert_eq!(event_of_post("InfoTips"), Some((41, "GIE_INFO_TIPS")));
        assert_eq!(event_of_post("PlayerAttrChange"), Some((4, "GE_PLAYERATTR_CHANGE")));
        assert_eq!(event_of_post("UIHide"), Some((32, "GE_HIDE_UI")));
        assert_eq!(event_of_post("BackpackChange"), Some((1, "GE_BACKPACK_CHANGE")));
        assert_eq!(event_of_post("EnterGame"), Some((17, "GE_ENTER_GAME")));
        assert_eq!(event_of_post("NetChange"), Some((37, "GIE_NET_CHANGE")));
        assert_eq!(event_of_post("HTTPFileDownloadProgress"), Some((77, "GE_HTTP_DOWNLOADFILE_PROGRESS")));
        assert_eq!(event_of_post("MiniCoinChange"), Some((56, "GIE_MINICOIN_CHANGE")));
        assert_eq!(event_of_post("LoadComplete"), Some((20, "GE_LOAD_COMPLETE")));
        assert!(event_of_post("SimpleEvent").is_none());
        assert_eq!(body_field_of_post("LoadProgress"), "loadprogress");
        assert_eq!(body_field_of_post("UIHide"), "uiHide");
        assert_eq!(body_field_of_post("BackpackChange"), "backpack");
    }

    #[test]
    fn body_fields_match_classes() {
        let body = client::MODULES.iter().find(|m| m.path == "GameEventBody").unwrap();
        let fields: Vec<&str> = body.vars.to_vec();
        assert!(fields.len() >= 55, "{}", fields.len());
        assert!(fields.contains(&"loadprogress") && fields.contains(&"backpack") && fields.contains(&"entergame"));
        // most body fields are objects of a `GE*` class; plain fields (ints …) have none
        let mut with_class = 0;
        let mut with_vars = 0;
        for f in &fields {
            let class = format!("GE{}", f[..1].to_ascii_uppercase() + &f[1..]);
            let cls = client::MODULES.iter().find(|m| m.path.to_ascii_lowercase() == class.to_ascii_lowercase()).map(|m| m.path).unwrap_or("");
            if !cls.is_empty() {
                with_class += 1;
                if !class_vars(cls).is_empty() {
                    with_vars += 1;
                }
            }
        }
        assert!(with_class >= 30 && with_vars >= 30, "{} body fields with a class, {} of them classes with vars", with_class, with_vars);
        assert_eq!(class_vars("GELoadProgress"), ["content", "progress"]);
    }

    #[test]
    fn queue_and_paths() {
        let mut q = GameEventQue::new();
        assert!(q.pending() == 0 && q.get_cur_event().is_none());
        let ev = q.post(19, vec![("loadprogress".into(), EventValue::Table(vec![("progress".into(), EventValue::Int(40))]))], 1.5);
        assert_eq!(ev.name, "GE_LOAD_PROGRESS");
        assert_eq!(ev.get(&["loadprogress", "progress"]), Some(&EventValue::Int(40)));
        assert_eq!(q.get_cur_event().unwrap().id, 19);
        assert!(q.pop().is_some() && q.pop().is_none());
        let n = q.post_named("GIE_INFO_TIPS", vec![("infotips".into(), EventValue::Table(vec![("msgid".into(), EventValue::Str("hi".into()))]))], 2.0).unwrap();
        assert_eq!(n.id, 41);
        assert!(n.get(&["infotips", "msgid"]).unwrap().as_str() == "hi");
        assert_eq!(n.get(&["nothing"]), None);
        assert_eq!(q.log.len(), 2);
        assert_eq!(EventValue::Num(7.5).as_i64(), 7);
        assert_eq!(EventValue::Str("12".into()).as_i64(), 12);
        assert!(!EventValue::Int(0).is_truthy());
    }
}
