#!/usr/bin/env python3
"""Minimal ELF64 aarch64 disassembler helper (capstone).

Usage: python3 -I elf64_disasm.py <so> <hex_vaddr> [count] [symbol_lookup]
"""
import struct
import sys

from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM


def load(path):
    with open(path, "rb") as fh:
        return fh.read()


def segments(data):
    phoff = struct.unpack_from("<Q", data, 0x20)[0]
    phentsize, phnum = struct.unpack_from("<HH", data, 0x36)
    segs = []
    for i in range(phnum):
        off = phoff + i * phentsize
        p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz, p_align = struct.unpack_from("<IIQQQQQQ", data, off)
        if p_type == 1:
            segs.append((p_vaddr, p_offset, p_filesz))
    return segs


def vaddr_to_off(segs, va):
    for v, o, sz in segs:
        if v <= va < v + sz:
            return va - v + o
    raise SystemExit(f"vaddr {va:#x} not mapped")


def dynsyms(data):
    """return list of (value, size, name) from .dynsym/.dynstr"""
    shoff = struct.unpack_from("<Q", data, 0x28)[0]
    shentsize, shnum, shstrndx = struct.unpack_from("<HHH", data, 0x3A)
    secs = []
    for i in range(shnum):
        off = shoff + i * shentsize
        name, typ, flags, addr, offset, size, link, info, align, entsize = struct.unpack_from("<IIQQQQIIQQ", data, off)
        secs.append((name, typ, offset, size, link, entsize))
    syms = []
    for name, typ, offset, size, link, entsize in secs:
        if typ == 11:  # SHT_DYNSYM
            strtab = secs[link]
            strdata = data[strtab[2]:strtab[2] + strtab[3]]
            for j in range(size // entsize):
                st_name, st_info, st_other, st_shndx, st_value, st_size = struct.unpack_from("<IBBHQQ", data, offset + j * entsize)
                end = strdata.find(b"\0", st_name)
                syms.append((st_value, st_size, strdata[st_name:end].decode("utf-8", "replace")))
    return syms


def main():
    path = sys.argv[1]
    va = int(sys.argv[2], 16)
    count = int(sys.argv[3]) if len(sys.argv) > 3 else 60
    data = load(path)
    segs = segments(data)
    syms = dynsyms(data)
    byaddr = {v: (s, n) for v, s, n in syms if v}
    md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
    md.detail = False
    off = vaddr_to_off(segs, va)
    code = data[off:off + count * 4]
    for ins in md.disasm(code, va):
        note = ""
        if ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#"):
            try:
                t = int(ins.op_str[1:], 16)
                if t in byaddr:
                    note = f"  ; {byaddr[t][1]}"
            except ValueError:
                pass
        for a in (ins.op_str,):
            if a in byaddr:
                note += f"  ; {byaddr[a][1]}"
        print(f"{ins.address:8x}: {ins.mnemonic:8s} {ins.op_str}{note}")


if __name__ == "__main__":
    main()
