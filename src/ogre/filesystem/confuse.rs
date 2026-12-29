//! `Ogre::confuse` / `Ogre::UnConfuse` — the resource obfuscation of the
//! 0.53.15 asset pack (`libAppPlayJNI.so`: `Ogre::RawFileUpdatePkg::openFile`
//! runs every file it opens through `Ogre::UnConfuse`).
//!
//! ```text
//! ff d9 ff d7 | BE32 orig_size | KEY-xor( zlib( data ) )   text (lua/xml/csv/txt)
//! ff d9 ff d8 | BE32 limit     | KEY-xor( data[..limit] )  binary (ktx/ogg/omod)
//! ff d9 ff d9 | KEY-xor( data )                            (no size field)
//! ```
//!
//! The 16-byte key is the table at `0x2294800` in the original library; its
//! index restarts at 0 on the first byte after the header. Files without the
//! magic are returned untouched, so plaintext (0.30.0) and decrypted assets
//! work unchanged.

use std::io::{Read, Write};

/// Repeating key of `Ogre::confuse` (`.rodata` 0x2294800 of libAppPlayJNI.so).
const KEY: [u8; 16] = [0xd6, 0x02, 0x08, 0x00, 0xf4, 0xfe, 0xff, 0x3f, 0x01, 0x00, 0x00, 0x00, 0xd0, 0xca, 0x01, 0x00];

const MAGIC_TEXT: [u8; 4] = [0xff, 0xd9, 0xff, 0xd7];
const MAGIC_BIN: [u8; 4] = [0xff, 0xd9, 0xff, 0xd8];
const MAGIC_RAW: [u8; 4] = [0xff, 0xd9, 0xff, 0xd9];

/// Which `ff d9 ff dx` variant a buffer carries.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Variant {
    /// `d7`: zlib-compressed text, header carries the uncompressed size.
    Text,
    /// `d8`: raw binary; the header gives the number of leading obfuscated bytes.
    Binary,
    /// `d9`: raw binary without a size field.
    Raw,
}

/// Detect the variant; `None` for plain files.
pub fn variant(data: &[u8]) -> Option<Variant> {
    match data.get(..4)? {
        v if v == MAGIC_TEXT => Some(Variant::Text),
        v if v == MAGIC_BIN => Some(Variant::Binary),
        v if v == MAGIC_RAW => Some(Variant::Raw),
        _ => None,
    }
}

fn xor_into(data: &mut [u8]) {
    for (i, b) in data.iter_mut().enumerate() {
        *b ^= KEY[i & 15];
    }
}

/// Inverse of `Ogre::confuse` + the wrapper header. Returns `None` when the
/// buffer is not obfuscated, or an error when an obfuscated file is damaged.
pub fn unconfuse(data: &[u8]) -> Result<Option<Vec<u8>>, String> {
    let Some(v) = variant(data) else { return Ok(None) };
    match v {
        Variant::Text => {
            if data.len() < 8 {
                return Err("confuse d7: truncated header".into());
            }
            let size = u32::from_be_bytes([data[4], data[5], data[6], data[7]]) as usize;
            let mut body = data[8..].to_vec();
            xor_into(&mut body);
            let mut out = Vec::with_capacity(size.min(64 << 20));
            let mut decoder = flate2::read::ZlibDecoder::new(&body[..]);
            decoder.read_to_end(&mut out).map_err(|e| format!("confuse d7: inflate failed: {e}"))?;
            if size != out.len() {
                // The original logs the mismatch and keeps the inflated data.
                eprintln!("confuse d7: size field {size} != inflated {}", out.len());
            }
            Ok(Some(out))
        }
        Variant::Binary => {
            if data.len() < 8 {
                return Err("confuse d8: truncated header".into());
            }
            let limit = u32::from_be_bytes([data[4], data[5], data[6], data[7]]) as usize;
            let body = &data[8..];
            // Only the first `limit` bytes are obfuscated (for the textures
            // that is the KTX header); the stream keeps the whole body.
            let n = if limit > 0 && limit <= body.len() { limit } else { body.len() };
            let mut out = body.to_vec();
            xor_into(&mut out[..n]);
            Ok(Some(out))
        }
        Variant::Raw => {
            let mut out = data[4..].to_vec();
            xor_into(&mut out);
            Ok(Some(out))
        }
    }
}

/// `Ogre::confuse` for binary data with the `d8` header: only the first
/// `obfuscated` bytes are XORed (the packer used the header size).
pub fn confine_binary_prefix(plain: &[u8], obfuscated: usize) -> Vec<u8> {
    let mut body = plain.to_vec();
    let n = obfuscated.min(body.len());
    xor_into(&mut body[..n]);
    let mut out = Vec::with_capacity(8 + body.len());
    out.extend_from_slice(&MAGIC_BIN);
    out.extend_from_slice(&(obfuscated as u32).to_be_bytes());
    out.extend_from_slice(&body);
    out
}

