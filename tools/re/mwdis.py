#!/usr/bin/env python3
"""aarch64 disassembly helper for libAppPlayJNI.so (capstone + pyelftools).

  dis.py sym PATTERN            list dynamic symbols whose demangled name matches
  dis.py fn NAME [maxlen]       disassemble function(s) called NAME (substring of demangled name)
  dis.py at ADDR [LEN]          disassemble at address (hex)
  dis.py str TEXT               find rodata strings containing TEXT and who references them
  dis.py refs NAME              functions that call NAME (bl/b targets)
  dis.py data ADDR [N]          dump N bytes at address
"""
import bisect
import re
import struct
import subprocess
import sys

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)


import capstone
from capstone import CS_ARCH_ARM64, CS_MODE_ARM
from elftools.elf.elffile import ELFFile

SO_DEFAULT = REPO + "/libAppPlayJNI.so"


class Bin:
    def __init__(self, path):
        self.f = open(path, "rb")
        self.elf = ELFFile(self.f)
        self.data = open(path, "rb").read()
        self.segs = []
        for seg in self.elf.iter_segments():
            if seg["p_type"] == "PT_LOAD":
                self.segs.append((seg["p_vaddr"], seg["p_vaddr"] + seg["p_filesz"], seg["p_offset"]))
        self.syms = []  # (addr, size, type, name)
        dynsym = self.elf.get_section_by_name(".dynsym")
        raw = [s.name for s in dynsym.iter_symbols()]
        p = subprocess.run(["c++filt"], input="\n".join(raw), capture_output=True, text=True)
        dem = p.stdout.split("\n")
        for s, d in zip(dynsym.iter_symbols(), dem):
            if s.name and s["st_shndx"] != "SHN_UNDEF":
                self.syms.append((s["st_value"], s["st_size"], s["st_info"]["type"], d))
        self.syms.sort()
        self.addrs = [s[0] for s in self.syms]
        # relocations: address -> symbol name (demangled) or addend
        self.rel = {}
        demmap = dict(zip(raw, dem))
        for secname in (".rela.dyn", ".rela.plt"):
            sec = self.elf.get_section_by_name(secname)
            if not sec:
                continue
            symtab = self.elf.get_section(sec["sh_link"])
            for r in sec.iter_relocations():
                off = r["r_offset"]
                if r["r_info_sym"]:
                    nm = symtab.get_symbol(r["r_info_sym"]).name
                    self.rel[off] = demmap.get(nm, nm)
                else:
                    self.rel[off] = ("addend", r["r_addend"])
        self.md = capstone.Cs(CS_ARCH_ARM64, CS_MODE_ARM)
        self.md.detail = True
        # plt stubs: b -> plt -> got entry
        self.plt = {}
        self._scan_plt()

    def _scan_plt(self):
        # decode every `adrp x16,page; ldr x17,[x16,#off]; add x16,x16,#off; br x17` stub
        text = self.elf.get_section_by_name(".text")
        base = text["sh_addr"]
        code = self.data[text["sh_offset"]:text["sh_offset"] + text["sh_size"]]
        plt = self.elf.get_section_by_name(".plt")
        if plt:
            base = plt["sh_addr"]
            code = self.data[plt["sh_offset"]:plt["sh_offset"] + plt["sh_size"]]
            for i in range(0, len(code) - 16, 16):
                page = off = None
                ok = False
                for ins in self.md.disasm(code[i:i + 16], base + i):
                    if ins.mnemonic == "adrp":
                        page = ins.operands[1].imm
                    elif ins.mnemonic == "ldr" and page is not None:
                        off = ins.operands[1].mem.disp
                    elif ins.mnemonic == "br":
                        ok = True
                if ok and page is not None:
                    tgt = self.rel.get(page + off)
                    if tgt:
                        self.plt[base + i] = tgt

    def off(self, va):
        for lo, hi, off in self.segs:
            if lo <= va < hi:
                return va - lo + off
        return None

    def read(self, va, n):
        o = self.off(va)
        return self.data[o:o + n] if o is not None else b""

    def cstr(self, va, maxlen=200):
        o = self.off(va)
        if o is None:
            return None
        e = self.data.find(b"\0", o, o + maxlen)
        if e < 0:
            return None
        b = self.data[o:e]
        if len(b) == 0 or any(c < 9 or (13 < c < 32) for c in b):
            return None
        try:
            return b.decode("utf-8")
        except UnicodeDecodeError:
            return b.decode("gbk", "replace")

    def sym_at(self, va):
        i = bisect.bisect_right(self.addrs, va) - 1
        while i >= 0:
            a, sz, t, n = self.syms[i]
            if a == va:
                return n, 0
            if sz and a <= va < a + sz:
                return n, va - a
            i -= 1
        return None, 0

    def name_of(self, va):
        if va in self.plt:
            return self.plt[va] + "@plt"
        n, _ = self.sym_at(va)
        return n

    def find(self, pattern):
        r = re.compile(pattern)
        out = []
        for a, sz, t, n in self.syms:
            if r.search(n):
                out.append((a, sz, t, n))
        return out

    def disasm(self, va, size, out):
        code = self.read(va, size)
        regs = {}  # reg -> adrp page
        lines = []
        for ins in self.md.disasm(code, va):
            note = ""
            m = ins.mnemonic
            ops = ins.op_str
            if m == "adrp":
                regs[ops.split(",")[0]] = ins.operands[1].imm
            elif m == "add" and len(ins.operands) == 3 and ins.operands[2].type == capstone.arm64.ARM64_OP_IMM:
                dst = ins.reg_name(ins.operands[0].reg)
                src = ins.reg_name(ins.operands[1].reg)
                if src in regs:
                    target = regs[src] + ins.operands[2].imm
                    regs[dst] = target
                    note = self.annotate(target)
            elif m == "ldr" and len(ins.operands) == 2 and ins.operands[1].type == capstone.arm64.ARM64_OP_MEM:
                base = ins.reg_name(ins.operands[1].mem.base)
                if base in regs:
                    target = regs[base] + ins.operands[1].mem.disp
                    if target in self.rel:
                        r = self.rel[target]
                        if isinstance(r, tuple):
                            nm = self.name_of(r[1])
                            note = f"; -> {r[1]:#x} {nm or ''}"
                        else:
                            note = f"; -> {r}"
                    else:
                        raw = self.read(target, 8)
                        if len(raw) == 8:
                            v = struct.unpack("<Q", raw)[0]
                            n = self.name_of(v)
                            note = f"; [{target:#x}] = {v:#x}" + (f" {n}" if n else "")
            elif m in ("bl", "b") or m.startswith("b.") or m in ("cbz", "cbnz", "tbz", "tbnz") or m.startswith("cb"):
                if ins.operands and ins.operands[-1].type == capstone.arm64.ARM64_OP_IMM:
                    t = ins.operands[-1].imm
                    n = self.name_of(t)
                    if n and not (m.startswith("b.") and va <= t < va + size):
                        note = f"; -> {n}"
                    elif m in ("bl", "b"):
                        note = f"; -> {t:#x}"
            elif m == "adr":
                note = self.annotate(ins.operands[1].imm)
            lines.append(f"{ins.address:8x}  {ins.mnemonic:8s} {ins.op_str:40s}{note}")
        out.write("\n".join(lines) + "\n")

    def annotate(self, target):
        if target in self.rel:
            r = self.rel[target]
            if isinstance(r, tuple):
                n = self.name_of(r[1])
                return f"; -> {r[1]:#x} {n or ''}"
            return f"; -> {r}"
        s = self.cstr(target)
        if s:
            return f"; -> {target:#x} \"{s}\""
        n = self.name_of(target)
        if n:
            return f"; -> {target:#x} {n}"
        b = self.read(target, 16)
        if len(b) == 16:
            return f"; -> {target:#x} [{b.hex()}]"

    def refs_to(self, target):
        """functions containing a bl/b to target or adrp+add producing target"""
        res = set()
        for a, sz, t, n in self.syms:
            if t != "STT_FUNC" or not sz or sz > 20000:
                continue
            code = self.read(a, sz)
            regs = {}
            for ins in self.md.disasm(code, a):
                m = ins.mnemonic
                if m == "adrp":
                    regs[ins.op_str.split(",")[0]] = ins.operands[1].imm
                elif m == "add" and len(ins.operands) == 3 and ins.operands[2].type == capstone.arm64.ARM64_OP_IMM:
                    src = ins.reg_name(ins.operands[1].reg)
                    if src in regs and regs[src] + ins.operands[2].imm == target:
                        res.add(n)
                        break
                elif m in ("bl", "b") and ins.operands[0].type == capstone.arm64.ARM64_OP_IMM and ins.operands[0].imm == target:
                    res.add(n)
                    break
        return res

    def strfind(self, text):
        out = []
        start = 0
        while True:
            i = self.data.find(text.encode("utf-8"), start)
            if i < 0:
                break
            # must start at string begin
            s = self.data.rfind(b"\0", 0, i) + 1
            e = self.data.find(b"\0", i)
            # map file offset to va
            for lo, hi, off in self.segs:
                if off <= s < off + (hi - lo):
                    va = s - off + lo
                    out.append((va, self.data[s:e].decode("utf-8", "replace")))
            start = e
        return out


