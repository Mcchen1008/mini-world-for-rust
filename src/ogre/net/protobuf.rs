//! Protobuf wire format (proto2 / proto3 encoding) without generated code.
//!
//! The game ships its message schemas as `assets/proto_*.meta`, but those
//! files are encrypted with a key that lives in the original binary, so the
//! descriptors cannot be recovered from them. Messages are therefore described
//! by hand ([`MessageDesc`] / [`FieldDesc`]) and encoded / decoded through the
//! generic wire representation ([`Message`]).
//!
//! * varint (int32/64, uint32/64, sint32/64, bool, enum), fixed 32/64 bits,
//!   length-delimited (strings, bytes, nested messages, packed repeated)
//! * unknown fields are kept and re-emitted, as `proto2` requires
//! * `sint` zig-zag, packed repeated scalars, `map<K,V>` as repeated entries

/// One wire value.
#[derive(Clone, Debug, PartialEq)]
pub enum Value {
    Varint(u64),
    Fixed32(u32),
    Fixed64(u64),
    Bytes(Vec<u8>),
}

impl Value {
    pub fn as_u64(&self) -> Option<u64> {
        match self {
            Value::Varint(v) => Some(*v),
            Value::Fixed32(v) => Some(*v as u64),
            Value::Fixed64(v) => Some(*v),
            Value::Bytes(_) => None,
        }
    }
    pub fn as_i64(&self) -> Option<i64> {
        self.as_u64().map(|v| v as i64)
    }
    pub fn as_i32(&self) -> Option<i32> {
        self.as_u64().map(|v| v as u32 as i32)
    }
    pub fn as_bool(&self) -> Option<bool> {
        self.as_u64().map(|v| v != 0)
    }
    pub fn as_str(&self) -> Option<String> {
        match self {
            Value::Bytes(b) => Some(String::from_utf8_lossy(b).into_owned()),
            _ => None,
        }
    }
    pub fn as_bytes(&self) -> Option<&[u8]> {
        match self {
            Value::Bytes(b) => Some(b),
            _ => None,
        }
    }
    /// Decode a nested message.
    pub fn as_message(&self) -> Option<Message> {
        match self {
            Value::Bytes(b) => Message::decode(b).ok(),
            _ => None,
        }
    }
}

/// A decoded message: field numbers with every occurrence, in wire order.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Message {
    pub fields: Vec<(u32, Value)>,
}

/// Wire types.
const WT_VARINT: u64 = 0;
const WT_FIXED64: u64 = 1;
const WT_BYTES: u64 = 2;
const WT_FIXED32: u64 = 5;

pub fn put_varint(out: &mut Vec<u8>, mut v: u64) {
    loop {
        let b = (v & 0x7F) as u8;
        v >>= 7;
        if v == 0 {
            out.push(b);
            break;
        }
        out.push(b | 0x80);
    }
}

pub fn get_varint(data: &[u8], pos: &mut usize) -> Result<u64, String> {
    let mut result: u64 = 0;
    let mut shift = 0;
    loop {
        let b = *data.get(*pos).ok_or("truncated varint")?;
        *pos += 1;
        if shift >= 64 {
            return Err("varint too long".into());
        }
        result |= ((b & 0x7F) as u64) << shift;
        if b & 0x80 == 0 {
            return Ok(result);
        }
        shift += 7;
    }
}

pub fn zigzag_encode(v: i64) -> u64 {
    ((v << 1) ^ (v >> 63)) as u64
}

pub fn zigzag_decode(v: u64) -> i64 {
    ((v >> 1) as i64) ^ -((v & 1) as i64)
}

impl Message {
    pub fn new() -> Message {
        Message::default()
    }

