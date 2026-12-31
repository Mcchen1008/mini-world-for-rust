#!/usr/bin/env python3
"""Reference LZMA1 decoder (port of the LZMA SDK's LzmaSpec) used to debug the
Rust decoder: traces every symbol so the two can be diffed.

  python3 -I tools/re/lzma_ref.py FILE   # FILE = [u32 size][5 props][stream]
"""
import struct
import sys

kNumBitModelTotalBits = 11
kNumMoveBits = 5
kNumPosBitsMax = 4
kNumStates = 12
kNumLenToPosStates = 4
kNumAlignBits = 4
kEndPosModelIndex = 14
kNumFullDistances = 1 << (kNumAlignBits + 7)
kMatchMinLen = 2
PB = 2
LC = 3


class RC:
    def __init__(self, data):
        self.data = data
        self.pos = 0
        self.range = 0xFFFFFFFF
        self.code = 0
        for _ in range(5):
            self.code = ((self.code << 8) | self.byte()) & 0xFFFFFFFF

    def byte(self):
        b = self.data[self.pos] if self.pos < len(self.data) else 0
        self.pos += 1
        return b

    def normalize(self):
        if self.range < (1 << 24):
            self.range = (self.range << 8) & 0xFFFFFFFF
            self.code = ((self.code << 8) | self.byte()) & 0xFFFFFFFF

    def decode_bit(self, probs, i):
        if TRACE: print(f"DBIT {probs[i]} {1 if self.code >= (self.range >> 11) * probs[i] else 0} {self.range}")
        bound = (self.range >> 11) * probs[i]
        if self.code < bound:
            probs[i] += (2048 - probs[i]) >> kNumMoveBits
            self.range = bound
            bit = 0
        else:
            probs[i] -= probs[i] >> kNumMoveBits
            self.code -= bound
            self.range -= bound
            bit = 1
        self.normalize()
        return bit

    def bit_tree(self, probs, base, num_bits):
        m = 1
        for _ in range(num_bits):
            m = (m << 1) | self.decode_bit(probs, base + m)
        return m - (1 << num_bits)

    def bit_tree_reverse(self, probs, base, num_bits):
        m = 1
        sym = 0
        for i in range(num_bits):
            b = self.decode_bit(probs, base + m)
            m = (m << 1) | b
            sym |= b << i
        return sym

    def direct_bits(self, n):
        res = 0
        for _ in range(n):
            self.range >>= 1
            self.code = (self.code - self.range) & 0xFFFFFFFF
            t = (0 - (self.code >> 31)) & 0xFFFFFFFF
            self.code = (self.code + (self.range & t)) & 0xFFFFFFFF
            self.normalize()
            res = (res << 1) + ((t + 1) & 1)
        return res


P = 1024
probs = {}


def arr(n):
    return [P] * n


is_match = arr(kNumStates << kNumPosBitsMax)
is_rep = arr(kNumStates)
is_rep_g0 = arr(kNumStates)
is_rep_g1 = arr(kNumStates)
is_rep_g2 = arr(kNumStates)
is_rep0_long = arr(kNumStates << kNumPosBitsMax)
pos_slot = arr(1 << (6 + kNumLenToPosStates))
pos_decoders = arr(1 + kNumFullDistances - kEndPosModelIndex)
align_dec = arr(1 << kNumAlignBits)
len_c = arr(1)
len_c2 = arr(1)
len_low = [arr(1 << 3) for _ in range(16)]
len_mid = [arr(1 << 3) for _ in range(16)]
len_high = arr(1 << 8)
rep_len_c = arr(1)
rep_len_c2 = arr(1)
rep_len_low = [arr(1 << 3) for _ in range(16)]
rep_len_mid = [arr(1 << 3) for _ in range(16)]
rep_len_high = arr(1 << 8)
literal = arr(0x300 << (LC + 0))


def decode_len(rc, choice, choice2, low, mid, high, pos_state):
    if rc.decode_bit(choice, 0) == 0:
        return rc.bit_tree(low[pos_state], 0, 3)
    if rc.decode_bit(choice2, 0) == 0:
        return 8 + rc.bit_tree(mid[pos_state], 0, 3)
    return 16 + rc.bit_tree(high, 0, 8)


