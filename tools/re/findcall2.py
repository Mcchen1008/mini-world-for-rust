"""find 'bl'/'b' callers of a function address (by symbol substring)"""
import sys, struct, bisect

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)

from elftools.elf.elffile import ELFFile
from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM
so = REPO + "/libAppPlayJNI.so"
f = open(so, "rb"); elf = ELFFile(f); data = open(so, "rb").read()
dynsym = elf.get_section_by_name(".dynsym")
syms = sorted((s["st_value"], s["st_size"], s.name) for s in dynsym.iter_symbols() if s.name and s["st_shndx"] != "SHN_UNDEF")
def name_of(v):
    i = bisect.bisect_right(syms, (v, 1 << 62, "")) - 1
    if i >= 0 and syms[i][0] <= v < syms[i][0] + max(syms[i][1], 1):
        return syms[i][2]
    return None
targets = {}
for a, sz, n in syms:
    if any(k in n for k in sys.argv[1:]):
        targets[a] = n
for k in sys.argv[1:]:
    if k.startswith("0x"):
        targets[int(k, 16)] = k
print("targets", {hex(k): v for k, v in targets.items()})
t = elf.get_section_by_name(".text")
md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
md.skipdata = True
for ins in md.disasm(data[t["sh_offset"]:t["sh_offset"] + t["sh_size"]], t["sh_addr"]):
    if ins.mnemonic in ("bl", "b"):
        try: tgt = int(ins.op_str.lstrip("#"), 16)
        except: continue
        if tgt in targets:
            print(f"{ins.address:#x} {ins.mnemonic} {targets[tgt][:50]} in {name_of(ins.address)}")
