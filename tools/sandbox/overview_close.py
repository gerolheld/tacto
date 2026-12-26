#!/usr/bin/env python3
"""Обзор: закрывать окна средней кнопкой много раз подряд, оболочка должна выжить. tools/box run python3 tools/sandbox/overview_close.py [СЕКУНД]"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
H = lambda *a: subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
M = lambda *a: subprocess.run([sys.executable, "tools/sandbox/mouse.py", *map(str, a)], check=True)
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *a], capture_output=True, text=True).stdout.strip()
end = time.time() + float(sys.argv[1] if len(sys.argv) > 1 else 45); shut = 0; ps = []
H("eval", "if hl.get_active_workspace().name ~= '7' then hl.dispatch(hl.dsp.focus({ workspace = 7 })) end"); M("move", 1200, 1050)
try:
    while time.time() < end:
        while sum(p.poll() is None for p in ps) < 5:
            ps.append(subprocess.Popen(["alacritty", "--config-file", "/dev/null", "-T", f"закрой {len(ps)}", "-e", "sh", "-c", "while :; do date +%N; sleep .01; done"], stderr=subprocess.DEVNULL))
        time.sleep(.6); I("overview"); time.sleep(.6)
        for _ in range(4):
            s = I("surveyed")
            if not s: print("✗ оболочка упала, закрыто окон:", shut); raise SystemExit(1)
            r = next(iter(json.loads(s)["spots"].values()), None)
            if not r: break
            x, y = r["x"] + r["w"] / 2, r["y"] + r["h"] / 2; M("move", x, y, "wait", 60, "mclick", x, y); shut += 1; time.sleep(.3)
        M("key", "esc", "wait", 350)
finally:
    for p in ps: p.kill()
print("✓ оболочка жива, закрыто окон:", shut)
