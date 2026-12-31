#!/usr/bin/env python3
"""Oracle for the chunk save format: runs the original `Chunk::saveDBBuffer()`
(and the region-file helpers) on a hand-built `Chunk` object under unicorn.

The `Chunk` / `Section` objects are plain memory blocks with the few fields
the saver reads:

  Chunk   +0x114 / +0x11c  block X / Z of the chunk origin
          +0x598          u16 map id
          +0x638..+0x6b8  16 `Section*`
          +0x6b8          `World*` (`World+0x10` = world id, u64)
  Section +0x28           `unsigned short[4096]` block ids
          +0x30           `unsigned char[4096]` block data

  import save_oracle as so
  rec = so.save_chunk(so.make_chunk(ids, data, cx=0, cz=0))
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu  # noqa: E402

CHUNK_SIZE = 0x760
SECTION_SIZE = 0x200


def new_emu():
    e = emu.Emu()
    # page 0 stays zero-filled: the saver looks at a few singletons that are
    # null in this bare environment
    e.uc.mem_map(0, 0x10000)
    return e


def make_chunk(e, ids, data, cx=0, cz=0, map_id=1, world_id=12345, world_ptr=None):
    """`ids`: 16 x 4096 u16, `data`: 16 x 4096 u8 (lists or bytes)."""
    chunk = e.alloc(CHUNK_SIZE)
    e.write(chunk, bytes(CHUNK_SIZE))
    for s in range(16):
        sec = e.alloc(SECTION_SIZE)
        e.write(sec, bytes(SECTION_SIZE))
        idp = e.alloc(0x2000 + 16)
        arr = ids[s]
        raw = arr if isinstance(arr, (bytes, bytearray)) else struct.pack("<4096H", *arr)
        e.write(idp, raw[:0x2000])
        dp = e.alloc(0x1000 + 16)
        arr = data[s]
        raw = arr if isinstance(arr, (bytes, bytearray)) else bytes(arr)
        e.write(dp, raw[:0x1000])
        e.write(sec + 0x28, struct.pack("<Q", idp))
        e.write(sec + 0x30, struct.pack("<Q", dp))
        e.write(chunk + 0x638 + 8 * s, struct.pack("<Q", sec))
    e.write(chunk + 0x114, struct.pack("<ii", cx * 16, cz * 16))
    e.write(chunk + 0x598, struct.pack("<H", map_id))
    if world_ptr is None:
        world_ptr = e.alloc(0xB00)
        e.write(world_ptr, bytes(0xB00))
        # `World::getBlockTickMgr()` returns `World+0xaf8`; its schedule list
        # (offsets 0x68/0x78) must look empty
        tick = e.alloc(0x100)
        e.write(tick, bytes(0x100))
        e.write(tick + 0x78, struct.pack("<Q", tick + 0x68))
        e.write(world_ptr + 0xAF8, struct.pack("<Q", tick))
        # the saver calls one virtual method of `World` (vtable slot 7): give
        # the stub the real vtable so the call lands in the original code
        e.write(world_ptr, struct.pack("<Q", emu.BASE + 0x283C150 + 0x10))
        e.write(world_ptr + 0x10, struct.pack("<Q", world_id))
    e.write(chunk + 0x6b8, struct.pack("<Q", world_ptr))
    return chunk


def save_db_buffer(e, chunk):
    """runs Chunk::saveDBBuffer(); returns the record bytes (header + payload)"""
    r = e.call("_ZN5Chunk12saveDBBufferEv", chunk)[0]
    if not r:
        return None
    total = e.u32(r + 0x20) & 0xFFFFFFF
    clen = e.u32(r + 0x24)
    return e.rd(r, 0x28 + clen), total, clen


def decompress_record(e, rec):
    size = struct.unpack("<I", rec[0x20:0x24])[0]
    ctype = size >> 28
    clen = struct.unpack("<I", rec[0x24:0x28])[0]
    tool = e.alloc(64)
    e.call("_ZN4Ogre12CompressToolC1Ei", tool, ctype)
    dst = e.alloc((size & 0xFFFFFFF) + 64)
    src = e.alloc(clen + 16)
    e.write(src, rec[0x28:0x28 + clen])
    ok = e.call("_ZN4Ogre12CompressTool10decompressEPvmPKvm", tool, dst, size & 0xFFFFFFF, src, clen)[0]
    if not ok:
        return None
    return e.rd(dst, size & 0xFFFFFFF)


def md5_key(e, seed):
    out = e.alloc(64)
    e.call("_ZN10ChunkIOMgr13getEncryptMd5EPji", 0, out, seed & 0xFFFFFFFF)
    return list(struct.unpack("<16I", e.rd(out, 64)))


if __name__ == "__main__" and len(sys.argv) == 1:
    e = new_emu()
    ids = [[0] * 4096 for _ in range(16)]
    data = [[0] * 4096 for _ in range(16)]
    # a few blocks: section 4 (y 64..79) gets id 104 (dirt?) at the bottom layer, 100 above
    for s in range(0, 6):
        ids[s] = [104] * 4096
        data[s] = [0] * 4096
    ids[6] = [100 if i < 256 else 0 for i in range(4096)]
    chunk = make_chunk(e, ids, data, cx=2, cz=-3)
    rec, total, clen = save_db_buffer(e, chunk)
    print("record", len(rec), "flat size", total, "compressed", clen)
    print("header", rec[:0x28].hex(" "))
    print("payload head", rec[0x28:0x28 + 32].hex(" "))
    fb = decompress_record(e, rec)
    print("flatbuffer", len(fb) if fb else None)
    if fb:
        open("/tmp/chunk_oracle.fb", "wb").write(fb)
        print("md5 key seed 7:", [hex(k) for k in md5_key(e, 7)])


def compress_level0(data: bytes):
    """the chunk saver's compression call: CompressTool type 2, level 0"""
    tool = e.alloc(64) if False else None  # (module-level helper, see dump_refs)
    raise NotImplementedError


