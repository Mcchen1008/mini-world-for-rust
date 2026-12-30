#!/usr/bin/env python3
"""Call a list of Lua UI handlers (`Xxx_OnClick`) inside a running engine.

Every handler is wrapped in `pcall`; a failure prints `STRESS-FAIL <name>: <err>`
so the run log lists exactly which handler breaks. Usage:

  python3 -I tools/ui_stress_run.py <engine> <assets> <data> <out.log> <base_frame> <handler>...
"""
import subprocess
import sys

engine, _assets, data, out, base = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5])
handlers = sys.argv[6:]
pre = sys.argv[1]
# the click sequence is passed through the environment (`STRESS_PRE`), e.g.
# "20:800,467 50:667,540 90:258,400"
import os  # noqa: E402

pre_clicks = os.environ.get("STRESS_PRE", "").split()
cmd = [engine, "--headless", "--frames", str(base + 6 * len(handlers) + 20), "--data", data, "--quiet"]
for c in pre_clicks:
    cmd += ["--click", c]
frame = base
for h in handlers:
    code = (
        "local ok, err = pcall(function() return %s() end); "
        "if not ok then print('STRESS-FAIL %s: '..tostring(err)) end"
    ) % (h, h)
    cmd += ["--lua-at", f"{frame}:{code}"]
    frame += 6
with open(out, "w") as f:
    r = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, env={**os.environ, "MW_RECENT": "60"})
print("exit", r.returncode)
