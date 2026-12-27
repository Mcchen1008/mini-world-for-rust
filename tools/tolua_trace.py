#!/usr/bin/env python3
"""Symbolic trace of a tolua++ generated `tolua_XXX_open(lua_State*)` function.

Disassembles (capstone, Thumb-2 / ARM) the registration function of a stripped
ELF32 ARM shared object following control flow, emulates the few instructions the
compiler uses to materialise string-literal addresses, and rebuilds the sequence
of tolua API calls:

    tolua_open(L) tolua_reg_types(L)
    tolua_module(L, name, hasvar) tolua_beginmodule(L, name) tolua_endmodule(L)
    tolua_cclass(L, lname, name, base, NULL)
    tolua_function(L, "m", fn) tolua_constant(L, "k", v) tolua_variable(L, "n", get, set)
    tolua_array(L, name, size, fn) tolua_usertype(L, name)

Output (JSON): ordered list of registration entries = the engine's native Lua API.
Only string-literal arguments are recovered; function pointers are skipped.

Usage: tolua_trace.py <so> <mangled_symbol> <out_json>
"""
import collections
import os
import json
import struct
import sys

import capstone
from capstone import arm

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from elf_tools import Elf  # noqa

so, mangled, out = sys.argv[1], sys.argv[2], sys.argv[3]
e = Elf(so)

syms = e.dynsyms()
func_val = {}
start = size = thumb = None
for n, v, sz, info, shndx in syms:
    if n and v and (info & 0xF) == 2:
        func_val.setdefault(v & ~1, []).append(n)
    if n == mangled:
        start, size, thumb = v & ~1, sz, bool(v & 1)
assert start and size, "symbol not found"
print("function", mangled, hex(start), "size", size, "thumb" if thumb else "arm")

