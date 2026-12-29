#!/usr/bin/env python3
"""Scan an ELF64 aarch64 image's executable segments for instructions whose
immediate matches one of the given values (e.g. a file magic).

Usage: python3 -I elf64_imm_scan.py <so> <imm_hex> [<imm_hex> ...]
"""
import struct
import sys

from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM


def segments(data):
    phoff = struct.unpack_from("<Q", data, 0x20)[0]
    phentsize, phnum = struct.unpack_from("<HH", data, 0x36)
    segs = []
    for i in range(phnum):
        off = phoff + i * phentsize
        p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_align = struct.unpack_from("<IIQQQQQQ", data, off)
        if p_type == 1 and (p_flags & 1):
            segs.append((p_vaddr, p_offset, p_filesz))
    return segs


def main():
    path = sys.argv[1]
    imms = {int(a, 16) for a in sys.argv[2:]}
    data = open(path, "rb").read()
    md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
    for v, o, sz in segments(data):
        for ins in md.disasm(data[o:o + sz], v):
            ops = ins.op_str
            for tok in ops.replace(",", " ").split():
                if tok.startswith("#") and tok[1:].startswith("0x"):
                    try:
                        val = int(tok[1:], 16)
                    except ValueError:
                        continue
                    if val in imms:
                        print(f"{ins.address:#x}: {ins.mnemonic} {ins.op_str}")


if __name__ == "__main__":
    main()
