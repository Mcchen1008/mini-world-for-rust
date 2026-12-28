//! UDP datagram link — one worker thread per socket (see [`super`]).
//!
//! This is the transport primitive under RakNet; the RakNet wire format
//! itself (offline ping / open-session handshake, acknowledgements, reliability
//! layers, the game's encryption) is not implemented, so nothing sends game
//! traffic over it yet.

use std::io;
use std::net::{SocketAddr, UdpSocket};
use std::sync::mpsc::{Receiver, Sender, TryRecvError};
use std::time::Duration;

use super::NetEvent;

const POLL: Duration = Duration::from_millis(100);
/// Datagrams larger than this are dropped (RakNet's largest split payload is
/// far below it).
const MAX_DATAGRAM: usize = 64 * 1024;

/// Commands routed to one link's worker.
pub enum UdpCommand {
    Send(SocketAddr, Vec<u8>),
    Close,
}

/// Bind and serve until closed: sends what the engine asks for, reports
/// every datagram received.
pub fn run(id: i32, port: u16, cmds: Receiver<UdpCommand>, tx: &Sender<NetEvent>) {
    let socket = match UdpSocket::bind(("0.0.0.0", port)) {
        Ok(s) => s,
        Err(e) => {
            let _ = tx.send(NetEvent::UdpError { id, message: format!("bind {port}/udp: {e}") });
            return;
        }
    };
    socket.set_read_timeout(Some(POLL)).ok();
    let local = socket.local_addr().unwrap_or_else(|_| SocketAddr::from(([0, 0, 0, 0], port)));
    let _ = tx.send(NetEvent::UdpBound { id, local });
    let mut buf = vec![0u8; MAX_DATAGRAM];
    loop {
        match cmds.try_recv() {
            Ok(UdpCommand::Send(addr, data)) => {
                if let Err(e) = socket.send_to(&data, addr) {
                    let _ = tx.send(NetEvent::UdpError { id, message: format!("send to {addr}: {e}") });
                }
            }
            Ok(UdpCommand::Close) | Err(TryRecvError::Disconnected) => break,
            Err(TryRecvError::Empty) => {}
        }
        match socket.recv_from(&mut buf) {
            Ok((n, from)) => {
                let _ = tx.send(NetEvent::UdpReceived { id, from, data: buf[..n].to_vec() });
            }
            Err(e) if matches!(e.kind(), io::ErrorKind::WouldBlock | io::ErrorKind::TimedOut | io::ErrorKind::Interrupted) => {}
            Err(e) => {
                let _ = tx.send(NetEvent::UdpError { id, message: format!("recv: {e}") });
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ogre::net::NetService;

    #[test]
    fn loopback_echo() {
        let net = NetService::new();
        assert!(net.udp_open(5, 0));
        // wait for the bound event to learn our port
        let local = wait_for(&net, |e| matches!(e, NetEvent::UdpBound { .. }));
        let NetEvent::UdpBound { local, .. } = local else { unreachable!() };
        // a plain socket as the "server" side
        let peer = UdpSocket::bind("127.0.0.1:0").unwrap();
        peer.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
        assert!(net.udp_send(5, peer.local_addr().unwrap(), b"ping"));
        let mut buf = [0u8; 16];
        let (n, from) = peer.recv_from(&mut buf).unwrap();
        assert_eq!(&buf[..n], b"ping");
        peer.send_to(b"pong", from).unwrap();
        let got = wait_for(&net, |e| matches!(e, NetEvent::UdpReceived { .. }));
        assert!(matches!(&got, NetEvent::UdpReceived { data, .. } if data == b"pong"), "{got:?}");
        net.udp_close(5);
        assert!(!net.udp_send(5, peer.local_addr().unwrap(), b"after close"));
    }

    /// Drain until a matching event arrives (5 s budget).
    fn wait_for(net: &NetService, f: impl Fn(&NetEvent) -> bool) -> NetEvent {
        let deadline = std::time::Instant::now() + Duration::from_secs(5);
        while std::time::Instant::now() < deadline {
            for ev in net.drain() {
                if f(&ev) {
                    return ev;
                }
            }
            std::thread::sleep(Duration::from_millis(10));
        }
        panic!("event did not arrive");
    }
}
