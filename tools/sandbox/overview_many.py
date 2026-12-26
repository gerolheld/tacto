#!/usr/bin/env python3
"""Обзор: скорость первого и следующих открытий, память за N кругов. tools/box run python3 tools/sandbox/overview_many.py [N]"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *a], capture_output=True, text=True).stdout.strip()
S = lambda: json.loads(I("surveyed"))
def mem(): return sum(int(l.split()[1]) for l in open(f"/proc/{pid}/smaps_rollup") if l.startswith(("Pss:", "SwapPss:"))) // 1024
def till(f):
    e = time.time() + 3
    while time.time() < e and not f(S()): time.sleep(.02)
n = int(sys.argv[1]) if len(sys.argv) > 1 else 50; took = []; print("память до", mem(), "МБ")
for i in range(n):
    I("overview"); till(lambda s: s["open"] and s["calm"]); took.append(S()["took"]); I("overview"); I("overview"); till(lambda s: not s["open"] and s["calm"])
    if i in (0, 4, n // 2, n - 1): print(f"круг {i + 1}: память {mem()} МБ, до первого движения {took[-1]} мс", flush=True)
t = sorted(took[1:]); print("первое открытие", took[0], "мс; дальше медиана", t[len(t) // 2], "мс, худшее", t[-1]); time.sleep(2); print("память после", mem(), "МБ;", I("busy"))
