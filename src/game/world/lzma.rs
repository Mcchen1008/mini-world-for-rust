//! Raw LZMA1 codec (the LZMA SDK format: 5-byte properties header followed by
//! the range-coded stream, no end marker, uncompressed size known by the
//! caller). `Ogre::CompressTool` type 2 of the original engine is exactly
//! this (`LzmaCompress` / `LzmaUncompress` with a 5-byte property block), and
//! the chunk records of the region files use it with `lc = 3, lp = 0, pb = 2`.
//!
//! The decoder follows the reference algorithm; the encoder is a greedy
//! hash-chain matcher that writes a valid stream with the original's
//! properties. The stream it produces is not bit-identical to the SDK
//! encoder's (different match choices), which the format does not require:
//! every LZMA decoder — the original's included — reproduces the same bytes.

const NUM_STATES: usize = 12;
const POS_STATES_MAX: usize = 16;
const LEN_LOW_BITS: usize = 3;
const LEN_MID_BITS: usize = 3;
const LEN_HIGH_BITS: usize = 8;
const LEN_LOW_SYMBOLS: usize = 1 << LEN_LOW_BITS;
const LEN_MID_SYMBOLS: usize = 1 << LEN_MID_BITS;
const LEN_HIGH_SYMBOLS: usize = 1 << LEN_HIGH_BITS;
const MATCH_LEN_MIN: usize = 2;
const DIST_STATES: usize = 4;
const ALIGN_BITS: usize = 4;
const ALIGN_SIZE: usize = 1 << ALIGN_BITS;
const POS_SLOT_BITS: usize = 6;
const POS_SLOTS: usize = 1 << POS_SLOT_BITS;
const SPEC_POS: usize = POS_SLOTS * 115;
const TOP_VALUE: u32 = 1 << 24;
const PROB_INIT: u16 = 1024;
const MOVE_BITS: u32 = 5;

/// Properties from the 5-byte header.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Props {
    pub lc: u32,
    pub lp: u32,
    pub pb: u32,
    pub dict_size: u32,
}

impl Props {
    /// The properties the original chunk saver writes: level 0 defaults.
    pub const CHUNK: Props = Props { lc: 3, lp: 0, pb: 2, dict_size: 1 << 14 };

    pub fn parse(header: &[u8; 5]) -> Option<Props> {
        let d = header[0] as u32;
        if d >= 9 * 5 * 5 {
            return None;
        }
        let lc = d % 9;
        let rem = d / 9;
        let lp = rem % 5;
        let pb = rem / 5;
        let dict_size = u32::from_le_bytes([header[1], header[2], header[3], header[4]]);
        Some(Props { lc, lp, pb, dict_size: dict_size.max(0x1000) })
    }

    pub fn header(self) -> [u8; 5] {
        let mut h = [0u8; 5];
        h[0] = ((self.pb * 5 + self.lp) * 9 + self.lc) as u8;
        h[1..].copy_from_slice(&self.dict_size.to_le_bytes());
        h
    }
}

struct BitDecoder(Vec<u16>);

impl BitDecoder {
    fn new(n: usize) -> BitDecoder {
        BitDecoder(vec![PROB_INIT; n])
    }
}

struct RangeDecoder<'a> {
    data: &'a [u8],
    pos: usize,
    range: u32,
    code: u32,
}

