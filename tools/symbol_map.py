#!/usr/bin/env python3
"""Dump + demangle all exported FUNC symbols of libAppPlayJNI.so, and build a
class -> methods map. Output:
  <prefix>_symbols.tsv   size \t mangled \t demangled
  <prefix>_classes.txt   class -> method list (signatures)
  <prefix>_ns.txt        namespace -> (#classes, #methods)
"""
import collections
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from elf_tools import Elf  # noqa

so, prefix = sys.argv[1], sys.argv[2]
e = Elf(so)
rows = []
for n, v, sz, info, shndx in e.dynsyms():
    if n and v and (info & 0xF == 2) and not n.startswith(("Java_", "__cxa", "_ZTV", "_ZTI", "_ZTS")):
        rows.append((sz, n))
mangled = [n for _, n in rows]
dem = subprocess.run(["c++filt"], input="\n".join(mangled), capture_output=True, text=True, check=True).stdout.split("\n")
with open(prefix + "_symbols.tsv", "w") as f:
    for (sz, n), d in zip(rows, dem):
        f.write("%d\t%s\t%s\n" % (sz, n, d))

classes = collections.defaultdict(list)
ns_methods = collections.Counter()
ns_classes = collections.defaultdict(set)
free = []
templates = 0
for sz, n, d in zip((r[0] for r in rows), (r[1] for r in rows), dem):
    if d.startswith("_Z") or d.startswith("__") or not d or "(" not in d:
        # template instance / un-demangled / variable
        if d.startswith("_Z"):
            templates += 1
        continue
    # split "ret ns::Class::method(params) const" : take text before first "("
    head = d.split("(", 1)[0]
    if "::" not in head:
        free.append((d, sz))
        continue
    qname = head.split("::")
    method = qname[-1].split()[-1]      # strip return type glued to method
    cls = "::".join(qname[:-1])
    # remove return type glued to class start: "void Ogre::Foo" handled by split on space
    parts = cls.split()
    if len(parts) > 1 and "::" not in parts[-1] and cls.count("::") and parts[-1].find("::") < 0:
        pass
    cls = parts[-1] if ("::" in parts[-1]) else cls
    ns = "::".join(cls.split("::")[:-1]) or "(global)"
    if "<" in cls or "<" in method:
        templates += 1
        continue
    classes[cls].append((method, d, sz))
    ns_methods[ns] += 1
    ns_classes[ns].add(cls)

with open(prefix + "_classes.txt", "w") as f:
    f.write("# exported FUNC symbols: %d  (class-methods %d, free funcs %d, template/skipped %d)\n" % (
        len(rows), sum(len(v) for v in classes.values()), len(free), templates))
    f.write("# namespaces:\n")
    for ns, m in ns_methods.most_common():
        f.write("#   %5d methods %4d classes  %s\n" % (m, len(ns_classes[ns]), ns))
    for cls in sorted(classes, key=lambda c: (-ns_methods["::".join(c.split("::")[:-1]) or "(global)"], c)):
        f.write("\n==== %s  (%d methods) ====\n" % (cls, len(classes[cls])))
        for method, d, sz in sorted(classes[cls], key=lambda t: t[0]):
            f.write("  %6d  %s\n" % (sz, d))
with open(prefix + "_free.txt", "w") as f:
    for d, sz in sorted(free):
        f.write("%6d  %s\n" % (sz, d))
print("funcs", len(rows), "classes", len(classes), "free", len(free), "skipped", templates)
