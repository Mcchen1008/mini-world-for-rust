//! Concurrency primitives (`Ogre::Task`, `Ogre::AsyncTask`, `Ogre::BGTask`,
//! `Ogre::BGThreadTask`, `Ogre::OSThread`, `Ogre::Sema`).
//!
//! The engine is single threaded for game state; only leaf work (file IO,
//! image decoding, downloads, terrain generation) runs on background threads
//! and reports back through the main-thread result queue.

use std::collections::VecDeque;
use std::sync::mpsc::{Receiver, Sender};
use std::sync::{Arc, Condvar, Mutex};

use parking_lot::Mutex as PMutex;

/// Counting semaphore (`Ogre::Sema`).
pub struct Sema {
    count: Mutex<i64>,
    cv: Condvar,
}

impl Sema {
    pub fn new(initial: i64) -> Self {
        Sema { count: Mutex::new(initial), cv: Condvar::new() }
    }
    pub fn wait(&self) {
        let mut c = self.count.lock().unwrap();
        while *c <= 0 {
            c = self.cv.wait(c).unwrap();
        }
        *c -= 1;
    }
    /// Wait with timeout; returns false if the time elapsed.
    pub fn wait_timeout(&self, ms: u64) -> bool {
        let mut c = self.count.lock().unwrap();
        let deadline = std::time::Instant::now() + std::time::Duration::from_millis(ms);
        while *c <= 0 {
            let now = std::time::Instant::now();
            if now >= deadline {
                return false;
            }
            let (guard, _) = self.cv.wait_timeout(c, deadline - now).unwrap();
            c = guard;
        }
        *c -= 1;
        true
    }
    pub fn post(&self, n: i64) {
        let mut c = self.count.lock().unwrap();
        *c += n;
        for _ in 0..n {
            self.cv.notify_one();
        }
    }
    pub fn count(&self) -> i64 {
        *self.count.lock().unwrap()
    }
}

/// Kinds of background work the engine issues.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum TaskKind {
    LoadResource,
    DecodeImage,
    GenerateChunk,
    DownloadFile,
    Compress,
    Custom,
}

/// Handle to a background task; results are matched by id.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct TaskId(pub u64);

/// Message a worker sends back when a task finishes.
pub struct TaskResult {
    pub id: TaskId,
    pub tag: String,
    pub ok: bool,
    pub data: Option<Vec<u8>>,
    pub message: String,
}

/// Work item: a boxed closure executed on a worker thread.
pub struct BgTask {
    pub id: TaskId,
    pub kind: TaskKind,
    pub tag: String,
    pub work: Box<dyn FnOnce() -> TaskResult + Send + 'static>,
}

/// Fixed size worker pool with a main-thread result queue.
pub struct ThreadPool {
    sender: Option<Sender<BgTask>>,
    results: Receiver<TaskResult>,
    next_id: u64,
    pending: VecDeque<(TaskId, String)>,
    finished: VecDeque<TaskResult>,
    workers: Vec<std::thread::JoinHandle<()>>,
    stats_done: u64,
}

impl ThreadPool {
    /// Pool with `threads` workers (0 = everything runs inline on the caller).
    pub fn new(threads: usize, name: &str) -> ThreadPool {
        let (tx, rx) = std::sync::mpsc::channel::<BgTask>();
        let (rtx, rrx) = std::sync::mpsc::channel::<TaskResult>();
        let rx = Arc::new(Mutex::new(rx));
        let mut workers = Vec::new();
        for i in 0..threads {
            let rx = rx.clone();
            let rtx = rtx.clone();
            workers.push(
                std::thread::Builder::new()
                    .name(format!("{}-{}", name, i))
                    .spawn(move || loop {
                        let next = rx.lock().ok().and_then(|q| q.recv().ok());
                        match next {
                            Some(task) => {
                                let mut r = (task.work)();
                                r.id = task.id;
                                let _ = rtx.send(r);
                            }
                            None => break,
                        }
                    })
                    .expect("spawn worker"),
            );
        }
        ThreadPool { sender: Some(tx), results: rrx, next_id: 1, pending: VecDeque::new(), finished: VecDeque::new(), workers, stats_done: 0 }
    }

    /// Queue work; returns immediately. Closures must not touch engine state.
    pub fn submit(&mut self, kind: TaskKind, tag: &str, work: impl FnOnce() -> TaskResult + Send + 'static) -> TaskId {
        let id = TaskId(self.next_id);
        self.next_id += 1;
        if self.sender.is_none() || self.workers.is_empty() {
            let r = work();
            self.finished.push_back(TaskResult { id, ..r });
            return id;
        }
        self.pending.push_back((id, tag.to_string()));
        let _ = self.sender.as_ref().unwrap().send(BgTask { id, kind, tag: tag.to_string(), work: Box::new(work) });
        id
    }

    /// True if the task has not completed yet.
    pub fn pending(&self, id: TaskId) -> bool {
        self.pending.iter().any(|(i, _)| *i == id)
    }