TRACE = False


def main():
    global TRACE
    TRACE = len(sys.argv) > 3
    data = open(sys.argv[1], "rb").read()
    size = struct.unpack_from("<I", data, 0)[0]
    rc = RC(data[9:])
    out = bytearray()
    state = 0
    reps = [0, 0, 0, 0]
    trace = len(sys.argv) > 2
    while len(out) < size:
        pos_state = len(out) & ((1 << PB) - 1)
        if rc.decode_bit(is_match, (state << kNumPosBitsMax) + pos_state) == 0:
            base = (out[-1] if out else 0) >> (8 - LC)
            probs = literal
            off = base * 0x300
            sym = 1
            if state >= 7:
                mb = out[len(out) - reps[0] - 1]
                while sym < 0x100:
                    mb = (mb << 1) & 0xFF if False else ((mb << 1) & 0x1FF)
                    bit = mb & 0x100
                    b = rc.decode_bit(probs, off + 0x100 + bit + sym)
                    sym = (sym << 1) | b
                    if b != (bit >> 8):
                        break
            while sym < 0x100:
                sym = (sym << 1) | rc.decode_bit(probs, off + sym)
            out.append((sym - 0x100) & 0xFF)
            if trace:
                print(f"  @{len(out)-1} s{state} lit {out[-1]:02x}")
            state = 0 if state < 4 else state - 3 if state < 10 else state - 6
            continue
        if rc.decode_bit(is_rep, state) == 1:
            g0 = rc.decode_bit(is_rep_g0, state)
            if trace: print(f"    g0={g0}")
            if g0 == 0:
                long0 = rc.decode_bit(is_rep0_long, (state << kNumPosBitsMax) + pos_state)
                if trace: print(f"    long={long0}")
                if long0 == 0:
                    state = 9 if state < 7 else 11
                    out.append(out[len(out) - reps[0] - 1])
                    if trace:
                        print(f"  @{len(out)-1} s{state} shortrep")
                    continue
            else:
                if rc.decode_bit(is_rep_g1, state) == 0:
                    dist = reps[1]
                else:
                    if rc.decode_bit(is_rep_g2, state) == 0:
                        dist = reps[2]
                    else:
                        dist = reps[3]
                        reps[3] = reps[2]
                    reps[2] = reps[1]
                reps[1] = reps[0]
                reps[0] = dist
            length = kMatchMinLen + decode_len(rc, rep_len_c, rep_len_c2, rep_len_low, rep_len_mid, rep_len_high, pos_state)
            if trace:
                print(f"  @{len(out)} s{state} rep len {length} reps {reps}")
            state = 8 if state < 7 else 11
        else:
            reps[3] = reps[2]
            reps[2] = reps[1]
            reps[1] = reps[0]
            length = kMatchMinLen + decode_len(rc, len_c, len_c2, len_low, len_mid, len_high, pos_state)
            state = 7 if state < 7 else 10
            lts = min(length - kMatchMinLen, kNumLenToPosStates - 1)
            slot = rc.bit_tree(pos_slot, lts << 6, 6)
            if trace:
                print(f"  @{len(out)} s{state} match len {length} slot {slot}")
            if slot >= 4:
                footer = (slot >> 1) - 1
                base = (2 | (slot & 1)) << footer
                if slot < kEndPosModelIndex:
                    dist = base + rc.bit_tree_reverse(pos_decoders, base - slot, footer)
                else:
                    dist = base + (rc.direct_bits(footer - kNumAlignBits) << kNumAlignBits) + rc.bit_tree_reverse(align_dec, 0, kNumAlignBits)
                reps[0] = dist
            else:
                reps[0] = slot
        d = reps[0] + 1
        if d > len(out):
            print(f"BAD distance {d} at {len(out)}")
            return 1
        for _ in range(length):
            out.append(out[len(out) - d])
        if trace:
            print(f"    -> dist {d} out {len(out)}")
    print("decoded", len(out), "of", size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
