#!/usr/bin/env python3
"""Кружки видов на карточках стилей: щелчок достаётся тому кружку, по которому нажали, в любом стиле. Запуск: tools/box run python3 tools/sandbox/dots_test.py [щелчков [страница]]
Экран 1920×1080, панель слева. Места кружков взяты в стиле «Стекло» и не меняются: стиль не должен уводить их из-под мыши."""
import json, os, random, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *map(str, a)], capture_output=True, text=True).stdout.strip()
M = lambda *a: subprocess.run(["python3", os.path.join(os.path.dirname(__file__), "mouse.py"), *map(str, a)], check=True)
X = {"glass glass-blue": 801, "glass glass-red": 825, "glass glass-night": 848, "glass glass-matte": 872, "nothing nothing": 1264, "nothing minimal": 1288, "clay clay": 1473, "clay clay-dark": 1497}
Y, bad, n = 254, 0, int(sys.argv[1]) if len(sys.argv) > 1 else 40
file = os.environ["TACTO_CONFIG_DIR"] + "/settings.json"; before = open(file).read(); random.seed(int(os.environ.get("SEED", 7)))
M("move", 1000, 900); I("preset", "glass-blue"); time.sleep(.6); I("settings", sys.argv[2] if len(sys.argv) > 2 else "look"); time.sleep(1.5)
want = [random.choice(list(X)) for _ in range(n)]
for i, w in enumerate(want):
    x, y, slow = X[w] + random.randint(-7, 7), Y + random.randint(-5, 9), i % 3
    # медленно через всю карточку, с остановкой на ней; прямо на кружок; сразу щелчок
    if slow == 0: M("move", x - 60, y - 50, "wait", 600, "glide", x, y, 250, "wait", 400, "click", x, y)
    elif slow == 1: M("move", x, y, "wait", 250, "click", x, y)
    else: M("click", x, y)
    time.sleep(.45); got = I("style")
    if got != w: time.sleep(.8); late = I("style"); bad += 1; print("поздно" if late == w else "совсем", f"✗ {i}: нажал {w} ({x},{y}), стало {got}", flush=True)
print("✓" if not bad else "✗", f"щелчков {n}, мимо {bad}")
time.sleep(.8); open(file, "w").write(before); time.sleep(.6); raise SystemExit(bad > 0)
