"""Reference for ChunkGenNormal::replaceEcosysBlocks (surface layers) under unicorn.

usage: oracle_surface.py SEED1 SEED2 CX CZ OUTFILE
Writes the 65536 block words after generateTerrain + replaceEcosysBlocks with fake
ecosystems whose BiomeDef carries MinHeight/MaxHeight/Heat/FillBlock/FillDepth/TopBlock
from biomedef.csv (getBlockDef is hooked to return the requested id).
"""
import sys, struct, csv, io

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)

sys.path.insert(0, "mini-world-for-rust/tools/re")
import emu
from unicorn.arm64_const import *
e = emu.Emu()
B = emu.BASE
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
CSV = REPO + "/assets/csvdef/biomedef.csv"
NAMES = ["OCEAN","PLAINS","DESERT","FOREST","EXTREMEHILLS","SWAMPLAND","TAIGA","JUNGLE","ICE_PLAINS","FROZEN_OCEAN","FROZEN_RIVER","REDSOIL","REDSOIL_SHORE","DESERT_HILLS","FOREST_HILLS","TAIGA_HILLS","ICE_MOUNTAINS","JUNGLE_HILLS","RIVER","BEACH","EXTREMEHILLS_EDGE","Earthcore","AIR_ISLAND","BASIN","BASIN_EDGE","BASIN_BAMBOO","BASIN_PEACH","BIOME_PLANET_SAPCE","BIOME_PLANET_SAPCE_HILLS","BIOME_PLANET_SAPCE_SUB1","BIOME_PLANET_SAPCE_SUB2","BIOME_PLANET_SAPCE_SUB3","BIOME_PLANET_SAPCE_AIRLANDS_BASE","BIOME_PLANET_SAPCE_AIRLANDS","BIOME_PLANET_SAPCE_AIRLANDS_SUB1","BIOME_PLANET_SAPCE_AIRLANDS_SUB2","BIOME_PLANET_SAPCE_AIRLANDS_SUB3","BIOME_PLANET_SAPCE_AIRLANDS_SUB4","BIOME_PLANET_SAPCE_AIRLANDS_SUB5","RAINFOREST"]
rows = list(csv.reader(io.StringIO(open(CSV, "rb").read().decode("gbk"))))
hdr = rows[1]
def col(name):
    return hdr.index(name)
biomes = {}
for r in rows[3:]:
    if not r or not r[col("TypeName")].strip():
        continue
    name = r[col("TypeName")].strip()
    if name not in NAMES:
        continue
    f = lambda k: float(r[col(k)]) if r[col(k)].strip() else 0.0
    i = lambda k: int(float(r[col(k)])) if r[col(k)].strip() else 0
    biomes[NAMES.index(name)] = dict(min=f("MinHeight"), max=f("MaxHeight"), heat=f("Heat"), fill=i("FillBlock"), depth=i("FillDepth"), top=i("TopBlock"))

