#!/usr/bin/env python3
"""Find callers (bl/b) of an address in an ELF64 aarch64 image.

Usage: python3 -I elf64_callers.py <so> <hex_target_vaddr>
"""
import struct
import sys


def segments(data):
    phoff = struct.unpack_from("<Q", data, 0x20)[0]
    phentsize, phnum = struct.unpack_from("<HH", data, 0x36)
    segs = []
    for i in range(phnum):
        off = phoff + i * phentsize
        p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_align = struct.unpack_from("<IIQQQQQQ", data, off)
        if p_type == 1:
            segs.append((p_vaddr, p_offset, p_filesz, p_flags))
    return segs


def main():
    path, target = sys.argv[1], int(sys.argv[2], 16)
    data = open(path, "rb").read()
    for v, o, sz, fl in segments(data):
        if not (fl & 1):  # not executable
            continue
        for i in range(0, sz, 4):
            w = int.from_bytes(data[o + i:o + i + 4], "little")
            if (w >> 26) in (0x25, 0x5):  # bl (100101) / b (000101)
                imm = w & 0x3FFFFFF
                if imm & 0x2000000:
                    imm -= 0x4000000
                if v + i + imm * 4 == target:
                    print(f"{v + i:#x}: {'bl' if (w >> 26) == 0x25 else 'b'} -> {target:#x}")


if __name__ == "__main__":
    main()
