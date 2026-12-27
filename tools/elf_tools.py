#!/usr/bin/env python3
"""Minimal ELF32 reader + string dump for a stripped ARM shared object.

Usage:
  elf_tools.py strings <so> <min_len> <out_txt>        # printable ASCII strings
  elf_tools.py info <so>                               # sections, dynsyms summary
  elf_tools.py lualreg <so> <out_txt>                  # recover luaL_Reg tables
Read-only: the .so is untrusted data and is never executed.
"""
import collections
import struct
import sys


class Elf:
    def __init__(self, path):
        self.data = open(path, "rb").read()
        d = self.data
        assert d[:4] == b"\x7fELF" and d[4] == 1, "expected ELF32"
        (self.e_type, self.e_machine, self.e_version, self.e_entry, self.e_phoff,
         self.e_shoff, self.e_flags, self.e_ehsize, self.e_phentsize, self.e_phnum,
         self.e_shentsize, self.e_shnum, self.e_shstrndx) = struct.unpack_from("<HHIIIIIHHHHHH", d, 16)
        assert self.e_machine == 40, "expected ARM"
        self.sections = []
        for i in range(self.e_shnum):
            off = self.e_shoff + i * self.e_shentsize
            sh = struct.unpack_from("<IIIIIIIIII", d, off)
            self.sections.append(dict(name=sh[0], type=sh[1], flags=sh[2], addr=sh[3],
                                      offset=sh[4], size=sh[5], link=sh[6], info=sh[7],
                                      align=sh[8], entsize=sh[9]))
        shstr = self.sections[self.e_shstrndx]
        for s in self.sections:
            n = shstr["offset"] + s["name"]
            s["sname"] = self.cstr(n)
        self.by_name = {s["sname"]: s for s in self.sections}

    def cstr(self, off):
        e = self.data.index(b"\x00", off)
        return self.data[off:e].decode("utf-8", "replace")

    def vaddr_to_off(self, va):
        for s in self.sections:
            if s["type"] != 8 and s["addr"] <= va < s["addr"] + s["size"]:  # not NOBITS
                return va - s["addr"] + s["offset"]
        return None

    def va_cstr(self, va):
        off = self.vaddr_to_off(va)
        if off is None:
            return None
        return self.cstr(off)

    def relocs(self):
        """Yield (r_offset, r_type, r_sym) from .rel.dyn and .rel.plt."""
        out = []
        for nm in (".rel.dyn", ".rel.plt"):
            s = self.by_name.get(nm)
            if not s:
                continue
            base = s["offset"]
            for i in range(s["size"] // 8):
                out.append(struct.unpack_from("<IIi", self.data, base + i * 8))
        return out

    def dynsyms(self):
        """Return list of (name, value, size) of .dynsym."""
        s = self.by_name.get(".dynsym")
        st = self.by_name.get(".dynstr")
        if not s or not st:
            return []
        res = []
        for i in range(s["size"] // 16):
            st_name, st_value, st_size, st_info, st_other, st_shndx = struct.unpack_from(
                "<IIIBBH", self.data, s["offset"] + i * 16)
            name = self.cstr(st["offset"] + st_name) if st_name else ""
            res.append((name, st_value, st_size, st_info, st_shndx))
        return res


def cmd_strings(so, min_len, out):
    e = Elf(so)
    import re
    pat = re.compile(rb"[\x20-\x7e]{%d,}" % int(min_len))
    with open(out, "w") as f:
        for m in pat.finditer(e.data):
            f.write("%08x %s\n" % (m.start(), m.group().decode("ascii")))


def cmd_info(so):
    e = Elf(so)
    print("type", e.e_type, "machine", e.e_machine, "entry", hex(e.e_entry), "flags", hex(e.e_flags))
    for s in e.sections:
        print("%-22s type=%2d addr=%08x off=%08x size=%08x" % (s["sname"], s["type"], s["addr"], s["offset"], s["size"]))
    ds = e.dynsyms()
    funcs = [s for s in ds if s[3] & 0xF == 2]
    objs = [s for s in ds if s[3] & 0xF == 1]
    print("dynsym total", len(ds), "FUNC", len(funcs), "OBJECT", len(objs))
    for n, v, sz, info, shndx in ds:
        if n and (info & 0xF == 2) and v:
            print("  FUNC %6d  %s" % (sz, n))


def cmd_lualreg(so, out):
    """Recover {const char* name; lua_CFunction fn} arrays.

    A luaL_Reg entry is two consecutive 4-byte words in .data.rel.ro (or similar),
    each with an R_ARM_RELATIVE (type 23) relocation: the first points at a string
    in .rodata, the second at a function (code section, thumb or arm). The array
    ends with {NULL,NULL}. We scan relocated addresses, and chain consecutive
    entries.
    """
    e = Elf(so)
    rel = {}
    for r_off, r_type, r_sym in e.relocs():
        if r_type == 23:  # R_ARM_RELATIVE
            addend = struct.unpack_from("<I", e.data, e.vaddr_to_off(r_off))[0]
            rel[r_off] = addend
    text_ranges = [(s["addr"], s["addr"] + s["size"]) for s in e.sections if s["flags"] & 0x4 and s["type"] == 1]

    def in_text(va):
        va &= ~1
        return any(a <= va < b for a, b in text_ranges)

    def is_name(va):
        off = e.vaddr_to_off(va)
        if off is None:
            return False
        try:
            s = e.cstr(off)
        except ValueError:
            return False
        if not (0 < len(s) < 80):
            return False
        if not all(c.isalnum() or c in "_:.@$" for c in s):
            return False
        # must be followed by a NUL and preceded by one (C string literal)
        if off > 0 and e.data[off - 1] != 0:
            return False
        return True

    addrs = sorted(rel)
    tables = []
    i = 0
    n = len(addrs)
    used = set()
    # candidate entries: name pointer immediately followed by function pointer
    cand = []
    for k in range(n - 1):
        a1, a2 = addrs[k], addrs[k + 1]
        if a2 != a1 + 4:
            continue
        v1, v2 = rel[a1], rel[a2]
        if is_name(v1) and in_text(v2):
            cand.append(a1)
    candset = set(cand)
    for a in cand:
        if a in used:
            continue
        # walk backwards to the start of the table
        start = a
        while (start - 8) in candset:
            start -= 8
        tbl = []
        p = start
        while p in candset:
            tbl.append((rel[p], rel[p + 4]))
            used.add(p)
            p += 8
        tables.append(tbl)
    with open(out, "w") as f:
        for t in tables:
            f.write("TABLE %d entries @%08x\n" % (len(t), 0))
            for name_va, fn_va in t:
                nm = e.va_cstr(name_va)
                f.write("    %-45s fn=%08x\n" % (nm, fn_va))
    print("tables", len(tables), "entries", sum(len(t) for t in tables))


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "strings":
        cmd_strings(sys.argv[2], sys.argv[3], sys.argv[4])
    elif cmd == "info":
        cmd_info(sys.argv[2])
    elif cmd == "lualreg":
        cmd_lualreg(sys.argv[2], sys.argv[3])
