//! Logging (`Ogre::LogHandler`, `Ogre::FileLogHandler`, `Ogre::ConsoleLogHandler`).
//!
//! The original engine logged to logcat on Android and to a file on PC. Here
//! messages go to stderr and, once a writable data directory is known, to
//! `data/logs/<prefix>.log`. A ring buffer keeps the most recent messages so
//! the on-screen console (`dbg` Lua module / F12 console) can show them.

use std::fmt;
use std::io::Write;
use std::path::PathBuf;
use std::sync::mpsc::{Receiver, Sender};
use std::sync::Mutex;

use parking_lot::Mutex as PMutex;

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Level {
    Trace = 0,
    Debug = 1,
    Info = 2,
    Warn = 3,
    Error = 4,
    Fatal = 5,
}

impl fmt::Display for Level {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Level::Trace => "TRACE",
            Level::Debug => "DEBUG",
            Level::Info => "INFO",
            Level::Warn => "WARN",
            Level::Error => "ERROR",
            Level::Fatal => "FATAL",
        })
    }
}

#[derive(Clone, Debug)]
pub struct Record {
    pub ms: i64,
    pub level: Level,
    pub tag: String,
    pub msg: String,
}

/// Something that receives log records.
pub trait LogHandler: Send {
    fn publish(&mut self, record: &Record);
}

/// `Ogre::FileLogHandler`: line-buffered text file.
pub struct FileLogHandler {
    file: Option<std::fs::File>,
    path: PathBuf,
    line: u64,
}

impl FileLogHandler {
    pub fn new(path: PathBuf) -> Self {
        let file = std::fs::File::create(&path).ok();
        FileLogHandler { file, path, line: 0 }
    }
    pub fn path(&self) -> &std::path::Path {
        &self.path
    }
}

impl LogHandler for FileLogHandler {
    fn publish(&mut self, r: &Record) {
        if let Some(f) = self.file.as_mut() {
            self.line += 1;
            let _ = writeln!(f, "[{}][{}][{}] {}", format_ms(r.ms), r.level, r.tag, r.msg);
        }
    }
}

/// `Ogre::ConsoleLogHandler`: coloured stderr output.
pub struct ConsoleLogHandler {
    quiet: bool,
}

impl ConsoleLogHandler {
    pub fn new(quiet: bool) -> Self {
        ConsoleLogHandler { quiet }
    }
}

impl LogHandler for ConsoleLogHandler {
    fn publish(&mut self, r: &Record) {
        if self.quiet && r.level < Level::Warn {
            return;
        }
        let colour = match r.level {
            Level::Error | Level::Fatal => "\x1b[31m",
            Level::Warn => "\x1b[33m",
            Level::Debug | Level::Trace => "\x1b[36m",
            _ => "",
        };
        let reset = if colour.is_empty() { "" } else { "\x1b[0m" };
        eprintln!("{}[{}] [{}] {}{}", colour, format_ms(r.ms), r.tag, r.msg, reset);
    }
}

pub fn format_ms(ms: i64) -> String {
    let (h, m, s, milli) = (ms / 3_600_000, (ms / 60_000) % 60, (ms / 1000) % 60, ms % 1000);
    format!("{:02}:{:02}:{:02}.{:03}", h, m, s, milli)
}

/// Logger with a configurable level, pluggable handlers and a recent-records ring.
pub struct Logger {
    level: Level,
    ring: PMutex<Vec<Record>>,
    ring_cap: usize,
    handlers: Mutex<Vec<Box<dyn LogHandler>>>,
    start: std::time::Instant,
    /// Incrementing clock used when no engine timer drives the log.
    clock: PMutex<i64>,
}

impl Default for Logger {
    fn default() -> Self {
        Logger::new()
    }
}

impl Logger {
    pub fn new() -> Self {
        Logger {
            level: Level::Info,
            ring: PMutex::new(Vec::new()),
            ring_cap: 512,
            handlers: Mutex::new(Vec::new()),
            start: std::time::Instant::now(),
            clock: PMutex::new(0),
        }
    }

    /// Logger that also forwards every record over a channel (used by the
    /// headless test harness to assert on log output).
    pub fn with_channel() -> (Self, Receiver<Record>) {
        let (tx, rx) = std::sync::mpsc::channel();
        struct Ch(Sender<Record>);
        impl LogHandler for Ch {
            fn publish(&mut self, r: &Record) {
                let _ = self.0.send(r.clone());
            }
        }
        let mut l = Logger::new();
        l.add_handler(Ch(tx));
        (l, rx)
    }

