#!/usr/bin/env python3
"""Explore the chunk save pipeline of the original engine under unicorn.

  * `Ogre::CompressTool::compress / decompress` — the chunk payload codec
  * `FBSave::CreateChunkSave` — the FlatBuffers table of a chunk

Run with `python3 -I tools/re/save_probe.py`.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu  # noqa: E402

e = emu.Emu()


def compress(src: bytes, ctype: int):
    """returns (bytes, returned length field)"""
    tool = e.alloc(64)
    e.call("_ZN4Ogre12CompressToolC1Ei", tool, ctype)
    bound = e.call("_ZN4Ogre12CompressTool13compressBoundEm", tool, len(src))[0]
    dst = e.alloc(bound + 16)
    dlen = e.alloc(8)
    e.write(dlen, struct.pack("<Q", bound))
    e.write(e.alloc(len(src) + 16), b"")  # keep heap moving
    srcp = e.alloc(len(src) + 16)
    e.write(srcp, src)
    r = e.call("_ZN4Ogre12CompressTool8compressEPvRmPKvmi", tool, dst, dlen, srcp, len(src), ctype)[0]
    n = e.u64(dlen)
    return r, e.rd(dst, n), bound


def decompress(data: bytes, out_len: int, ctype: int):
    tool = e.alloc(64)
    e.call("_ZN4Ogre12CompressToolC1Ei", tool, ctype)
    dst = e.alloc(out_len + 16)
    srcp = e.alloc(len(data) + 16)
    e.write(srcp, data)
    r = e.call("_ZN4Ogre12CompressTool10decompressEPvmPKvm", tool, dst, out_len, srcp, len(data))[0]
    return r, e.rd(dst, out_len)


if __name__ == "__main__":
    payload = bytes(range(256)) * 40 + b"hello world" * 100
    for ctype in range(0, 6):
        try:
            r, out, bound = compress(payload, ctype)
            print(f"type {ctype}: rc={r} bound={bound} len={len(out)} head={out[:16].hex(' ')}")
            if r:
                rc, back = decompress(out, len(payload), ctype)
                print(f"   decompress rc={rc} roundtrip={back == payload}")
        except Exception as ex:  # noqa: BLE001
            print(f"type {ctype}: {ex}")
            e = emu.Emu()