# PLT stub -> symbol (ARM PLT: 20-byte header + 12-byte stubs)
plt = e.by_name[".plt"]
rplt = e.by_name[".rel.plt"]
relplt = {}
for i in range(rplt["size"] // 8):
    r_off, r_info = struct.unpack_from("<II", e.data, rplt["offset"] + i * 8)
    if (r_info & 0xFF) == 22:  # R_ARM_JUMP_SLOT
        relplt[r_off] = syms[r_info >> 8][0]
plt_map = {}
stub = plt["addr"] + 20


def _rot(w):
    imm8, r = w & 0xFF, (w >> 8) & 0xF
    return ((imm8 >> (2 * r)) | (imm8 << (32 - 2 * r))) & 0xFFFFFFFF if r else imm8


while stub + 12 <= plt["addr"] + plt["size"]:
    i0, i1, i2 = struct.unpack_from("<III", e.data, e.vaddr_to_off(stub))
    if (i0 & 0xFFFFF000) == 0xE28FC000 and (i1 & 0xFFFFF000) == 0xE28CC000 and (i2 & 0xFFFF0000) == 0xE5BC0000:
        got = (stub + 8 + _rot(i0) + _rot(i1) + (i2 & 0xFFF)) & 0xFFFFFFFF
        if got in relplt:
            plt_map[stub] = relplt[got]
    stub += 12
print("plt stubs mapped", len(plt_map), "of", len(relplt))


def resolve(target):
    if target in plt_map:
        return plt_map[target]
    names = func_val.get(target & ~1)
    return names[0] if names else None


def read_va(va):
    off = e.vaddr_to_off(va)
    return struct.unpack_from("<I", e.data, off)[0] if off is not None else None


def cstr_va(va):
    off = e.vaddr_to_off(va)
    if off is None:
        return None
    try:
        s = e.cstr(off)
    except ValueError:
        return None
    if not s or len(s) > 128 or not all(32 <= ord(c) < 127 for c in s):
        return None
    return s


md = capstone.Cs(capstone.CS_ARCH_ARM,
                 (capstone.CS_MODE_THUMB if thumb else capstone.CS_MODE_ARM) | capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
cache = {}


def ins_at(addr):
    if addr not in cache:
        off = e.vaddr_to_off(addr)
        if off is None or not (start <= addr < start + size):
            cache[addr] = None
        else:
            got = list(md.disasm(e.data[off:off + 4], addr, count=1))
            cache[addr] = got[0] if got else None
    return cache[addr]


REGS = ("r0", "r1", "r2", "r3", "r4", "r5", "r6", "r7", "r8", "r9", "r10", "r11", "r12", "lr")
UNCOND = ("b", "b.n", "b.w")
SUBS = (arm.ARM_INS_SUB, arm.ARM_INS_SUBS, arm.ARM_INS_SUBW)
calls = []
visited = set()
queue = []


PC_OFF = 4 if thumb else 8  # Thumb reads PC as addr+4, ARM as addr+8


def reg_read(insn, op, regs):
    name = insn.reg_name(op.reg)
    return insn.address + PC_OFF if name in ("pc", "PC") else regs.get(name)


def run(entry, regs):
    """Execute one control-flow chain starting at entry with register state regs."""
    pc = entry
    while start <= pc < start + size and pc not in visited:
        visited.add(pc)
        insn = ins_at(pc)
        if insn is None:
            return
        mn, ops = insn.mnemonic, insn.operands
        nxt = insn.address + insn.size
        ii = insn.id
        if ii in (arm.ARM_INS_BL, arm.ARM_INS_BLX):
            if ops and ops[0].type == arm.ARM_OP_IMM:
                name = resolve(ops[0].imm & 0xFFFFFFFF)
                if name:
                    calls.append((insn.address, name, [regs.get(r) for r in ("r0", "r1", "r2", "r3")]))
            for r in ("r0", "r1", "r2", "r3", "r12", "lr"):
                regs[r] = None
        elif ii == arm.ARM_INS_LDR and len(ops) == 2 and ops[1].type == arm.ARM_OP_MEM:
            dst, mem = ops[0], ops[1].mem
            bname = insn.reg_name(mem.base) if mem.base else None
            if bname in ("pc", "PC"):
                regs[insn.reg_name(dst.reg)] = read_va(((insn.address + PC_OFF) & ~3) + mem.disp)
            else:
                b = regs.get(bname)
                regs[insn.reg_name(dst.reg)] = (None if b is None else
                                                (None if b is UNKNOWN else read_va((b + mem.disp) & 0xFFFFFFFF)))
        elif ii == arm.ARM_INS_MOVW:
            regs[insn.reg_name(ops[0].reg)] = ops[1].imm
        elif ii == arm.ARM_INS_MOVT:
            r = insn.reg_name(ops[0].reg)
            regs[r] = ((regs.get(r) or 0) & 0xFFFF) | (ops[1].imm << 16)
        elif ii in (arm.ARM_INS_MOV, arm.ARM_INS_MOVS):
            src = ops[1]
            regs[insn.reg_name(ops[0].reg)] = (reg_read(insn, src, regs) if src.type == arm.ARM_OP_REG
                                              else src.imm if src.type == arm.ARM_OP_IMM else None)
        elif ii in (arm.ARM_INS_ADD, arm.ARM_INS_ADR, arm.ARM_INS_ADDW) or ii in SUBS:
            dr = insn.reg_name(ops[0].reg)
            is_sub = ii in SUBS
            srcs = ops[1:]
            vals = [reg_read(insn, o, regs) if o.type == arm.ARM_OP_REG else (o.imm if o.type == arm.ARM_OP_IMM else None)
                    for o in srcs]
            if len(vals) == 1:
                vals = [regs.get(dr)] + vals
            if any(v is None for v in vals):
                regs[dr] = None
            else:
                regs[dr] = (vals[0] - vals[1]) if is_sub else (vals[0] + vals[1])
        elif mn in UNCOND:
            if ops[0].type == arm.ARM_OP_IMM:
                nxt = ops[0].imm & 0xFFFFFFFF
            else:
                return
        elif mn.startswith(("b", "cb")):  # conditional branch: fallthrough now, target later
            if ops and ops[0].type == arm.ARM_OP_IMM:
                queue.append(ops[0].imm & 0xFFFFFFFF)
        elif mn.startswith("bx") or mn.startswith("pop"):
            return
        elif ops and ops[0].type == arm.ARM_OP_REG:
            regs[insn.reg_name(ops[0].reg)] = None
        pc = nxt


# Execute: main chain, then queued conditional targets (state approximated as empty;
# generated tolua registration code has no conditionals inside the module stack).
queue.append(start)
while queue:
    t = queue.pop(0)
    run(t, {r: None for r in REGS})
    queue = [q for q in queue if q not in visited]
calls.sort(key=lambda c: c[0])

entries, stack, cur_class = [], [], None
stats = collections.Counter()
for addr, name, (r0, r1, r2, r3) in calls:
    s1 = cstr_va(r1) if isinstance(r1, int) else None
    s2 = cstr_va(r2) if isinstance(r2, int) else None
    s3 = cstr_va(r3) if isinstance(r3, int) else None
    mod = ".".join(stack) if stack else "(root)"
    if not name.startswith("tolua_"):
        entries.append({"kind": "call", "name": name})
        continue
    if name == "tolua_open":
        entries.append({"kind": "open"})
    elif name == "tolua_reg_types":
        entries.append({"kind": "reg_types"})
    elif name == "tolua_module":
        entries.append({"kind": "module", "module": mod, "name": s1, "hasvar": r2})
        stats["module"] += 1
    elif name == "tolua_beginmodule":
        stack.append(s1 if s1 else mod)
        cur_class = None
    elif name == "tolua_endmodule":
        if stack:
            stack.pop()
        cur_class = None
    elif name == "tolua_cclass":
        cur_class = s2 or s1
        entries.append({"kind": "cclass", "module": mod, "lname": s1, "name": s2, "base": s3})
        stats["cclass"] += 1
    elif name == "tolua_function":
        entries.append({"kind": "function", "module": mod, "class": cur_class, "name": s1})
        stats["function"] += 1
        if s1 is None:
            stats["function_unknown"] += 1
    elif name == "tolua_constant":
        # soft-float ABI: double value passed as r2 (low 32 bits) / r3 (high 32 bits)
        val = None
        if isinstance(r2, int) and isinstance(r3, int):
            val = struct.unpack("<d", struct.pack("<II", r2 & 0xFFFFFFFF, r3 & 0xFFFFFFFF))[0]
        entries.append({"kind": "constant", "module": mod, "class": cur_class, "name": s1, "value": val})
        stats["constant"] += 1
    elif name == "tolua_variable":
        entries.append({"kind": "variable", "module": mod, "class": cur_class, "name": s1})
        stats["variable"] += 1
    elif name == "tolua_array":
        entries.append({"kind": "array", "module": mod, "class": cur_class, "name": s1, "size": r2})
        stats["array"] += 1
    elif name == "tolua_usertype":
        entries.append({"kind": "usertype", "module": mod, "name": s1})
        stats["usertype"] += 1
    else:
        entries.append({"kind": "other", "name": name})
        stats["other:" + name] += 1

json.dump(entries, open(out, "w"), indent=0)
print("visited insns", len(visited), "calls", len(calls))
print("stats:", dict(stats))
print("non-tolua calls:", collections.Counter(x["name"] for x in entries if x["kind"] == "call").most_common(10))
print("leftover module stack:", stack)