    pub fn decode(data: &[u8]) -> Result<Message, String> {
        let mut pos = 0;
        let mut fields = Vec::new();
        while pos < data.len() {
            let tag = get_varint(data, &mut pos)?;
            let (number, wire) = (tag >> 3, tag & 7);
            if number == 0 {
                return Err("field number 0".into());
            }
            let value = match wire {
                WT_VARINT => Value::Varint(get_varint(data, &mut pos)?),
                WT_FIXED64 => {
                    let end = pos + 8;
                    let b: [u8; 8] = data.get(pos..end).ok_or("truncated fixed64")?.try_into().unwrap();
                    pos = end;
                    Value::Fixed64(u64::from_le_bytes(b))
                }
                WT_BYTES => {
                    let len = get_varint(data, &mut pos)? as usize;
                    let end = pos.checked_add(len).ok_or("length overflow")?;
                    let b = data.get(pos..end).ok_or("truncated bytes")?.to_vec();
                    pos = end;
                    Value::Bytes(b)
                }
                WT_FIXED32 => {
                    let end = pos + 4;
                    let b: [u8; 4] = data.get(pos..end).ok_or("truncated fixed32")?.try_into().unwrap();
                    pos = end;
                    Value::Fixed32(u32::from_le_bytes(b))
                }
                other => return Err(format!("unsupported wire type {other}")),
            };
            fields.push((number as u32, value));
        }
        Ok(Message { fields })
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut out = Vec::new();
        for (number, value) in &self.fields {
            let wire = match value {
                Value::Varint(_) => WT_VARINT,
                Value::Fixed64(_) => WT_FIXED64,
                Value::Bytes(_) => WT_BYTES,
                Value::Fixed32(_) => WT_FIXED32,
            };
            put_varint(&mut out, ((*number as u64) << 3) | wire);
            match value {
                Value::Varint(v) => put_varint(&mut out, *v),
                Value::Fixed64(v) => out.extend_from_slice(&v.to_le_bytes()),
                Value::Fixed32(v) => out.extend_from_slice(&v.to_le_bytes()),
                Value::Bytes(b) => {
                    put_varint(&mut out, b.len() as u64);
                    out.extend_from_slice(b);
                }
            }
        }
        out
    }

    pub fn get(&self, number: u32) -> Option<&Value> {
        self.fields.iter().find(|(n, _)| *n == number).map(|(_, v)| v)
    }

    pub fn get_all(&self, number: u32) -> Vec<&Value> {
        self.fields.iter().filter(|(n, _)| *n == number).map(|(_, v)| v).collect()
    }

    pub fn set(&mut self, number: u32, value: Value) {
        self.fields.retain(|(n, _)| *n != number);
        self.fields.push((number, value));
    }

    pub fn push(&mut self, number: u32, value: Value) {
        self.fields.push((number, value));
    }

    pub fn has(&self, number: u32) -> bool {
        self.fields.iter().any(|(n, _)| *n == number)
    }

    // ---- typed helpers (field numbers) ----
    pub fn get_i32(&self, n: u32) -> Option<i32> {
        self.get(n).and_then(Value::as_i32)
    }
    pub fn get_i64(&self, n: u32) -> Option<i64> {
        self.get(n).and_then(Value::as_i64)
    }
    pub fn get_u64(&self, n: u32) -> Option<u64> {
        self.get(n).and_then(Value::as_u64)
    }
    pub fn get_bool(&self, n: u32) -> Option<bool> {
        self.get(n).and_then(Value::as_bool)
    }
    pub fn get_sint(&self, n: u32) -> Option<i64> {
        self.get(n).and_then(Value::as_u64).map(zigzag_decode)
    }
    pub fn get_str(&self, n: u32) -> Option<String> {
        self.get(n).and_then(Value::as_str)
    }
    pub fn get_bytes(&self, n: u32) -> Option<&[u8]> {
        self.get(n).and_then(Value::as_bytes)
    }
    pub fn get_msg(&self, n: u32) -> Option<Message> {
        self.get(n).and_then(Value::as_message)
    }
    pub fn get_msgs(&self, n: u32) -> Vec<Message> {
        self.get_all(n).into_iter().filter_map(Value::as_message).collect()
    }
    /// Repeated scalars: packed (one bytes field of varints) or unpacked.
    pub fn get_packed_varints(&self, n: u32) -> Vec<u64> {
        let mut out = Vec::new();
        for v in self.get_all(n) {
            match v {
                Value::Varint(x) => out.push(*x),
                Value::Bytes(b) => {
                    let mut pos = 0;
                    while pos < b.len() {
                        match get_varint(b, &mut pos) {
                            Ok(x) => out.push(x),
                            Err(_) => break,
                        }
                    }
                }
                _ => {}
            }
        }
        out
    }

