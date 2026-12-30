#!/usr/bin/env python3
"""Мелочи, починенные в 0.13. tools/box run python3 tools/sandbox/v013_test.py [номера]"""
from kit import *
from widgets_fix_test import put, lay, mid, reset
text = lambda i=0: [w["o"].get("text", "") for w in lay() if w["type"] == "note"][i:] 
def edit(on=True):
    M("move", 960, 560, "wait", 150); M("rclick", 960, 560, "wait", 1500) if on else M("key", "esc", "wait", 250, "key", "esc", "wait", 250, "key", "esc", "wait", 800)
def off(): I("reset", "widgets.sets"); reset()
def t_1():
    "1. Раскладки не теряют текст заметки"
    note = lambda t, x=1: dict(id="w1", type="note", x=x, y=1, w=2, h=2, o={"text": t}); clock = dict(id="w1", type="clock", x=1, y=1, w=4, h=2, o={})
    base = {"look": "swarm", "cell": 132, "gap": 14}
    I("set", "widgets.sets", json.dumps([dict(n="Дом", l=[note("старое")], **base), dict(n="Часы", l=[clock], **base)])); I("set", "widgets.layout", json.dumps([note("новое")])); time.sleep(.8)
    edit(); tap("Раскладки", "desk"); tap("Часы", "desk"); ok("в «Часах» заметки нет", [w["type"] for w in lay()], ["clock"]); tap("Дом", "desk"); ok("в «Доме» свежий текст", text(), ["новое"])
    I("set", "widgets.layout", json.dumps([note("нигде не сохранено", 5)])); time.sleep(.5); tap("Часы", "desk"); ok("из несохранённой заметка переехала", (sorted(w["type"] for w in lay()), text()), (["clock", "note"], ["нигде не сохранено"]))
    tap("Приборы", "desk"); ok("в готовой раскладке она тоже есть", text(), ["нигде не сохранено"]); l = lay(); hit = lambda a, b: a["x"] < b["x"] + b["w"] - .01 and b["x"] < a["x"] + a["w"] - .01 and a["y"] < b["y"] + b["h"] - .01 and b["y"] < a["y"] + a["h"] - .01
    ok("ни на ком не стоит", any(hit(a, b) for i, a in enumerate(l) for b in l[i + 1:]), False)
    tap("Дом", "desk", "rclick"); ok("правая кнопка спрашивает", ("Удалить?" in texts("desk"), len(IJ("get", "widgets.sets"))), (True, 2)); M("move", 960, 300, "wait", 1300); ok("увели мышь: передумали", ("Дом" in texts("desk"), len(IJ("get", "widgets.sets"))), (True, 2))
    tap("Дом", "desk", "rclick"); tap("Удалить?", "desk"); ok("второй щелчок удаляет", [s["n"] for s in IJ("get", "widgets.sets")], ["Часы"]); edit(False); I("reset", "widgets.sets"); reset()
def t_2():
    "2. Правка стола: Esc посреди переноса, Delete у запертого"
    put(("clock", 1, 1, 4, 2), ("calendar", 6, 1, 2, 2)); l = lay(); l[1]["lock"] = True; I("set", "widgets.layout", json.dumps(l)); time.sleep(.5); base = lay(); edit(); x, y = mid(1, 1, 4, 2)
    M("move", x, y, "wait", 200, "down", "wait", 60, "glide", x + 200, y + 300, 250, "wait", 150, "key", "esc", "wait", 200, "glide", x + 300, y + 360, 150, "wait", 150, "up", "wait", 500); ok("после Esc виджет на месте", lay(), base)
    M("move", x, y, "wait", 200, "down", "wait", 60, "glide", x + 200, y + 300, 250, "wait", 150, "up", "wait", 500); ok("обычный перенос работает", lay() != base); M("key", "ctrl+z", "wait", 400); ok("отмена вернула", lay(), base)
    a, b = mid(6, 1, 2, 2); M("click", a, b, "wait", 300, "key", "delete", "wait", 400); ok("запертый остался", len(lay()), 2); M("click", x, y, "wait", 300, "key", "delete", "wait", 400); ok("обычный удалился", [w["type"] for w in lay()], ["calendar"]); edit(False); reset()
def t_3():
    "3. Настройки: Esc в поле, свои игры, дата у стрелок"
    page("pause"); own = [t for t in texts() if t.lower() == "tacto"]; ok("в «Своих играх» нет самого tacto", own, [])
    page("keys"); f = [t for t in seen("settings", "QQuickTextInput") if t["x"] > 320 and 0 < t["y"] < 760]; assert f, "нет поля"; f = f[0]; M("click", page.at[0] + f["x"] + 10, page.at[1] + f["y"] + f["h"] / 2, "wait", 300, "key", "esc", "wait", 700); ok("Esc из поля не закрыл настройки", any(w["class"] == "tacto" for w in wins())); M("key", "esc", "wait", 900); ok("второй закрыл", any(w["class"] == "tacto" for w in wins()), False)
