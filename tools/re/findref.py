"""find ADRP+ADD / literal-pool references to a virtual address (aarch64)"""
import sys, struct

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)

from elftools.elf.elffile import ELFFile
so = REPO + "/libAppPlayJNI.so"
target = int(sys.argv[1], 16)
f = open(so, "rb"); elf = ELFFile(f); data = open(so, "rb").read()
segs = [(s["p_vaddr"], s["p_vaddr"] + s["p_filesz"], s["p_offset"]) for s in elf.iter_segments() if s["p_type"] == "PT_LOAD"]
def v2o(v):
    for lo, hi, off in segs:
        if lo <= v < hi:
            return v - lo + off
    return None
# symbols for naming
dynsym = elf.get_section_by_name(".dynsym")
syms = sorted((s["st_value"], s["st_size"], s.name) for s in dynsym.iter_symbols() if s.name and s["st_shndx"] != "SHN_UNDEF")
import bisect
def name_of(v):
    i = bisect.bisect_right(syms, (v, 1 << 62, "")) - 1
    if i >= 0 and syms[i][0] <= v < syms[i][0] + max(syms[i][1], 1):
        return syms[i][2]
    return None
page = target & ~0xFFF
lo_off = target & 0xFFF
for lo, hi, off in segs:
    base = v2o(lo)
    for a in range(lo, hi - 4, 4):
        ins = struct.unpack_from("<I", data, v2o(a))[0]
        if (ins & 0x9F000000) == 0x90000000:  # ADRP
            rd = ins & 31
            immlo = (ins >> 29) & 3; immhi = (ins >> 5) & 0x7FFFF
            imm = (immhi << 2) | immlo
            if imm & (1 << 20): imm -= 1 << 21
            if (a & ~0xFFF) + (imm << 12) == page:
                # look ahead for add rd, rd, #lo_off or ldr rd, [rd, #lo_off]
                for b in range(a + 4, a + 4 * 80, 4):
                    i2 = struct.unpack_from("<I", data, v2o(b))[0]
                    if (i2 & 0xFF800000) == 0x91000000 and ((i2 >> 5) & 31) == rd:
                        if ((i2 >> 10) & 0xFFF) == lo_off:
                            print(f"{a:#x} adrp+add -> {target:#x} in {name_of(a)}")
                    if (i2 & 0xFFC00000) == 0xF9400000 and ((i2 >> 5) & 31) == rd:
                        if ((i2 >> 10) & 0xFFF) * 8 == lo_off:
                            print(f"{a:#x} adrp+ldr (GOT) -> {target:#x} in {name_of(a)}")
# literal pools: 8-byte words equal to target in .text (ldr x, =addr)
o = v2o(target)
for lo, hi, off in segs:
    if elf.get_section_by_name(".text") and True:
        pass
t = elf.get_section_by_name(".text")
td = data[t["sh_offset"]:t["sh_offset"] + t["sh_size"]]
pos = 0
while True:
    pos = td.find(struct.pack("<Q", target), pos)
    if pos < 0: break
    lit = t["sh_addr"] + pos
    print(f"literal at {lit:#x} in {name_of(lit)}")
    # find ldr x, [pc, #imm] referencing lit
    for a in range(lit - 0x1000, lit, 4):
        oo = v2o(a)
        if oo is None: continue
        ins = struct.unpack_from("<I", data, oo)[0]
        if (ins & 0xFF000000) == 0x58000000:
            imm19 = (ins >> 5) & 0x7FFFF
            if imm19 & (1 << 18): imm19 -= 1 << 19
            if a + imm19 * 4 == lit:
                print(f"   {a:#x} ldr literal in {name_of(a)}")
    pos += 8
print("--- via relocations")
for sec in elf.iter_sections():
    if sec.header["sh_type"] not in ("SHT_RELA",):
        continue
    for r in sec.iter_relocations():
        if r["r_addend"] == target and r["r_info_type"] == 1027:
            slot = r["r_offset"]
            print(f"reloc slot {slot:#x} ({sec.name})")
            spage = slot & ~0xFFF; soff = slot & 0xFFF
            for lo, hi, off in segs:
                for a in range(lo, min(hi, lo + 0x2000000), 4):
                    ins = struct.unpack_from("<I", data, v2o(a))[0]
                    if (ins & 0x9F000000) == 0x90000000:
                        rd = ins & 31
                        immlo = (ins >> 29) & 3; immhi = (ins >> 5) & 0x7FFFF
                        imm = (immhi << 2) | immlo
                        if imm & (1 << 20): imm -= 1 << 21
                        if (a & ~0xFFF) + (imm << 12) != spage: continue
                        for b in range(a + 4, a + 4 * 6, 4):
                            i2 = struct.unpack_from("<I", data, v2o(b))[0]
                            if (i2 & 0xFFC00000) == 0xF9400000 and ((i2 >> 5) & 31) == rd and ((i2 >> 10) & 0xFFF) * 8 == soff:
                                print(f"   {a:#x} in {name_of(a)}")
