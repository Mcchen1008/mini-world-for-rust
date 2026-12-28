//! Networking: `ClientCSMgr` (control server / room server access),
//! `ClientCSOWorld` (open-world upload / download), `LuaWebSocket` and
//! `HttpDownloadMgr`.
//!
//! The original linked RakNet (UDP), protobuf/flatbuffers message types and
//! TCP web sockets. HTTP downloads and web sockets run on the transport of
//! [`crate::ogre::net`] (blocking workers, events pumped by
//! `Engine::poll_network`); the control-server session itself (`onLogin`,
//! rooms, `requestEnterGame`) still has no server to talk to — its RakNet
//! framing and encryption are not ported — so those managers keep their state
//! machines and report failure the way the original reported a dead server.

use crate::game::event::EventValue;
use crate::ogre::math::IVec3;

/// `LuaWebSocket:getState()` values.
pub const WS_CLOSED: i32 = 0;
pub const WS_CONNECTING: i32 = 1;
pub const WS_OPEN: i32 = 2;
pub const WS_CLOSING: i32 = 3;
pub const WS_FAILED: i32 = 4;

/// A web socket endpoint as seen by scripts.
#[derive(Clone, Debug)]
pub struct LuaWebSocket {
    pub url: String,
    /// Engine object handle handed to the Lua callbacks (`0` = not published).
    pub handle: u64,
    pub state: i32,
    /// Names of the global functions registered with `setLuaCallback` /
    /// `setLuaStateCallback` (empty = none).
    pub callback: String,
    pub state_callback: String,
    pub sent: Vec<String>,
    pub received: Vec<String>,
    pub last_error: String,
}

impl LuaWebSocket {
    pub fn new(url: &str) -> LuaWebSocket {
        LuaWebSocket { url: url.to_string(), handle: 0, state: WS_CLOSED, callback: String::new(), state_callback: String::new(), sent: Vec::new(), received: Vec::new(), last_error: String::new() }
    }
    /// `open` — the engine starts the worker (`Engine::ws_open`); the state
    /// moves to `WS_OPEN` / `WS_FAILED` when it reports back.
    pub fn open(&mut self) -> bool {
        self.state = WS_CONNECTING;
        self.last_error.clear();
        true
    }
    pub fn send(&mut self, text: &str) -> bool {
        if self.state != WS_OPEN {
            return false;
        }
        self.sent.push(text.to_string());
        true
    }
    pub fn close(&mut self) {
        self.state = WS_CLOSED;
    }
}

/// One HTTP transfer (`HttpDownloadMgr`).
#[derive(Clone, Debug)]
pub struct Transfer {
    pub id: i32,
    pub url: String,
    pub file: String,
    pub received: u64,
    pub total: u64,
    pub done: bool,
    pub failed: bool,
    pub content: Vec<u8>,
}

impl Transfer {
    /// Percent of the body received; `100` when complete, `-1` when the
    /// transfer failed (the scripts only treat `100` as "complete").
    pub fn progress(&self) -> i32 {
        if self.failed {
            return -1;
        }
        if self.total == 0 {
            return if self.done { 100 } else { 0 };
        }
        ((self.received as f64 / self.total as f64) * 100.0).round() as i32
    }
}

/// `ClientCSMgr` — login / room / world-signature requests.
#[derive(Clone, Debug)]
pub struct ClientCsmgr {
    pub device_id: String,
    pub client_type: i32,
    pub open_string: String,
    pub password: String,
    pub latitude: f64,
    pub longitude: f64,
    pub servers: Vec<(String, String)>,
    pub resolved: std::collections::HashMap<String, String>,
    pub logged_in: bool,
    pub world_record: bool,
    pub world_record_camera: bool,
    pub account_create_time: i64,
    pub ws: Vec<LuaWebSocket>,
}

impl Default for ClientCsmgr {
    fn default() -> Self {
        ClientCsmgr {
            device_id: String::new(),
            client_type: 1,
            open_string: String::new(),
            password: String::new(),
            latitude: 0.0,
            longitude: 0.0,
            // the scripts concatenate `getHttpServer() .. "miniw/..."` without a
            // slash of their own, so the default keeps a trailing one
            servers: vec![("http".into(), "http://127.0.0.1/".into()), ("map".into(), "http://127.0.0.1/".into()), ("friend".into(), "http://127.0.0.1/".into()), ("mail".into(), "http://127.0.0.1/".into())],
            resolved: std::collections::HashMap::new(),
            logged_in: false,
            world_record: false,
            world_record_camera: false,
            account_create_time: 0,
            ws: Vec::new(),
        }
    }
}