def t_4():
    "4. Погода и сеть в одну ячейку"
    put(("weather", 1, 1, 1, 1), ("net", 3, 1, 1, 1)); l = texts("desk"); ok(f"погода спрашивает город {l}", "Какой город?" in l); ok("у скорости есть единицы", any(t in ("КБ/с", "МБ/с") for t in l)); grab("ячейки")
    M("click", *(p := mid(1, 1, 1, 1)), "wait", 900); reset()
def t_5():
    "5. Лаунчер: подсветка появляется вместе с буквами"
    show("launcher"); subprocess.run(["wtype", "-d", "10", "ъъъъъ"]); time.sleep(.8); ok("ничего не нашлось", "Ничего не нашлось" in texts("launcher")); subprocess.run(["wtype", "-k", "BackSpace"] * 1 + ["-k", "BackSpace", "-k", "BackSpace", "-k", "BackSpace", "-k", "BackSpace"]); shots = [grab(f"л{i}") for i in range(4)]; time.sleep(.6); ok("список вернулся", "Ничего не нашлось" not in texts("launcher")); I("close"); time.sleep(.4)
def t_6():
    "6. Меню трея держится, пока мышь идёт мимо соседей"
    for i in range(2): procs.append(subprocess.Popen([sys.executable, "tools/sandbox/tray.py", f"Доп{i}", "kitty"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    I("set", "bar.look", "board"); I("set", "bar.trayMono", "false"); time.sleep(1.5); M("move", 700, 900, "wait", 200, "glide", 24, 1040, 200, "wait", 1200)      # панель раскрывается под мышью
    r = next(iter(seen("bar", "Tray")), None); assert r, "трея нет"; it = [t for t in seen("bar", "QQuickImage") if r["y"] <= t["y"] < r["y"] + r["h"]]; c = [(t["x"] + t["w"] / 2, t["y"] + t["h"] / 2) for t in it]; assert len(c) > 1, "мало значков"
    M("move", *c[0], "wait", 300, "rclick", *c[0], "wait", 900); a = texts("bar"); M("glide", *c[1], 200, "wait", 900); b = texts("bar"); ok(f"меню то же {a[-3:]}", a, b); M("move", 960, 540, "wait", 1200, "move", *c[0], "wait", 900); a = texts("bar"); M("move", *c[1], "wait", 900); ok("без нажатия меню едет за мышью", a != texts("bar")); M("move", 960, 540, "wait", 900); I("reset", "bar.look"); I("reset", "bar.trayMono")
def t_7():
    "7. Угол обзора не раскрывает ящик панели"
    I("reset", "bar.look"); corner_ = I("get", "over.corner"); I("set", "over.corner", "tl"); time.sleep(.6); M("move", 700, 500, "wait", 200, "glide", 2, 2, 150, "wait", 1500); s = IJ("surveyed"); ok("обзор открыт", s["open"]); f = grab("угол"); M("move", 700, 60, "wait", 900); ok("ящика в углу нет", differ(f, grab("угол2"), "150x60+30+0") < .03); M("key", "esc", "wait", 700); I("set", "over.corner", corner_)
def t_8():
    "8. Пресет со «Стеклом» из файла и «Дата» у часов со стрелками"
    f = RUN + "/старый.tacto.json"; json.dump({"name": "Старый", "about": "", "set": {"look.style": "glass", "look.glass": "red", "look.mode": "light"}}, open(f, "w")); r = I("presetfile", f); time.sleep(.6); d = CONF + "/presets"; g = [json.load(open(d + "/" + x)) for x in os.listdir(d)] if os.path.isdir(d) else []; print("  ответ:", r, g); ok("пресет стал «Точкой»", any(x["set"].get("look.style") == "nothing" and "look.glass" not in x["set"] for x in g)); [os.remove(d + "/" + x) for x in os.listdir(d)]
    for face, want in (("digits", True), ("hands", False)):
        put(("clock", 1, 1, 4, 2, {"face": face})); edit(); x, y = mid(1, 1, 4, 2); M("click", x, y, "wait", 300, "click", x, y, "wait", 60, "click", x, y, "wait", 1200); l = texts("desk"); ok(f"{face}: «Дата» {'есть' if want else 'спрятана'}", ("Циферблат" in l, "Дата" in l), (True, want)); edit(False)
    reset()
if __name__ == "__main__": one(); go(8); run(t_1, t_2, t_3, t_4, t_5, t_6, t_7, t_8)