    pub fn set_i32(&mut self, n: u32, v: i32) {
        self.set(n, Value::Varint(v as i64 as u64));
    }
    pub fn set_i64(&mut self, n: u32, v: i64) {
        self.set(n, Value::Varint(v as u64));
    }
    pub fn set_u64(&mut self, n: u32, v: u64) {
        self.set(n, Value::Varint(v));
    }
    pub fn set_bool(&mut self, n: u32, v: bool) {
        self.set(n, Value::Varint(v as u64));
    }
    pub fn set_sint(&mut self, n: u32, v: i64) {
        self.set(n, Value::Varint(zigzag_encode(v)));
    }
    pub fn set_str(&mut self, n: u32, v: &str) {
        self.set(n, Value::Bytes(v.as_bytes().to_vec()));
    }
    pub fn set_msg(&mut self, n: u32, m: &Message) {
        self.set(n, Value::Bytes(m.encode()));
    }
    pub fn push_msg(&mut self, n: u32, m: &Message) {
        self.push(n, Value::Bytes(m.encode()));
    }
    pub fn set_packed_varints(&mut self, n: u32, vs: &[u64]) {
        let mut b = Vec::new();
        for v in vs {
            put_varint(&mut b, *v);
        }
        self.set(n, Value::Bytes(b));
    }
}

/// Scalar field types of the protocol buffers spec.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum FieldType {
    Double,
    Float,
    Int64,
    Uint64,
    Int32,
    Fixed64,
    Fixed32,
    Bool,
    String,
    Group,
    Message,
    Bytes,
    Uint32,
    Enum,
    Sfixed32,
    Sfixed64,
    Sint32,
    Sint64,
}

impl FieldType {
    pub fn wire(&self) -> u64 {
        match self {
            FieldType::Int32 | FieldType::Int64 | FieldType::Uint32 | FieldType::Uint64 | FieldType::Sint32 | FieldType::Sint64 | FieldType::Bool | FieldType::Enum => WT_VARINT,
            FieldType::Fixed64 | FieldType::Sfixed64 | FieldType::Double => WT_FIXED64,
            FieldType::Fixed32 | FieldType::Sfixed32 | FieldType::Float => WT_FIXED32,
            _ => WT_BYTES,
        }
    }
}

#[derive(Clone, Debug)]
pub struct FieldDesc {
    pub number: u32,
    pub name: &'static str,
    pub ty: FieldType,
    pub repeated: bool,
    /// Nested message type name when `ty` is `Message`.
    pub type_name: &'static str,
}

#[derive(Clone, Debug)]
pub struct MessageDesc {
    pub name: &'static str,
    pub fields: &'static [FieldDesc],
}

impl MessageDesc {
    pub fn field(&self, number: u32) -> Option<&FieldDesc> {
        self.fields.iter().find(|f| f.number == number)
    }

    /// Read a field by name into a plain value (nested messages stay
    /// undecoded bytes so callers decide what to decode).
    pub fn get<'m>(&self, msg: &'m Message, name: &str) -> Option<&'m Value> {
        self.fields.iter().find(|f| f.name == name).and_then(|f| msg.get(f.number))
    }

    /// Encode `text` values ("key=value" per line, message fields as
    /// `key=<hex>`) — a small text format for tests and debugging.
    pub fn parse_text(&self, text: &str) -> Result<Message, String> {
        let mut msg = Message::new();
        for line in text.lines().map(str::trim).filter(|l| !l.is_empty() && !l.starts_with('#')) {
            let (key, value) = line.split_once('=').ok_or_else(|| format!("bad line {line:?}"))?;
            let key = key.trim();
            let f = self.fields.iter().find(|f| f.name == key).ok_or_else(|| format!("unknown field {key:?}"))?;
            let v = parse_scalar(f.ty, value.trim())?;
            if f.repeated {
                msg.push(f.number, v);
            } else {
                msg.set(f.number, v);
            }
        }
        Ok(msg)
    }
}