    pub fn set_level(&mut self, level: Level) {
        self.level = level;
    }
    pub fn level(&self) -> Level {
        self.level
    }
    pub fn add_handler(&mut self, h: impl LogHandler + 'static) {
        self.handlers.lock().unwrap().push(Box::new(h));
    }
    pub fn set_ring_capacity(&mut self, cap: usize) {
        self.ring_cap = cap.max(8);
    }
    /// Engine timestamps (ms since start) for records emitted outside a frame.
    pub fn tick_clock(&self, now_ms: i64) {
        *self.clock.lock() = now_ms;
    }
    pub fn now_ms(&self) -> i64 {
        let c = *self.clock.lock();
        if c > 0 {
            c
        } else {
            self.start.elapsed().as_millis() as i64
        }
    }

    pub fn log(&self, level: Level, tag: &str, msg: impl AsRef<str>) {
        if level < self.level {
            return;
        }
        let record = Record { ms: self.now_ms(), level, tag: tag.to_string(), msg: msg.as_ref().to_string() };
        for h in self.handlers.lock().unwrap().iter_mut() {
            h.publish(&record);
        }
        let mut ring = self.ring.lock();
        if ring.len() >= self.ring_cap {
            ring.remove(0);
        }
        ring.push(record);
    }

    pub fn trace(&self, tag: &str, msg: impl AsRef<str>) {
        self.log(Level::Trace, tag, msg);
    }
    pub fn debug(&self, tag: &str, msg: impl AsRef<str>) {
        self.log(Level::Debug, tag, msg);
    }
    pub fn info(&self, tag: &str, msg: impl AsRef<str>) {
        self.log(Level::Info, tag, msg);
    }
    pub fn warn(&self, tag: &str, msg: impl AsRef<str>) {
        self.log(Level::Warn, tag, msg);
    }
    pub fn error(&self, tag: &str, msg: impl AsRef<str>) {
        self.log(Level::Error, tag, msg);
    }
    pub fn fatal(&self, tag: &str, msg: impl AsRef<str>) {
        self.log(Level::Fatal, tag, msg);
    }

    pub fn recent(&self, n: usize) -> Vec<Record> {
        let ring = self.ring.lock();
        ring[ring.len().saturating_sub(n)..].to_vec()
    }
    pub fn recent_string(&self, n: usize) -> String {
        self.recent(n).iter().map(|r| format!("[{}] {} {}\n", r.level, r.tag, r.msg)).collect()
    }
}

/// `log_info!(tag, "fmt {}", x)` — tag is a string literal or expression.
#[macro_export]
macro_rules! log_at {
    ($logger:expr, $level:expr, $tag:expr, $($arg:tt)*) => {
        $logger.log($level, $tag, format!($($arg)*))
    };
}
#[macro_export]
macro_rules! log_trace {
    ($logger:expr, $tag:expr, $($arg:tt)*) => { $crate::log_at!($logger, $crate::ogre::log::Level::Trace, $tag, $($arg)*) };
}
#[macro_export]
macro_rules! log_debug {
    ($logger:expr, $tag:expr, $($arg:tt)*) => { $crate::log_at!($logger, $crate::ogre::log::Level::Debug, $tag, $($arg)*) };
}
#[macro_export]
macro_rules! log_info {
    ($logger:expr, $tag:expr, $($arg:tt)*) => { $crate::log_at!($logger, $crate::ogre::log::Level::Info, $tag, $($arg)*) };
}
#[macro_export]
macro_rules! log_warn {
    ($logger:expr, $tag:expr, $($arg:tt)*) => { $crate::log_at!($logger, $crate::ogre::log::Level::Warn, $tag, $($arg)*) };
}
#[macro_export]
macro_rules! log_error {
    ($logger:expr, $tag:expr, $($arg:tt)*) => { $crate::log_at!($logger, $crate::ogre::log::Level::Error, $tag, $($arg)*) };
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn level_filter_and_ring() {
        let (mut l, rx) = Logger::with_channel();
        l.set_level(Level::Warn);
        l.info("t", "hidden");
        l.warn("t", "shown");
        assert_eq!(rx.try_recv().unwrap().msg, "shown");
        for i in 0..100 {
            l.error("t", i.to_string());
        }
        assert!(l.recent(10)[0].msg.parse::<i32>().unwrap() >= 90);
        assert!(l.recent(1000).len() <= 512);
    }
}
