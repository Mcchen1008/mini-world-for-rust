//! RFC 6455 web socket client — one worker thread per socket (see [`super`]).
//!
//! Plain `ws://` only (`wss://` reports an error: no TLS in this build).
//! Client frames are masked with a xorshift keystream; ping is answered with
//! pong, a close frame is echoed and ends the worker.

use std::io::{Read, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::sync::mpsc::{Receiver, Sender, TryRecvError};
use std::time::Duration;

use super::{NetEvent, Url};

const CONNECT_TIMEOUT: Duration = Duration::from_secs(5);
const POLL: Duration = Duration::from_millis(100);
const MAX_FRAME: u64 = 16 * 1024 * 1024;

/// Commands routed to one socket's worker.
pub enum WsCommand {
    Send(String),
    Close,
}

#[derive(Debug, PartialEq)]
struct Frame {
    opcode: u8,
    fin: bool,
    payload: Vec<u8>,
}

const OP_TEXT: u8 = 0x1;
const OP_BINARY: u8 = 0x2;
const OP_CLOSE: u8 = 0x8;
const OP_PING: u8 = 0x9;
const OP_PONG: u8 = 0xA;

/// Build a masked client frame.
fn encode_frame(opcode: u8, payload: &[u8]) -> Vec<u8> {
    let mut out = vec![0x80 | opcode];
    let len = payload.len() as u64;
    if len < 126 {
        out.push(0x80 | len as u8);
    } else if len <= 0xFFFF {
        out.push(0x80 | 126);
        out.extend_from_slice(&(len as u16).to_be_bytes());
    } else {
        out.push(0x80 | 127);
        out.extend_from_slice(&len.to_be_bytes());
    }
    // mask key from a cheap generator seeded by time (only needs to vary)
    let mut seed = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(1).max(1);
    let mask: [u8; 4] = {
        let mut k = [0u8; 4];
        for b in k.iter_mut() {
            seed ^= seed << 13;
            seed ^= seed >> 17;
            seed ^= seed << 5;
            *b = seed as u8;
        }
        k
    };
    out.extend_from_slice(&mask);
    out.extend(payload.iter().enumerate().map(|(i, b)| b ^ mask[i % 4]));
    out
}

/// Accept a short read: `Ok(None)` when nothing arrived within the poll time.
fn read_frame_poll(stream: &mut TcpStream) -> Result<Option<Frame>, String> {
    let mut h = [0u8; 1];
    match stream.read(&mut h) {
        Ok(0) => Err("connection closed".into()),
        Ok(_) => {
            // we consumed the first header byte: peek the rest via a tiny
            // buffered wrapper
            let mut rest = Vec::new();
            rest.push(h[0]);
            read_frame_rest(stream, rest)
        }
        Err(e) if matches!(e.kind(), std::io::ErrorKind::WouldBlock | std::io::ErrorKind::TimedOut) => Ok(None),
        Err(e) if e.kind() == std::io::ErrorKind::Interrupted => Ok(None),
        Err(e) => Err(format!("frame head: {e}")),
    }
}

/// Continue reading a frame whose first byte is already in `head`.
fn read_frame_rest(stream: &mut TcpStream, mut head: Vec<u8>) -> Result<Option<Frame>, String> {
    let mut b = [0u8; 1];
    loop {
        match stream.read(&mut b) {
            Ok(0) => return Err("connection closed".into()),
            Ok(_) => {
                head.push(b[0]);
                if head.len() >= 2 {
                    return finish_frame(stream, &head);
                }
            }
            Err(e) if matches!(e.kind(), std::io::ErrorKind::WouldBlock | std::io::ErrorKind::TimedOut) => return Ok(None),
            Err(e) if e.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(e) => return Err(format!("frame head: {e}")),
        }
    }
}

fn finish_frame(stream: &mut TcpStream, head: &[u8]) -> Result<Option<Frame>, String> {
    let (fin, opcode) = (head[0] & 0x80 != 0, head[0] & 0x0F);
    let masked = head[1] & 0x80 != 0;
    let seven = head[1] & 0x7F;
    let mut header = Vec::new();
    match seven {
        126 => header.extend_from_slice(&read_exact_or_pending(stream, 2)?),
        127 => header.extend_from_slice(&read_exact_or_pending(stream, 8)?),
        n => header.push(n),
    }
    let len = match seven {
        126 => u16::from_be_bytes([header[0], header[1]]) as u64,
        127 => u64::from_be_bytes(header[..8].try_into().unwrap()),
        n => n as u64,
    };
    if len > MAX_FRAME {
        return Err(format!("frame of {len} bytes exceeds the limit"));
    }
    let mask = if masked {
        let m = read_exact_or_pending(stream, 4)?;
        [m[0], m[1], m[2], m[3]]
    } else {
        [0u8; 4]
    };
    let mut payload = vec![0u8; len as usize];
    let mut got = 0usize;
    while got < payload.len() {
        match stream.read(&mut payload[got..]) {
            Ok(0) => return Err("connection closed inside a frame".into()),
            Ok(n) => got += n,
            Err(e) if matches!(e.kind(), std::io::ErrorKind::WouldBlock | std::io::ErrorKind::TimedOut) => continue,
            Err(e) if e.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(e) => return Err(format!("frame body: {e}")),
        }
    }
    if masked {
        for (i, b) in payload.iter_mut().enumerate() {
            *b ^= mask[i % 4];
        }
    }
    Ok(Some(Frame { opcode, fin, payload }))
}

fn read_exact_or_pending(stream: &mut TcpStream, n: usize) -> Result<[u8; 8], String> {
    let mut out = [0u8; 8];
    let mut got = 0;
    while got < n {
        match stream.read(&mut out[got..n]) {
            Ok(0) => return Err("connection closed inside a frame head".into()),
            Ok(k) => got += k,
            Err(e) if matches!(e.kind(), std::io::ErrorKind::WouldBlock | std::io::ErrorKind::TimedOut) => continue,
            Err(e) if e.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(e) => return Err(format!("frame head: {e}")),
        }
    }
    Ok(out)
}

/// SHA-1 (the handshake accept key needs it; nothing else in the engine does).
fn sha1(data: &[u8]) -> [u8; 20] {
    let mut h: [u32; 5] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0];
    let mut msg = data.to_vec();
    let bit_len = (data.len() as u64) * 8;
    msg.push(0x80);
    while msg.len() % 64 != 56 {
        msg.push(0);
    }
    msg.extend_from_slice(&bit_len.to_be_bytes());
    for block in msg.chunks_exact(64) {
        let mut w = [0u32; 80];
        for (i, chunk) in block.chunks_exact(4).enumerate() {
            w[i] = u32::from_be_bytes(chunk.try_into().unwrap());
        }
        for i in 16..80 {
            w[i] = (w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16]).rotate_left(1);
        }
        let (mut a, mut b, mut c, mut d, mut e) = (h[0], h[1], h[2], h[3], h[4]);
        for (i, wi) in w.iter().enumerate() {
            let (f, k) = match i {
                0..=19 => ((b & c) | (!b & d), 0x5A827999),
                20..=39 => (b ^ c ^ d, 0x6ED9EBA1),
                40..=59 => ((b & c) | (b & d) | (c & d), 0x8F1BBCDC),
                _ => (b ^ c ^ d, 0xCA62C1D6),
            };
            let tmp = a.rotate_left(5).wrapping_add(f).wrapping_add(e).wrapping_add(k).wrapping_add(*wi);
            e = d;
            d = c;
            c = b.rotate_left(30);
            b = a;
            a = tmp;
        }
        h[0] = h[0].wrapping_add(a);
        h[1] = h[1].wrapping_add(b);
        h[2] = h[2].wrapping_add(c);
        h[3] = h[3].wrapping_add(d);
        h[4] = h[4].wrapping_add(e);
    }
    let mut out = [0u8; 20];
    for (i, v) in h.iter().enumerate() {
        out[i * 4..i * 4 + 4].copy_from_slice(&v.to_be_bytes());
    }
    out
}

