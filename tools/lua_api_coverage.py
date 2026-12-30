#!/usr/bin/env python3
"""Cross-reference the unimplemented native members (PROBE-MISSING lines of the
coverage probe) with the game scripts: for every member count how often the
scripts call `:member(` / `.member(`.

Usage: python3 -I tools/lua_api_coverage.py <probe-output.txt> <assets_dir> <out_dir>

`probe-output.txt` is the output of
  cargo test --release --lib probe -- --ignored --nocapture   (grep PROBE-MISSING)
"""
import collections
import os
import re
import sys

missing_path, assets, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]
missing = [l.strip().replace("PROBE-MISSING ", "") for l in open(missing_path) if l.strip().startswith("PROBE-MISSING")]

src = []
for root, _dirs, files in os.walk(assets):
    for f in files:
        if f.endswith(".lua"):
            try:
                src.append(open(os.path.join(root, f), encoding="utf-8", errors="ignore").read())
            except Exception:
                pass
allsrc = "\n".join(src)
print("lua files:", len(src), "chars:", len(allsrc))

rows = []
for m in missing:
    err = m.endswith("(error)")
    name = m.replace(" (error)", "")
    cls, member = name.rsplit(".", 1)
    pat = re.compile(r"[.:]\s*" + re.escape(member) + r"\s*\(")
    n = len(pat.findall(allsrc))
    rows.append((n, cls, member, err))
rows.sort(key=lambda r: (-r[0], r[1], r[2]))
used = [r for r in rows if r[0] > 0]
print("missing total", len(rows), "used-by-scripts", len(used), "errors", sum(1 for r in rows if r[3]))
with open(os.path.join(out_dir, "missing_used.txt"), "w") as f:
    for n, cls, member, err in used:
        f.write("%d\t%s.%s%s\n" % (n, cls, member, " ERROR" if err else ""))
with open(os.path.join(out_dir, "missing_unused.txt"), "w") as f:
    for n, cls, member, err in rows:
        if n == 0:
            f.write("%s.%s%s\n" % (cls, member, " ERROR" if err else ""))
bycls = collections.Counter(r[1] for r in used)
print("classes with used-missing:", len(bycls))
print(bycls.most_common(80))
