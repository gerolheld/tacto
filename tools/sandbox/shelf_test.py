#!/usr/bin/env python3
# Полка виджетов в правке стола: выдвинуть, поставить щелчком, вытащить мышью, передумать. python3 tools/sandbox/shelf_test.py [снимок.png]
import json, os, subprocess as s, sys, time
os.chdir(os.path.dirname(os.path.abspath(__file__)) + "/../..")
b = lambda *a: s.run(["tools/box", *map(str, a)], capture_output=True, text=True).stdout.strip()
I = lambda *a: b("ipc", "tacto", *a); M = lambda *a: b("m", *a); L = lambda: json.loads(I("get", "widgets.layout"))
bad = 0
def ok(t, v, want=True):
    global bad; good = v == want; bad += not good; print("✓" if good else "✗", t, "" if good else f"вышло {v}, ждали {want}", flush=True)
I("reset", "widgets.layout"); time.sleep(.4); base = L(); had = {w["id"] for w in base}
new = lambda: [w for w in L() if w["id"] not in had]
TAB = (972, 1046); CHIP = (330, 620); FREE = (400, 640)      # язычок, первая карточка (календарь), свободное место слева
out = lambda to, ms=300, *end: M("move", 900, 640, "glide", *CHIP, 80, "wait", 150, "down", "wait", 60, "glide", *to, ms, "wait", 200, *(end or ("up", "wait", 500)))
M("move", 300, 600, "wait", 200, "rclick", 300, 700, "wait", 1800)
M("click", *CHIP, "wait", 300); ok("закрытая полка ничего не ставит", new(), [])
M("click", *TAB, "wait", 700, "click", *CHIP, "wait", 500); ok("щелчок ставит один", [w["type"] for w in new()], ["calendar"])
M("key", "ctrl+z", "wait", 300); ok("отмена убирает", new(), [])
M("click", *TAB, "wait", 700); out(FREE); w = new(); ok("вытащил мышью: один", [x["type"] for x in w], ["calendar"])
if w: c = ((w[0]["x"] + w[0]["w"] / 2) * 146, (w[0]["y"] + w[0]["h"] / 2) * 146); ok("встал под мышь, мимо не больше полуячейки", abs(c[0] - FREE[0]) < 75 and abs(c[1] - FREE[1]) < 75)
M("key", "ctrl+z", "wait", 300); ok("вытаскивание это один шаг отмены", (new(), json.dumps(L()) == json.dumps(base)), ([], True))
M("key", "ctrl+shift+z", "wait", 300); ok("вернуть", len(new()), 1); M("key", "ctrl+z", "wait", 300)
M("drag", *TAB, 972, 640, 260, "wait", 600, "click", *CHIP, "wait", 400); ok("полку вытянули рукой", len(new()), 1); M("key", "ctrl+z", "wait", 300)
M("drag", *TAB, 972, 1010, 200, "wait", 600, "click", *CHIP, "wait", 300); ok("потянули чуть-чуть: вернулась", new(), [])
M("click", *TAB, "wait", 600, "click", 200, 300, "wait", 600, "click", *CHIP, "wait", 300); ok("щелчок по столу закрывает", new(), [])
M("click", *TAB, "wait", 600, "key", "esc", "wait", 600, "click", *CHIP, "wait", 300); ok("Esc закрывает полку", new(), [])
M("click", *TAB, "wait", 700); ok("Esc закрыл полку, а не правку", True); out((1836, 1000)); l = L(); r = lambda a, c: a["x"] < c["x"] + c["w"] - .01 and c["x"] < a["x"] + a["w"] - .01 and a["y"] < c["y"] + c["h"] - .01 and c["y"] < a["y"] + a["h"] - .01
ok("бросил на соседа: никто ни на ком не стоит", any(r(a, c) for i, a in enumerate(l) for c in l[i + 1:]), False); M(*["key", "ctrl+z", "wait", 200] * 2); ok("отмена вернула всё", json.dumps(L()) == json.dumps(base))
M("click", *TAB, "wait", 700); M("glide", *CHIP, 80, "wait", 150, "down", "wait", 60, "glide", *FREE, 300, "wait", 200)
if len(sys.argv) > 1: b("shot", sys.argv[1])
M("up", "wait", 400, "key", "ctrl+z", "wait", 300, "key", "esc", "wait", 200, "key", "esc", "wait", 900); ok("в конце всё как было", json.dumps(L()) == json.dumps(base))
e = [x for x in b("log", 40).splitlines() if "Shelf" in x or "Widgets" in x or "Desk.qml" in x]; ok("в журнале чисто", e, [])
print("не сошлось:", bad); sys.exit(bad > 0)