/// Run one web socket until it closes; commands come in on `cmds`.
pub fn run(id: i32, url_text: &str, cmds: Receiver<WsCommand>, tx: &Sender<NetEvent>) {
    // `session` reports `WsClosed` itself on every normal end; a failure is
    // an error followed by the abnormal-close code
    if let Err(message) = session(id, url_text, &cmds, tx) {
        let _ = tx.send(NetEvent::WsError { id, message });
        let _ = tx.send(NetEvent::WsClosed { id, code: 1006 });
    }
}

fn session(id: i32, url_text: &str, cmds: &Receiver<WsCommand>, tx: &Sender<NetEvent>) -> Result<(), String> {
    let url = Url::parse(url_text)?;
    if url.is_tls() {
        return Err(format!("{url_text}: TLS is not available in this build"));
    }
    let addr = (url.host.as_str(), url.port).to_socket_addrs().map_err(|e| format!("{}: cannot resolve: {e}", url.host))?.next().ok_or("no address")?;
    let mut stream = TcpStream::connect_timeout(&addr, CONNECT_TIMEOUT).map_err(|e| format!("{url_text}: {e}"))?;
    stream.set_nodelay(true).ok();
    stream.set_read_timeout(Some(POLL)).ok();
    stream.set_write_timeout(Some(Duration::from_secs(10))).ok();

    // handshake
    let key_bytes: [u8; 16] = {
        let seed = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_nanos() as u64 ^ (id as u64) << 32).unwrap_or(1);
        let mut s = seed | 1;
        let mut k = [0u8; 16];
        for b in k.iter_mut() {
            s ^= s << 13;
            s ^= s >> 7;
            s ^= s << 17;
            *b = s as u8;
        }
        k
    };
    let key = crate::util::base64::encode(&key_bytes);
    let request = format!(
        "GET {} HTTP/1.1\r\nHost: {}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\nUser-Agent: MiniWorld/0.30.0\r\n\r\n",
        if url.target.is_empty() { "/" } else { &url.target },
        url.host_header()
    );
    stream.write_all(request.as_bytes()).map_err(|e| format!("handshake send: {e}"))?;
    let mut head = Vec::new();
    let mut b = [0u8; 1];
    loop {
        match stream.read(&mut b) {
            Ok(0) => return Err("connection closed during the handshake".into()),
            Ok(_) => {
                head.push(b[0]);
                if head.ends_with(b"\r\n\r\n") {
                    break;
                }
                if head.len() > 64 * 1024 {
                    return Err("handshake response too large".into());
                }
            }
            Err(e) => return Err(format!("handshake: {e}")),
        }
    }
    let head_text = String::from_utf8_lossy(&head);
    let status: u16 = head_text.split_whitespace().nth(1).and_then(|s| s.parse().ok()).ok_or("bad handshake response")?;
    if status != 101 {
        return Err(format!("handshake rejected: HTTP {status}"));
    }
    let expected = crate::util::base64::encode(&sha1(format!("{key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11").as_bytes()));
    let accept = head_text.lines().find_map(|l| l.split_once(':').filter(|(k, _)| k.trim().eq_ignore_ascii_case("sec-websocket-accept")).map(|(_, v)| v.trim().to_string()));
    if accept.as_deref() != Some(expected.as_str()) {
        return Err("handshake: bad Sec-WebSocket-Accept".into());
    }
    let _ = tx.send(NetEvent::WsOpen { id });

    // frames until a close; commands are drained between polls
    let mut closing = false;
    loop {
        match cmds.try_recv() {
            Ok(WsCommand::Send(text)) => {
                let frame = encode_frame(OP_TEXT, text.as_bytes());
                stream.write_all(&frame).map_err(|e| format!("send: {e}"))?;
            }
            Ok(WsCommand::Close) => {
                let frame = encode_frame(OP_CLOSE, &1000u16.to_be_bytes());
                stream.write_all(&frame).map_err(|e| format!("close: {e}"))?;
                closing = true;
                // fall through: keep reading the peer's close
            }
            Err(TryRecvError::Empty) => {}
            Err(TryRecvError::Disconnected) => {}
        }
        let frame = match read_frame_poll(&mut stream)? {
            Some(f) => f,
            None => {
                if closing {
                    let _ = tx.send(NetEvent::WsClosed { id, code: 1000 });
                    return Ok(());
                }
                continue;
            }
        };
        match frame.opcode {
            OP_TEXT => {
                let _ = tx.send(NetEvent::WsMessage { id, text: String::from_utf8_lossy(&frame.payload).into_owned(), binary: false });
            }
            OP_BINARY => {
                let _ = tx.send(NetEvent::WsMessage { id, text: String::from_utf8_lossy(&frame.payload).into_owned(), binary: true });
            }
            OP_PING => {
                let pong = encode_frame(OP_PONG, &frame.payload);
                stream.write_all(&pong).map_err(|e| format!("pong: {e}"))?;
            }
            OP_CLOSE => {
                let code = if frame.payload.len() >= 2 { u16::from_be_bytes([frame.payload[0], frame.payload[1]]) } else { 1005 };
                if !closing {
                    let echo = encode_frame(OP_CLOSE, &code.to_be_bytes());
                    let _ = stream.write_all(&echo);
                }
                let _ = tx.send(NetEvent::WsClosed { id, code });
                return Ok(());
            }
            OP_PONG => {}
            other => return Err(format!("unexpected opcode {other}")),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sha1_matches_reference() {
        let hex = |b: &[u8]| b.iter().map(|x| format!("{x:02x}")).collect::<String>();
        assert_eq!(hex(&sha1(b"abc")), "a9993e364706816aba3e25717850c26c9cd0d89d");
        assert_eq!(hex(&sha1(b"")), "da39a3ee5e6b4b0d3255bfef95601890afd80709");
        assert_eq!(hex(&sha1(&vec![b'a'; 1000])), "291e9a6c66994949b57ba5e650361e98fc36b1ba");
    }

    /// Loopback web socket server: handshakes, echoes text frames as
    /// upper case, answers ping, and closes with the code it receives.
    fn echo_server() -> (u16, std::thread::JoinHandle<()>) {
        let listener = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let port = listener.local_addr().unwrap().port();
        let handle = std::thread::spawn(move || {
            let (mut stream, _) = listener.accept().unwrap();
            let mut head = Vec::new();
            let mut b = [0u8; 1];
            while !head.ends_with(b"\r\n\r\n") {
                stream.read_exact(&mut b).unwrap();
                head.push(b[0]);
            }
            let text = String::from_utf8_lossy(&head);
            let key = text.lines().find_map(|l| l.split_once(':').filter(|(k, _)| k.trim().eq_ignore_ascii_case("sec-websocket-key")).map(|(_, v)| v.trim().to_string())).unwrap();
            let accept = crate::util::base64::encode(&sha1(format!("{key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11").as_bytes()));
            write!(stream, "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: {accept}\r\n\r\n").unwrap();
            stream.flush().unwrap();
            loop {
                // server side: client frames are masked
                let mut h = [0u8; 2];
                if stream.read_exact(&mut h).is_err() {
                    break;
                }
                let opcode = h[0] & 0x0F;
                let mut len = (h[1] & 0x7F) as usize;
                if len == 126 {
                    let mut e = [0u8; 2];
                    stream.read_exact(&mut e).unwrap();
                    len = u16::from_be_bytes(e) as usize;
                }
                let mut mask = [0u8; 4];
                stream.read_exact(&mut mask).unwrap();
                let mut payload = vec![0u8; len];
                stream.read_exact(&mut payload).unwrap();
                for (i, x) in payload.iter_mut().enumerate() {
                    *x ^= mask[i % 4];
                }
                match opcode {
                    OP_TEXT => {
                        let up = String::from_utf8_lossy(&payload).to_uppercase();
                        let mut f = vec![0x80 | OP_TEXT];
                        f.push(up.len() as u8);
                        f.extend_from_slice(up.as_bytes());
                        stream.write_all(&f).unwrap();
                    }
                    OP_PING => {
                        let mut f = vec![0x80 | OP_PONG, payload.len() as u8];
                        f.extend_from_slice(&payload);
                        stream.write_all(&f).unwrap();
                    }
                    OP_CLOSE => {
                        let mut f = vec![0x80 | OP_CLOSE, 2];
                        f.extend_from_slice(&payload[..2]);
                        stream.write_all(&f).unwrap();
                        break;
                    }
                    _ => {}
                }
            }
        });
        (port, handle)
    }

    #[test]
    fn handshakes_echoes_and_closes() {
        let (port, server) = echo_server();
        let (cmd_tx, cmd_rx) = std::sync::mpsc::channel::<WsCommand>();
        let (tx, rx) = std::sync::mpsc::channel::<NetEvent>();
        let url = format!("ws://127.0.0.1:{port}/echo");
        std::thread::spawn(move || run(11, &url, cmd_rx, &tx));
        cmd_tx.send(WsCommand::Send("hello ws".into())).unwrap();
        // wait for the open before the echo can arrive
        let mut events = Vec::new();
        let deadline = std::time::Instant::now() + Duration::from_secs(5);
        while std::time::Instant::now() < deadline {
            match rx.recv_timeout(Duration::from_millis(200)) {
                Ok(ev) => {
                    let stop = matches!(ev, NetEvent::WsClosed { .. });
                    events.push(ev);
                    if stop {
                        break;
                    }
                }
                Err(_) => break,
            }
        }
        cmd_tx.send(WsCommand::Close).unwrap();
        let mut rest = Vec::new();
        while let Ok(ev) = rx.recv_timeout(Duration::from_secs(2)) {
            let stop = matches!(ev, NetEvent::WsClosed { .. });
            rest.push(ev);
            if stop {
                break;
            }
        }
        events.extend(rest);
        assert!(events.iter().any(|e| matches!(e, NetEvent::WsOpen { id: 11 })), "{events:?}");
        assert!(events.iter().any(|e| matches!(e, NetEvent::WsMessage { text, binary: false, .. } if text == "HELLO WS")), "{events:?}");
        assert!(events.iter().any(|e| matches!(e, NetEvent::WsClosed { code: 1000, .. })), "{events:?}");
        server.join().unwrap();
    }

    #[test]
    fn rejected_handshake_and_tls_fail() {
        let (tx, rx) = std::sync::mpsc::channel();
        let (_, cmds) = std::sync::mpsc::channel();
        run(1, "wss://127.0.0.1:1/", cmds, &tx);
        assert!(matches!(rx.recv().unwrap(), NetEvent::WsError { message, .. } if message.contains("TLS")));
        let listener = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let port = listener.local_addr().unwrap().port();
        std::thread::spawn(move || {
            let (mut s, _) = listener.accept().unwrap();
            let mut b = [0u8; 1];
            let mut head = Vec::new();
            while !head.ends_with(b"\r\n\r\n") {
                s.read_exact(&mut b).unwrap();
                head.push(b[0]);
            }
            s.write_all(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n").unwrap();
        });
        let (tx2, rx2) = std::sync::mpsc::channel();
        let (_, cmds2) = std::sync::mpsc::channel();
        std::thread::spawn(move || run(2, &format!("ws://127.0.0.1:{port}/"), cmds2, &tx2));
        let ev = rx2.recv_timeout(Duration::from_secs(5)).unwrap();
        assert!(matches!(ev, NetEvent::WsError { ref message, .. } if message.contains("403")), "{ev:?}");
    }
}