fn parse_scalar(ty: FieldType, text: &str) -> Result<Value, String> {
    Ok(match ty {
        FieldType::Bool => Value::Varint(if text.eq_ignore_ascii_case("true") || text == "1" { 1 } else { 0 }),
        FieldType::String => Value::Bytes(text.as_bytes().to_vec()),
        FieldType::Bytes | FieldType::Message => Value::Bytes(hex_decode(text)?),
        FieldType::Float => Value::Fixed32(text.parse::<f32>().map_err(|e| e.to_string())?.to_bits()),
        FieldType::Double => Value::Fixed64(text.parse::<f64>().map_err(|e| e.to_string())?.to_bits()),
        FieldType::Fixed32 | FieldType::Sfixed32 => Value::Fixed32(text.parse::<u32>().map_err(|e| e.to_string())?),
        FieldType::Fixed64 | FieldType::Sfixed64 => Value::Fixed64(text.parse::<u64>().map_err(|e| e.to_string())?),
        FieldType::Uint32 | FieldType::Uint64 => Value::Varint(text.parse::<u64>().map_err(|e| e.to_string())?),
        FieldType::Sint32 | FieldType::Sint64 => Value::Varint(zigzag_encode(text.parse::<i64>().map_err(|e| e.to_string())?)),
        FieldType::Int32 => Value::Varint(text.parse::<i32>().map_err(|e| e.to_string())? as i64 as u64),
        FieldType::Int64 | FieldType::Enum => Value::Varint(text.parse::<i64>().map_err(|e| e.to_string())? as u64),
        FieldType::Group => return Err("groups are not supported".into()),
    })
}

