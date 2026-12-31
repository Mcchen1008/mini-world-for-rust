#!/usr/bin/env python3
"""End-to-end check of the region files the port writes: the original
`ChunkRegionFile` (run under unicorn) opens our file, decodes its table
entries and reads a chunk record; the record is then decompressed by the
original `Ogre::CompressTool` and compared with the payload the port meant
to store.

  MW_DUMP_REGION=/tmp/emu_fs cargo test --release --lib savefmt
  python3 -I tools/re/verify_region.py            # reads /tmp/emu_fs

The dumped file `data/w7/m0/x0z0.r` (region 0,0 of world 7 / map 0, the
original's directory layout) holds chunks (2, 5) and (31, 7), encrypted with
the region key of create time 7.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import save_oracle  # noqa: E402

# ChunkRegionFile::openFileWithPath(std::string, bool) (local symbol)
OPEN_FILE_WITH_PATH = 0x10C1994


def main():
    root = os.environ.get("EMU_FS_ROOT", "/tmp/emu_fs")
    region = os.path.join(root, "data", "w7", "m0", "x0z0.r")
    if not os.path.exists(region):
        print(f"{region} missing - run the cargo test with MW_DUMP_REGION={root} first")
        return 2
    e = save_oracle.new_emu()
    key = e.alloc(64)
    e.call("_ZN10ChunkIOMgr13getEncryptMd5EPji", 0, key, 7)
    rf = e.alloc(0x1028)
    e.call("_ZN15ChunkRegionFileC1ExiiiPKj", rf, 7, 0, 0, 0, key)
    # the engine resolves its own paths through `Ogre::FileManager` (no
    # singleton in the bare emulator), so hand the stdio path straight over:
    # a `std::string` is [data pointer][length][capacity / SSO buffer]
    rel = b"data/w7/m0/x0z0.r"
    chars = e.alloc(len(rel) + 1)
    e.write(chars, rel + b"\0")
    path = e.alloc(32)
    e.write(path, struct.pack("<QQQ", chars, len(rel), len(rel)))
    # (`openFileWithPath` returns nothing we can rely on; the table it
    # leaves behind is the proof — a missing chunk shows up below)
    e.call(save_oracle.emu.BASE + OPEN_FILE_WITH_PATH, rf, path, 0)
    if e.rd(rf + 0x20 + 4 * (2 + 5 * 32), 4) == b"\0\0\0\0":
        print("the original read an empty table from our region file")
        return 1
    bufp, lenp = e.alloc(8), e.alloc(8)
    ok = True
    for (cx, cz) in [(2, 5), (31, 7), (3, 5)]:
        index = cx + cz * 32
        e.write(bufp, bytes(8))
        e.write(lenp, bytes(8))
        # the record comes back through the `void*&` out parameter
        e.call("_ZN15ChunkRegionFile9loadChunkEiiRPvRi", rf, cx, cz, bufp, lenp)
        loaded = e.u64(bufp) != 0
        if (cx, cz) == (3, 5):
            print(f"chunk ({cx},{cz}) absent -> loadChunk returned {'a record' if loaded else 'nothing'} (expected nothing)")
            ok &= not loaded
            continue
        if not loaded:
            print(f"chunk ({cx},{cz}): loadChunk failed")
            ok = False
            continue
        rec = e.u64(bufp)
        clen = e.u32(rec + 0x24)
        size = e.u32(rec + 0x20)
        body = e.rd(rec + 0x28, clen)
        tool = e.alloc(64)
        e.call("_ZN4Ogre12CompressToolC1Ei", tool, size >> 28)
        dst = e.alloc((size & 0x0FFFFFFF) + 64)
        src = e.alloc(clen + 16)
        e.write(src, body)
        if not e.call("_ZN4Ogre12CompressTool10decompressEPvmPKvm", tool, dst, size & 0x0FFFFFFF, src, clen)[0]:
            print(f"chunk ({cx},{cz}): the original decompressor rejected the record")
            ok = False
            continue
        payload = e.rd(dst, size & 0x0FFFFFFF)
        # what the port wrote, read back with Python's lzma
        import lzma
        raw = open(region, "rb").read()
        entry = struct.unpack_from("<I", raw, 4 * index)[0]
        sector = (entry ^ struct.unpack_from("<I", e.rd(key, 64), 4 * (index % 16))[0]) & 0x7FFFFF
        start = sector * 4096
        dclen, dsize = struct.unpack_from("<II", raw, start)
        ours = lzma.decompress(raw[start + 8:start + 8 + dclen][:5] + struct.pack("<Q", dsize & 0x0FFFFFFF) + raw[start + 8 + 5:start + 8 + dclen], format=lzma.FORMAT_ALONE)
        same = payload == ours
        print(f"chunk ({cx},{cz}): original read {clen} B (header says {dclen}), decompressed to {len(payload)} B, identical: {same}")
        ok &= same
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
