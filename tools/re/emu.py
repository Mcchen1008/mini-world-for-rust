#!/usr/bin/env python3
"""Run functions of libAppPlayJNI.so (aarch64) under unicorn, with the few libc
imports they need stubbed in Python. Used as the reference ("oracle") when
re-implementing the terrain generator: the original functions are executed
with the same seed and their output is compared with the Rust port.

  import emu; e = emu.Emu(); e.call("ChunkRandGen::setSeed", obj, 1234)
"""
import math
import struct
import sys

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)


import unicorn
from unicorn import UC_ARCH_ARM64, UC_MODE_ARM, UC_HOOK_MEM_FETCH_UNMAPPED, UC_HOOK_MEM_READ_UNMAPPED, UC_HOOK_MEM_WRITE_UNMAPPED, UC_HOOK_MEM_INVALID
from unicorn.arm64_const import *
from elftools.elf.elffile import ELFFile
from elftools.elf.relocation import RelocationSection
import subprocess

SO = REPO + "/libAppPlayJNI.so"
BASE = 0x1000_0000
STACK = 0x2000_0000
STACK_SIZE = 16 << 20
HEAP = 0x3000_0000
HEAP_SIZE = 256 << 20
IMPORTS = 0x7000_0000   # unmapped: a fetch here is an imported function
RET_MAGIC = 0x7FFF_0000
TLS = 0x6000_0000
EXTRA = 0x5000_0000      # scratch memory handed out through alloc()


def f32(x):
    return struct.unpack("<f", struct.pack("<f", x))[0]


def symnames():
    """demangled name list cached next to this script"""
    p = _os.path.join(_os.environ.get("TMPDIR", "/tmp"), "mw_syms.txt")
    try:
        return [l.rstrip("\n").split("|") for l in open(p)]
    except FileNotFoundError:
        pass
    out = subprocess.run(["readelf", "--dyn-syms", "-W", SO], capture_output=True, text=True).stdout
    names = []
    for l in out.splitlines():
        f = l.split()
        if len(f) >= 8 and f[3] in ("FUNC", "OBJECT"):
            names.append(f[7])
    dem = subprocess.run(["c++filt"], input="\n".join(names), capture_output=True, text=True).stdout.split("\n")
    rows = []
    for n, d in zip(names, dem):
        # re-read value/size by symbol name order is unreliable; store only names
        rows.append([n, d])
    return rows


