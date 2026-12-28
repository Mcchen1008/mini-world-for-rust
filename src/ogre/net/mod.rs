//! Network transport.
//!
//! The original client linked RakNet (UDP), a protobuf / flatbuffers message
//! layer, plain HTTP(S) downloads and TCP web sockets. This module is the
//! transport under those: HTTP/1.1, RFC 6455 web sockets and UDP datagrams.
//!
//! Sockets are blocking, so none of them lives on the frame thread: every
//! request / socket gets its own worker thread and the engine talks to them
//! through [`NetService`] with plain messages ([`NetCommand`] in, [`NetEvent`]
//! out, drained once per frame). A dead host therefore costs a worker thread
//! its connect timeout, never a frame.
//!
//! Not in this build: TLS (`https://` / `wss://` fail with a clear error) and
//! the RakNet framing (offline handshake, acknowledgements, reliability,
//! encryption) that the game protocol sends over UDP.

pub mod http;
pub mod protobuf;
pub mod udp;
pub mod websocket;

use std::collections::HashMap;
use std::net::SocketAddr;
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::Mutex;

/// Parsed `scheme://host[:port]/path?query`.
#[derive(Clone, Debug, PartialEq)]
pub struct Url {
    pub scheme: String,
    pub host: String,
    pub port: u16,
    /// Path plus query, always starting with `/`.
    pub target: String,
}

impl Url {
    pub fn parse(text: &str) -> Result<Url, String> {
        let (scheme, rest) = text.split_once("://").ok_or_else(|| format!("no scheme in {text:?}"))?;
        let scheme = scheme.to_ascii_lowercase();
        let (authority, path) = match rest.find('/') {
            Some(i) => (&rest[..i], rest[i..].to_string()),
            None => (rest, "/".to_string()),
        };
        // strip `user:pass@`
        let authority = authority.rsplit('@').next().unwrap_or(authority);
        // `[::1]:80` or `host:port`
        let (host, port) = if let Some(h) = authority.strip_prefix('[') {
            let (h, p) = h.split_once(']').ok_or("bad IPv6 authority")?;
            (h.to_string(), p.strip_prefix(':').and_then(|p| p.parse().ok()))
        } else {
            match authority.rsplit_once(':') {
                Some((h, p)) if p.chars().all(|c| c.is_ascii_digit()) && !p.is_empty() => (h.to_string(), p.parse().ok()),
                _ => (authority.to_string(), None),
            }
        };
        if host.is_empty() {
            return Err("empty host".into());
        }
        let default_port = match scheme.as_str() {
            "http" | "ws" => 80,
            "https" | "wss" => 443,
            _ => return Err(format!("unsupported scheme {scheme:?}")),
        };
        Ok(Url { scheme, host, port: port.unwrap_or(default_port), target: path })
    }

    /// Host header value (brackets around IPv6 literals, port when not default).
    pub fn host_header(&self) -> String {
        let default_port = if matches!(self.scheme.as_str(), "http" | "ws") { 80 } else { 443 };
        let host = if self.host.contains(':') { format!("[{}]", self.host) } else { self.host.clone() };
        if self.port == default_port {
            host
        } else {
            format!("{host}:{}", self.port)
        }
    }

    pub fn is_tls(&self) -> bool {
        matches!(self.scheme.as_str(), "https" | "wss")
    }
}

/// Everything the frame thread asks the workers to do.
#[derive(Clone, Debug)]
pub enum NetCommand {
    /// Start an HTTP request (one worker thread per request).
    Http { id: i32, method: String, url: String, headers: Vec<(String, String)>, body: Vec<u8> },
    /// Open a web socket (a worker thread stays alive until it closes).
    WsOpen { id: i32, url: String },
    WsSend { id: i32, text: String },
    WsClose { id: i32 },
    /// Bind a UDP socket.
    UdpOpen { id: i32, port: u16 },
    UdpSend { id: i32, addr: SocketAddr, data: Vec<u8> },
    UdpClose { id: i32 },
}

/// Everything the workers report back; drained once per frame.
#[derive(Clone, Debug)]
pub enum NetEvent {
    HttpProgress { id: i32, received: u64, total: u64 },
    HttpDone { id: i32, status: u16, reason: String, headers: Vec<(String, String)>, body: Vec<u8> },
    HttpError { id: i32, message: String },
    WsOpen { id: i32 },
    WsMessage { id: i32, text: String, binary: bool },
    WsClosed { id: i32, code: u16 },
    WsError { id: i32, message: String },
    UdpBound { id: i32, local: SocketAddr },
    UdpReceived { id: i32, from: SocketAddr, data: Vec<u8> },
    UdpError { id: i32, message: String },
}

impl NetEvent {
    pub fn id(&self) -> i32 {
        match self {
            NetEvent::HttpProgress { id, .. }
            | NetEvent::HttpDone { id, .. }
            | NetEvent::HttpError { id, .. }
            | NetEvent::WsOpen { id }
            | NetEvent::WsMessage { id, .. }
            | NetEvent::WsClosed { id, .. }
            | NetEvent::WsError { id, .. }
            | NetEvent::UdpBound { id, .. }
            | NetEvent::UdpReceived { id, .. }
            | NetEvent::UdpError { id, .. } => *id,
        }
    }
}

