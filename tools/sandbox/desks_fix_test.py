#!/usr/bin/env python3
"""Обзор, столы и лента: то, что чинили в 0.12.3. Запуск: tools/box keys, потом tools/box run python3 tools/sandbox/desks_fix_test.py [номера]"""
from kit import *
S = lambda: IJ("surveyed")
def show():
    M("key", "super+tab"); return wait(lambda: S()["open"] and S()["calm"])
def shut(): wait(lambda: not S()["open"]); wait(lambda: not any(l["namespace"] == "tacto-overview" for m in J("layers").values() for v in m["levels"].values() for l in v)); time.sleep(.25)
def move(t, n): ev(f"hl.dispatch(hl.dsp.window.move({{ workspace = {n}, follow = false, window = 'address:{win(t)['address']}' }}))"); time.sleep(.3)
def t_48():
    "48. Пустой стол после обзора: Super+Q не трогает окно на другом столе"
    for how in ("закрыт", "открыт"):
        go(1); spawn("V", 1); show(); M("key", "pagedown", "wait", 600)
        if how == "закрыт": M("key", "esc"); shut(); ok("фокуса нет", active(), None)
        d = desk(); M("key", "super+q", "wait", 500); ok(f"обзор {how}: окно цело", win("V") is not None); ok("стол тот же", desk(), d)
        if how == "открыт": M("key", "esc"); shut()
        clear()
    go(1); spawn("A", 1); show(); M("key", "super+q", "wait", 700); ok("Super+Q в обзоре закрывает выбранное окно", win("A"), None); M("key", "esc"); shut()
    go(1); spawn("B", 1); M("key", "super+q", "wait", 500); ok("без обзора Super+Q работает как раньше", win("B"), None)
def t_49():
    "49. Окно на пустой стол: столы в обзоре остаются по порядку"
    go(1); spawn("W", 1); move("W", 5); show(); q = S()["desks"]; y = [q[str(i)]["y"] for i in range(1, 9)]; ok("порядок столов", y, sorted(y)); d = [round(b - a) for a, b in zip(y, y[1:])]; ok("без дыр", max(d) - min(d) <= 1); M("key", "esc"); shut()
def t_50():
    "50. Закрыл выбранное окно: выбрано соседнее"
    go(1); [spawn(t, 1) for t in "АБВ"]; show(); a = S()["title"]; M("key", "delete", "wait", 700); b = S()["title"]; ok("выбор перешёл", b != a and b in ("А", "Б", "В")); M("key", "delete", "wait", 700); ok("второй Delete закрыл ещё одно", len(wins()), 1); M("key", "esc"); shut()
def t_54():
    "54. Два экрана разного размера: копии окон лежат внутри своих столов"
    H("output", "create", "headless", "second"); time.sleep(.8)
    try:
        go(1); spawn("X", 1); ev("hl.dispatch(hl.dsp.focus({ monitor = 'second' }))"); time.sleep(.4); show(); M("key", "super+tab", "wait", 900); s = S(); q = s["desks"]["1"]; r = s.get("minis", {}).get(win("X")["address"][2:])
        ok("копия внутри карточки", bool(r) and r["x"] >= q["x"] - 1 and r["y"] >= q["y"] - 1 and r["x"] + r["w"] <= q["x"] + q["w"] + 1 and r["y"] + r["h"] <= q["y"] + q["h"] + 1); M("key", "esc"); shut()
    finally: H("output", "remove", "second"); time.sleep(.5)
def tape(on): I("set", "win.layout", '"scrolling"' if on else '"dwindle"'); time.sleep(.6)
def t_17():
    "17. Новая ширина ленты: выбранное окно остаётся на экране, на других столах ширина тоже новая"
    tape(True)
    try:
        go(2); [spawn("д" + t, 2) for t in "12"]; go(1); [spawn("л" + t, 1) for t in "12345"]; time.sleep(.3)
        I("set", "tape.width", '"0.667"'); time.sleep(.8); w = win(active()); ok("выбранное окно целиком на экране", 0 <= w["at"][0] and w["at"][0] + w["size"][0] <= 1922)
        go(2); time.sleep(.5); ok("на столе 2 ширина тоже две трети", all(1150 < win("д" + t)["size"][0] < 1330 for t in "12"))
    finally: I("reset", "tape.width"); tape(False)
def t_18():
    "18. Окно на весь экран уехало за край ленты: угол и док снова работают"
    tape(True)
    try:
        go(1); [spawn("п" + t, 1) for t in "123"]; M("key", "super+f", "wait", 600); full = next(w for w in wins() if w["fullscreen"] == 2)["title"]
        M("move", 900, 600, "wait", 200, "glide", 1, 1, 150, "wait", 700); ok("под полным экраном угол молчит", S()["open"], False); M("move", 900, 600, "wait", 300)
        [M("kdown", "super", "kdown", "alt", "wheel", 1, "wait", 160, "kup", "alt", "kup", "super", "wait", 500) for _ in range(2)]; w = win(full); ok(f"полный экран за краем {w['at'], w['size']}", w["at"][0] >= 1880 or w["at"][0] + w["size"][0] <= 40)
        M("move", 900, 600, "wait", 200, "glide", 1, 1, 150, "wait", 900); ok("угол открывает обзор", S()["open"]); M("key", "esc"); M("move", 900, 600)
    finally: shut(); tape(False)
if __name__ == "__main__": one(); run(t_48, t_49, t_50, t_54, t_17, t_18)