def main():
    path = SO_DEFAULT
    b = Bin(path)
    cmd = sys.argv[1]
    if cmd == "sym":
        for a, sz, t, n in b.find(sys.argv[2]):
            print(f"{a:#x} {sz:6d} {t[4:]:7s} {n}")
    elif cmd == "fn":
        maxl = int(sys.argv[4]) if len(sys.argv) > 4 else 10
        for a, sz, t, n in b.find(sys.argv[2]):
            if t != "STT_FUNC":
                continue
            print(f"==== {n}  @{a:#x} size {sz}")
            b.disasm(a, min(sz, maxl * 1024) if sz else 64, sys.stdout)
    elif cmd == "at":
        a = int(sys.argv[2], 16)
        n = int(sys.argv[3], 0) if len(sys.argv) > 3 else 64
        b.disasm(a, n, sys.stdout)
    elif cmd == "str":
        for va, s in b.strfind(sys.argv[2]):
            print(f"{va:#x} \"{s}\"")
            for r in sorted(b.refs_to(va)):
                print(f"      <- {r}")
    elif cmd == "refs":
        for a, sz, t, n in b.find(sys.argv[2]):
            if t == "STT_FUNC":
                print(f"== {n} @{a:#x}")
                for r in sorted(b.refs_to(a)):
                    print(f"      <- {r}")
    elif cmd == "data":
        a = int(sys.argv[2], 16)
        n = int(sys.argv[3], 0) if len(sys.argv) > 3 else 64
        d = b.read(a, n)
        for i in range(0, len(d), 16):
            row = d[i:i + 16]
            asc = "".join(chr(c) if 32 <= c < 127 else "." for c in row)
            vals = " ".join(f"{x:08x}" for x in struct.unpack("<%dI" % (len(row) // 4), row[:len(row) // 4 * 4]))
            print(f"{a + i:8x}  {vals:36s} {asc}")


if __name__ == "__main__":
    main()