impl<'a> RangeDecoder<'a> {
    fn new(data: &'a [u8]) -> RangeDecoder<'a> {
        let mut code = 0u32;
        let mut pos = 0;
        for _ in 0..5 {
            code = (code << 8) | *data.get(pos).unwrap_or(&0) as u32;
            pos += 1;
        }
        RangeDecoder { data, pos, range: u32::MAX, code }
    }

    #[inline]
    fn byte(&mut self) -> u8 {
        let b = *self.data.get(self.pos).unwrap_or(&0);
        self.pos += 1;
        b
    }

    #[inline]
    fn normalize(&mut self) {
        if self.range < TOP_VALUE {
            self.range <<= 8;
            self.code = (self.code << 8) | self.byte() as u32;
        }
    }

    #[inline]
    fn decode_bit(&mut self, prob: &mut u16) -> u32 {
        let bound = (self.range >> 11) * *prob as u32;
        let bit;
        if self.code < bound {
            *prob += (2048 - *prob) >> MOVE_BITS;
            self.range = bound;
            bit = 0;
        } else {
            *prob -= *prob >> MOVE_BITS;
            self.code -= bound;
            self.range -= bound;
            bit = 1;
        }
        self.normalize();
        bit
    }

    fn bit(&mut self, probs: &mut BitDecoder, i: usize) -> u32 {
        self.decode_bit(&mut probs.0[i])
    }

    fn bit_tree(&mut self, probs: &mut [u16], num_bits: usize) -> u32 {
        let mut m = 1usize;
        for _ in 0..num_bits {
            m = (m << 1) + self.decode_bit(&mut probs[m]) as usize;
        }
        m as u32 - (1 << num_bits)
    }

    fn bit_tree_reverse(&mut self, probs: &mut [u16], num_bits: usize) -> u32 {
        let mut m = 1usize;
        let mut sym = 0u32;
        for i in 0..num_bits {
            let b = self.decode_bit(&mut probs[m]) as usize;
            m = (m << 1) + b;
            sym |= (b as u32) << i;
        }
        sym
    }

    fn direct_bits(&mut self, count: usize) -> u32 {
        let mut res = 0u32;
        for _ in 0..count {
            self.range >>= 1;
            self.code = self.code.wrapping_sub(self.range);
            let t = 0u32.wrapping_sub(self.code >> 31);
            self.code = self.code.wrapping_add(self.range & t);
            self.normalize();
            res = (res << 1).wrapping_add(t.wrapping_add(1));
        }
        res
    }
}

/// Decode a raw LZMA1 stream (`data` without the 5-byte header) of exactly `out_size` bytes.
pub fn decode(props: Props, data: &[u8], out_size: usize) -> Option<Vec<u8>> {
    let lc = props.lc as usize;
    let lp = props.lp as usize;
    let pb = props.pb as usize;
    let literal_size = 0x300 << (lc + lp);
    let mut rd = RangeDecoder::new(data);
    let mut is_match = BitDecoder::new(NUM_STATES << POS_STATES_MAX);
    let mut is_rep = BitDecoder::new(NUM_STATES);
    let mut is_rep_g0 = BitDecoder::new(NUM_STATES);
    let mut is_rep_g1 = BitDecoder::new(NUM_STATES);
    let mut is_rep_g2 = BitDecoder::new(NUM_STATES);
    let mut is_rep0_long = BitDecoder::new(NUM_STATES << POS_STATES_MAX);
    let mut pos_slot = BitDecoder::new(1 << (POS_SLOT_BITS + DIST_STATES));
    let mut spec_pos = BitDecoder::new(SPEC_POS);
    let mut align = BitDecoder::new(ALIGN_SIZE);
    let mut literal = BitDecoder::new(literal_size);
    // as in the LZMA SDK: `[choice][choice2]` are two single contexts shared by
    // every pos-state, only the low/mid trees are per-pos-state
    let mut len_choice = BitDecoder::new(2);
    let mut len_low = BitDecoder::new(NUM_STATES * LEN_LOW_SYMBOLS);
    let mut len_mid = BitDecoder::new(NUM_STATES * LEN_MID_SYMBOLS);
    let mut len_high = BitDecoder::new(LEN_HIGH_SYMBOLS);
    let mut rep_len_choice = BitDecoder::new(2);
    let mut rep_len_low = BitDecoder::new(NUM_STATES * LEN_LOW_SYMBOLS);
    let mut rep_len_mid = BitDecoder::new(NUM_STATES * LEN_MID_SYMBOLS);
    let mut rep_len_high = BitDecoder::new(LEN_HIGH_SYMBOLS);

    let mut out = Vec::with_capacity(out_size);
    let mut state = 0usize;
    let mut reps = [0u32; 4];
    let pos_mask = (1u32 << pb) - 1;

    macro_rules! decode_len {
        ($choice:expr, $low:expr, $mid:expr, $high:expr, $pos_state:expr) => {{
            if rd.bit(&mut $choice, 0) == 0 {
                rd.bit_tree(&mut $low.0[$pos_state * LEN_LOW_SYMBOLS..], LEN_LOW_BITS)
            } else if rd.bit(&mut $choice, 1) == 0 {
                rd.bit_tree(&mut $mid.0[$pos_state * LEN_MID_SYMBOLS..], LEN_MID_BITS) + LEN_LOW_SYMBOLS as u32
            } else {
                rd.bit_tree(&mut $high.0, LEN_HIGH_BITS) + (LEN_LOW_SYMBOLS + LEN_MID_SYMBOLS) as u32
            }
        }};
    }

    while out.len() < out_size {
        let pos_state = out.len() as u32 & pos_mask;
        if rd.bit(&mut is_match, (state << POS_STATES_MAX) + pos_state as usize) == 0 {
            // literal
            let prev = if out.is_empty() { 0u8 } else { out[out.len() - 1] };
            let lit_state = (((out.len() as usize) & ((1 << lp) - 1)) << lc) + (prev as usize >> (8 - lc));
            let probs = &mut literal.0[lit_state * 0x300..];
            let mut sym = 1usize;
            if state >= 7 {
                let mut match_byte = out[out.len() - reps[0] as usize - 1] as usize;
                while sym < 0x100 {
                    let match_bit = (match_byte >> 7) & 1;
                    match_byte <<= 1;
                    let b = rd.decode_bit(&mut probs[((1 + match_bit) << 8) + sym]);
                    sym = (sym << 1) | b as usize;
                    if match_bit != b as usize {
                        break;
                    }
                }
            }
            while sym < 0x100 {
                sym = (sym << 1) | rd.decode_bit(&mut probs[sym]) as usize;
            }
            out.push((sym - 0x100) as u8);
            state = if state < 4 { 0 } else if state < 10 { state - 3 } else { state - 6 };
            continue;
        }
        let mut len;
        if rd.bit(&mut is_rep, state) == 1 {
            // repeated match
            if rd.bit(&mut is_rep_g0, state) == 0 {
                if rd.bit(&mut is_rep0_long, (state << POS_STATES_MAX) + pos_state as usize) == 0 {
                    state = if state < 7 { 9 } else { 11 };
                    // short rep: one byte from rep0
                    let dist = reps[0] as usize + 1;
                    let b = out[out.len() - dist];
                    out.push(b);
                    continue;
                }
            } else {
                let dist;
                if rd.bit(&mut is_rep_g1, state) == 0 {
                    dist = reps[1];
                } else {
                    if rd.bit(&mut is_rep_g2, state) == 0 {
                        dist = reps[2];
                    } else {
                        dist = reps[3];
                        reps[3] = reps[2];
                    }
                    reps[2] = reps[1];
                }
                reps[1] = reps[0];
                reps[0] = dist;
            }
            len = decode_len!(rep_len_choice, rep_len_low, rep_len_mid, rep_len_high, pos_state as usize);
            len += MATCH_LEN_MIN as u32;
            state = if state < 7 { 8 } else { 11 };
        } else {
            reps[3] = reps[2];
            reps[2] = reps[1];
            reps[1] = reps[0];
            len = decode_len!(len_choice, len_low, len_mid, len_high, pos_state as usize);
            len += MATCH_LEN_MIN as u32;
            state = if state < 7 { 7 } else { 10 };
            let len_state = (len as usize - MATCH_LEN_MIN).min(DIST_STATES - 1);
            let pos_slot_val = rd.bit_tree(&mut pos_slot.0[(len_state << POS_SLOT_BITS)..], POS_SLOT_BITS) as usize;
            if pos_slot_val < 4 {
                reps[0] = pos_slot_val as u32;
            } else {
                let footer = (pos_slot_val >> 1) - 1;
                let base = (2 | (pos_slot_val as u32 & 1)) << footer;
                let dist = if pos_slot_val < 14 {
                    base + rd.bit_tree_reverse(&mut spec_pos.0[(base as usize - pos_slot_val)..], footer)
                } else {
                    let direct = rd.direct_bits(footer - ALIGN_BITS) << ALIGN_BITS;
                    base + direct + rd.bit_tree_reverse(&mut align.0, ALIGN_BITS)
                };
                reps[0] = dist;
            }
        }
        let dist = reps[0] as usize + 1;
        if dist > out.len() || dist > props.dict_size as usize {
            return None;
        }
        for _ in 0..len {
            let b = out[out.len() - dist];
            out.push(b);
        }
    }
    Some(out)
}

// ---- encoder ----------------------------------------------------------------

struct RangeEncoder {
    low: u64,
    range: u32,
    cache: u8,
    cache_size: u64,
    out: Vec<u8>,
}

impl RangeEncoder {
    fn new() -> RangeEncoder {
        RangeEncoder { low: 0, range: u32::MAX, cache: 0, cache_size: 1, out: Vec::new() }
    }

