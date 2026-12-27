#!/usr/bin/env python3
"""Generate src/util/gbk_table.rs: a compact GBK (CP936, 2-byte part) -> Unicode table.

35 of the game's csvdef tables and 13 of its Lua scripts are GBK encoded; the
original engine just passed bytes around, but a Rust port that renders text
needs to decode them. The table is derived from the host Python codec so it
matches the de-facto standard mapping.

Usage: gen_gbk_table.py <out_rs>
"""
import sys

out = sys.argv[1]
LEADS = list(range(0x81, 0xFF))            # 126 lead bytes
TRAILS = [t for t in range(0x40, 0xFF) if t != 0x7F]   # 189 trail bytes
rows = []
for lead in LEADS:
    row = []
    for trail in TRAILS:
        try:
            ch = bytes([lead, trail]).decode("gbk")
            cp = ord(ch)
        except UnicodeDecodeError:
            cp = 0
        row.append(cp if cp <= 0xFFFF else 0)
    rows.append(row)

with open(out, "w") as f:
    f.write("""//! GBK (CP936) double-byte to Unicode table (generated, do not edit).
//!
//! `GBK_TWO_BYTE[lead - 0x81][trail_index(trail)]` gives the Unicode scalar
//! (0 = undefined). Regenerate with `tools/gen_gbk_table.py`.

pub const GBK_LEAD_MIN: u8 = 0x81;
pub const GBK_LEAD_MAX: u8 = 0xFE;

#[inline]
pub fn trail_index(trail: u8) -> usize {
    // trails are 0x40..=0xFE without 0x7F
    if trail > 0x7F {
        (trail - 0x41) as usize
    } else {
        (trail - 0x40) as usize
    }
}

pub static GBK_TWO_BYTE: [[u16; 189]; 126] = [
""")
    for row in rows:
        f.write("    [" + ",".join("0x%04X" % cp for cp in row) + "],\n")
    f.write("];\n")
print("rows", len(rows), "mapped", sum(1 for r in rows for cp in r if cp))