class Emu:
    def __init__(self, so=SO, trace=False):
        self.uc = unicorn.Uc(UC_ARCH_ARM64, UC_MODE_ARM)
        uc = self.uc
        self.trace = trace
        self.syms = {}       # demangled -> (addr, size, type)
        self.mangled = {}    # mangled -> (addr, size, type, demangled)
        self.by_addr = {}    # addr -> demangled
        self.data = open(so, "rb").read()
        self.elf = ELFFile(open(so, "rb"))
        # segments
        self.segs = []
        for seg in self.elf.iter_segments():
            if seg["p_type"] == "PT_LOAD":
                lo = (BASE + seg["p_vaddr"]) & ~0xFFF
                hi = (BASE + seg["p_vaddr"] + seg["p_memsz"] + 0xFFF) & ~0xFFF
                uc.mem_map(lo, hi - lo)
                uc.mem_write(BASE + seg["p_vaddr"], self.data[seg["p_offset"]:seg["p_offset"] + seg["p_filesz"]])
                self.segs.append((BASE + seg["p_vaddr"], BASE + seg["p_vaddr"] + seg["p_filesz"]))
        # bss zero-fill is implicit (mapped pages are zero)
        uc.mem_map(STACK - STACK_SIZE, STACK_SIZE)
        uc.mem_map(HEAP, HEAP_SIZE)
        uc.mem_map(TLS, 0x10000)
        uc.mem_map(EXTRA, 0x1000000)
        uc.mem_map(RET_MAGIC & ~0xFFF, 0x1000)
        self.heap = HEAP
        self.extra = EXTRA
        self.imports = {}     # addr -> name
        self.import_impl = {}  # name -> python callable(uc) or None
        self._load_symbols()
        self._relocate()
        uc.reg_write(UC_ARM64_REG_TPIDR_EL0, TLS + 0x8000)
        uc.mem_map(IMPORTS, 0x100000, unicorn.UC_PROT_ALL)
        uc.mem_write(IMPORTS, bytes.fromhex("1f2003d5") * 0x40000)   # nops
        uc.hook_add(unicorn.UC_HOOK_CODE, self._import_hook, begin=IMPORTS, end=IMPORTS + 0x100000)
        uc.hook_add(unicorn.UC_HOOK_MEM_INVALID, self._unmapped)
        self.calls = 0
        self.log = []
        self.max_instr = 0

    # ---- symbols / relocations -------------------------------------------------
    def _load_symbols(self):
        dynsym = self.elf.get_section_by_name(".dynsym")
        names = [s.name for s in dynsym.iter_symbols()]
        dem = subprocess.run(["c++filt"], input="\n".join(names), capture_output=True, text=True).stdout.split("\n")
        for s, d in zip(dynsym.iter_symbols(), dem):
            if not s.name:
                continue
            entry = (BASE + s["st_value"], s["st_size"], s["st_info"]["type"])
            self.mangled[s.name] = entry + (d,)
            if s["st_shndx"] != "SHN_UNDEF":
                if d not in self.syms:
                    self.syms[d] = entry
                self.by_addr[BASE + s["st_value"]] = d

    def _relocate(self):
        uc = self.uc
        nrel = 0
        for sec in self.elf.iter_sections():
            if not isinstance(sec, RelocationSection):
                continue
            symtab = self.elf.get_section(sec["sh_link"])
            for r in sec.iter_relocations():
                t = r["r_info_type"]
                off = BASE + r["r_offset"]
                if t == 1027:  # R_AARCH64_RELATIVE
                    val = BASE + r["r_addend"]
                    uc.mem_write(off, struct.pack("<Q", val))
                    nrel += 1
                elif t in (257, 1025, 1026):  # ABS64, GLOB_DAT, JUMP_SLOT
                    sym = symtab.get_symbol(r["r_info_sym"])
                    if sym["st_shndx"] == "SHN_UNDEF":
                        name = sym.name
                        addr = IMPORTS + 16 * len(self.imports)
                        self.imports[addr] = name
                    else:
                        addr = BASE + sym["st_value"] + r["r_addend"]
                    uc.mem_write(off, struct.pack("<Q", addr))
                    nrel += 1
                elif t in (1024, 1029, 1031, 1032, 1033, 1034, 1035, 1036):  # TLSDESC / TLS_TPREL etc: not needed
                    pass
                elif t == 0:
                    pass
                else:
                    raise RuntimeError(f"unhandled reloc type {t} at {off:#x}")
        self.nrel = nrel

    def addr(self, name):
        """address of a function/object by demangled name (exact or unique substring)"""
        if name in self.syms:
            return self.syms[name][0]
        if name in self.mangled:
            return self.mangled[name][0]
        c = [v[0] for k, v in self.syms.items() if name in k]
        if len(c) == 1:
            return c[0]
        raise KeyError(f"{len(c)} symbols match {name!r}")

    def size_of(self, name):
        return self.syms.get(name, (0, 0))[1]

    # ---- memory helpers ---------------------------------------------------------
    def alloc(self, n):
        p = self.heap
        self.heap = (self.heap + n + 15) & ~15
        return p

    def rd(self, a, n):
        return bytes(self.uc.mem_read(a, n))

    def u64(self, a):
        return struct.unpack("<Q", self.rd(a, 8))[0]

    def u32(self, a):
        return struct.unpack("<I", self.rd(a, 4))[0]

    def i32(self, a):
        return struct.unpack("<i", self.rd(a, 4))[0]

    def f64(self, a):
        return struct.unpack("<d", self.rd(a, 8))[0]

    def f32(self, a):
        return struct.unpack("<f", self.rd(a, 4))[0]

    def cstr(self, a):
        if a == 0:
            return None
        out = b""
        while True:
            c = self.rd(a + len(out), 64)
            out += c
            if b"\0" in c:
                return out[:out.index(b"\0")].decode("utf-8", "replace")

    def write(self, a, b):
        self.uc.mem_write(a, b)

    def vec(self, addr):
        """std::vector<int> (or any 4-byte) at addr -> list"""
        b, e, _ = struct.unpack("<QQQ", self.rd(addr, 24))
        return [self.i32(b + 4 * i) for i in range((e - b) // 4)]

    def vec_d(self, addr):
        b, e, _ = struct.unpack("<QQQ", self.rd(addr, 24))
        return [self.f64(b + 8 * i) for i in range((e - b) // 8)]

    # ---- calling ----------------------------------------------------------------
    def call(self, name, *args, float_args=(), on_finish=None):
        addr = self.addr(name) if isinstance(name, str) else name
        uc = self.uc
        self.calls += 1
        int_args = [a for a in args if not isinstance(a, float)]
        assert len(int_args) <= 8, "stack args not supported"
        for i, a in enumerate(int_args):
            uc.reg_write(UC_ARM64_REG_X0 + i, a & 0xFFFFFFFFFFFFFFFF)
        for i, f in enumerate(float_args):
            uc.reg_write(UC_ARM64_REG_D0 + i, struct.unpack("<Q", struct.pack("<d", f))[0])
        uc.reg_write(UC_ARM64_REG_SP, STACK - 0x10000)
        uc.reg_write(UC_ARM64_REG_LR, RET_MAGIC)
        self.running = name
        hook = None
        if self.trace:
            n = [0]
            def tr(uc, pc, size, ud):
                n[0] += 1
                if n[0] <= int(self.trace):
                    nm = self.by_addr.get(pc, "")
                    print(f"  {pc - BASE:8x} {nm[:60]} x0={uc.reg_read(UC_ARM64_REG_X0):#x} lr={uc.reg_read(UC_ARM64_REG_LR):#x}", file=sys.stderr)
            hook = uc.hook_add(unicorn.UC_HOOK_CODE, tr)
        try:
            uc.emu_start(addr, RET_MAGIC, count=self.max_instr)
        finally:
            if hook:
                uc.hook_del(hook)
        self.running = None
        x0 = uc.reg_read(UC_ARM64_REG_X0)
        d0 = struct.unpack("<d", struct.pack("<Q", uc.reg_read(UC_ARM64_REG_D0) & 0xFFFFFFFFFFFFFFFF))[0]
        try:
            s0 = struct.unpack("<f", struct.pack("<I", uc.reg_read(UC_ARM64_REG_S0) & 0xffffffff))[0]
        except Exception:
            s0 = f32(d0)
        return (x0, d0, s0)

    # ---- import stubs -----------------------------------------------------------
    def _import_hook(self, uc, pc, size, ud):
        if pc in self.imports:
            self._do_import(self.imports[pc])

    def _unmapped(self, uc, access, address, size, value, user_data):
        if address in self.imports:
            try:
                self._do_import(self.imports[address])
            except Exception as ex:
                import traceback
                traceback.print_exc()
                return False
            return True
        print(f"UNMAPPED access={access} address={address:#x} size={size} value={value:#x} pc={uc.reg_read(UC_ARM64_REG_PC):#x} lr={uc.reg_read(UC_ARM64_REG_LR):#x} running={getattr(self, 'running', None)}", file=sys.stderr, flush=True)
        raise unicorn.UcError(f"unmapped access type {access} at {address:#x} size {size} value {value:#x} while running {getattr(self, 'running', None)} pc={uc.reg_read(UC_ARM64_REG_PC):#x}")

    def _ret(self, x0=0, d0=None, s0=None):
        uc = self.uc
        uc.reg_write(UC_ARM64_REG_X0, x0 & 0xFFFFFFFFFFFFFFFF)
        if d0 is not None:
            uc.reg_write(UC_ARM64_REG_D0, struct.unpack("<Q", struct.pack("<d", d0))[0])
        elif s0 is not None:
            uc.reg_write(UC_ARM64_REG_D0, struct.unpack("<I", struct.pack("<f", s0))[0])
        uc.reg_write(UC_ARM64_REG_PC, uc.reg_read(UC_ARM64_REG_LR))

    def _sprintf(self, a, name):
        """minimal sprintf/snprintf: %d %i %u %x %s %f %g %c %% with flags/width/precision"""
        import re
        if "snprintf" in name:
            n, dst, fmt = a[0], a[1], a[2]
            args = a[3:]
        else:
            n, dst, fmt = 1 << 30, a[0], a[1]
            args = a[2:]
        fmts = self.cstr(fmt) or ""
        out = ""
        i = 0
        ai = 0
        dargs = []
        while i < len(fmts):
            c = fmts[i]
            if c != "%":
                out += c
                i += 1
                continue
            m = re.match(r"%[-+ #0]*(\d+|\*)?(\.(\d+|\*))?(hh|h|ll|l|z)?([diuxXeEfgGsc%])", fmts[i:])
            if not m:
                out += c
                i += 1
                continue
            conv = m.group(5)
            if conv == "%":
                out += "%"
                i += m.end()
                continue
            width = m.group(1)
            prec = m.group(3)
            if width == "*":
                width = args[ai] & 0xFFFFFFFF
                ai += 1
            else:
                width = int(width) if width else 0
            if prec == "*":
                prec = args[ai] & 0xFFFFFFFF
                ai += 1
            else:
                prec = int(prec[1:]) if prec else None
            flags = m.group(0)[1:m.start(5) - m.start(0)]
            def fmt_num(v, is_float=False):
                f = flags
                if prec is not None and not is_float:
                    f += str(prec)
                elif prec is not None:
                    f += "." + str(prec)
                return ("{:" + (">" if "-" not in f else "<") + ("+" if "+" in f else "") + ("," if "," in f else "") + ("0" if "0" in f and "-" not in f else "") + str(width) + ("x" if conv in "xX" else ("X" if conv == "X" else "d")) + "}").format(v) if not is_float else ("{:" + (">" if "-" not in f else "<") + ("+" if "+" in f else "") + str(width) + ("." + str(prec) if prec is not None else "") + ("f" if conv in "fF" else "g") + "}").format(v)
            if conv in "diu":
                v = args[ai] & (0xFFFFFFFFFFFFFFFF if m.group(4) else 0xFFFFFFFF)
                if conv == "d" and v >= (1 << (64 if m.group(4) else 32) - 1):
                    v -= 1 << (64 if m.group(4) else 32)
                ai += 1
                out += fmt_num(v)
            elif conv in "xX":
                v = args[ai] & (0xFFFFFFFFFFFFFFFF if m.group(4) else 0xFFFFFFFF)
                ai += 1
                out += (("{" + (">" if "-" not in flags else "<") + str(width) + "}").format(format(v, "x" if conv == "x" else "X")))
            elif conv in "eEfgG":
                v, _ = self._f(len(dargs))
                dargs.append(1)
                ai += 1
                out += fmt_num(v, True)
            elif conv == "s":
                out += (self.cstr(args[ai]) or "").rjust(width) if "-" not in flags else (self.cstr(args[ai]) or "").ljust(width)
                ai += 1
            elif conv == "c":
                out += chr(args[ai] & 0xFF)
                ai += 1
            i += m.end()
        data = out.encode("utf-8", "replace")[: max(n - 1, 0)]
        self.write(dst, data + b"\0")
        self._ret(len(out))

    def _sscanf(self, a):
        """minimal sscanf: handles %d %f %s %x %ld %lld and literal text"""
        import re
        src = self.cstr(a[0]) or ""
        fmt = self.cstr(a[1]) or ""
        pos = 0
        argi = 2
        i = 0
        n = 0
        while i < len(fmt):
            c = fmt[i]
            if c == " ":
                while pos < len(src) and src[pos].isspace():
                    pos += 1
                i += 1
                continue
            if c != "%":
                if pos < len(src) and src[pos] == c:
                    pos += 1
                    i += 1
                    continue
                break
            m = re.match(r"%(\*?)(hh|h|ll|l)?([dfsxXuegic%])", fmt[i:])
            if not m or m.group(3) == "%":
                i += 1
                continue
            conv = m.group(3)
            if conv == "d" or conv in "xXue":
                m2 = re.match(r"\s*[-+]?[0-9a-fA-F]+", src[pos:])
                if not m2:
                    break
                tok = m2.group(0).strip()
                v = int(tok, 16 if conv in "xX" else 10)
                pos += m2.end()
                size = 8 if m.group(2) else 4
                self.write(a[argi], (v & ((1 << (8 * size)) - 1)).to_bytes(size, "little"))
            elif conv in "feg":
                m2 = re.match(r"\s*[-+]?[0-9]*\.?[0-9]+([eE][-+]?[0-9]+)?", src[pos:])
                if not m2:
                    break
                v = float(m2.group(0))
                pos += m2.end()
                size = 8 if m.group(2) else 4
                self.write(a[argi], struct.pack("<d" if size == 8 else "<f", v))
            elif conv == "s":
                while pos < len(src) and src[pos].isspace():
                    pos += 1
                m2 = re.match(r"\S+", src[pos:])
                if not m2:
                    break
                tok = m2.group(0)
                pos += m2.end()
                self.write(a[argi], tok.encode() + b"\0")
            elif conv == "c":
                self.write(a[argi], src[pos:pos + 1].encode())
                pos += 1
            argi += 1
            n += 1
            i += m.end()
        self._ret(n)

    def _f(self, x):
        """x0 as double / float"""
        raw = self.uc.reg_read(UC_ARM64_REG_D0)
        return struct.unpack("<d", struct.pack("<Q", raw))[0], struct.unpack("<f", struct.pack("<I", raw & 0xFFFFFFFF))[0]

    def _file_io(self, name, a):
        """stdio + POSIX file calls on the host, rooted at $EMU_FS_ROOT (default
        /tmp/emu_fs): the engine's relative paths (`./worlds/...`, `data/...`)
        resolve inside that directory and nothing outside it is reachable."""
        import os
        root = os.path.normpath(os.environ.get("EMU_FS_ROOT", "/tmp/emu_fs"))
        if not hasattr(self, "_files"):
            self._files = {}
            self._next_handle = 0x7F000000
        files = self._files
        NOT_FOUND = 0xFFFFFFFFFFFFFFFF

        def host_path(p):
            rel = self.cstr(p) if p else ""
            rel = rel[2:] if rel.startswith("./") else rel
            full = os.path.normpath(os.path.join(root, rel))
            return full if full.startswith(root + os.sep) or full == root else None

        def open_file(p, flags, mode):
            full = host_path(p)
            if full is None:
                return -1
            want = flags & 3
            py_mode = {0: "rb", 1: "r+b", 2: "r+b"}.get(want, "rb")
            try:
                if flags & 0o100 and not os.path.exists(full):  # O_CREAT
                    os.makedirs(os.path.dirname(full), exist_ok=True)
                    f = open(full, "w+b")
                else:
                    f = open(full, py_mode)
                if flags & 0o1000:  # O_TRUNC
                    f.truncate(0)
                if flags & 0o2000:  # O_APPEND
                    f.seek(0, 2)
            except OSError:
                return -1
            self._next_handle += 1
            files[self._next_handle] = f
            return self._next_handle

        if name == "open":
            return open_file(a[0], a[1] & 0xFFFFFFFF, a[2]) & 0xFFFFFFFFFFFFFFFF
        if name == "fopen":
            h = open_file(a[0], 2 if b"+" in self.rd(a[1], 4) else 0, 0)
            return NOT_FOUND if h < 0 else h
        if name == "read":
            f = files.get(a[0])
            if f is None:
                return NOT_FOUND
            data = f.read(a[2])
            self.write(a[1], data)
            return len(data)
        if name == "fread":
            f = files.get(a[3])
            if f is None:
                return NOT_FOUND
            data = f.read(a[1] * a[2])
            self.write(a[0], data)
            return a[2] if a[1] else 0
        if name == "write":
            f = files.get(a[0])
            if f is None:
                return NOT_FOUND
            f.write(self.rd(a[1], a[2]))
            return a[2]
        if name == "fwrite":
            f = files.get(a[3])
            if f is None:
                return NOT_FOUND
            f.write(self.rd(a[1], a[1] * a[2]))
            return a[2] if a[1] else 0
        if name == "lseek":
            f = files.get(a[0])
            if f is None:
                return NOT_FOUND
            off = struct.unpack("<i", struct.pack("<I", a[1] & 0xFFFFFFFF))[0] if a[1] & 0x80000000 else a[1]
            f.seek(off, a[2])
            return f.tell()
        if name in ("fseek", "fseeko"):
            f = files.get(a[0])
            if f is None:
                return NOT_FOUND
            f.seek(a[1], a[2])
            return 0
        if name in ("close", "fclose"):
            f = files.pop(a[0], None)
            if f is None:
                return NOT_FOUND
            f.close()
            return 0
        if name in ("ftell", "ftello"):
            f = files.get(a[0])
            return f.tell() if f else NOT_FOUND
        if name in ("fflush", "fsync"):
            f = files.get(a[0])
            if f:
                f.flush()
            return 0
        if name == "ftruncate":
            f = files.get(a[0])
            if f is None:
                return NOT_FOUND
            f.truncate(a[1])
            return 0
        if name == "ferror":
            return 0
        if name == "feof":
            return 0
        if name == "fileno":
            return a[0] & 0x7FFFFFFF
        if name == "setvbuf":
            return 0
        if name in ("stat", "lstat", "fstat"):
            # aarch64 `struct stat`: st_mode at 16, st_size at 48, st_blocks at 64
            if name == "fstat":
                f = files.get(a[0])
                if f is None:
                    return NOT_FOUND
                size, mode = os.fstat(f.fileno()).st_size, 0o100644
            else:
                full = host_path(a[0])
                if full is None or not os.path.exists(full):
                    return NOT_FOUND
                st = os.stat(full)
                size, mode = st.st_size, (0o040755 if os.path.isdir(full) else 0o100644)
            self.write(a[1], bytes(128))
            self.write(a[1] + 16, struct.pack("<I", mode))
            self.write(a[1] + 48, struct.pack("<Q", size))
            self.write(a[1] + 56, struct.pack("<I", 4096))
            self.write(a[1] + 64, struct.pack("<Q", (size + 511) // 512))
            return 0
        if name == "access":
            full = host_path(a[0])
            return 0 if full and os.path.exists(full) else NOT_FOUND
        if name == "mkdir":
            full = host_path(a[0])
            try:
                os.makedirs(full, exist_ok=True)
                return 0
            except OSError:
                return NOT_FOUND
        if name in ("remove", "unlink"):
            full = host_path(a[0])
            try:
                os.remove(full)
                return 0
            except OSError:
                return NOT_FOUND
        if name == "rename":
            src, dst = host_path(a[0]), host_path(a[1])
            try:
                os.replace(src, dst)
                return 0
            except OSError:
                return NOT_FOUND
        return NOT_FOUND

    def _do_import(self, name):
        uc = self.uc
        a = [uc.reg_read(UC_ARM64_REG_X0 + i) for i in range(8)]
        d, s = self._f(0)
        import os
        if os.environ.get("EMU_DEBUG"):
            print(f"import {name} args={[hex(x) for x in a]} d={d} s={s} lr={uc.reg_read(UC_ARM64_REG_LR):#x}", file=sys.stderr, flush=True)
        if name in self.import_impl and self.import_impl[name] is not None:
            r = self.import_impl[name](self)
            if r is None:
                return
            if isinstance(r, tuple):
                self._ret(*r)
            else:
                self._ret(r)
            return
        if name in ("malloc", "calloc"):
            n = a[0] if name == "malloc" else a[0] * a[1]
            p = self.alloc(max(n, 16))
            if name == "calloc":
                self.write(p, b"\0" * n)
            self._ret(p)
        elif name in ("realloc",):
            p = self.alloc(max(a[1], 16))
            if a[0]:
                self.write(p, self.rd(a[0], min(a[1], 1 << 20)))
            self._ret(p)
        elif name in ("free", " operator delete(void*)", "_ZdlPv"):
            self._ret(0)
        elif name == "memcpy" or name == "__memcpy_chk":
            self.write(a[0], self.rd(a[1], a[2]))
            self._ret(a[0])
        elif name == "memmove" or name == "__memmove_chk":
            self.write(a[0], self.rd(a[1], a[2]))
            self._ret(a[0])
        elif name == "memset" or name == "__memset_chk":
            self.write(a[0], bytes([a[1] & 0xFF]) * a[2])
            self._ret(a[0])
        elif name == "memchr":
            buf = self.rd(a[0], a[2])
            idx = buf.find(bytes([a[1] & 0xFF]))
            self._ret(0 if idx < 0 else a[0] + idx)
        elif name == "memcmp":
            x, y = self.rd(a[0], a[2]), self.rd(a[1], a[2])
            self._ret(0 if x == y else (1 if x > y else 0xFFFFFFFFFFFFFFFF))
        elif name == "strlen":
            self._ret(len(self.cstr(a[0])))
        elif name == "strcmp":
            x, y = self.cstr(a[0]), self.cstr(a[1])
            self._ret(0 if x == y else (1 if x > y else 0xFFFFFFFFFFFFFFFF))
        elif name == "strncmp":
            x, y = self.rd(a[0], a[2]), self.rd(a[1], a[2])
            self._ret(0 if x == y else (1 if x > y else 0xFFFFFFFFFFFFFFFF))
        elif name in ("sqrt", "sqrtf"):
            self._ret(0, math.sqrt(d), math.sqrt(s))
        elif name in ("ldexp", "ldexpf"):
            ex = struct.unpack("<i", struct.pack("<I", a[0] & 0xFFFFFFFF))[0]
            self._ret(0, math.ldexp(d, ex), math.ldexp(s, ex))
            import os
            if os.environ.get("EMU_DEBUG"):
                print("   after ret d0=", self._f(0)[0], "pc=", hex(uc.reg_read(UC_ARM64_REG_PC)), file=sys.stderr)
        elif name in ("floor", "floorf"):
            self._ret(0, math.floor(d), math.floor(s))
        elif name in ("fabs", "fabsf"):
            self._ret(0, abs(d), abs(s))
        elif name in ("fmod", "fmodf"):
            self._ret(0, math.fmod(d, d1 := self._f(1)[0]), math.fmod(s, d1))
        elif name in ("exp", "expf"):
            self._ret(0, math.exp(d), math.exp(s))
        elif name in ("log", "logf"):
            self._ret(0, math.log(d), math.log(s))
        elif name in ("pow", "powf"):
            self._ret(0, math.pow(d, self._f(1)[0]), math.pow(s, self._f(1)[1]))
        elif name in ("sin", "sinf"):
            self._ret(0, math.sin(d), math.sin(s))
        elif name in ("cos", "cosf"):
            self._ret(0, math.cos(d), math.cos(s))
        elif name in ("tan", "tanf"):
            self._ret(0, math.tan(d), math.tan(s))
        elif name in ("atan2", "atan2f"):
            self._ret(0, math.atan2(d, self._f(1)[0]), math.atan2(s, self._f(1)[1]))
        elif name in ("fopen", "fread", "fwrite", "fseek", "ftell", "fclose", "fflush", "fileno", "ferror", "feof", "setvbuf", "freopen",
                      "open", "read", "write", "lseek", "close", "access", "mkdir", "remove", "rename", "unlink", "ftruncate", "fsync",
                      "stat", "lstat", "fstat"):
            # stdio / POSIX file access, rooted at $EMU_FS_ROOT (see _file_io)
            self._ret(self._file_io(name, a))
        elif name == "__errno":
            self._ret(TLS + 0x100)
        elif name in ("wctype", "iswctype", "iswspace", "iswalpha", "iswdigit", "iswupper", "iswlower", "iswprint", "iswcntrl", "towupper", "towlower"):
            # wide-character classification: unknown class / false
            self._ret(0)
        elif name in ("btowc",):
            self._ret(a[0] & 0xFF)
        elif name in ("wctob",):
            # not representable as a single byte (WEOF)
            self._ret(0xFFFFFFFFFFFFFFFF)
        elif name in ("__ctype_b_loc", "__ctype_tolower_loc", "__ctype_toupper_loc", "__ctype_n_loc"):
            # every class test is false, case mapping is the identity
            if not hasattr(self, "_ctype_tables"):
                self._ctype_tables = {}
            if name not in self._ctype_tables:
                tbl = self.alloc(384 * 4)
                self.write(tbl, bytes(384 * 4))
                if name in ("__ctype_tolower_loc", "__ctype_toupper_loc"):
                    self.write(tbl, b"".join(struct.pack("<i", i - 128) for i in range(384)))
                slot = self.alloc(8)
                self.write(slot, struct.pack("<Q", tbl + 128 * 4))
                self._ctype_tables[name] = slot
            self._ret(self._ctype_tables[name])
        elif name in ("mbrtowc", "mbsrtowcs", "wcsrtombs", "wcrtomb", "mblen", "mbstowcs", "wcstombs"):
            # no multibyte conversion in the emulator
            self._ret(0xFFFFFFFFFFFFFFFF)
        elif name == "__EMUTEST__":
            self._ret(0, 1.5)
        elif name in ("__android_log_print", "__android_log_vprint"):
            self._ret(0)
        elif name == "__cxa_atexit":
            self._ret(0)
        elif name == "gettimeofday":
            self.write(a[0], b"\0" * 16)
            self._ret(0)
        elif name == "clock_gettime":
            self.write(a[1], b"\0" * 16)
            self._ret(0)
        elif name in ("atoi", "atol", "atoll", "strtol", "__strtol_internal"):
            t = self.cstr(a[0]).strip() if a[0] else ""
            v = 0
            for ch in t:
                if ch in "-+":
                    continue
                if not ch.isdigit():
                    break
                v = v * 10 + int(ch)
            self._ret(0xFFFFFFFFFFFFFFFF00000000 | (v if not t.startswith("-") else -v) if False else (v if not t.startswith("-") else -v))
        elif name == "atof" or name == "strtod":
            t = self.cstr(a[0]).strip() if a[0] else ""
            m = __import__("re").match(r"[-+]?[0-9]*\.?[0-9]+([eE][-+]?[0-9]+)?", t)
            self._ret(0, float(m.group(0)) if m else 0.0)
        elif name == "strncpy":
            src = (self.cstr(a[1]) or "").encode()
            data = src[: a[2]]
            self.write(a[0], data + b"\0" * (a[2] - len(data)))
            self._ret(a[0])
        elif name == "strcpy" or name == "__strcpy_chk":
            src = (self.cstr(a[1]) or "").encode() + b"\0"
            self.write(a[0], src)
            self._ret(a[0])
        elif name == "strcat" or name == "__strcat_chk":
            cur = self.cstr(a[0]) or ""
            src = (self.cstr(a[1]) or "").encode() + b"\0"
            self.write(a[0] + len(cur.encode("latin-1", "replace")), src)
            self._ret(a[0])
        elif name == "strchr" or name == "strrchr":
            t = (self.cstr(a[0]) or "").encode("latin-1")
            ch = bytes([a[1] & 0xFF])
            idx = t.rfind(ch) if name == "strrchr" else t.find(ch)
            if idx < 0:
                self._ret(0)
            else:
                self._ret(a[0] + idx)
        elif name == "strstr":
            t = self.cstr(a[0]) or ""
            n = self.cstr(a[1]) or ""
            idx = t.find(n)
            self._ret(0 if idx < 0 else a[0] + idx)
        elif name == "strtok":
            tok = getattr(self, "_strtok_pos", None)
            if a[0]:
                tok = a[0]
            if not tok:
                self._ret(0)
                return
            t = self.cstr(tok) or ""
            seps = self.cstr(a[1]) or ""
            i = 0
            while i < len(t) and t[i] in seps:
                i += 1
            if i >= len(t):
                self._strtok_pos = None
                self._ret(0)
                return
            j = i
            while j < len(t) and t[j] not in seps:
                j += 1
            start = tok + i
            self.write(start + (j - i), b"\0")
            self._strtok_pos = start + (j - i) + 1
            self._ret(start)
        elif name in ("vsnprintf", "__vsnprintf_chk", "vprintf", "vfprintf", "fprintf", "printf", "__android_log_write"):
            # logging: swallow
            if name.startswith("vsnprintf"):
                if a[0] and a[1]:
                    self.write(a[0], b"\0")
                self._ret(0)
            else:
                self._ret(0)
        elif name in ("sprintf", "snprintf", "__sprintf_chk", "__snprintf_chk"):
            self._sprintf(a, name)
        elif name == "sscanf":
            self._sscanf(a)
        elif name in ("time", "rand", "srand", "getpid", "clock", "gettid", "arc4random"):
            self._ret(0)
        elif name.startswith("pthread_") or name in ("sem_init", "sem_destroy", "sem_post", "sem_wait", "sem_trywait"):
            # threads / locks are no-ops under the emulator
            self._ret(0 if "trywait" not in name else 0xFFFFFFFFFFFFFFFF)
        else:
            raise RuntimeError(f"unimplemented import {name} (called from {uc.reg_read(UC_ARM64_REG_LR):#x})")


if __name__ == "__main__":
    e = Emu(trace=sys.argv[1] if len(sys.argv) > 1 else False)
    print("relocs", e.nrel, "imports", len(e.imports), "syms", len(e.syms))
    obj = e.alloc(8)
    e.call("ChunkRandGen::setSeed(unsigned int)", obj, 12345)
    for i in range(4):
        print(e.call("ChunkRandGen::getDouble", obj)[1])