    fn shift_low(&mut self) {
        if (self.low as u32) < 0xFF00_0000 || (self.low >> 32) != 0 {
            // the carry propagates through every pending 0xff byte (0xff + 1 = 0x00)
            let carry = (self.low >> 32) as u8;
            let mut c = self.cache;
            loop {
                self.out.push(c.wrapping_add(carry));
                c = 0xFF;
                self.cache_size -= 1;
                if self.cache_size == 0 {
                    break;
                }
            }
            self.cache = ((self.low >> 24) & 0xFF) as u8;
        }
        self.cache_size += 1;
        self.low = (self.low << 8) & 0xFFFF_FFFF;
    }

    #[inline]
    fn encode_bit(&mut self, prob: &mut u16, bit: u32) {
        let bound = (self.range >> 11) * *prob as u32;
        if bit == 0 {
            *prob += (2048 - *prob) >> MOVE_BITS;
            self.range = bound;
        } else {
            *prob -= *prob >> MOVE_BITS;
            self.low += bound as u64;
            self.range -= bound;
        }
        while self.range < TOP_VALUE {
            self.range <<= 8;
            self.shift_low();
        }
    }

    fn bit(&mut self, probs: &mut [u16], i: usize, bit: u32) {
        self.encode_bit(&mut probs[i], bit);
    }