impl ClientCsmgr {
    pub fn new() -> ClientCsmgr {
        ClientCsmgr::default()
    }
    pub fn http_server(&self, which: &str) -> String {
        self.servers.iter().find(|(k, _)| k == which).map(|(_, v)| v.clone()).unwrap_or_default()
    }
    pub fn set_map_server(&mut self, url: &str) {
        self.set_server("map", url);
    }
    pub fn set_server(&mut self, which: &str, url: &str) {
        match self.servers.iter_mut().find(|(k, _)| k == which) {
            Some(s) => s.1 = url.to_string(),
            None => self.servers.push((which.to_string(), url.to_string())),
        }
    }
    /// `onLogin` — no transport, so login never succeeds.
    pub fn on_login(&mut self) -> bool {
        self.logged_in = false;
        false
    }
    pub fn blockcmd(&self, cmd: &str) -> String {
        format!("blockcmd {}", cmd)
    }
    /// Open sockets never happen; kept so scripts get an object back.
    pub fn open_websocket(&mut self, url: &str) -> usize {
        self.ws.push(LuaWebSocket::new(url));
        self.ws.len() - 1
    }
    pub fn close_websockets(&mut self) {
        for s in &mut self.ws {
            s.state = WS_CLOSED;
        }
    }
    pub fn websocket(&mut self, idx: i32) -> Option<&mut LuaWebSocket> {
        usize::try_from(idx).ok().and_then(|i| self.ws.get_mut(i))
    }
}

/// Upload / download actions of `ClientCSOWorld` (`UDWA_*`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum OwAction {
    None,
    Upload,
    UploadThumb,
    PostUpload,
    PreDownload,
    Download,
    Pause,
}

/// Open-world transfer state.
#[derive(Clone, Debug)]
pub struct OwTransfer {
    pub action: OwAction,
    pub world_id: i64,
    pub received: u64,
    pub total: u64,
    pub progress: i32,
    pub error: i32,
    pub server: String,
}

impl Default for OwTransfer {
    fn default() -> Self {
        OwTransfer { action: OwAction::None, world_id: 0, received: 0, total: 0, progress: 0, error: 0, server: String::new() }
    }
}

impl OwTransfer {
    pub fn busy(&self) -> bool {
        !matches!(self.action, OwAction::None)
    }
    pub fn button_state(&self) -> i32 {
        match self.action {
            OwAction::None => 4, // DOWNBTN_ENTERWORLD
            OwAction::Upload | OwAction::UploadThumb | OwAction::PostUpload => 1,
            OwAction::Download => 2, // DOWNBTN_CONTINUE_DOWNLOAD
            OwAction::Pause | OwAction::PreDownload => 3,
        }
    }
}

/// `ClientCSOWorld`.
#[derive(Clone, Debug, Default)]
pub struct ClientOwWorld {
    pub transfer: OwTransfer,
    pub map_server: String,
    pub download_servers: Vec<String>,
    pub s2: String,
    pub backups: Vec<(String, i64, u64)>,
    pub gm_commands: bool,
    pub failed_once: bool,
}

impl ClientOwWorld {
    pub fn new() -> ClientOwWorld {
        ClientOwWorld::default()
    }
    /// Every request without a transport ends in `downloadFail`-style failure.
    pub fn req_download(&mut self, world_id: i64) -> bool {
        self.fail_with(OwAction::Download, world_id)
    }
    pub fn req_upload(&mut self, world_id: i64) -> bool {
        self.fail_with(OwAction::Upload, world_id)
    }
    fn fail_with(&mut self, action: OwAction, world_id: i64) -> bool {
        self.transfer = OwTransfer { action, world_id, error: -11, ..Default::default() };
        self.failed_once = true;
        false
    }
    pub fn is_downloading(&self) -> bool {
        matches!(self.transfer.action, OwAction::Download | OwAction::PreDownload)
    }
    pub fn pause(&mut self) {
        if self.is_downloading() {
            self.transfer.action = OwAction::Pause;
        }
    }
    pub fn cleanup(&mut self) {
        self.transfer = OwTransfer::default();
    }
    pub fn download_server_num(&self) -> i32 {
        self.download_servers.len() as i32
    }
    pub fn backup_num(&self) -> i32 {
        self.backups.len() as i32
    }
    pub fn backup_info(&self, i: i32) -> Option<EventValue> {
        self.backups.get(usize::try_from(i).ok()?).map(|(n, t, s)| EventValue::Str(format!("{},{},{}", n, t, s)))
    }
    pub fn delete_all_backups(&mut self) -> bool {
        self.backups.clear();
        true
    }
}

/// `HttpDownloadMgr` — queue of HTTP transfers, all failing offline.
#[derive(Clone, Debug, Default)]
pub struct HttpMgr {
    pub transfers: Vec<Transfer>,
    pub next_id: i32,
    pub posts: Vec<String>,
    pub content: String,
    pub file_name: String,
}

