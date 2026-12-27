//! Corrected Block TEA (XXTEA) — the algorithm behind the engine's
//! `xxtea_encrypt` / `xxtea_decrypt` exports and the Lua `xxtea` table.
//!
//! The Lua side wraps it:
//! * `xxtea.encrypt(data, len, key)`        → encrypted binary string
//! * `xxtea.decrypt(data, len, key)`        → decrypted string or nil
//! * `xxtea.encrypt_zip(data, len, key)`   → zip, then encrypt
//! * `xxtea.decrypt_unzip(data, len, key)`  → decrypt, then unzip
//!
//! When `key` is `"b64"` the payload is base64 text and the engine's built-in
//! key is used (see `EngineConfig::xxtea_key`), matching
//! `xxtea.decrypt_unzip(str, #str, 'b64')` in `init.lua`.
//!
//! Reference: David Wheeler & Roger Needham, "Tea extensions" (1998), with
//! the length word appended to the plaintext (the xxtea.com C library layout).

const DELTA: u32 = 0x9E37_79B9;

#[inline]
fn mx(z: u32, y: u32, sum: u32, e: u32, p: usize, key: &[u32; 4]) -> u32 {
    (((z >> 5) ^ y.wrapping_mul(4)).wrapping_add((y >> 3) ^ z.wrapping_mul(16)))
        ^ ((sum ^ y).wrapping_add(key[(p & 3) ^ e as usize] ^ z))
}

/// Key from arbitrary bytes (padded with zeros to 16 bytes, little endian words).
pub fn key_from_bytes(key: &[u8]) -> [u32; 4] {
    let mut k = [0u32; 4];
    let mut buf = [0u8; 16];
    let n = key.len().min(16);
    buf[..n].copy_from_slice(&key[..n]);
    for (i, w) in k.iter_mut().enumerate() {
        *w = u32::from_le_bytes([buf[i * 4], buf[i * 4 + 1], buf[i * 4 + 2], buf[i * 4 + 3]]);
    }
    k
}

fn to_u32(data: &[u8]) -> Vec<u32> {
    let mut v: Vec<u32> = Vec::with_capacity(data.len() / 4 + 2);
    for c in data.chunks(4) {
        let mut w = [0u8; 4];
        w[..c.len()].copy_from_slice(c);
        v.push(u32::from_le_bytes(w));
    }
    v.push(data.len() as u32);
    v
}

fn rounds_for(n: usize) -> u32 {
    6 + 52 / n as u32
}

/// XXTEA encrypt. Returns the encrypted bytes (length is a multiple of 4).
pub fn encrypt(data: &[u8], key: &[u8]) -> Vec<u8> {
    if data.is_empty() {
        return Vec::new();
    }
    let key = key_from_bytes(key);
    let mut v = to_u32(data);
    let n = v.len();
    let mut sum = 0u32;
    let mut z = v[n - 1];
    for _ in 0..rounds_for(n) {
        sum = sum.wrapping_add(DELTA);
        let e = (sum >> 2) & 3;
        for p in 0..n - 1 {
            let y = v[p + 1];
            v[p] = v[p].wrapping_add(mx(z, y, sum, e, p, &key));
            z = v[p];
        }
        let y = v[0];
        v[n - 1] = v[n - 1].wrapping_add(mx(z, y, sum, e, n - 1, &key));
        z = v[n - 1];
    }
    v.iter().flat_map(|w| w.to_le_bytes()).collect()
}

/// XXTEA decrypt. Returns None if the data is not a valid ciphertext
/// (bad length, wrong key / corrupted length header).
pub fn decrypt(data: &[u8], key: &[u8]) -> Option<Vec<u8>> {
    if data.is_empty() || data.len() % 4 != 0 || data.len() < 8 {
        return None;
    }
    let key = key_from_bytes(key);
    let mut v: Vec<u32> = data.chunks_exact(4).map(|c| u32::from_le_bytes([c[0], c[1], c[2], c[3]])).collect();
    let n = v.len();
    let mut sum = rounds_for(n).wrapping_mul(DELTA);
    let mut y = v[0];
    for _ in 0..rounds_for(n) {
        let e = (sum >> 2) & 3;
        for p in (1..n).rev() {
            let z = v[p - 1];
            v[p] = v[p].wrapping_sub(mx(z, y, sum, e, p, &key));
            y = v[p];
        }
        let z = v[n - 1];
        v[0] = v[0].wrapping_sub(mx(z, y, sum, e, 0, &key));
        y = v[0];
        sum = sum.wrapping_sub(DELTA);
    }
    let len = v[n - 1] as usize;
    let capacity = (n - 1) * 4;
    if len > capacity || len + 3 < capacity {
        return None;
    }
    let mut out: Vec<u8> = v[..n - 1].iter().flat_map(|w| w.to_le_bytes()).collect();
    out.truncate(len);
    Some(out)
}

/// Length of the ciphertext produced by [`encrypt`] for `len` plaintext bytes.
pub fn encrypted_len(len: usize) -> usize {
    if len == 0 {
        0
    } else {
        (len + 3) / 4 * 4 + 4
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn round_trip() {
        for key in ["key", "0123456789abcdef0123456789abcdef", "x"] {
            for len in [1usize, 2, 3, 4, 5, 7, 8, 15, 16, 100, 1000] {
                let data: Vec<u8> = (0..len).map(|i| (i * 7 % 251) as u8).collect();
                let enc = encrypt(&data, key.as_bytes());
                assert_eq!(enc.len(), encrypted_len(len));
                assert_eq!(decrypt(&enc, key.as_bytes()).unwrap(), data, "len {} key {}", len, key);
            }
        }
    }

    #[test]
    fn wrong_key_fails_or_differs() {
        let data = b"hello miniworld, this is a somewhat longer plaintext for xxtea";
        let enc = encrypt(data, b"right-key");
        assert_eq!(decrypt(&enc, b"right-key").unwrap(), data);
        assert!(decrypt(&enc, b"wrong-key").is_none() || decrypt(&enc, b"wrong-key").unwrap() != data);
        assert!(decrypt(&[1, 2, 3], b"k").is_none());
        assert!(decrypt(&[0u8; 8], b"k").is_none());
    }

    /// Known-answer vectors computed independently with the reference
    /// algorithm (Wheeler/Needham, xxtea.com C library layout: length word
    /// appended to the plaintext, little-endian words).
    #[test]
    fn matches_reference_vectors() {
        let e1 = encrypt(b"xxtea-is-great!", b"abc");
        assert_eq!(
            e1.iter().map(|b| format!("{:02x}", b)).collect::<String>(),
            "8e9deb936e7a81f34abe08d060f6b011d578bf79"
        );
        let d2: Vec<u8> = (1..=24).collect();
        let e2 = encrypt(&d2, b"0123456789abcdef0123456789abcdef");
        assert_eq!(
            e2.iter().map(|b| format!("{:02x}", b)).collect::<String>(),
            "e6755dcfd34a790c0c3b838aa14ddceb8ca23d8d9dd3fcb7ea5fb12f"
        );
        assert_eq!(decrypt(&e2, b"0123456789abcdef0123456789abcdef").unwrap(), d2);
    }
}