    fn bit_tree(&mut self, probs: &mut [u16], num_bits: usize, value: u32) {
        let mut m = 1usize;
        for i in (0..num_bits).rev() {
            let b = ((value >> i) & 1) as usize;
            self.encode_bit(&mut probs[m], b as u32);
            m = (m << 1) | b;
        }
    }

    fn bit_tree_reverse(&mut self, probs: &mut [u16], num_bits: usize, value: u32) {
        let mut m = 1usize;
        for i in 0..num_bits {
            let b = ((value >> i) & 1) as usize;
            self.encode_bit(&mut probs[m], b as u32);
            m = (m << 1) | b;
        }
    }

    fn direct_bits(&mut self, value: u32, count: usize) {
        for i in (0..count).rev() {
            self.range >>= 1;
            if (value >> i) & 1 == 1 {
                self.low += self.range as u64;
            }
            while self.range < TOP_VALUE {
                self.range <<= 8;
                self.shift_low();
            }
        }
    }

    fn flush(mut self) -> Vec<u8> {
        for _ in 0..5 {
            self.shift_low();
        }
        self.out
    }
}

struct Probs {
    is_match: Vec<u16>,
    is_rep: Vec<u16>,
    is_rep_g0: Vec<u16>,
    is_rep_g1: Vec<u16>,
    is_rep_g2: Vec<u16>,
    is_rep0_long: Vec<u16>,
    pos_slot: Vec<u16>,
    spec_pos: Vec<u16>,
    align: Vec<u16>,
    literal: Vec<u16>,
    len_choice: Vec<u16>,
    len_low: Vec<u16>,
    len_mid: Vec<u16>,
    len_high: Vec<u16>,
    rep_len_choice: Vec<u16>,
    rep_len_low: Vec<u16>,
    rep_len_mid: Vec<u16>,
    rep_len_high: Vec<u16>,
}

impl Probs {
    fn new(lc: usize, lp: usize) -> Probs {
        let v = |n: usize| vec![PROB_INIT; n];
        Probs {
            is_match: v(NUM_STATES << POS_STATES_MAX),
            is_rep: v(NUM_STATES),
            is_rep_g0: v(NUM_STATES),
            is_rep_g1: v(NUM_STATES),
            is_rep_g2: v(NUM_STATES),
            is_rep0_long: v(NUM_STATES << POS_STATES_MAX),
            pos_slot: v(1 << (POS_SLOT_BITS + DIST_STATES)),
            spec_pos: v(SPEC_POS),
            align: v(ALIGN_SIZE),
            literal: v(0x300 << (lc + lp)),
            len_choice: v(2),
            len_low: v(NUM_STATES * LEN_LOW_SYMBOLS),
            len_mid: v(NUM_STATES * LEN_MID_SYMBOLS),
            len_high: v(LEN_HIGH_SYMBOLS),
            rep_len_choice: v(2),
            rep_len_low: v(NUM_STATES * LEN_LOW_SYMBOLS),
            rep_len_mid: v(NUM_STATES * LEN_MID_SYMBOLS),
            rep_len_high: v(LEN_HIGH_SYMBOLS),
        }
    }
}

/// Greedy hash-chain match finder over the data being compressed.
struct MatchFinder {
    head: Vec<u32>,
    prev: Vec<u32>,
    mask: usize,
    window: usize,
}

const HASH4_SIZE: usize = 1 << 20;
/// `head`/`prev` marker for "no candidate" (`u32::MAX`, the dict is capped well below it).
const NO_MATCH: usize = u32::MAX as usize;

impl MatchFinder {
    fn new(len: usize, dict_size: u32) -> MatchFinder {
        let size = len.max(1 << 12).next_power_of_two();
        MatchFinder { head: vec![u32::MAX; HASH4_SIZE], prev: vec![u32::MAX; size], mask: size - 1, window: dict_size as usize }
    }