/// Per-socket command channels of the live web sockets / UDP links.
#[derive(Default)]
struct Routes {
    ws: HashMap<i32, Sender<websocket::WsCommand>>,
    udp: HashMap<i32, Sender<udp::UdpCommand>>,
}

/// Handle on the workers: spawns them, drains their events. `Clone`; the
/// channels are shared, so bindings can hold their own copy.
#[derive(Clone)]
pub struct NetService {
    events_tx: Sender<NetEvent>,
    events_rx: std::sync::Arc<Mutex<Receiver<NetEvent>>>,
    routes: std::sync::Arc<Mutex<Routes>>,
    /// Workers spawned so far; finished ones are reaped on the next spawn so
    /// the handles are not lost and finished threads are released.
    workers: std::sync::Arc<Mutex<Vec<std::thread::JoinHandle<()>>>>,
}

impl Default for NetService {
    fn default() -> Self {
        Self::new()
    }
}

impl std::fmt::Debug for NetService {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("NetService").finish_non_exhaustive()
    }
}

impl NetService {
    pub fn new() -> NetService {
        let (events_tx, events_rx) = channel::<NetEvent>();
        NetService { events_tx, events_rx: std::sync::Arc::new(Mutex::new(events_rx)), routes: std::sync::Arc::new(Mutex::new(Routes::default())), workers: std::sync::Arc::new(Mutex::new(Vec::new())) }
    }

    /// Queue an HTTP request (one worker thread per request); progress and
    /// completion arrive as [`NetEvent::HttpProgress`] / [`NetEvent::HttpDone`].
    pub fn request_http(&self, id: i32, method: &str, url: &str, headers: Vec<(String, String)>, body: Vec<u8>) -> bool {
        let tx = self.events_tx.clone();
        let (method, url) = (method.to_string(), url.to_string());
        self.spawn(move || http::perform(id, &method, &url, &headers, &body, &tx));
        true
    }

    /// Open a web socket; its worker lives until the socket closes.
    pub fn ws_open(&self, id: i32, url: &str) -> bool {
        let (cmd_tx, cmd_rx) = channel::<websocket::WsCommand>();
        let tx = self.events_tx.clone();
        let url = url.to_string();
        self.spawn(move || websocket::run(id, &url, cmd_rx, &tx));
        self.routes.lock().unwrap_or_else(|p| p.into_inner()).ws.insert(id, cmd_tx);
        true
    }

    pub fn ws_send(&self, id: i32, text: &str) -> bool {
        self.ws_route(id).map(|c| c.send(websocket::WsCommand::Send(text.to_string())).is_ok()).unwrap_or(false)
    }

    /// Close (also forgets the route; the worker reports `WsClosed`).
    pub fn ws_close(&self, id: i32) {
        if let Some(c) = self.routes.lock().unwrap_or_else(|p| p.into_inner()).ws.remove(&id) {
            let _ = c.send(websocket::WsCommand::Close);
        }
    }

    /// Bind a UDP socket on `port` (0 = any); its worker lives until closed.
    pub fn udp_open(&self, id: i32, port: u16) -> bool {
        let (cmd_tx, cmd_rx) = channel::<udp::UdpCommand>();
        let tx = self.events_tx.clone();
        self.spawn(move || udp::run(id, port, cmd_rx, &tx));
        self.routes.lock().unwrap_or_else(|p| p.into_inner()).udp.insert(id, cmd_tx);
        true
    }

    pub fn udp_send(&self, id: i32, addr: SocketAddr, data: &[u8]) -> bool {
        self.udp_route(id).map(|c| c.send(udp::UdpCommand::Send(addr, data.to_vec())).is_ok()).unwrap_or(false)
    }

    pub fn udp_close(&self, id: i32) {
        if let Some(c) = self.routes.lock().unwrap_or_else(|p| p.into_inner()).udp.remove(&id) {
            let _ = c.send(udp::UdpCommand::Close);
        }
    }

    fn ws_route(&self, id: i32) -> Option<Sender<websocket::WsCommand>> {
        self.routes.lock().unwrap_or_else(|p| p.into_inner()).ws.get(&id).cloned()
    }

    fn udp_route(&self, id: i32) -> Option<Sender<udp::UdpCommand>> {
        self.routes.lock().unwrap_or_else(|p| p.into_inner()).udp.get(&id).cloned()
    }

    /// Take every event the workers reported since the last call.
    pub fn drain(&self) -> Vec<NetEvent> {
        self.events_rx.lock().unwrap_or_else(|p| p.into_inner()).try_iter().collect()
    }

    fn spawn(&self, f: impl FnOnce() + Send + 'static) {
        if let Ok(h) = std::thread::Builder::new().name("mw-net".into()).spawn(f) {
            let mut workers = self.workers.lock().unwrap_or_else(|p| p.into_inner());
            workers.retain(|w: &std::thread::JoinHandle<()>| !w.is_finished());
            workers.push(h);
        }
    }
}
