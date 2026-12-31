#!/usr/bin/env python3
"""Checks a chunk record written by the port against the original engine's
decompressor (run under unicorn): the record must decode to the very bytes
the original wrote for the same chunk.

  python3 -I tools/re/verify_record.py RECORD.flatbuffer.bin [...]

Each argument names the FlatBuffers payload; the record is expected next to
it as `RECORD` with `.fb.bin` replaced by `.record.bin`
(`cargo test --release --lib savefmt` can dump both with
`MW_DUMP_RECORDS=<dir>`).
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(__file__))
import save_oracle  # noqa: E402  (boots the engine image)


def main():
    e = save_oracle.new_emu()
    ok = True
    for fb_path in sys.argv[1:]:
        fb = open(fb_path, "rb").read()
        rec_path = fb_path.replace(".fb.bin", ".record.bin")
        rec = open(rec_path, "rb").read()
        # on disk the region record is [u32 clen][u32 size field][body]
        clen, size = struct.unpack_from("<II", rec, 0)
        body = rec[8:]
        if clen != len(body):
            print(f"{rec_path}: compressed length {clen} != {len(body)} bytes of body")
            ok = False
            continue
        tool = e.alloc(64)
        e.call("_ZN4Ogre12CompressToolC1Ei", tool, size >> 28)
        dst = e.alloc((size & 0x0FFFFFFF) + 64)
        src = e.alloc(clen + 16)
        e.write(src, body)
        if not e.call("_ZN4Ogre12CompressTool10decompressEPvmPKvm", tool, dst, size & 0x0FFFFFFF, src, clen)[0]:
            print(f"{rec_path}: the original decompressor rejected the record")
            ok = False
            continue
        out = e.rd(dst, size & 0x0FFFFFFF)
        same = out == fb
        print(f"{os.path.basename(rec_path)}: original decodes {len(out)} B, identical to our payload: {same}")
        ok &= same
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
