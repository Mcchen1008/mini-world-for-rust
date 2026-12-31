#!/usr/bin/env python3
"""Emulate the wire-side helper of the original (`BlockHardwire::outputWeakEnergy`
calls it at 0x14fbc10 with the connection array) for every connection pattern
and print the truth table the Rust port's `dir_connected` must match.

  python3 tools/re/circuit_oracle.py > tools/re/wire_dir_connected.txt
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu  # noqa: E402

FUNC = 0x14FBC10


def main():
    e = emu.Emu()
    arr = e.alloc(64)
    rows = []
    for mask in range(64):
        conn = [(mask >> i) & 1 for i in range(6)]
        bits = []
        for d in range(6):
            for i in range(6):
                e.write(arr + 4 * i, int(conn[i]).to_bytes(4, "little"))
            v = e.call(emu.BASE + FUNC, arr, d)[0]
            bits.append("1" if v else "0")
        rows.append("".join(bits))
    print("# BlockHardwire wire side table: 64 connection patterns (bit i = direction i connected),")
    print("# 6 digits per pattern = the wire powers direction 0..5 (-x,+x,-z,+z,-y,+y)")
    for r in rows:
        print(r)


if __name__ == "__main__":
    main()
