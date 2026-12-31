#!/usr/bin/env python3
"""vtable / call-summary helpers for libAppPlayJNI.so (shares mwdis.Bin).

  vt.py dump ADDR N            print N i32 values at virtual address ADDR
  vt.py vtable NAME [COUNT]    print the first COUNT (default 80) slots of the
                               vtable of class NAME ("vtable for NAME")
  vt.py calls ADDR [LEN]       one line per call in the function: target symbol
                               (or "vt+0xNN" for a virtual call) and the register
                               holding `this`
  vt.py strings ADDR [LEN]     string constants referenced by the function
"""
import struct
import sys

sys.path.insert(0, __file__.rsplit("/", 1)[0])
import mwdis  # noqa: E402


def bin_of():
    return mwdis.Bin(mwdis.SO_DEFAULT)


def cmd_dump(b, addr, n):
    raw = b.read(addr, n * 4)
    print(" ".join(str(v) for v in struct.unpack("<%di" % n, raw)))


def cmd_vtable(b, name, count):
    if name.startswith("0x"):
        vt = int(name, 16)
    else:
        syms = [s for s in b.syms if s[3] == "vtable for " + name]
        if not syms:
            print("no vtable for", name)
            return
        vt = syms[0][0] + 16  # skip offset-to-top / typeinfo
    for i in range(count):
        raw = b.read(vt + i * 8, 8)
        (t,) = struct.unpack("<Q", raw)
        nm = b.rel.get(vt + i * 8)
        if isinstance(nm, tuple) and nm[0] == "addend":
            nm = b.name_of(nm[1]) or hex(nm[1])
        if nm is None:
            nm = b.name_of(t)
        print("#%-3d +0x%03x %s" % (i, i * 8, nm))


def cmd_calls(b, addr, length):
    code = b.read(addr, length)
    last_adrp = {}
    for ins in b.md.disasm(code, addr):
        m = ins.mnemonic
        ops = ins.op_str
        if m == "bl":
            t = int(ops[1:], 16)
            print("%x  bl %s" % (ins.address, b.name_of(t)))
        elif m in ("blr", "br"):
            reg = ops.split(",")[0]
            # look back for ldr xN,[xM,#off]
            print("%x  %s %s" % (ins.address, m, ops))
        elif m == "adrp":
            r, imm = ops.split(", ")
            last_adrp[r] = int(imm, 16)
        elif m.startswith("ldr") and "[" in ops:
            # string constants: adrp xN,page ; add xN,xN,off ; bl cstr-ish
            pass


def cmd_strings(b, addr, length):
    code = b.read(addr, length)
    pages = {}
    for ins in b.md.disasm(code, addr):
        m, ops = ins.mnemonic, ins.op_str
        if m == "adrp":
            r, imm = ops.split(", ")
            pages[r] = int(imm[1:] if imm.startswith("#") else imm, 16) if not imm.startswith("#") else int(imm[1:], 16)
        elif m == "add" and "," in ops:
            parts = [p.strip() for p in ops.split(",")]
            if len(parts) == 3 and parts[0] == parts[1] and parts[1] in pages and parts[2].startswith("#"):
                va = pages[parts[1]] + int(parts[2][1:], 16)
                s = b.cstr(va)
                if s and len(s) > 2:
                    print("%x  %r" % (ins.address, s))
                nm = b.rel.get(va)
                if nm:
                    print("%x  -> %s" % (ins.address, nm))


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return
    b = bin_of()
    if args[0] == "dump":
        cmd_dump(b, int(args[1], 16), int(args[2]))
    elif args[0] == "vtable":
        cmd_vtable(b, args[1], int(args[2]) if len(args) > 2 else 80)
    elif args[0] == "calls":
        cmd_calls(b, int(args[1], 16), int(args[2]) if len(args) > 2 else 512)
    elif args[0] == "strings":
        cmd_strings(b, int(args[1], 16), int(args[2]) if len(args) > 2 else 512)


if __name__ == "__main__":
    main()