    #[inline]
    fn hash4(v: u32) -> usize {
        ((v.wrapping_mul(0x9E37_79B1) >> 12) as usize) & (HASH4_SIZE - 1)
    }

    #[inline]
    fn word(data: &[u8], pos: usize) -> u32 {
        (data[pos] as u32) | ((data[pos + 1] as u32) << 8) | ((data[pos + 2] as u32) << 16) | ((data[pos + 3] as u32) << 24)
    }

    fn insert(&mut self, data: &[u8], pos: usize) {
        if pos + 4 <= data.len() {
            let h = Self::hash4(Self::word(data, pos));
            self.prev[pos & self.mask] = self.head[h];
            self.head[h] = pos as u32;
        }
    }

    /// Longest match for `pos` (length ≥ 2, distance ≥ 1); `pos` is inserted.
    fn find(&mut self, data: &[u8], pos: usize, max_len: usize, depth: usize) -> Option<(usize, u32)> {
        self.insert(data, pos);
        if pos + 4 > data.len() {
            return None;
        }
        let mut best_len = 0usize;
        let mut best_dist = 0u32;
        let limit = pos.saturating_sub(self.window);
        let mut cand = self.prev[pos & self.mask] as usize;
        let mut chain = depth;
        let max_len = max_len.min(data.len() - pos);
        while cand != NO_MATCH && cand >= limit && chain > 0 {
            chain -= 1;
            let dist = (pos - cand) as u32;
            let mut l = 0;
            while l < max_len && data[cand + l] == data[pos + l] {
                l += 1;
            }
            if l > best_len {
                best_len = l;
                best_dist = dist;
            }
            if best_len >= max_len {
                break;
            }
            cand = self.prev[cand & self.mask] as usize;
        }
        // a two-byte match is only worth it at a short distance
        if best_len >= MATCH_LEN_MIN + 1 || (best_len == MATCH_LEN_MIN && best_dist < 0x80) {
            Some((best_len, best_dist))
        } else {
            None
        }
    }
}

fn encode_len(re: &mut RangeEncoder, p: &mut Probs, rep: bool, pos_state: usize, len: usize) {
    let (choice, low, mid, high) = if rep { (&mut p.rep_len_choice, &mut p.rep_len_low, &mut p.rep_len_mid, &mut p.rep_len_high) } else { (&mut p.len_choice, &mut p.len_low, &mut p.len_mid, &mut p.len_high) };
    let l = len - MATCH_LEN_MIN;
    if l < LEN_LOW_SYMBOLS {
        re.bit(choice, 0, 0);
        re.bit_tree(&mut low[pos_state * LEN_LOW_SYMBOLS..], LEN_LOW_BITS, l as u32);
    } else {
        re.bit(choice, 0, 1);
        if l < LEN_LOW_SYMBOLS + LEN_MID_SYMBOLS {
            re.bit(choice, 1, 0);
            re.bit_tree(&mut mid[pos_state * LEN_MID_SYMBOLS..], LEN_MID_BITS, (l - LEN_LOW_SYMBOLS) as u32);
        } else {
            re.bit(choice, 1, 1);
            re.bit_tree(high, LEN_HIGH_BITS, (l - LEN_LOW_SYMBOLS - LEN_MID_SYMBOLS) as u32);
        }
    }
}

/// Encode the position of a match whose 0-based distance is `dist` (so the
/// source byte is `dist + 1` bytes back, like `reps[]`).
fn encode_dist(re: &mut RangeEncoder, p: &mut Probs, len: usize, dist: u32) {
    let len_state = (len - MATCH_LEN_MIN).min(DIST_STATES - 1);
    // slot = 2·floor(log2 dist) + ((dist >> (floor(log2 dist) - 1)) & 1); 0..3 are their own slots
    let slot = if dist < 4 {
        dist as usize
    } else {
        // Only computed here: for dist 0 (a distance of one byte) the bit
        // length is zero, which would underflow before being discarded.
        let high = 31 - dist.leading_zeros() as usize;
        (high << 1) + ((dist >> (high - 1)) & 1) as usize
    };
    re.bit_tree(&mut p.pos_slot[(len_state << POS_SLOT_BITS)..], POS_SLOT_BITS, slot as u32);
    if slot < 4 {
        return;
    }
    let footer = (slot >> 1) - 1;
    let base = (2 | (slot as u32 & 1)) << footer;
    let rest = dist - base;
    if slot < 14 {
        re.bit_tree_reverse(&mut p.spec_pos[(base as usize - slot)..], footer, rest);
    } else {
        re.direct_bits(rest >> ALIGN_BITS, footer - ALIGN_BITS);
        re.bit_tree_reverse(&mut p.align, ALIGN_BITS, rest & (ALIGN_SIZE as u32 - 1));
    }
}

fn encode_literal(re: &mut RangeEncoder, p: &mut Probs, lc: usize, lp: usize, pos: usize, prev: u8, byte: u8, match_byte: Option<u8>) {
    let lit_state = ((pos & ((1 << lp) - 1)) << lc) + (prev as usize >> (8 - lc));
    let probs = &mut p.literal[lit_state * 0x300..];
    let level = |sym: usize| (usize::BITS - 1 - sym.leading_zeros()) as i32;
    let mut sym = 1usize;
    if let Some(mb) = match_byte {
        let mut mb = mb as usize;
        while sym < 0x100 {
            let bit = ((byte >> (7 - level(sym))) & 1) as u32;
            let match_bit = ((mb >> 7) & 1) as u32;
            mb = (mb << 1) & 0xFF;
            re.encode_bit(&mut probs[((1 + match_bit as usize) << 8) + sym], bit);
            sym = (sym << 1) | bit as usize;
            if match_bit != bit {
                break;
            }
        }
    }
    while sym < 0x100 {
        let bit = ((byte >> (7 - level(sym))) & 1) as u32;
        re.encode_bit(&mut probs[sym], bit);
        sym = (sym << 1) | bit as usize;
    }
}

/// Length of a match at `distance` (1-based) starting at `pos`.
fn rep_len(data: &[u8], pos: usize, distance: usize, max_len: usize) -> usize {
    if distance > pos {
        return 0;
    }
    let max_len = max_len.min(data.len() - pos);
    let mut l = 0;
    while l < max_len && data[pos + l - distance] == data[pos + l] {
        l += 1;
    }
    l
}

/// Longest length the length coder can express.
const LEN_MAX: usize = MATCH_LEN_MIN + LEN_LOW_SYMBOLS + LEN_MID_SYMBOLS + LEN_HIGH_SYMBOLS - 1;

/// Compress `data` into a raw LZMA1 stream with the given properties.
pub fn encode(props: Props, data: &[u8]) -> Vec<u8> {
    let (lc, lp, pb) = (props.lc as usize, props.lp as usize, props.pb as usize);
    let mut re = RangeEncoder::new();
    let mut p = Probs::new(lc, lp);
    let mut finder = MatchFinder::new(data.len(), props.dict_size);
    let mut state = 0usize;
    let mut reps = [0u32; 4];
    let pos_mask = (1usize << pb) - 1;
    let n = data.len();
    let mut i = 0usize;
    while i < n {
        let pos_state = i & pos_mask;
        // the length coder tops out at 2 + 8 + 8 + 255
        let max_len = (n - i).min(LEN_MAX);
        let rep0_len = rep_len(data, i, reps[0] as usize + 1, max_len);
        let (m_len, m_dist) = match finder.find(data, i, max_len, 48) {
            Some((l, d)) => (l, d),
            None => (0, 0),
        };
        let matched = state >= 7 && (reps[0] as usize) < i;
        if rep0_len >= MATCH_LEN_MIN && rep0_len + 1 >= m_len {
            re.bit(&mut p.is_match, (state << POS_STATES_MAX) + pos_state, 1);
            re.bit(&mut p.is_rep, state, 1);
            re.bit(&mut p.is_rep_g0, state, 0);
            re.bit(&mut p.is_rep0_long, (state << POS_STATES_MAX) + pos_state, 1);
            encode_len(&mut re, &mut p, true, pos_state, rep0_len);
            state = if state < 7 { 8 } else { 11 };
            for k in 1..rep0_len {
                finder.insert(data, i + k);
            }
            i += rep0_len;
            continue;
        }
        if m_len >= MATCH_LEN_MIN {
            let dist0 = m_dist - 1;
                re.bit(&mut p.is_match, (state << POS_STATES_MAX) + pos_state, 1);
            match reps.iter().position(|&r| r == dist0) {
                Some(1) => {
                    re.bit(&mut p.is_rep, state, 1);
                    re.bit(&mut p.is_rep_g0, state, 1);
                    re.bit(&mut p.is_rep_g1, state, 0);
                    reps.swap(0, 1);
                    encode_len(&mut re, &mut p, true, pos_state, m_len);
                    state = if state < 7 { 8 } else { 11 };
                }
                Some(2) => {
                    re.bit(&mut p.is_rep, state, 1);
                    re.bit(&mut p.is_rep_g0, state, 1);
                    re.bit(&mut p.is_rep_g1, state, 1);
                    re.bit(&mut p.is_rep_g2, state, 0);
                    reps[2] = reps[1];
                    reps[1] = reps[0];
                    reps[0] = dist0;
                    encode_len(&mut re, &mut p, true, pos_state, m_len);
                    state = if state < 7 { 8 } else { 11 };
                }
                Some(3) => {
                    re.bit(&mut p.is_rep, state, 1);
                    re.bit(&mut p.is_rep_g0, state, 1);
                    re.bit(&mut p.is_rep_g1, state, 1);
                    re.bit(&mut p.is_rep_g2, state, 1);
                    reps[3] = reps[2];
                    reps[2] = reps[1];
                    reps[1] = reps[0];
                    reps[0] = dist0;
                    encode_len(&mut re, &mut p, true, pos_state, m_len);
                    state = if state < 7 { 8 } else { 11 };
                }
                _ => {
                    re.bit(&mut p.is_rep, state, 0);
                    encode_len(&mut re, &mut p, false, pos_state, m_len);
                    encode_dist(&mut re, &mut p, m_len, dist0);
                    reps[3] = reps[2];
                    reps[2] = reps[1];
                    reps[1] = reps[0];
                    reps[0] = dist0;
                    state = if state < 7 { 7 } else { 10 };
                }
            }
            for k in 1..m_len {
                finder.insert(data, i + k);
            }
            i += m_len;
            continue;
        }
        // literal
        re.bit(&mut p.is_match, (state << POS_STATES_MAX) + pos_state, 0);
        let prev = if i == 0 { 0 } else { data[i - 1] };
        let match_byte = if matched { Some(data[i - reps[0] as usize - 1]) } else { None };
        encode_literal(&mut re, &mut p, lc, lp, i, prev, data[i], match_byte);
        state = if state < 4 { 0 } else if state < 10 { state - 3 } else { state - 6 };
        i += 1;
    }
    re.flush()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn round_trip(data: &[u8]) {
        let mut stream = Props::CHUNK.header().to_vec();
        stream.extend(encode(Props::CHUNK, data));
        let body = &stream[5..];
        let out = decode(Props::CHUNK, body, data.len()).expect("decodes");
        assert_eq!(out, data, "round trip of {} bytes", data.len());
        // even incompressible input stays well under 1.5 bytes per byte
        assert!(stream.len() < data.len() + data.len() / 2 + 16, "{} bytes -> {} byte stream", data.len(), stream.len());
    }

    #[test]
    fn round_trips() {
        round_trip(b"");
        round_trip(b"a");
        round_trip(b"hello hello hello hello hello");
        let mut big = Vec::new();
        for i in 0..20000u32 {
            big.push((i * 7 % 251) as u8);
            if i % 97 == 0 {
                big.extend_from_slice(b"the quick brown fox jumps over the lazy dog");
            }
        }
        round_trip(&big);
        round_trip(&vec![0u8; 70000]);
        let mut text = Vec::new();
        for i in 0..5000 {
            text.extend_from_slice(format!("line {i} of some text\n").as_bytes());
        }
        round_trip(&text);
    }

    #[test]
    fn decodes_reference_streams() {
        // Produced by the original `LzmaCompress` (level 0, the chunk saver's
        // parameters) running under unicorn: see tools/re/save_oracle.py.
        let reference = include_bytes!(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/ref/lzma_level0.bin"));
        let size = u32::from_le_bytes(reference[0..4].try_into().unwrap()) as usize;
        let props = Props::parse(reference[4..9].try_into().unwrap()).unwrap();
        assert_eq!(props, Props::CHUNK);
        let out = decode(props, &reference[9..], size).unwrap();
        assert_eq!(out, (0..size).map(|i| (i % 251) as u8).collect::<Vec<_>>());
    }
}
