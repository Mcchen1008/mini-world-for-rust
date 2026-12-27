//! Text decoding (`Ogre::CharacterCodingUtf8`).
//!
//! The game mixes encodings: most data is UTF-8, but 35 csvdef tables and
//! 13 Lua scripts are GBK. `decode_text` keeps valid UTF-8 as is and falls
//! back to the built-in GBK table otherwise, so both kinds become proper
//! `String`s that can be measured and rendered.

use super::gbk_table::{GBK_LEAD_MAX, GBK_LEAD_MIN, GBK_TWO_BYTE, trail_index};

/// Decode a GBK (CP936) byte string. Invalid sequences become U+FFFD.
pub fn decode_gbk(bytes: &[u8]) -> String {
    let mut out = String::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        let b = bytes[i];
        if b < 0x80 {
            out.push(b as char);
            i += 1;
        } else if (GBK_LEAD_MIN..=GBK_LEAD_MAX).contains(&b) && i + 1 < bytes.len() {
            let trail = bytes[i + 1];
            if (0x40..=0xFE).contains(&trail) && trail != 0x7F {
                let cp = GBK_TWO_BYTE[(b - GBK_LEAD_MIN) as usize][trail_index(trail)];
                out.push(if cp == 0 { '\u{FFFD}' } else { char::from_u32(cp as u32).unwrap_or('\u{FFFD}') });
                i += 2;
            } else {
                out.push('\u{FFFD}');
                i += 1;
            }
        } else {
            out.push('\u{FFFD}');
            i += 1;
        }
    }
    out
}

/// True if the bytes are valid UTF-8 (and not empty).
pub fn is_utf8(bytes: &[u8]) -> bool {
    std::str::from_utf8(bytes).is_ok()
}

/// Auto-detecting decode: UTF-8 first (BOM stripped), otherwise GBK.
pub fn decode_text(bytes: &[u8]) -> String {
    let bytes = strip_bom(bytes);
    match std::str::from_utf8(bytes) {
        Ok(s) => s.to_string(),
        Err(_) => decode_gbk(bytes),
    }
}

pub fn strip_bom(bytes: &[u8]) -> &[u8] {
    if bytes.starts_with(&[0xEF, 0xBB, 0xBF]) {
        &bytes[3..]
    } else {
        bytes
    }
}

/// Lossy decode that never fails (keeps UTF-8, replaces invalid bytes).
pub fn decode_lossy(bytes: &[u8]) -> String {
    String::from_utf8_lossy(strip_bom(bytes)).into_owned()
}

/// Length of a UTF-8 code point in bytes, or 0 if invalid.
#[inline]
pub fn utf8_len(first: u8) -> usize {
    match first {
        0x00..=0x7F => 1,
        0xC0..=0xDF => 2,
        0xE0..=0xEF => 3,
        0xF0..=0xF7 => 4,
        _ => 0,
    }
}

/// Number of code points in a UTF-8 string (what `#str` should be for display
/// purposes; Lua's `#` counts bytes, so UI code uses this).
pub fn char_count(s: &str) -> usize {
    s.chars().count()
}

/// Substring by code-point indices (1-based, Lua style: `string.sub` semantics
/// over characters instead of bytes).
pub fn substring_chars(s: &str, start: usize, end: usize) -> String {
    s.chars().skip(start.saturating_sub(1)).take(end.saturating_sub(start.saturating_sub(1)).max(0)).collect()
}

/// Truncate to at most `n` code points, appending an ellipsis when cut.
pub fn truncate_chars(s: &str, n: usize) -> String {
    let mut out: String = s.chars().take(n).collect();
    if s.chars().count() > n {
        out.push('…');
    }
    out
}

