"""Write tools/ref/chunknoise.txt: reference noise fields + blocks from the original engine.

usage: dump_chunknoise_ref.py OUTFILE [SEED1 SEED2 CX CZ ...]   (default: a few built-in cases)
Each case writes lines (doubles as 16 hex digits of their bit pattern):
  case SEED1 SEED2 CX CZ
  grid <81 biome ids of the 9x9 ecosystem grid>
  minmax <id:min:max ...> (biomedef MinHeight/MaxHeight of every id in the grid)
  n188 n170 n140 n158 <noise arrays>
  noise <425 field values>
  height <256 top solid y per column (x*16+z), -1 when the column is empty>
  hash <FNV-1a 64 of the 65536 block words>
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
from unicorn import UC_HOOK_CODE
from unicorn.arm64_const import *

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
    if name in NAMES:
        f = lambda k: float(r[col(k)]) if r[col(k)].strip() else 0.0
        biomes[NAMES.index(name)] = (f("MinHeight"), f("MaxHeight"))

def run(seed1, seed2, cx, cz):
    e = emu.Emu()
    B = emu.BASE
    dm = e.alloc(0x1000); e.write(dm, b"\0" * 0x1000)
    e.write(B + 0x2916978, struct.pack("<Q", dm))
    openfile = B + 0x1642834
    def no_file(uc, pc, size, ud):
        uc.reg_write(UC_ARM64_REG_X0, 0)
        uc.reg_write(UC_ARM64_REG_PC, uc.reg_read(UC_ARM64_REG_LR))
    e.uc.hook_add(UC_HOOK_CODE, no_file, begin=openfile, end=openfile + 4)
    e.uc.ctl_remove_cache(openfile, openfile + 4)
    world = e.alloc(0x100)
    gen = e.alloc(0x200)
    e.call("ChunkGenNormal::ChunkGenNormal", gen, world, 0, seed1, seed2, cx, cz)
    mgr = e.u64(gen + 0x28)
    arr = e.alloc(8 * 64)
    ecos = {}
    for i in range(64):
        bd = e.alloc(0x200); e.write(bd, b"\0" * 0x200)
        eco = e.alloc(0x20); e.write(eco, b"\0" * 0x20)
        if i in biomes:
            e.write(bd, struct.pack("<i", i))
            e.write(bd + 0x44, struct.pack("<ff", *biomes[i]))
        e.write(eco + 8, struct.pack("<Q", bd))
        e.write(arr + 8 * i, struct.pack("<Q", eco))
        ecos[eco] = i
    e.write(mgr + 0x20, struct.pack("<QQQ", arr, arr + 8 * 64, arr + 8 * 64))
    blocks = e.alloc(0x20000); e.write(blocks, b"\0" * 0x20000)
    out = {}
    def dump_noise(uc, pc, size, ud):
        this = uc.reg_read(UC_ARM64_REG_X0)
        out["noise"] = e.vec_d(uc.reg_read(UC_ARM64_REG_X5))
        out["n140"] = e.vec_d(this + 0x140)
        out["n158"] = e.vec_d(this + 0x158)
        out["n170"] = e.vec_d(this + 0x170)
        out["n188"] = e.vec_d(this + 0x188)
        g0, g1, _ = struct.unpack("<QQQ", e.rd(this + 0x58, 24))
        ids, p = [], g0
        while p < g1:
            ids.append(ecos.get(e.u64(p), -1)); p += 8
        out["grid"] = ids
    n2c = B + 0x154add0
    e.uc.hook_add(UC_HOOK_CODE, dump_noise, begin=n2c, end=n2c + 4)
    e.uc.ctl_remove_cache(n2c, n2c + 4)
    e.call("ChunkGenNormal::generateTerrain", gen, blocks, cx, cz)
    out["blocks"] = struct.unpack("<65536H", e.rd(blocks, 0x20000))
    return out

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

def main():
    out = sys.argv[1]
    cases = [(12345, 6789, 0, 0), (12345, 6789, 3, -2), (20130511, 7, -5, 11), (4660, 4660, 1, 1), (987654321, 123456789, -7, 4)]
    if len(sys.argv) > 2:
        a = [int(v, 0) for v in sys.argv[2:]]
        cases = [tuple(a[i:i + 4]) for i in range(0, len(a), 4)]
    with open(out, "w") as f:
        for seed1, seed2, cx, cz in cases:
            r = run(seed1, seed2, cx, cz)
            print("case", seed1, seed2, cx, cz, "biomes", sorted(set(r["grid"])), file=sys.stderr)
            f.write("case %d %d %d %d\n" % (seed1, seed2, cx, cz))
            f.write("grid " + " ".join(map(str, r["grid"])) + "\n")
            f.write("minmax " + " ".join("%d:%r:%r" % (i, biomes[i][0], biomes[i][1]) for i in sorted(set(r["grid"])) if i in biomes) + "\n")
            for k in ("n188", "n170", "n140", "n158", "noise"):
                f.write(k + " " + " ".join("%016x" % struct.unpack("<Q", struct.pack("<d", v))[0] for v in r[k]) + "\n")
            f.write("height " + " ".join(map(str, heights(r["blocks"]))) + "\n")
            f.write("hash %016x\n" % fnv(r["blocks"]))

if __name__ == "__main__":
    main()
