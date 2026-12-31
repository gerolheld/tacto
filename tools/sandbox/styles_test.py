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
keys = ("look.style", "look.mode", "look.accent", "wall.kind", "wall.path", "scene.kind", "scene.paint", "scene.off", "motion.speed", "motion.bounce", "widgets.shade", "win.gapsOut", "win.blur", "island.on", "bar.clock")
file = os.environ["TACTO_CONFIG_DIR"] + "/settings.json"; before = open(file).read()
P("win.gapsOut", 17); P("motion.speed", 1.3); P("wall.kind", "theme"); P("scene.kind", "slice")
for _ in range(30):      # пресеты дочитываются вскоре после запуска
    shelf = json.loads(I("styles") or "[]")
    if shelf and all(s["kinds"] for s in shelf): break
    time.sleep(.1)
ok("стили в списке", [s["id"] for s in shelf], ["nothing", "clay"])
wall = lambda: (G("wall.kind"), G("scene.kind"), I("wall")); w0 = wall()
for s in ("nothing", "minimal", "clay", "clay-dark"): wear(s); ok(f"{s}: обои прежние", wall(), w0)
ok("отступы и скорость человека на месте", (G("win.gapsOut"), G("motion.speed")), (17, 1.3))
wear("minimal"); ok("минимум", (G("island.on"), G("bar.clock"), I("style")), (False, "text", "nothing minimal")); wear("nothing"); ok("после минимума всё вернулось", (G("island.on"), I("style")), (True, "nothing nothing"))
P("wall.path", "/usr/share/wallpapers/x.png"); P("wall.kind", "image"); wear("clay"); ok("своя картинка остаётся", (G("wall.kind"), G("wall.path")), ("image", "/usr/share/wallpapers/x.png"))
P("wall.kind", "dots"); wear("nothing"); ok("точки остаются", G("wall.kind"), "dots")
P("look.mode", "dark"); P("wall.kind", "theme"); P("scene.kind", "auto"); time.sleep(.2); a = I("wall"); wear("clay"); ok("«Как в стиле» меняется со стилем", (a, I("wall")), ("eclipse style", "clay style"))
I("set", "look.style", "blueprint"); time.sleep(.3); ok("«Чертёж» у того, кто его поставил, работает", (G("look.style"), "blueprint" in [s["id"] for s in json.loads(I("styles"))]), ("blueprint", False))
# 0.13: «Стекла» и «Глитча» нет. Настройки прежней версии и свои пресеты с ними переезжают
def old(o): time.sleep(.6); open(file, "w").write(json.dumps(dict({"version": 3}, **o))); time.sleep(1)
old({"look.style": "glitch", "look.glitchPal": "ash", "wall.kind": "theme", "win.gapsOut": 17}); ok("«Глитч» стал «Точкой», обои и отступы прежние", (G("look.style"), I("wall"), G("win.gapsOut")), ("nothing", "slice own", 17))
old({"look.style": "glass", "look.glass": "#118833", "look.accent": "#3366FF", "motion.speed": .8, "look.presetLayout": {"motion.speed": {"was": 1.3, "put": .8}}}); ok("«Стекло» стало «Точкой», своё вернулось", (G("look.style"), G("look.accent"), G("motion.speed")), ("nothing", "#3366FF", 1.3))
P("win.gapsOut", 12); time.sleep(.6); ok("лишнего в файле нет", [k for k in json.load(open(file)) if k.startswith(("look.glass", "look.glitch"))], [])
time.sleep(.8); open(file, "w").write(before); time.sleep(.6); raise SystemExit(bad > 0)
