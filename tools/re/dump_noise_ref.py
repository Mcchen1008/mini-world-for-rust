"""Reference outputs of the original NoiseGeneratorPerlin / NoiseGeneratorOctaves (run under unicorn).

Output lines (tools/ref/noise.txt):
  ctor SEED64 x_bits z_bits y_bits perm[0..255]...
  gen SEED64 OCTAVES X Y Z NX NY NZ XS YS ZS v0_bits v1_bits ...   (3-D generateNoiseOctaves)
  gen2 SEED64 OCTAVES X Z NX NZ XS ZS v0_bits ...                   (2-D overload)
"""
import sys, struct

# repo root (tools/re/<this file>); capstone/unicorn/pyelftools may live in a separate directory
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
for _p in (_os.environ.get('MW_PY', ''), '/mnt/py'):
    if _p and _os.path.isdir(_p):
        sys.path.insert(0, _p)

sys.path.insert(0, REPO + "/tools/re")
import emu
e = emu.Emu()
BITS = lambda v: struct.unpack("<Q", struct.pack("<d", v))[0]
FBITS = lambda v: struct.unpack("<I", struct.pack("<f", v))[0]
def bits_str(vs):
    return " ".join(f"{BITS(v):016x}" for v in vs)
def mk(seed64, octaves):
    rand = e.alloc(16)
    e.call("_ZN12ChunkRandGen9setSeed64El", rand, seed64)
    oct = e.alloc(24)
    e.call("NoiseGeneratorOctaves::NoiseGeneratorOctaves", oct, rand, octaves)
    return rand, oct
def ctor_line(seed64):
    rand = e.alloc(16)
    e.call("_ZN12ChunkRandGen9setSeed64El", rand, seed64)
    per = e.alloc(0x818)
    e.call("NoiseGeneratorPerlin::NoiseGeneratorPerlin", per, rand)
    # layout: x, y, z (doubles), then int permutations[512]
    xyz = [e.f64(per + 8 * i) for i in range(3)]
    perm = [e.i32(per + 24 + 4 * i) for i in range(512)]
    print("ctor", f"{seed64:x}", bits_str(xyz), " ".join(map(str, perm[:256])))
out = sys.argv[1]
with open(out, "w") as f:
    sys.stdout = f
    # getFloat / getDouble probe
    rand = e.alloc(16)
    e.call("_ZN12ChunkRandGen7setSeedEj", rand, 12345)
    print("rand", "12345", hex(e.u64(rand)), f"{BITS(e.call('ChunkRandGen::getDouble', rand)[1]):016x}", hex(e.u64(rand)))
    e.call("_ZN12ChunkRandGen7setSeedEj", rand, 12345)
    r = e.call("ChunkRandGen::getFloat", rand)
    print("randf", "12345", f"{FBITS(r[2]):08x}")
    for sd in (0x1234ABCD330E, 0x123456789ABCDEF0, 7):
        ctor_line(sd)
    cases = [
        (4, 2, 3, 4, 3, 2, 3, 0.5, 0.25, 0.125),
        (4, -3, 1, -2, 2, 1, 2, 0.00625, 1.0, 0.00625),
        (8, 0, 10, 0, 5, 1, 5, 0.005, 1.0, 0.005),
        (16, 100, 0, -100, 2, 3, 2, 0.125, 0.5, 0.125),
        (1, 7, 7, 7, 1, 1, 1, 1.0, 1.0, 1.0),
        (3, 0, 0, 0, 4, 4, 4, 0.03125, 0.0625, 0.03125),
    ]
    for sd in (0x1234ABCD330E, 0x123456789ABCDEF0, 7):
        for (oc, x, y, z, nx, ny, nz, xs, ys, zs) in cases:
            rand, oct = mk(sd, oc)
            o = e.alloc(24)
            e.write(o, b"\0" * 24)
            e.call(0x155f824 + emu.BASE, oct, o, x, y, z, nx, ny, nz, float_args=(xs, ys, zs))
            vals = e.vec_d(o)
            print("gen", f"{sd:x}", oc, x, y, z, nx, ny, nz, xs, ys, zs, bits_str(vals))
        for (oc, x, z, n, xs, zs) in [(4, 2, 3, 5, 0.5, 0.25), (16, -5, 7, 3, 0.005, 0.005)]:
            rand, oct = mk(sd, oc)
            o = e.alloc(24)
            e.write(o, b"\0" * 24)
            e.call(0x155f984 + emu.BASE, oct, o, x, z, n, n + 1, float_args=(xs, zs))
            vals = e.vec_d(o)
            print("gen2", f"{sd:x}", oc, x, z, n, n + 1, xs, zs, bits_str(vals))
    sys.stdout = sys.__stdout__
print("done")
