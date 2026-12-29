#!/usr/bin/env python3
"""Fast raw scan: find adrp+add references to a string constant in an ELF64
aarch64 image (vaddr == file offset assumed for the first LOAD segment).
Usage: python3 -I elf64_strrefs.py <so> <string> [<string> ...]
"""
import struct
import sys


def segments(data):
    phoff = struct.unpack_from("<Q", data, 0x20)[0]
    phentsize, phnum = struct.unpack_from("<HH", data, 0x36)
    segs = []
    for i in range(phnum):
        off = phoff + i * phentsize
        t, fl, po, pv, pp, pf, pm, pa = struct.unpack_from("<IIQQQQQQ", data, off)
        if t == 1:
            segs.append((pv, po, pf, fl))
    return segs


def main():
    path = sys.argv[1]
    data = open(path, "rb").read()
    segs = segments(data)
    targets = {}
    for s in sys.argv[2:]:
        nb = s.encode()
        i = data.find(nb + b"\0")
        while i != -1:
            if i == 0 or data[i - 1] == 0:
                targets[i] = s
            i = data.find(nb + b"\0", i + 1)
    print("string addrs:", {hex(k): v for k, v in targets.items()})
    hits = []
    for pv, po, pf, fl in segs:
        if not (fl & 1):
            continue
        pages = {}
        for off in range(po, po + pf - 4, 4):
            w = int.from_bytes(data[off:off + 4], "little")
            va = off - po + pv
            if (w & 0x9F000000) == 0x90000000:  # adrp
                rd = w & 31
                imm = ((w >> 29) & 3) | (((w >> 5) & 0x7FFFF) << 2)
                if imm & (1 << 20):
                    imm -= 1 << 21
                pages[rd] = ((va >> 12) + imm) << 12
            elif (w & 0xFF800000) == 0x91000000:  # add imm
                rn = (w >> 5) & 31
                if rn in pages:
                    t = pages[rn] + ((w >> 10) & 0xFFF)
                    if t in targets:
                        hits.append((va, t, targets[t]))
    for va, t, s in hits:
        print(f"{va:#x}: -> {t:#x} {s!r}")


if __name__ == "__main__":
    main()