def dump_refs(out_dir):
    """write reference inputs/outputs for the Rust encoder tests"""
    import json
    import random
    e = new_emu()
    cases = []
    rng = random.Random(7)
    # case 0: mostly empty, a few sections filled
    ids = [[0] * 4096 for _ in range(16)]
    data = [[0] * 4096 for _ in range(16)]
    for s in range(0, 5):
        ids[s] = [104] * 4096
    ids[5] = [100 if i < 256 else 104 for i in range(4096)]
    ids[6] = [100 if i < 16 else 0 for i in range(4096)]
    cases.append((ids, data, 2, -3, 1, 12345))
    # case 1: random ids/data everywhere (exercises every table path)
    ids = [[rng.choice([0, 0, 100, 104, 200, 817, 4095, 1500]) for _ in range(4096)] for _ in range(16)]
    data = [[rng.randrange(256) for _ in range(4096)] for _ in range(16)]
    cases.append((ids, data, -7, 11, 1, 999))
    # case 2: completely empty chunk
    cases.append(([[0] * 4096 for _ in range(16)], [[0] * 4096 for _ in range(16)], 0, 0, 1, 1))
    # case 3: only the top section
    ids = [[0] * 4096 for _ in range(16)]
    data = [[0] * 4096 for _ in range(16)]
    ids[15] = [5] * 4096
    data[15] = [3] * 4096
    cases.append((ids, data, 30, -30, 1, 4242))
    for n, (ids, data, cx, cz, map_id, world_id) in enumerate(cases):
        chunk = make_chunk(e, ids, data, cx=cx, cz=cz, map_id=map_id, world_id=world_id)
        rec, total, clen = save_db_buffer(e, chunk)
        fb = decompress_record(e, rec)
        assert fb is not None
        inp = struct.pack("<iiHiQ", cx, cz, map_id, 0, world_id)
        for s in range(16):
            inp += struct.pack("<4096H", *ids[s])
        for s in range(16):
            inp += bytes(data[s])
        open(os.path.join(out_dir, f"chunksave_{n}.input.bin"), "wb").write(inp)
        open(os.path.join(out_dir, f"chunksave_{n}.fb.bin"), "wb").write(fb)
        open(os.path.join(out_dir, f"chunksave_{n}.record.bin"), "wb").write(rec)
        print(f"case {n}: record {len(rec)} flat {len(fb)}")
    # LZMA level-0 reference (the chunk saver's call) over a byte ramp
    payload = bytes(i % 251 for i in range(60000))
    tool = e.alloc(64)
    e.call("_ZN4Ogre12CompressToolC1Ei", tool, 2)
    bound = e.call("_ZN4Ogre12CompressTool13compressBoundEm", tool, len(payload))[0]
    dst = e.alloc(bound + 16)
    dlen = e.alloc(8)
    e.write(dlen, struct.pack("<Q", bound))
    srcp = e.alloc(len(payload) + 16)
    e.write(srcp, payload)
    ok = e.call("_ZN4Ogre12CompressTool8compressEPvRmPKvmi", tool, dst, dlen, srcp, len(payload), 0)[0]
    n = e.u64(dlen)
    open(os.path.join(out_dir, "lzma_level0.bin"), "wb").write(struct.pack("<I", len(payload)) + e.rd(dst, n))
    print("lzma level0:", ok, n, "bytes for", len(payload))


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "dump":
    dump_refs(sys.argv[2] if len(sys.argv) > 2 else emu.REPO + "/tools/ref")