impl HttpMgr {
    pub fn new() -> HttpMgr {
        HttpMgr { transfers: Vec::new(), next_id: 1, posts: Vec::new(), content: String::new(), file_name: String::new() }
    }
    pub fn download(&mut self, url: &str, file: &str) -> i32 {
        let id = self.next_id;
        self.next_id += 1;
        self.transfers.push(Transfer { id, url: url.to_string(), file: file.to_string(), received: 0, total: 0, done: false, failed: true, content: Vec::new() });
        self.file_name = file.to_string();
        id
    }
    pub fn progress_of(&self, id: i32) -> i32 {
        self.transfers.iter().find(|t| t.id == id).map(Transfer::progress).unwrap_or(-1)
    }
    pub fn content_size(&self, id: i32) -> i64 {
        self.transfers.iter().find(|t| t.id == id).map(|t| t.total as i64).unwrap_or(-1)
    }
    pub fn content_str(&self, id: i32) -> String {
        self.transfers.iter().find(|t| t.id == id).map(|t| String::from_utf8_lossy(&t.content).into_owned()).unwrap_or_default()
    }
    pub fn post(&mut self, url: &str) -> String {
        self.posts.push(url.to_string());
        String::new()
    }
    pub fn clear(&mut self) {
        self.transfers.retain(|t| !t.done && !t.failed);
    }
}

/// Marker for map data used by `WorldManager:getMaterialInfoByBP`.
#[derive(Clone, Debug, Default)]
pub struct Blueprint {
    pub name: String,
    pub blocks: Vec<(IVec3, i32)>,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn websocket_states() {
        let mut ws = LuaWebSocket::new("ws://x");
        assert_eq!(ws.state, WS_CLOSED);
        assert!(ws.open());
        assert_eq!(ws.state, WS_CONNECTING);
        assert!(!ws.send("hi") && ws.sent.is_empty());
        ws.state = WS_OPEN;
        assert!(ws.send("hi") && ws.sent[0] == "hi");
        ws.close();
        assert_eq!(ws.state, WS_CLOSED);
    }

    #[test]
    fn csmgr_servers() {
        let mut c = ClientCsmgr::new();
        assert!(!c.http_server("map").is_empty());
        c.set_map_server("http://m");
        assert_eq!(c.http_server("map"), "http://m");
        c.set_server("extra", "http://e");
        assert_eq!(c.http_server("extra"), "http://e");
        assert!(!c.on_login());
        let i = c.open_websocket("ws://y") as i32;
        assert!(c.websocket(i).is_some());
        c.close_websockets();
        assert_eq!(c.websocket(0).unwrap().state, WS_CLOSED);
        assert!(c.websocket(9).is_none());
        assert_eq!(c.blockcmd("fly"), "blockcmd fly");
    }

    #[test]
    fn ow_world_transfer_states() {
        let mut w = ClientOwWorld::new();
        assert_eq!(w.transfer.button_state(), 4);
        assert!(!w.req_download(77));
        assert_eq!(w.transfer.world_id, 77);
        assert_eq!(w.transfer.error, -11);
        assert!(w.is_downloading());
        assert_eq!(w.transfer.button_state(), 2);
        w.pause();
        assert_eq!(w.transfer.action, OwAction::Pause);
        w.cleanup();
        assert!(!w.is_downloading() && !w.transfer.busy());
        assert!(!w.req_upload(5));
        assert!(w.failed_once);
        w.backups.push(("b1".into(), 100, 200));
        assert_eq!(w.backup_num(), 1);
        assert_eq!(w.backup_info(0).unwrap().as_str(), "b1,100,200");
        assert!(w.delete_all_backups() && w.backup_info(0).is_none());
        assert_eq!(w.download_server_num(), 0);
    }

    #[test]
    fn http_queue() {
        let mut h = HttpMgr::new();
        let a = h.download("http://a", "a.png");
        let b = h.download("http://b", "b.png");
        assert_eq!((a, b), (1, 2));
        // the bare manager has no transport: its transfers are failed from the start
        assert_eq!(h.progress_of(a), -1);
        assert_eq!(h.progress_of(9), -1);
        assert_eq!(h.content_size(a), 0);
        assert_eq!(h.content_str(b), "");
        assert_eq!(h.file_name, "b.png");
        assert!(h.transfers.iter().all(|t| t.failed));
        h.post("http://p");
        assert_eq!(h.posts.len(), 1);
        h.clear();
        assert!(h.transfers.is_empty());
        let mut t = Transfer { id: 1, url: String::new(), file: String::new(), received: 50, total: 200, done: false, failed: false, content: Vec::new() };
        assert_eq!(t.progress(), 25);
        t.total = 0;
        assert_eq!(t.progress(), 0);
        t.done = true;
        assert_eq!(t.progress(), 100);
        let bp = Blueprint::default();
        assert!(bp.blocks.is_empty());
    }
}
