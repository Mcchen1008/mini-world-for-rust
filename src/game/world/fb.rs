//! Minimal FlatBuffers builder with the exact semantics of the FlatBuffers
//! 1.6.0 `FlatBufferBuilder` the original engine links (`libAppPlayJNI.so`,
//! `FBSave::CreateChunkSave`): the chunk save is written through it, and the
//! original reader is picky about nothing but the format — but we want the
//! bytes we write to be the bytes the original would have written, so the
//! builder reproduces its alignment, field-tracking and vtable de-duplication
//! rule for rule.
//!
//! The buffer grows downward: everything is appended to `buf` and the final
//! byte array is the reverse. A "size" is therefore a position measured from
//! the end of the finished buffer (`final offset = len - size`).

#[derive(Default)]
pub struct FbBuilder {
    buf: Vec<u8>,
    minalign: u32,
    /// Positions (sizes) of the vtables written so far, for de-duplication.
    vtables: Vec<u32>,
    /// `(size after the element was pushed, vtable offset)` per table field.
    fields: Vec<(u32, u16)>,
}

impl FbBuilder {
    pub fn new() -> FbBuilder {
        FbBuilder { buf: Vec::with_capacity(1 << 16), minalign: 1, vtables: Vec::new(), fields: Vec::new() }
    }

    pub fn size(&self) -> u32 {
        self.buf.len() as u32
    }

    fn track_min_align(&mut self, alignment: u32) {
        if self.minalign < alignment {
            self.minalign = alignment;
        }
    }

    fn fill(&mut self, n: u32) {
        self.buf.resize(self.buf.len() + n as usize, 0);
    }

    /// `PaddingBytes(size, alignment)`: bytes needed to make `size` a multiple.
    fn padding(size: u32, alignment: u32) -> u32 {
        size.wrapping_neg() & (alignment - 1)
    }

    /// `Align(elem_size)`
    pub fn align(&mut self, alignment: u32) {
        self.track_min_align(alignment);
        let pad = Self::padding(self.size(), alignment);
        self.fill(pad);
    }

    /// `PreAlign(len, alignment)`: the end of the coming `len` bytes is aligned.
    fn pre_align(&mut self, len: u32, alignment: u32) {
        self.track_min_align(alignment);
        let pad = Self::padding(self.size() + len, alignment);
        self.fill(pad);
    }

    /// `buf` holds the elements in push order with every element's bytes
    /// reversed, so that reversing the whole vector at the end yields the
    /// little-endian memory image the original builder produces.
    fn push_bytes(&mut self, bytes: &[u8]) {
        self.buf.extend(bytes.iter().rev());
    }

    pub fn push_u8(&mut self, v: u8) {
        self.align(1);
        self.push_bytes(&[v]);
    }
    pub fn push_u16(&mut self, v: u16) {
        self.align(2);
        self.push_bytes(&v.to_le_bytes());
    }
    pub fn push_u32(&mut self, v: u32) {
        self.align(4);
        self.push_bytes(&v.to_le_bytes());
    }

    /// `StartVector(len, elemsize)`.
    pub fn start_vector(&mut self, len: u32, elemsize: u32) {
        let total = len * elemsize;
        self.pre_align(total, 4);
        self.pre_align(total, elemsize);
    }

    /// `EndVector(len)`: pushes the length, returns the vector position.
    pub fn end_vector(&mut self, len: u32) -> u32 {
        self.push_u32(len);
        self.size()
    }

    /// `ReferTo(off)`: relative offset from the next u32 to `off`.
    pub fn refer_to(&mut self, off: u32) -> u32 {
        if off > self.size() {
            return 0;
        }
        self.align(4);
        self.size() + 4 - off
    }

    fn add(&mut self, voffset: u16, push: impl FnOnce(&mut Self)) {
        push(self);
        self.fields.push((self.size(), voffset));
    }

    pub fn add_u8(&mut self, voffset: u16, value: u8, def: u8) {
        if value != def {
            self.add(voffset, |b| b.push_u8(value));
        }
    }
    pub fn add_u16(&mut self, voffset: u16, value: u16, def: u16) {
        if value != def {
            self.add(voffset, |b| b.push_u16(value));
        }
    }
    pub fn add_i16(&mut self, voffset: u16, value: i16, def: i16) {
        if value != def {
            self.add(voffset, |b| b.push_u16(value as u16));
        }
    }
    pub fn add_u32(&mut self, voffset: u16, value: u32, def: u32) {
        if value != def {
            self.add(voffset, |b| b.push_u32(value));
        }
    }
    pub fn add_i32(&mut self, voffset: u16, value: i32, def: i32) {
        if value != def {
            self.add(voffset, |b| b.push_u32(value as u32));
        }
    }
    /// `AddOffset(voffset, off)`.
    pub fn add_offset(&mut self, voffset: u16, off: u32) {
        if off != 0 {
            let rel = self.refer_to(off);
            self.add(voffset, |b| b.push_u32(rel));
        }
    }

    /// An inline struct was pushed ending at `size_after` (`AddStruct`).
    pub fn track_struct(&mut self, size_after: u32, voffset: u16) {
        self.fields.push((size_after, voffset));
    }

    /// `StartTable()`: the position the table's soffset will get.
    pub fn start_table(&mut self) -> u32 {
        self.fields.clear();
        self.size()
    }

