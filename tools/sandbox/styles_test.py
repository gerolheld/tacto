#!/usr/bin/env python3
"""Стили и обои не связаны: смена стиля не трогает обои и настройки человека. Запуск: tools/box run python3 tools/sandbox/styles_test.py"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *map(str, a)], capture_output=True, text=True).stdout.strip()
G = lambda k: json.loads(I("get", k)); P = lambda k, v: I("set", k, json.dumps(v)); bad = 0
def ok(what, got, want=True):
    global bad; good = got == want; bad += not good; print(("✓" if good else "✗"), what, "" if good else f"получилось {got}, ждали {want}", flush=True)
def wear(n): I("preset", n); time.sleep(.25)
keys = ("look.style", "look.mode", "look.glass", "look.glassDensity", "look.accent", "wall.kind", "wall.path", "scene.kind", "scene.paint", "scene.off", "motion.speed", "motion.bounce", "widgets.shade", "win.gapsOut", "win.blur", "island.on", "bar.clock")
file = os.environ["TACTO_CONFIG_DIR"] + "/settings.json"; before = open(file).read()
P("win.gapsOut", 17); P("motion.speed", 1.3); P("wall.kind", "theme"); P("scene.kind", "slice")
shelf = json.loads(I("styles")); ok("стили в списке", [s["id"] for s in shelf], ["glass", "glitch", "nothing", "clay"])
wall = lambda: (G("wall.kind"), G("scene.kind"), I("wall")); w0 = wall()
for s in ("glass-blue", "glitch", "nothing", "clay", "clay-dark"): wear(s); ok(f"{s}: обои прежние", wall(), w0)
ok("отступы и скорость человека на месте", (G("win.gapsOut"), G("motion.speed")), (17, 1.3))
wear("glass-night"); ok("ночное стекло ставит своё", (G("motion.speed"), G("motion.bounce")), (.8, .6)); wear("glass-red"); ok("и уносит с собой", (G("motion.speed"), G("widgets.shade")), (1.3, G("widgets.shade"))); ok("вид узнан", I("style"), "glass glass-red")
wear("glass-matte"); wear("minimal"); ok("минимум", (G("island.on"), G("bar.clock"), I("style")), (False, "text", "nothing minimal")); wear("nothing"); ok("после минимума всё вернулось", (G("island.on"), I("style")), (True, "nothing nothing"))
wear("glass-blue"); I("set", "look.glassDensity", 1.1); ok("плотность поправили, кружок отмечен", I("style"), "glass glass-blue"); I("set", "look.glass", "#118833"); ok("цвет свой: кружка нет", I("style"), "glass"); wear("glass-red")
P("wall.path", "/usr/share/wallpapers/x.png"); P("wall.kind", "image"); wear("glass-blue"); ok("своя картинка остаётся", (G("wall.kind"), G("wall.path")), ("image", "/usr/share/wallpapers/x.png"))
P("wall.kind", "dots"); wear("clay"); ok("точки остаются", G("wall.kind"), "dots")
P("wall.kind", "theme"); P("scene.kind", "auto"); time.sleep(.2); a = I("wall"); wear("glitch"); ok("«Как в стиле» меняется со стилем", (a, I("wall")), ("clay style", "slice style"))
I("set", "look.style", "blueprint"); time.sleep(.3); ok("«Чертёж» у того, кто его поставил, работает", (G("look.style"), "blueprint" in [s["id"] for s in json.loads(I("styles"))]), ("blueprint", False))
time.sleep(.8); open(file, "w").write(before); time.sleep(.6); raise SystemExit(bad > 0)
