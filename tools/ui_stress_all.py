#!/usr/bin/env python3
"""Run every `*_OnClick` handler of the mobile UI scripts through a live
engine, in batches, and report the handlers that raise.

Handlers are extracted from `assets/ui/mobile/**/*.lua` (`function X_OnClick`)
and each is invoked as `pcall(function() return X_OnClick() end)` at its own
frame, so one broken handler does not stop the sweep. Failures print as
`STRESS-FAIL <name>: <err>` (added by tools/ui_stress_run.py, which does the
actual driving).

Usage:
  python3 -I tools/ui_stress_all.py <engine> <data> <out_dir> lobby|world [batch]

  lobby  clicks through the welcome + login dialogs, then sweeps (base frame 110)
  world  additionally creates and enters a world, then sweeps (base frame 265)
"""
import os, re, subprocess, sys, pathlib

engine, data, out_dir, mode = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
batch_n = int(sys.argv[5]) if len(sys.argv) > 5 else 90
mobile = pathlib.Path("assets/ui/mobile")

names = sorted({m.group(1) for p in mobile.rglob("*.lua")
                for m in re.finditer(r"^function ([A-Za-z0-9_]+_OnClick)\b", p.read_text(encoding="utf-8", errors="replace"), re.M)})
print(f"{len(names)} OnClick handlers")
LOBBY_PRE = "20:800,467 50:667,540"
WORLD_PRE = "20:800,467 50:667,540 90:258,400 130:811,657 170:910,330 210:700,622"
pre, base = (LOBBY_PRE, 110) if mode == "lobby" else (WORLD_PRE, 265)
fails = {}
for i in range(0, len(names), batch_n):
    chunk = names[i:i + batch_n]
    log = os.path.join(out_dir, f"{mode}_{i:04d}.log")
    env = {**os.environ, "STRESS_PRE": pre, "MW_RECENT": "80"}
    subprocess.run(["python3", "-I", os.path.join(os.path.dirname(__file__), "ui_stress_run.py"),
                    engine, "assets", data, log, str(base), *chunk], env=env)
    txt = open(log, encoding="utf-8", errors="replace").read()
    new = {m.group(1): m.group(2)[:200] for line in txt.splitlines()
           if (m := re.match(r"STRESS-FAIL (\S+): (.*)", line))}
    fails.update(new)
    panic = " PANIC!" if "panicked" in txt else ""
    sm = re.search(r"^frames=\d+ .*?errors=(\d+) .*?stub_calls=(\d+)", txt, re.M)
    err, stub = (sm.group(1), sm.group(2)) if sm else ("?", "?")
    print(f"batch {i:04d}: {len(chunk)} handlers, flow errors={err} stubs={stub}{panic}, fails={len(new)}: "
          + ", ".join(sorted(new)[:6]) + (" …" if len(new) > 6 else ""), flush=True)
print("=== FAILED HANDLERS ===")
for k in sorted(fails):
    print(f"{k}: {fails[k]}")
print("total", len(fails))