    pub fn pending_count(&self) -> usize {
        self.pending.len()
    }
    pub fn completed_count(&self) -> u64 {
        self.stats_done
    }

    /// Pump worker results into the finished queue; returns how many arrived.
    pub fn poll(&mut self) -> usize {
        let mut n = 0;
        while let Ok(r) = self.results.try_recv() {
            self.pending.retain(|(i, _)| *i != r.id);
            self.finished.push_back(r);
            self.stats_done += 1;
            n += 1;
        }
        n
    }

    /// Take results in completion order.
    pub fn take_finished(&mut self) -> Vec<TaskResult> {
        self.poll();
        self.finished.drain(..).collect()
    }

    /// Block until the task is done (UI thread must not do this; used by tests).
    pub fn wait_for(&mut self, id: TaskId) -> Option<TaskResult> {
        loop {
            if let Some(pos) = self.finished.iter().position(|r| r.id == id) {
                return self.finished.remove(pos);
            }
            match self.results.recv_timeout(std::time::Duration::from_secs(5)) {
                Ok(r) => {
                    self.pending.retain(|(i, _)| *i != r.id);
                    self.finished.push_back(r);
                    self.stats_done += 1;
                }
                Err(_) => return None,
            }
        }
    }

    pub fn worker_count(&self) -> usize {
        self.workers.len()
    }
}

impl Drop for ThreadPool {
    fn drop(&mut self) {
        self.sender.take();
        for w in self.workers.drain(..) {
            let _ = w.join();
        }
    }
}

/// `Ogre::OSThread`: a named one-shot thread.
pub struct OsThread {
    handle: Option<std::thread::JoinHandle<()>>,
}

impl OsThread {
    pub fn spawn(name: &str, f: impl FnOnce() + Send + 'static) -> OsThread {
        OsThread { handle: Some(std::thread::Builder::new().name(name.to_string()).spawn(f).expect("spawn thread")) }
    }
    pub fn join(&mut self) {
        if let Some(h) = self.handle.take() {
            let _ = h.join();
        }
    }
}

impl Drop for OsThread {
    fn drop(&mut self) {
        self.join();
    }
}

/// Thread-safe queue of callbacks to run on the main thread
/// (`Ogre::UIThreadTask` / `BGThreadTask` result delivery).
pub struct MainThreadQueue<T> {
    items: PMutex<VecDeque<T>>,
}

impl<T> Default for MainThreadQueue<T> {
    fn default() -> Self {
        MainThreadQueue { items: PMutex::new(VecDeque::new()) }
    }
}

impl<T> MainThreadQueue<T> {
    pub fn push(&self, item: T) {
        self.items.lock().push_back(item);
    }
    pub fn drain(&self) -> Vec<T> {
        self.items.lock().drain(..).collect()
    }
    pub fn len(&self) -> usize {
        self.items.lock().len()
    }
    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }
}

/// A thread-safe value cell shared between the engine and workers.
pub type SharedCell<T> = Arc<PMutex<Option<T>>>;

pub fn shared_cell<T>() -> SharedCell<T> {
    Arc::new(PMutex::new(None))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sema_counts() {
        let s = Sema::new(0);
        assert!(!s.wait_timeout(10));
        s.post(2);
        s.wait();
        assert_eq!(s.count(), 1);
        assert!(s.wait_timeout(10));
        assert_eq!(s.count(), 0);
    }

    #[test]
    fn pool_runs_tasks() {
        let mut pool = ThreadPool::new(2, "t");
        let ids: Vec<TaskId> = (0..10)
            .map(|i| {
                pool.submit(TaskKind::Custom, "double", move || TaskResult {
                    id: TaskId(0),
                    tag: "double".into(),
                    ok: true,
                    data: Some(vec![(i * 2) as u8]),
                    message: String::new(),
                })
            })
            .collect();
        let results: Vec<_> = ids.iter().map(|id| pool.wait_for(*id).unwrap()).collect();
        let mut values: Vec<u8> = results.iter().map(|r| r.data.as_ref().unwrap()[0]).collect();
        values.sort();
        assert_eq!(values, (0..10).map(|i| (i * 2) as u8).collect::<Vec<_>>());
        assert_eq!(pool.pending_count(), 0);
    }

    #[test]
    fn inline_when_no_workers() {
        let mut pool = ThreadPool::new(0, "inline");
        let id = pool.submit(TaskKind::Compress, "x", || TaskResult { id: TaskId(0), tag: String::new(), ok: false, data: None, message: "inline".into() });
        let r = pool.wait_for(id).unwrap();
        assert_eq!(r.message, "inline");
    }

    #[test]
    fn main_thread_queue() {
        let q: MainThreadQueue<i32> = MainThreadQueue::default();
        (0..4).for_each(|i| q.push(i));
        assert_eq!(q.drain(), vec![0, 1, 2, 3]);
        assert!(q.is_empty());
    }
}