pub fn hex_decode(text: &str) -> Result<Vec<u8>, String> {
    let clean: String = text.chars().filter(|c| !c.is_whitespace()).collect();
    if clean.len() % 2 != 0 {
        return Err("odd hex length".into());
    }
    (0..clean.len()).step_by(2).map(|i| u8::from_str_radix(&clean[i..i + 2], 16).map_err(|e| e.to_string())).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn varints_round_trip() {
        for v in [0u64, 1, 127, 128, 300, u32::MAX as u64, u64::MAX] {
            let mut b = Vec::new();
            put_varint(&mut b, v);
            let mut pos = 0;
            assert_eq!(get_varint(&b, &mut pos).unwrap(), v);
            assert_eq!(pos, b.len());
        }
        let mut b = Vec::new();
        put_varint(&mut b, 300);
        assert_eq!(b, [0xAC, 0x02]);
        assert!(get_varint(&[0x80], &mut 0).is_err());
        assert_eq!(zigzag_decode(zigzag_encode(-1)), -1);
        assert_eq!(zigzag_decode(zigzag_encode(i64::MIN)), i64::MIN);
        assert_eq!(zigzag_encode(0), 0);
        assert_eq!(zigzag_encode(-1), 1);
        assert_eq!(zigzag_encode(1), 2);
    }

    #[test]
    fn wire_round_trip_keeps_unknown_fields() {
        // from the protobuf docs: message Test2 { optional string b = 2; } "testing"
        let docs = [0x12, 0x07, b't', b'e', b's', b't', b'i', b'n', b'g'];
        let m = Message::decode(&docs).unwrap();
        assert_eq!(m.get_str(2).as_deref(), Some("testing"));
        assert_eq!(m.encode(), docs);
        // an unknown field (fixed64 #3) survives a decode / encode cycle
        let mut with_unknown = docs.to_vec();
        with_unknown.extend_from_slice(&[0x19, 1, 2, 3, 4, 5, 6, 7, 8]);
        let m = Message::decode(&with_unknown).unwrap();
        assert_eq!(m.get(3), Some(&Value::Fixed64(0x0807060504030201)));
        assert_eq!(m.encode(), with_unknown);
        // truncated input is an error, not a panic
        assert!(Message::decode(&[0x12, 0x07, b'a']).is_err());
        assert!(Message::decode(&[0x08]).is_err());
        assert!(Message::decode(&[0x0F]).is_err());
    }

    #[test]
    fn typed_helpers_and_nesting() {
        #[allow(dead_code)]
        const INNER: MessageDesc = MessageDesc { name: "Inner", fields: &[FieldDesc { number: 1, name: "x", ty: FieldType::Sint32, repeated: false, type_name: "" }, FieldDesc { number: 2, name: "tag", ty: FieldType::String, repeated: false, type_name: "" }] };
        const OUTER: MessageDesc = MessageDesc {
            name: "Outer",
            fields: &[
                FieldDesc { number: 1, name: "id", ty: FieldType::Int64, repeated: false, type_name: "" },
                FieldDesc { number: 2, name: "flag", ty: FieldType::Bool, repeated: false, type_name: "" },
                FieldDesc { number: 3, name: "inner", ty: FieldType::Message, repeated: false, type_name: "Inner" },
                FieldDesc { number: 4, name: "scores", ty: FieldType::Sint32, repeated: true, type_name: "" },
                FieldDesc { number: 5, name: "ratio", ty: FieldType::Double, repeated: false, type_name: "" },
                FieldDesc { number: 6, name: "items", ty: FieldType::Message, repeated: true, type_name: "Inner" },
            ],
        };
        let mut inner = Message::new();
        inner.set_sint(1, -5);
        inner.set_str(2, "odd");
        let mut inner2 = Message::new();
        inner2.set_sint(1, 7);
        inner2.set_str(2, "even");
        let mut outer = Message::new();
        outer.set_i64(1, -1234567890123);
        outer.set_bool(2, true);
        outer.set_msg(3, &inner);
        outer.set_packed_varints(4, &[zigzag_encode(-1), zigzag_encode(0), zigzag_encode(1)]);
        outer.set(5, Value::Fixed64(0.5f64.to_bits()));
        outer.push_msg(6, &inner);
        outer.push_msg(6, &inner2);
        let bytes = outer.encode();
        let back = Message::decode(&bytes).unwrap();
        assert_eq!(back.get_i64(1), Some(-1234567890123));
        assert_eq!(back.get_bool(2), Some(true));
        assert_eq!(back.get_msg(3).unwrap().get_sint(1), Some(-5));
        assert_eq!(back.get_packed_varints(4), vec![1, 0, 2]);
        assert_eq!(back.get(5), Some(&Value::Fixed64(0.5f64.to_bits())));
        assert_eq!(back.get_msgs(6).len(), 2);
        assert_eq!(back.get_msgs(6)[1].get_str(2).as_deref(), Some("even"));
        // by name
        assert_eq!(OUTER.get(&back, "id").and_then(Value::as_i64), Some(-1234567890123));
        assert!(OUTER.field(99).is_none());
        assert_eq!(OUTER.field(3).map(|f| f.type_name), Some("Inner"));
    }

    #[test]
    fn text_format() {
        const M: MessageDesc = MessageDesc {
            name: "Login",
            fields: &[
                FieldDesc { number: 1, name: "uin", ty: FieldType::Int64, repeated: false, type_name: "" },
                FieldDesc { number: 2, name: "name", ty: FieldType::String, repeated: false, type_name: "" },
                FieldDesc { number: 3, name: "ok", ty: FieldType::Bool, repeated: false, type_name: "" },
                FieldDesc { number: 4, name: "blob", ty: FieldType::Bytes, repeated: false, type_name: "" },
            ],
        };
        let m = M.parse_text("# comment\nuin = 42\nname = mini\nok = true\nblob = 00ff\n").unwrap();
        assert_eq!(m.get_i64(1), Some(42));
        assert_eq!(m.get_str(2).as_deref(), Some("mini"));
        assert_eq!(m.get_bool(3), Some(true));
        assert_eq!(m.get_bytes(4), Some(&[0u8, 0xFF][..]));
        assert!(M.parse_text("nope = 1").is_err());
        assert!(M.parse_text("uin").is_err());
        assert!(M.parse_text("blob = abc").is_err());
        assert!(hex_decode("0z").is_err());
    }
}
