#!/usr/bin/env python3
"""De-obfuscate MiniWorld 0.53.15 resource files ("Ogre::confuse" format).

The original engine (libAppPlayJNI.so) decrypts these on load in
`Ogre::RawFileUpdatePkg::openFile` -> `Ogre::UnConfuse`:

  ff d9 ff d7 | BE32 orig_size | XOR16( zlib( data ) )   text resources (lua/xml/csv/txt)
  ff d9 ff d8 | BE32 limit     | XOR16( data[:limit] )   binary resources (ktx/ogg/omod)
  ff d9 ff d9 | XOR16( data )                            (rare, no size field)

XOR16 = repeating 16-byte key d6 02 08 00 f4 fe ff 3f 01 00 00 00 d0 ca 01 00
(stored in the .so at 0x2294800 and used by `Ogre::confuse`).  The key index
restarts at 0 on the first byte after the header.  For the d8 variant the
first `limit` bytes (when 0 < limit <= len-8, else all) are XORed; the rest is plain.

Usage:
  unconfuse.py <assets_dir> [--ext lua,xml,csv] [--dry-run] [--quiet]
"""
import argparse
import os
import sys
import zlib

KEY = bytes.fromhex("d6020800f4feff3f01000000d0ca0100")
MAGIC_TEXT = b"\xff\xd9\xff\xd7"
MAGIC_BIN = b"\xff\xd9\xff\xd8"
MAGIC_RAW = b"\xff\xd9\xff\xd9"


def xor_key(data: bytes, start: int = 0) -> bytes:
    return bytes(b ^ KEY[(i + start) & 15] for i, b in enumerate(data))


def unconfuse(data: bytes):
    """Return (decrypted bytes or None, variant or None)."""
    if data.startswith(MAGIC_TEXT):
        if len(data) < 8:
            return None, "d7"
        size = int.from_bytes(data[4:8], "big")
        try:
            out = zlib.decompress(xor_key(data[8:]))
        except zlib.error as e:
            raise ValueError(f"inflate failed: {e}") from None
        if size != len(out):
            print(f"  warning: size field {size} != inflated {len(out)}", file=sys.stderr)
        return out, "d7"
    if data.startswith(MAGIC_BIN):
        if len(data) < 8:
            return None, "d8"
        limit = int.from_bytes(data[4:8], "big")
        body = data[8:]
        n = limit if 0 < limit <= len(body) else len(body)
        # only the first `limit` bytes are obfuscated (ktx: the header)
        return xor_key(body[:n]) + body[n:], "d8"
    if data.startswith(MAGIC_RAW):
        return xor_key(data[4:]), "d9"
    return None, None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root")
    ap.add_argument("--ext", default="lua,xml,csv,txt,bak", help="extensions to process (default: text resources)")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()
    exts = {e.lower().lstrip(".") for e in args.ext.split(",") if e}
    stats = {"d7": 0, "d8": 0, "d9": 0, "skipped": 0, "plain": 0}
    for dp, _, names in os.walk(args.root):
        for n in names:
            ext = n.rsplit(".", 1)[-1].lower() if "." in n else ""
            if ext not in exts:
                continue
            path = os.path.join(dp, n)
            with open(path, "rb") as fh:
                data = fh.read()
            try:
                out, variant = unconfuse(data)
            except ValueError as e:
                print(f"  error: {path}: {e}", file=sys.stderr)
                stats["skipped"] += 1
                continue
            if out is None:
                stats["plain"] += 1
                continue
            stats[variant] += 1
            if not args.quiet:
                print(f"{variant} {path}: {len(data)} -> {len(out)}")
            if not args.dry_run:
                with open(path, "wb") as fh:
                    fh.write(out)
    print("done:", stats, "(dry run)" if args.dry_run else "")


if __name__ == "__main__":
    main()
