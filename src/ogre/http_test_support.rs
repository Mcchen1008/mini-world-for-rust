//! Loopback HTTP server for the network tests: one connection, one request,
//! the answer comes from a closure that sees the request text.

use std::io::{Read, Write};
use std::net::TcpListener;

pub struct TestServer {
    port: u16,
    handle: Option<std::thread::JoinHandle<()>>,
}

impl TestServer {
    pub fn port(&self) -> u16 {
        self.port
    }

    /// Wait for the served connection to finish.
    pub fn join(mut self) {
        if let Some(h) = self.handle.take() {
            let _ = h.join();
        }
    }
}

/// Serve a single request; `respond` receives the request head and body as
/// text and returns the raw response.
pub fn serve(respond: impl FnOnce(&str) -> String + Send + 'static) -> TestServer {
    let listener = TcpListener::bind("127.0.0.1:0").expect("bind loopback");
    let port = listener.local_addr().unwrap().port();
    let handle = std::thread::spawn(move || {
        let (mut stream, _) = listener.accept().expect("accept");
        stream.set_read_timeout(Some(std::time::Duration::from_secs(5))).ok();
        let mut text = Vec::new();
        let mut buf = [0u8; 4096];
        let mut body_len: Option<usize> = None;
        loop {
            let n = match stream.read(&mut buf) {
                Ok(0) => break,
                Ok(n) => n,
                Err(_) => break,
            };
            text.extend_from_slice(&buf[..n]);
            if body_len.is_none() {
                if let Some(pos) = find_head_end(&text) {
                    let head = String::from_utf8_lossy(&text[..pos]).to_ascii_lowercase();
                    body_len = Some(head.lines().find_map(|l| l.strip_prefix("content-length:")).and_then(|v| v.trim().parse().ok()).unwrap_or(0));
                }
            }
            if let Some(pos) = find_head_end(&text) {
                if text.len() >= pos + body_len.unwrap_or(0) {
                    break;
                }
            }
        }
        let response = respond(&String::from_utf8_lossy(&text));
        let _ = stream.write_all(response.as_bytes());
        let _ = stream.flush();
    });
    TestServer { port, handle: Some(handle) }
}

fn find_head_end(text: &[u8]) -> Option<usize> {
    text.windows(4).position(|w| w == b"\r\n\r\n").map(|p| p + 4).or_else(|| text.windows(2).position(|w| w == b"\n\n").map(|p| p + 2))
}