/// `Ogre::confuse` + header (what the publisher's packer writes).
pub fn confine_text(plain: &[u8]) -> Vec<u8> {
    let mut encoder = flate2::write::ZlibEncoder::new(Vec::new(), flate2::Compression::default());
    encoder.write_all(plain).expect("vec write");
    let mut body = encoder.finish().expect("finish");
    xor_into(&mut body);
    let mut out = Vec::with_capacity(8 + body.len());
    out.extend_from_slice(&MAGIC_TEXT);
    out.extend_from_slice(&(plain.len() as u32).to_be_bytes());
    out.extend_from_slice(&body);
    out
}

/// `Ogre::confuse` for binary data with the `d8` header.
pub fn confine_binary(plain: &[u8]) -> Vec<u8> {
    let mut body = plain.to_vec();
    xor_into(&mut body);
    let mut out = Vec::with_capacity(8 + body.len());
    out.extend_from_slice(&MAGIC_BIN);
    out.extend_from_slice(&(plain.len() as u32).to_be_bytes());
    out.extend_from_slice(&body);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn text_round_trip() {
        let plain = b"--client.lua\r\nlocal class = _G.class\r\nif not class then return end\r\n";
        let packed = confine_text(plain);
        assert_eq!(variant(&packed), Some(Variant::Text));
        assert_eq!(unconfuse(&packed).unwrap().unwrap(), plain);
    }

    #[test]
    fn binary_round_trip_and_limit() {
        let plain: Vec<u8> = (0..1000u32).map(|i| i as u8).collect();
        let packed = confine_binary_prefix(&plain, 64);
        assert_eq!(unconfuse(&packed).unwrap().unwrap(), plain);
        // the shipped ktx files carry `00 00 00 40`: the 64-byte header only
        let ktx = b"\xabKTX 11\xbb\r\n\x1a\nplain payload that must stay untouched";
        let packed = confine_binary_prefix(ktx, 12);
        assert_eq!(unconfuse(&packed).unwrap().unwrap(), ktx);
        // limit = 0 and a limit beyond the body both mean "whole body"
        let mut whole = confine_binary_prefix(&plain, plain.len());
        whole[4..8].copy_from_slice(&0u32.to_be_bytes());
        assert_eq!(unconfuse(&whole).unwrap().unwrap(), plain);
        whole[4..8].copy_from_slice(&u32::MAX.to_be_bytes());
        assert_eq!(unconfuse(&whole).unwrap().unwrap(), plain);
    }

    #[test]
    fn raw_variant_and_plain_passthrough() {
        let mut packed = vec![0xff, 0xd9, 0xff, 0xd9];
        packed.extend(confine_binary(b"OggS data")[8..].iter().copied());
        assert_eq!(variant(&packed), Some(Variant::Raw));
        assert_eq!(unconfuse(&packed).unwrap().unwrap(), b"OggS data");
        assert_eq!(unconfuse(b"--plain lua").unwrap(), None);
        assert!(unconfuse(&MAGIC_TEXT).is_err());
    }

    /// `assets/luascript/res/HomeAward.lua` exactly as shipped in the 0.53.15
    /// APK (89 bytes) and its decrypted content (136 bytes). Guards the key,
    /// the 8-byte header skip and the zlib layer against regressions.
    #[test]
    fn real_asset_vector() {
        const PACKED: [u8; 81] = [
            0xae, 0x9e, 0x23, 0x4a, 0xd9, 0xd7, 0xd2, 0xf5, 0x52, 0xa8, 0xe6, 0xe2, 0xd4, 0xe8, 0x4f, 0xcf, 0x44, 0xd6, 0x54,
            0x4f, 0xe3, 0xbd, 0xfa, 0x64, 0x04, 0x23, 0x03, 0x03, 0x93, 0xe9, 0x1c, 0x05, 0x6e, 0x9a, 0x19, 0x50, 0x38, 0x2e,
            0x37, 0xed, 0xd3, 0x02, 0x2e, 0xe6, 0x87, 0x50, 0x0a, 0x52, 0xbe, 0x8e, 0xac, 0xc8, 0xec, 0x5c, 0x37, 0xeb, 0x19,
            0x59, 0x11, 0x58, 0xf7, 0x8e, 0xc1, 0x05, 0x17, 0x86, 0xc0, 0x81, 0xc0, 0xe6, 0x8e, 0x4e, 0xd7, 0x72, 0xd5, 0x02,
            0xd0, 0x5f, 0x47, 0x1e, 0x39,
        ];
        const PLAIN: &str = "return {\n\t{\n\t\tItemID1 = 20012, \n\t\tItemID2 = 12998, \n\t\tItemNum1 = 3, \n\t\tItemID3 = 12953, \n\t\tItemNum2 = 1, \n\t\tID = 1, \n\t\tItemNum3 = 2\n\t}\n}";
        let mut packed = vec![0xff, 0xd9, 0xff, 0xd7, 0x00, 0x00, 0x00, 0x88];
        packed.extend_from_slice(&PACKED);
        assert_eq!(packed.len(), 89);
        assert_eq!(unconfuse(&packed).unwrap().unwrap(), PLAIN.as_bytes());
    }
}