/// C `printf("%.*g")` formatting (Lua's `tostring` for numbers uses `%.14g`).
pub fn format_g(n: f64, precision: usize) -> String {
    if n.is_nan() {
        return "nan".into();
    }
    if n.is_infinite() {
        return if n > 0.0 { "inf".into() } else { "-inf".into() };
    }
    if n == 0.0 {
        return "0".into();
    }
    let precision = precision.max(1);
    // `%.{}e` already rounds to `precision` significant digits; the rest is
    // digit placement, so no float arithmetic can perturb the rounding.
    let sci = format!("{:.*e}", precision - 1, n);
    let (mant, exp) = sci.split_once('e').unwrap_or((sci.as_str(), "0"));
    let exp: i32 = exp.parse().unwrap_or(0);
    let neg = mant.starts_with('-');
    let sign = if neg { "-" } else { "" };
    let mut digits: String = mant.chars().filter(|c| c.is_ascii_digit()).collect();
    if exp >= -4 && exp < precision as i32 {
        // fixed notation: the decimal point follows digit `exp + 1`
        let point = exp + 1;
        let mut out = if point <= 0 {
            format!("0.{}{}", "0".repeat((-point) as usize), digits)
        } else if point as usize >= digits.len() {
            let zeros = "0".repeat(point as usize - digits.len());
            digits.push_str(&zeros);
            digits
        } else {
            format!("{}.{}", &digits[..point as usize], &digits[point as usize..])
        };
        if out.contains('.') {
            out = out.trim_end_matches('0').trim_end_matches('.').to_string();
        }
        format!("{}{}", sign, out)
    } else {
        let mut ms = format!("{}.{}", &digits[..1], &digits[1..]);
        ms = ms.trim_end_matches('0').trim_end_matches('.').to_string();
        format!("{}{}e{}{:02}", sign, ms, if exp < 0 { "-" } else { "+" }, exp.abs())
    }
}

/// Lua 5.1 `tostring(number)`: `%.14g` (so `10/2` is `"5"`, not `"5.0"`).
pub fn number_to_string(n: f64) -> String {
    format_g(n, 14)
}

/// Escape text for XML attributes / text nodes (`&`, `<`, `>`, `"`).
pub fn xml_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for c in s.chars() {
        match c {
            '&' => out.push_str("&amp;"),
            '<' => out.push_str("&lt;"),
            '>' => out.push_str("&gt;"),
            '"' => out.push_str("&quot;"),
            '\'' => out.push_str("&apos;"),
            _ => out.push(c),
        }
    }
    out
}

/// Split by an ASCII separator, keeping empty fields.
pub fn split(s: &str, sep: char) -> Vec<String> {
    s.split(sep).map(|p| p.to_string()).collect()
}

/// Join with a separator.
pub fn join(parts: &[impl AsRef<str>], sep: &str) -> String {
    let mut out = String::new();
    for (i, p) in parts.iter().enumerate() {
        if i > 0 {
            out.push_str(sep);
        }
        out.push_str(p.as_ref());
    }
    out
}

/// Normalise a path: forward slashes only, no duplicate slashes, no `./`.
pub fn normalize_path(p: &str) -> String {
    let mut parts: Vec<&str> = Vec::new();
    let replaced = p.replace('\\', "/");
    for seg in replaced.split('/') {
        if seg.is_empty() || seg == "." {
            continue;
        }
        if seg == ".." {
            parts.pop();
        } else {
            parts.push(seg);
        }
    }
    parts.join("/")
}

/// File name (last path component) and extension.
pub fn file_name(p: &str) -> &str {
    p.rsplit('/').next().unwrap_or(p)
}

pub fn file_stem(p: &str) -> &str {
    let name = file_name(p);
    match name.rfind('.') {
        Some(i) => &name[..i],
        None => name,
    }
}

pub fn extension(p: &str) -> &str {
    let name = file_name(p);
    match name.rfind('.') {
        Some(i) => &name[i + 1..],
        None => "",
    }
}

pub fn parent_dir(p: &str) -> &str {
    match p.rfind('/') {
        Some(i) => &p[..i],
        None => "",
    }
}