def run(seed1, seed2, cx, cz):
    dm = e.alloc(0x1000); e.write(dm, b"\0" * 0x1000); e.write(B + 0x2916978, struct.pack("<Q", dm))
    from unicorn import UC_HOOK_CODE
    openfile = B + 0x1642834
    def no_file(uc, pc, size, ud):
        uc.reg_write(UC_ARM64_REG_X0, 0); uc.reg_write(UC_ARM64_REG_PC, uc.reg_read(UC_ARM64_REG_LR))
    e.uc.hook_add(UC_HOOK_CODE, no_file, begin=openfile, end=openfile + 4)
    e.uc.ctl_remove_cache(openfile, openfile + 4)
    # DefManager::getBlockDef(int id, bool) -> a fake BlockDef whose first int is the id
    getbd = B + 0x9b9190
    defs = {}
    def fake_bd(uc, pc, size, ud):
        i = uc.reg_read(UC_ARM64_REG_X1) & 0xffffffff
        if i not in defs:
            defs[i] = e.alloc(16); e.write(defs[i], struct.pack("<iiii", i, 0, 0, 0))
        uc.reg_write(UC_ARM64_REG_X0, defs[i])
        uc.reg_write(UC_ARM64_REG_PC, uc.reg_read(UC_ARM64_REG_LR))
    e.uc.hook_add(UC_HOOK_CODE, fake_bd, begin=getbd, end=getbd + 4)
    e.uc.ctl_remove_cache(getbd, getbd + 4)
    world = e.alloc(0x100)
    gen = e.alloc(0x200)
    e.call("ChunkGenNormal::ChunkGenNormal", gen, world, 0, seed1, seed2, cx, cz)
    mgr = e.u64(gen + 0x28)
    arr = e.alloc(8 * 64)
    for i in range(64):
        bd = e.alloc(0x200); e.write(bd, b"\0" * 0x200)
        eco = e.alloc(0x20); e.write(eco, b"\0" * 0x20)
        if i in biomes:
            b = biomes[i]
            e.write(bd, struct.pack("<i", i))
            e.write(bd + 0x44, struct.pack("<fff", b["min"], b["max"], b["heat"]))
            e.write(bd + 0x54, struct.pack("<iii", b["fill"], b["depth"], b["top"]))
        e.write(eco + 8, struct.pack("<Q", bd))
        e.write(arr + 8 * i, struct.pack("<Q", eco))
    e.write(mgr + 0x20, struct.pack("<QQQ", arr, arr + 8 * 64, arr + 8 * 64))
    blocks = e.alloc(0x20000); e.write(blocks, b"\0" * 0x20000)
    e.call("ChunkGenNormal::generateTerrain", gen, blocks, cx, cz)
    # the 16x16 ecosystem vector of the chunk, then the surface pass
    ecos = e.alloc(24); e.write(ecos, b"\0" * 24)
    e.call("EcosysMgrNormal::getGenEcosystems", mgr, ecos, cx << 4, cz << 4, 16, 16)
    if "-v" in sys.argv:
        g0, g1, _ = struct.unpack("<QQQ", e.rd(ecos, 24))
        ids = []
        p_ = g0
        while p_ < g1:
            eco = e.u64(p_); ids.append(struct.unpack("<i", e.rd(e.u64(eco + 8), 4))[0]); p_ += 8
        for r in range(16): print(" ".join("%2d" % v for v in ids[r * 16:(r + 1) * 16]), file=sys.stderr)
    e.call("ChunkGenNormal::replaceEcosysBlocks", gen, cx, cz, blocks, ecos)
    return struct.unpack("<65536H", e.rd(blocks, 0x20000))

def heights(blocks):
    res = []
    for x in range(16):
        for z in range(16):
            top = -1
            for y in range(128):
                if blocks[(y << 8) | (z << 4) | x] != 0:
                    top = y
            res.append(top)
    return res

def fnv(blocks):
    h = 0xcbf29ce484222325
    for v in blocks:
        h ^= v; h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return h

if __name__ == "__main__":
    cases = [(12345, 6789, 0, 0), (12345, 6789, 3, -2), (20130511, 7, -5, 11), (4660, 4660, 1, 1), (987654321, 123456789, -7, 4)]
    if len(sys.argv) > 2:
        a = [int(v, 0) for v in sys.argv[2:6]]
        cases = [tuple(a[i:i + 4]) for i in range(0, len(a), 4)]
    with open(sys.argv[1], "w") as f:
        for seed1, seed2, cx, cz in cases:
            bl = run(seed1, seed2, cx, cz)
            f.write("surface %d %d %d %d\n" % (seed1, seed2, cx, cz))
            f.write("height " + " ".join(map(str, heights(bl))) + "\n")
            f.write("hash %016x\n" % fnv(bl))
            f.write("blocks " + " ".join(map(str, bl[:2048])) + "\n")
            from collections import Counter
            print("surface", seed1, seed2, cx, cz, Counter(bl).most_common(6), file=sys.stderr)
