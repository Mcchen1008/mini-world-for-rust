//! Blocking HTTP/1.1 client — runs on a worker thread (see [`super`]).
//!
//! Plain `http://` only: `https://` reports an error (no TLS in this build).
//! Bodies are read by `Content-Length`, by `Transfer-Encoding: chunked`, or to
//! EOF when the server closes the connection (which we ask for).

use std::io::{Read, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::sync::mpsc::Sender;
use std::time::{Duration, Instant};

use super::{NetEvent, Url};

const CONNECT_TIMEOUT: Duration = Duration::from_secs(5);
const READ_TIMEOUT: Duration = Duration::from_secs(20);
/// Report progress at most every ... bytes / ... of time.
const PROGRESS_BYTES: u64 = 32 * 1024;
const PROGRESS_EVERY: Duration = Duration::from_millis(120);
const MAX_HEADER_BYTES: usize = 64 * 1024;

/// `GET /path HTTP/1.1`-style request line target.
fn request_target(url: &Url) -> String {
    let mut t = url.target.clone();
    if t.is_empty() {
        t.push('/');
    }
    t
}

/// Perform one request and report it on `tx` (progress, then done or error).
pub fn perform(id: i32, method: &str, url_text: &str, extra_headers: &[(String, String)], body: &[u8], tx: &Sender<NetEvent>) {
    if let Err(e) = run(id, method, url_text, extra_headers, body, tx) {
        let _ = tx.send(NetEvent::HttpError { id, message: e });
    }
}

fn run(id: i32, method: &str, url_text: &str, extra_headers: &[(String, String)], body: &[u8], tx: &Sender<NetEvent>) -> Result<(), String> {
    let url = Url::parse(url_text)?;
    if url.is_tls() {
        return Err(format!("{}: TLS is not available in this build", url_text));
    }
    let addr = (url.host.as_str(), url.port).to_socket_addrs().map_err(|e| format!("{}: cannot resolve: {e}", url.host))?.next().ok_or_else(|| format!("{}: no address", url.host))?;
    let mut stream = TcpStream::connect_timeout(&addr, CONNECT_TIMEOUT).map_err(|e| format!("{}:{}/: {e}", url.host, url.port))?;
    stream.set_nodelay(true).ok();
    stream.set_read_timeout(Some(READ_TIMEOUT)).ok();
    stream.set_write_timeout(Some(READ_TIMEOUT)).ok();

    let method = if method.is_empty() { "GET" } else { method };
    let mut req = format!(
        "{method} {} HTTP/1.1\r\nHost: {}\r\nUser-Agent: MiniWorld/0.30.0\r\nAccept: */*\r\nAccept-Encoding: identity\r\nConnection: close\r\n",
        request_target(&url),
        url.host_header()
    );
    if !body.is_empty() {
        req.push_str(&format!("Content-Length: {}\r\n", body.len()));
    }
    for (k, v) in extra_headers {
        let key = k.trim();
        if key.is_empty() || key.eq_ignore_ascii_case("host") || key.eq_ignore_ascii_case("content-length") || key.eq_ignore_ascii_case("connection") {
            continue;
        }
        req.push_str(&format!("{}: {}\r\n", key, v.trim()));
    }
    req.push_str("\r\n");
    let mut bytes = req.into_bytes();
    bytes.extend_from_slice(body);
    stream.write_all(&bytes).map_err(|e| format!("send: {e}"))?;
    stream.flush().map_err(|e| format!("send: {e}"))?;

    // ---- response head ----
    let mut head = Vec::with_capacity(1024);
    let mut byte = [0u8; 1];
    loop {
        match stream.read(&mut byte) {
            Ok(0) => return Err("connection closed before the response head".into()),
            Ok(_) => {
                head.push(byte[0]);
                if head.len() > MAX_HEADER_BYTES {
                    return Err("response head too large".into());
                }
                if head.ends_with(b"\r\n\r\n") || head.ends_with(b"\n\n") {
                    break;
                }
            }
            Err(e) => return Err(format!("response head: {e}")),
        }
    }
    let head_text = String::from_utf8_lossy(&head);
    let mut lines = head_text.split("\r\n").flat_map(|l| l.split('\n'));
    let status_line = lines.next().unwrap_or_default();
    let mut parts = status_line.splitn(3, ' ');
    let version = parts.next().unwrap_or("");
    if !version.starts_with("HTTP/") {
        return Err(format!("not an HTTP response: {status_line:?}"));
    }
    let status: u16 = parts.next().and_then(|s| s.parse().ok()).ok_or_else(|| format!("bad status line: {status_line:?}"))?;
    let reason = parts.next().unwrap_or("").trim().to_string();
    let mut headers = Vec::new();
    for line in lines {
        if let Some((k, v)) = line.split_once(':') {
            headers.push((k.trim().to_ascii_lowercase(), v.trim().to_string()));
        }
    }
    let header = |name: &str| headers.iter().find(|(k, _)| k == name).map(|(_, v)| v.clone());

    // ---- body ----
    let chunked = header("transfer-encoding").map(|v| v.to_ascii_lowercase().contains("chunked")).unwrap_or(false);
    let content_length = header("content-length").and_then(|v| v.trim().parse::<u64>().ok());
    let mut out: Vec<u8> = Vec::new();
    let mut last_report = Instant::now();
    let mut report = |out: &Vec<u8>, total: u64, tx: &Sender<NetEvent>, force: bool| {
        if force || out.len() as u64 % PROGRESS_BYTES == 0 || last_report.elapsed() >= PROGRESS_EVERY {
            let _ = tx.send(NetEvent::HttpProgress { id, received: out.len() as u64, total });
            last_report = Instant::now();
        }
    };
    let mut buf = vec![0u8; 16 * 1024];
    if chunked {
        loop {
            // chunk size line
            let mut line = Vec::new();
            let mut b = [0u8; 1];
            loop {
                match stream.read(&mut b) {
                    Ok(0) => return Err("connection closed inside a chunk".into()),
                    Ok(_) => {
                        if b[0] == b'\n' {
                            break;
                        }
                        if b[0] != b'\r' {
                            line.push(b[0]);
                        }
                        if line.len() > 64 {
                            return Err("bad chunk size".into());
                        }
                    }
                    Err(e) => return Err(format!("chunk size: {e}")),
                }
            }
            let size_text = String::from_utf8_lossy(&line);
            let size = usize::from_str_radix(size_text.split(';').next().unwrap_or("").trim(), 16).map_err(|_| format!("bad chunk size {size_text:?}"))?;
            if size == 0 {
                // trailers until an empty line
                let mut tail = Vec::new();
                let mut b = [0u8; 1];
                while tail.len() < 4 && !tail.ends_with(b"\r\n\r\n") && !tail.ends_with(b"\n\n") {
                    match stream.read(&mut b) {
                        Ok(0) => break,
                        Ok(_) => tail.push(b[0]),
                        Err(_) => break,
                    }
                }
                break;
            }
            let mut remaining = size;
            while remaining > 0 {
                let take = remaining.min(buf.len());
                let n = stream.read(&mut buf[..take]).map_err(|e| format!("chunk body: {e}"))?;
                if n == 0 {
                    return Err("connection closed inside a chunk".into());
                }
                out.extend_from_slice(&buf[..n]);
                remaining -= n;
                report(&out, out.len() as u64, tx, false);
            }
            // CRLF after the chunk
            let mut crlf = [0u8; 2];
            stream.read_exact(&mut crlf).map_err(|e| format!("chunk end: {e}"))?;
        }
    } else if let Some(total) = content_length {
        while (out.len() as u64) < total {
            let want = ((total - out.len() as u64) as usize).min(buf.len());
            let n = stream.read(&mut buf[..want]).map_err(|e| format!("body: {e}"))?;
            if n == 0 {
                return Err(format!("connection closed at {} of {total} bytes", out.len()));
            }
            out.extend_from_slice(&buf[..n]);
            report(&out, total, tx, false);
        }
    } else {
        loop {
            match stream.read(&mut buf) {
                Ok(0) => break,
                Ok(n) => {
                    out.extend_from_slice(&buf[..n]);
                    report(&out, 0, tx, false);
                }
                Err(e) => return Err(format!("body: {e}")),
            }
        }
    }
    report(&out, content_length.unwrap_or(out.len() as u64), tx, true);
    let _ = tx.send(NetEvent::HttpDone { id, status, reason, headers, body: out });
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ogre::http_test_support::serve;

    fn get(url: &str) -> Result<(u16, Vec<(String, String)>, Vec<u8>), String> {
        let (tx, rx) = std::sync::mpsc::channel();
        let url = url.to_string();
        std::thread::spawn(move || perform(7, "GET", &url, &[], &[], &tx));
        let mut out = Err("no result".to_string());
        for ev in rx {
            match ev {
                NetEvent::HttpDone { status, headers, body, .. } => out = Ok((status, headers, body)),
                NetEvent::HttpError { message, .. } => out = Err(message),
                _ => {}
            }
        }
        out
    }

    #[test]
    fn parses_urls() {
        let u = Url::parse("http://example.com/a/b?x=1").unwrap();
        assert_eq!((u.scheme.as_str(), u.host.as_str(), u.port, u.target.as_str()), ("http", "example.com", 80, "/a/b?x=1"));
        assert_eq!(u.host_header(), "example.com");
        let u = Url::parse("https://User:pw@Host.example:8443").unwrap();
        assert_eq!((u.host.as_str(), u.port, u.target.as_str()), ("Host.example", 8443, "/"));
        assert!(u.is_tls());
        assert_eq!(Url::parse("ftp://x").is_err(), true);
        assert_eq!(Url::parse("no-scheme").is_err(), true);
        let u = Url::parse("ws://[::1]:9000/echo").unwrap();
        assert_eq!((u.host.as_str(), u.port, u.host_header().as_str()), ("::1", 9000, "[::1]:9000"));
    }

    #[test]
    fn gets_content_length_body() {
        let server = serve(|req| {
            assert!(req.starts_with("GET /hello?x=1 HTTP/1.1\r\n"), "{req}");
            assert!(req.to_ascii_lowercase().contains("host: 127.0.0.1"), "{req}");
            "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 5\r\nX-Extra: yes\r\n\r\nhello".into()
        });
        let (status, headers, body) = get(&format!("http://127.0.0.1:{}/hello?x=1", server.port())).unwrap();
        assert_eq!(status, 200);
        assert_eq!(body, b"hello");
        assert!(headers.contains(&("x-extra".to_string(), "yes".to_string())));
        server.join();
    }

    #[test]
    fn gets_chunked_body() {
        let server = serve(|_| "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nabcde\r\n3;ext=1\r\nfgh\r\n0\r\n\r\n".into());
        let (status, _, body) = get(&format!("http://127.0.0.1:{}/", server.port())).unwrap();
        assert_eq!(status, 200);
        assert_eq!(body, b"abcdefgh");
        server.join();
    }

    #[test]
    fn gets_body_to_eof() {
        let server = serve(|_| "HTTP/1.1 404 Not Found\r\nContent-Type: text/html\r\n\r\nnope".into());
        let (status, _, body) = get(&format!("http://127.0.0.1:{}/missing", server.port())).unwrap();
        assert_eq!(status, 404);
        assert_eq!(body, b"nope");
        server.join();
    }

    #[test]
    fn reports_progress_and_post_body() {
        let payload = "x".repeat(200_000);
        let served = payload.clone();
        let server = serve(move |req| {
            let body_start = req.find("\r\n\r\n").unwrap() + 4;
            assert_eq!(&req[body_start..], "name=mini");
            format!("HTTP/1.1 200 OK\r\nContent-Length: {}\r\n\r\n{}", served.len(), served)
        });
        let (tx, rx) = std::sync::mpsc::channel();
        let url = format!("http://127.0.0.1:{}/post", server.port());
        std::thread::spawn(move || perform(3, "POST", &url, &[("Content-Type".into(), "application/x-www-form-urlencoded".into())], b"name=mini", &tx));
        let mut progresses = Vec::new();
        let mut done = None;
        for ev in rx {
            match ev {
                NetEvent::HttpProgress { received, total, .. } => progresses.push((received, total)),
                NetEvent::HttpDone { status, body, .. } => done = Some((status, body)),
                NetEvent::HttpError { message, .. } => panic!("{message}"),
                _ => {}
            }
        }
        assert_eq!(done, Some((200, payload.into_bytes())));
        assert!(progresses.len() >= 2, "{progresses:?}");
        assert!(progresses.windows(2).all(|w| w[0].0 <= w[1].0), "{progresses:?}");
        assert!(progresses.iter().all(|(_, t)| *t == 200_000));
        server.join();
    }

    #[test]
    fn refused_and_tls_fail_clearly() {
        // a port nobody listens on (bound, then released)
        let dead = { let probe = std::net::TcpListener::bind("127.0.0.1:0").unwrap(); probe.local_addr().unwrap().port() };
        let err = get(&format!("http://127.0.0.1:{dead}/")).unwrap_err();
        assert!(!err.is_empty());
        assert!(get("https://example.com/").unwrap_err().contains("TLS"));
        assert!(get("http:///nohost/").is_err());
    }
}