    /// Overwrites the `u16` that ends at size `pos` (`buf` is in push order,
    /// so size == index).
    fn put_u16_at(&mut self, pos: u32, value: u16) {
        let start = pos as usize - 2;
        for (i, b) in value.to_le_bytes().iter().rev().enumerate() {
            self.buf[start + i] = *b;
        }
    }
    fn put_u32_at(&mut self, pos: u32, value: u32) {
        let start = pos as usize - 4;
        for (i, b) in value.to_le_bytes().iter().rev().enumerate() {
            self.buf[start + i] = *b;
        }
    }
    /// The `len` bytes that end at size `pos`.
    fn bytes_at(&self, pos: u32, len: usize) -> &[u8] {
        &self.buf[pos as usize - len..pos as usize]
    }

    /// `EndTable(start, numfields)`: returns the table position.
    pub fn end_table(&mut self, start: u32, numfields: u16) -> u32 {
        // placeholder for the soffset to the vtable
        self.push_u32(0);
        let table_end = self.size();
        // the vtable: [vtable size][table size][field offsets…], zeroed
        self.align(2);
        let vt_len = (numfields as u32 + 2) * 2;
        self.fill(vt_len);
        let vt_pos = self.size();
        let fields = std::mem::take(&mut self.fields);
        self.put_u16_at(vt_pos, vt_len as u16);
        self.put_u16_at(vt_pos - 2, (table_end - start) as u16);
        for &(size_after, voffset) in &fields {
            let index = (voffset / 2 - 2) as u32;
            self.put_u16_at(vt_pos - 4 - 2 * index, (table_end - size_after) as u16);
        }
        // de-duplication: an identical vtable written earlier is reused
        let mut existing = None;
        if !self.vtables.is_empty() {
            // elements are stored byte-reversed, so the size word reads big-endian
            let mine = self.bytes_at(vt_pos, vt_len as usize).to_vec();
            for (i, &v) in self.vtables.iter().enumerate().rev() {
                let head = self.bytes_at(v, 2);
                let other_len = u16::from_be_bytes([head[0], head[1]]) as usize;
                if other_len == mine.len() && self.bytes_at(v, other_len) == mine.as_slice() {
                    existing = Some(i);
                    break;
                }
            }
        }
        let vtable_pos = match existing {
            Some(i) => {
                // drop our copy of the vtable
                let keep = self.buf.len() - vt_len as usize;
                self.buf.truncate(keep);
                self.vtables[i]
            }
            None => {
                self.vtables.push(vt_pos);
                vt_pos
            }
        };
        // soffset at the table start: vtable position − table position.
        // The format stores this as a signed offset: when an earlier vtable
        // is reused, it lies before the current table and the difference is
        // negative. Write its two's-complement bit pattern instead of
        // panicking on unsigned subtraction in overflow-checked builds
        // (debug/test builds, which are the default on Windows).
        self.put_u32_at(table_end, vtable_pos.wrapping_sub(table_end));
        table_end
    }

    /// `Finish(root)`.
    pub fn finish(mut self, root: u32) -> Vec<u8> {
        let align = self.minalign;
        self.pre_align(4, align);
        let rel = self.refer_to(root);
        self.push_u32(rel);
        let mut out = self.buf;
        out.reverse();
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn vectors_and_tables_round_trip() {
        let mut b = FbBuilder::new();
        b.start_vector(5, 1);
        for v in [1u8, 2, 3, 4, 5].into_iter().rev() {
            b.push_u8(v);
        }
        let vec = b.end_vector(5);
        let t = b.start_table();
        b.add_u8(4, 7, 0);
        b.add_offset(6, vec);
        b.add_u32(8, 0x11223344, 0);
        let table = b.end_table(t, 3);
        let out = b.finish(table);
        // the root uoffset at 0 points at the table
        let table_at = u32::from_le_bytes(out[0..4].try_into().unwrap()) as usize;
        assert_eq!(table_at, out.len() - table as usize);
        let soffset = i32::from_le_bytes(out[table_at..table_at + 4].try_into().unwrap());
        let vt = (table_at as i32 - soffset) as usize;
        assert_eq!(u16::from_le_bytes(out[vt..vt + 2].try_into().unwrap()), 10);
        // u8 + 3 pad + uoffset + u32 + soffset
        assert_eq!(u16::from_le_bytes(out[vt + 2..vt + 4].try_into().unwrap()), 16);
        let off = |i: usize| u16::from_le_bytes(out[vt + 4 + 2 * i..vt + 6 + 2 * i].try_into().unwrap()) as usize;
        assert_eq!(out[table_at + off(0)], 7);
        let voff = u32::from_le_bytes(out[table_at + off(1)..table_at + off(1) + 4].try_into().unwrap()) as usize;
        let v = table_at + off(1) + voff;
        assert_eq!(u32::from_le_bytes(out[v..v + 4].try_into().unwrap()), 5);
        assert_eq!(&out[v + 4..v + 9], &[1, 2, 3, 4, 5]);
        assert_eq!(u32::from_le_bytes(out[table_at + off(2)..table_at + off(2) + 4].try_into().unwrap()), 0x11223344);
    }

    #[test]
    fn identical_vtables_are_shared() {
        let mut b = FbBuilder::new();
        let mut tables = Vec::new();
        for i in 0..3u8 {
            // same padding before every table, so the tables really are alike
            b.align(4);
            let t = b.start_table();
            b.add_u8(4, i + 1, 0);
            tables.push(b.end_table(t, 1));
        }
        assert_eq!(b.vtables.len(), 1, "the three tables share one vtable");
        let out = b.finish(tables[2]);
        // every table's soffset resolves to the same (single) vtable
        let vt_pos = |table: u32| {
            let at = out.len() - table as usize;
            at as i32 - i32::from_le_bytes(out[at..at + 4].try_into().unwrap())
        };
        assert_eq!(vt_pos(tables[0]), vt_pos(tables[1]));
        assert_eq!(vt_pos(tables[1]), vt_pos(tables[2]));
    }
}
