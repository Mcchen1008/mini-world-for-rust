"""Dump reference outputs of every unit of the original terrain-id chain.

Writes analysis/ref_terrain.txt: one line per (seed, unit, area):
  seed kind idx x y w h id id id ...
"""
import sys, json

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)

sys.path.insert(0, REPO + "/tools/re")
import emu

e = emu.Emu()

def vt(o):
    return e.by_addr.get(e.u64(o) - 0x10, "?").replace("vtable for ", "")

def gen(o, x, y, w, h):
    out = e.alloc(24)
    e.write(out, b"\0" * 24)
    fn = e.u64(e.u64(o) + 0x20)
    e.call(fn, o, out, x, y, w, h)
    return e.vec(out)

areas = [(0, 0, 8, 8), (3, 5, 4, 4), (-7, -3, 6, 5), (16, -32, 5, 7), (-1, 0, 3, 3), (100, 100, 2, 2)]
lines = []
for seed in (0x1234, 7, 0xDEADBEEF, 0x1234_5678_9ABC_DEF0, 1):
    g = e.alloc(0x38)
    e.call("TerrainIDGenerator::TerrainIDGenerator", g, seed, 1)
    mix = e.u64(g + 8)
    vor = e.u64(g + 0x10)
    # collect units: voronoi, rivermix, biome chain, river chain
    units = []
    units.append(("VoronoiZoom", 0, vor))
    units.append(("RiverMix", 0, mix))
    for name, start in (("B", e.u64(mix + 0x38)), ("R", e.u64(mix + 0x40))):
        u = start
        n = 0
        while u:
            units.append((name + ":" + vt(u).replace("TGenUnit", ""), n, u))
            n += 1
            u = e.u64(u + 0x28)
    for kind, n, u in units:
        for (x, y, w, h) in areas:
            if kind == "VoronoiZoom" or kind == "RiverMix" or kind.startswith("B:") or kind.startswith("R:"):
                # skip huge areas for the slow full-res units
                if kind == "VoronoiZoom" and w * h > 64:
                    continue
            vals = gen(u, x, y, w, h)
            lines.append(f"{seed} {kind} {n} {x} {y} {w} {h} " + " ".join(map(str, vals)))
    print("seed", seed, "done", flush=True)
open(_os.environ.get("TERRAIN_REF_OUT", _os.path.join(_os.environ.get("TMPDIR", "/tmp"), "ref_terrain.txt")), "w").write("\n".join(lines) + "\n")
print(len(lines), "lines")
