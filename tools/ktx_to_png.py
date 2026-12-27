#!/usr/bin/env python3
"""Convert KTX (Khronos texture) files to plain PNG files with the same stem.

The Android build of the game shipped its textures as ETC1 compressed textures
inside KTX1 containers; the Rust port's software renderer only decodes PNG and
JPEG, so such files showed up as magenta placeholders. This tool turns them
into generic PNGs:

  x.ktx        -> x.png         (RGB PNG)
  x_alpha.ktx  -> x_alpha.png   (8-bit grey PNG: the alpha mask the Android
                                 engine stored next to an ETC1 RGB texture,
                                 the same split the PC build uses for its
                                 `foo.png` + `foo_alpha.png` pairs)

Only the format the APK actually ships is supported (GL_ETC1_RGB8_OES in a KTX1
container, mip-mapped); only mip level 0 is converted. When the target PNG
already exists it is kept (it is the lossless original, the ETC1 data is a
lossy derivative) unless --overwrite is given.

Needs Pillow, numpy and texture2ddecoder (pip)."""
import argparse
import json
import os
import struct
import sys

from PIL import Image
import numpy as np

KTX11_MAGIC = b"\xabKTX 11\xbb\r\n\x1a\n"
GL_ETC1_RGB8_OES = 0x8D64
KNOWN_FORMATS = {0x8D64: "ETC1_RGB8", 0x9274: "ETC2_RGB8", 0x9275: "ETC2_RGBA8", 0x93B0: "ASTC_4x4", 0x93B9: "ASTC_6x6"}


def parse_ktx1(data: bytes):
    if data[:12] != KTX11_MAGIC:
        raise ValueError("not a KTX1 file")
    little = data[12:16] == b"\x01\x02\x03\x04"
    e = "<" if little else ">"
    (gl_type, _type_size, _gl_format, internal, _base, width, height, depth,
     _array, _faces, mips, kv_len) = struct.unpack(e + "12I", data[16:64])
    pos = 64 + kv_len
    image_size = struct.unpack(e + "I", data[pos:pos + 4])[0]
    pos += 4
    level0 = data[pos:pos + image_size]
    return dict(width=width, height=height, depth=depth, internal=internal,
                gl_type=gl_type, mips=mips, level0=level0)


def decode_etc1_rgb(level0: bytes, w: int, h: int) -> np.ndarray:
    import texture2ddecoder
    expected = (max(w, 4) // 4) * (max(h, 4) // 4) * 8
    if len(level0) < expected:
        raise ValueError(f"truncated ETC1 data: {len(level0)} < {expected}")
    buf = texture2ddecoder.decode_etc1(level0[:expected], w, h)
    if len(buf) != w * h * 4:
        raise ValueError(f"decoder returned {len(buf)} bytes, expected {w * h * 4}")
    # texture2ddecoder hands back BGRA byte order (verified against login_bg.png,
    # which ships next to its .ktx): drop alpha and swap to RGB.
    arr = np.frombuffer(buf, dtype=np.uint8).reshape(h, w, 4)
    if arr[..., 3].min() != 255:
        raise ValueError("ETC1 decode produced non-opaque alpha")
    return np.ascontiguousarray(arr[..., 2::-1])


def convert_one(path: str, overwrite: bool, dry_run: bool) -> dict:
    rec = {"src": path}
    with open(path, "rb") as f:
        data = f.read()
    hdr = parse_ktx1(data)
    if hdr["internal"] != GL_ETC1_RGB8_OES or hdr["depth"] != 0 or hdr["gl_type"] != 0:
        raise ValueError(f"unsupported KTX format {KNOWN_FORMATS.get(hdr['internal'], hex(hdr['internal']))} "
                         f"depth={hdr['depth']} glType={hdr['gl_type']}")
    rgb = decode_etc1_rgb(hdr["level0"], hdr["width"], hdr["height"])
    is_alpha = os.path.basename(path).lower().endswith("_alpha.ktx")
    out = path[:-4] + ".png"
    rec.update(w=hdr["width"], h=hdr["height"], mips=hdr["mips"], out=out, alpha_mask=is_alpha,
               out_exists=os.path.exists(out), out_overwritten=False)
    if rec["out_exists"] and not overwrite:
        # Compare against the existing PNG so the report shows whether the two are the same artwork.
        try:
            ref = Image.open(out)
            ref.load()
            ref_rgb = np.asarray(ref.convert("RGB")).astype(np.int16)
            rec["existing_size"] = list(ref.size)
            if ref.size == (hdr["width"], hdr["height"]):
                rec["mean_abs_diff_vs_existing"] = round(float(np.abs(ref_rgb - rgb.astype(np.int16)).mean()), 3)
                rec["max_abs_diff_vs_existing"] = int(np.abs(ref_rgb - rgb.astype(np.int16)).max())
        except Exception as exc:  # noqa: BLE001 - reported, not fatal
            rec["existing_compare_error"] = str(exc)
        rec["action"] = "kept-existing-png"
    else:
        rec["action"] = "wrote-png" if not rec["out_exists"] else "overwrote-png"
        if not dry_run:
            # uint8 HxWx3 -> RGB, uint8 HxW -> "L" (Pillow infers the mode)
            arr = rgb[..., 0] if is_alpha else rgb
            img = Image.fromarray(np.ascontiguousarray(arr))
            tmp = out + ".tmp"
            img.save(tmp, format="PNG", compress_level=9)
            os.replace(tmp, out)
    if dry_run:
        rec["action"] = "(dry-run) " + rec["action"]
    return rec


def iter_ktx(paths):
    for p in paths:
        if os.path.isdir(p):
            for root, _dirs, files in os.walk(p):
                for name in sorted(files):
                    if name.lower().endswith(".ktx"):
                        yield os.path.join(root, name)
        elif p.lower().endswith(".ktx"):
            yield p
        else:
            print(f"skipping {p}: not a .ktx file or directory", file=sys.stderr)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--replace", action="store_true", help="delete the .ktx once its .png is in place")
    ap.add_argument("--overwrite", action="store_true", help="re-encode even when the .png already exists")
    ap.add_argument("--json", metavar="REPORT", help="write a JSON report")
    ap.add_argument("paths", nargs="+")
    args = ap.parse_args(argv)

    records, failures = [], []
    for path in sorted(set(iter_ktx(args.paths))):
        try:
            rec = convert_one(path, args.overwrite, args.dry_run)
            records.append(rec)
            print(f"{rec['action']:<22} {rec['w']}x{rec['h']}{' alpha' if rec['alpha_mask'] else ''}  {path}")
            if args.replace and not args.dry_run and os.path.exists(rec["out"]):
                os.remove(path)
                rec["src_removed"] = True
        except Exception as exc:  # noqa: BLE001 - keep converting the rest
            failures.append({"src": path, "error": str(exc)})
            print(f"FAILED                 {path}: {exc}", file=sys.stderr)
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump({"converted": records, "failed": failures}, f, ensure_ascii=False, indent=1)
    print(f"\n{len(records)} converted, {len(failures)} failed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