/// FNV-1a 64-bit hash of text (used to detect changed UI handler bodies).
pub fn fnv1a(s: &str) -> u64 {
    let mut h: u64 = 0xcbf2_9ce4_8422_2325;
    for b in s.as_bytes() {
        h ^= *b as u64;
        h = h.wrapping_mul(0x0000_0100_0000_01b3);
    }
    h
}

/// Percent-encode everything but the unreserved characters (`gFunc_urlEscape`).
pub fn url_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for b in s.bytes() {
        match b {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => out.push(b as char),
            _ => out.push_str(&format!("%{:02X}", b)),
        }
    }
    out
}

#[cfg(test)]
mod tests {
    #[test]
    fn url_escape_keeps_unreserved() {
        assert_eq!(super::url_escape("aZ0-_.~"), "aZ0-_.~");
        assert_eq!(super::url_escape("a b&c=d"), "a%20b%26c%3Dd");
        assert_eq!(super::url_escape("中"), "%E4%B8%AD");
        assert_eq!(super::url_escape(""), "");
    }
    #[test]
    fn fnv1a_known_values() {
        assert_eq!(super::fnv1a(""), 0xcbf2_9ce4_8422_2325);
        assert_eq!(super::fnv1a("a"), 0xaf63_dc4c_8601_ec8c);
        assert_ne!(super::fnv1a("this:RegisterEvent(1)"), super::fnv1a("this:RegisterEvent(2)"));
    }

    use super::*;

    #[test]
    fn decodes_gbk_fallback() {
        // "迷你世界" in GBK
        let gbk = [0xC3, 0xD4, 0xC4, 0xE3, 0xCA, 0xC0, 0xBD, 0xE7];
        assert_eq!(decode_text(&gbk), "迷你世界");
        assert_eq!(decode_gbk(&[0x81, 0x40]), "\u{4E02}");
        assert_eq!(decode_text("迷你".as_bytes()), "迷你");
    }

    #[test]
    fn lua_number_format() {
        assert_eq!(number_to_string(7680.0), "7680");
        assert_eq!(number_to_string(5.0), "5");
        assert_eq!(number_to_string(1.5), "1.5");
        assert_eq!(number_to_string(0.1 + 0.2), "0.3");
        assert_eq!(number_to_string(1.0 / 3.0), "0.33333333333333");
        assert_eq!(number_to_string(1e15), "1e+15");
        assert_eq!(number_to_string(1e-5), "1e-05");
        assert_eq!(number_to_string(-2.5), "-2.5");
        assert_eq!(number_to_string(0.0), "0");
        assert_eq!(number_to_string(123456789012345.0), "1.2345678901234e+14");
    }

    #[test]
    fn paths_and_escape() {
        assert_eq!(normalize_path("./a//b/../c/d.lua"), "a/c/d.lua");
        assert_eq!(file_stem("ui/mobile/loading.lua"), "loading");
        assert_eq!(extension("ui/mobile/loading.lua"), "lua");
        assert_eq!(parent_dir("ui/mobile/loading.lua"), "ui/mobile");
        assert_eq!(file_name("ui/mobile/loading.lua"), "loading.lua");
        assert_eq!(xml_escape("a<b&\"c"), "a&lt;b&amp;&quot;c");
        assert_eq!(split("a/b/c", '/'), vec!["a".to_string(), "b".to_string(), "c".to_string()]);
        assert_eq!(join(&["a", "b"], "/"), "a/b");
    }

    #[test]
    fn bom_and_chars() {
        assert_eq!(strip_bom(&[0xEF, 0xBB, 0xBF, b'a']), b"a");
        assert_eq!(char_count("迷你a"), 3);
        assert_eq!(substring_chars("迷你世界", 2, 3), "你世");
        assert_eq!(truncate_chars("abcdef", 3), "abc…");
    }
}
