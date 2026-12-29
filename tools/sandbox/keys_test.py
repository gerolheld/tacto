#!/usr/bin/env python3
"""Привычная и прежняя раскладка сочетаний. Перед ней tools/box keys. tools/box run python3 tools/sandbox/keys_test.py [номера]"""
from kit import *
def rows(): return {l.split("\t")[0]: l.split("\t")[1] for l in H("repl", "return tacto_keys.dump()").strip().split("\n") if l.count("\t") == 5}
def live():
    """Что стоит на клавишах на самом деле: (маска, клавиша) -> подпись"""
    out = {}
    for b in J("binds"):
        if not b.get("non_consuming"): out.setdefault((b["modmask"], (b["key"] or f"code:{b['keycode']}").lower()), []).append(b["description"] or b["dispatcher"])
    return out
S, C, A, SH = 64, 4, 8, 1
def layout(v): I("set", "keys.layout", v); time.sleep(.5)
def panel(): return next((n[6:] for n in sorted(layers()) if n in ("tacto-game", "tacto-power", "tacto-launcher", "tacto-overview", "tacto-news", "tacto-clip", "tacto-quick")), "")
def key(k, rest=700): M("key", k, "wait", rest)
def esc(): I("close"); time.sleep(.5); M("key", "esc", "wait", 500) if panel() else None
NEW = {(S, "g"): "Игровой оверлей", (S, "tab"): "Обзор окон", (S, "o"): "Окно поверх всего", (S, "i"): "Окно настроек", (S, "n"): "Раскрыть островок", (S | SH, "s"): "Снимок области",
    (0, "print"): "Снимок области", (S | A, "r"): "Запись экрана", (C | A, "delete"): "Меню питания", (S, "r"): "Лаунчер"}
OLD = {(S, "g"): "Обзор окон", (S, "z"): "Окно настроек", (S, "i"): "Раскрыть островок", (S | A, "c"): "Меню питания", (0, "print"): "Снимок области", (S, "r"): "Лаунчер"}
def one_each(want): l = live(); return {k: l.get(k) for k in want}
# Через 6 секунд после запуска оболочка полсекунды греет невидимый лаунчер (shell.qml), его нельзя принять за открытый
while int(subprocess.run(["ps", "-o", "etimes=", "-p", str(pid)], capture_output=True, text=True).stdout or 99) < 8: time.sleep(.3)
def t_1():
    "1. На каждом сочетании из таблицы ровно одно нужное действие"
    layout("new"); I("reset", "keys.map"); time.sleep(.4); ok("новая раскладка", one_each(NEW), {k: [v] for k, v in NEW.items()}); l = live()
    ok("Super+D развернуть и Super+Alt+S заняты, Super+Z, Super+Alt+C и Alt+F4 свободны", ((S, "d") in l, (S | A, "s") in l, (S, "z") in l, (S | A, "c") in l, (A, "f4") in l), (True, True, False, False, False)); ok("Alt+Tab одно", len(l[(A, "tab")]), 1); ok("двойных нет", {k: v for k, v in l.items() if len(v) > 1 and k not in ((0, "code:66"),)}, {})
def t_2():
    "2. Сочетания работают, в английской и русской раскладке"
    for g in ("0", "1"):
        os.environ["GRP"] = g; go(4); w = spawn("первое", 4); spawn("второе", 4)
        key("super+g"); ok(f"GRP={g}: Super+G оверлей", panel(), "game"); key("super+g"); ok("ещё раз закрывает", panel(), "")
        key("super+tab", 900); ok("Super+Tab обзор", IJ("surveyed")["open"]); key("esc", 900); a = active(); key("alt+tab"); ok("Alt+Tab другое окно", active() != a)
        key("super+i", 1200); ok("Super+I настройки", any(x["class"] == "tacto" for x in wins())); key("super+i", 900); ok("и закрывает", any(x["class"] == "tacto" for x in wins()), False)
        ev("tacto_mini.desktop()"); time.sleep(.7); ok("рабочий стол (без клавиш): ушёл на пустой", desk() != "4"); ev("tacto_mini.desktop()"); time.sleep(.7); ok("и вернул", desk(), "4")
        key("super+d"); ok("Super+D развернул", 1 in [x["fullscreen"] for x in wins()]); key("super+d"); ok("и свернул", [x["fullscreen"] for x in wins()], [0, 0])
        key("ctrl+alt+delete"); ok("Ctrl+Alt+Delete питание", panel(), "power"); key("esc"); key("super+shift+s", 900); ok("Super+Shift+S снимок", any("shot" in x for x in layers())); key("esc", 800)
        key("super+alt+s"); ok("Super+Alt+S на особый стол", any(x["workspace"]["name"].startswith("special") for x in wins())); key("super+s"); key("super+s")
        n = len(wins()); k = active(); key("super+o"); ok("Super+O закрепил", any(x["pinned"] for x in wins())); key("super+o"); ok("и вернул", any(x["pinned"] for x in wins()), False)
        key("super+q"); ok("Super+Q закрыл одно окно", len(wins()), n - 1); clear()
    os.environ["GRP"] = "0"
def t_3():
    "3. Одно нажатие Super"
    go(4); spawn("окно", 4); tap = ("kdown", "super", "wait", 70, "kup", "super", "wait", 700)
    M(*tap); ok("открыло лаунчер", panel(), "launcher"); M(*tap); ok("закрыло", panel(), "")
    for n, c in (("незанятого сочетания", ("key", "super+k")), ("Super+B", ("key", "super+b")), ("перетаскивания", ("move", 700, 500, "kdown", "super", "down", "glide", 820, 560, 200, "up", "wait", 40, "kup", "super")), ("колеса", ("move", 700, 500, "kdown", "super", "wheel", 1, "wait", 60, "kup", "super")), ("долгого нажатия", ("kdown", "super", "wait", 900, "kup", "super"))):
        go(4); M(*c, "wait", 700); ok("после " + n + " молчит", panel(), "")
    go(4); ev("hl.dispatch(hl.dsp.window.fullscreen({ mode = 0, action = 'set' }))"); time.sleep(.7); M(*tap); ok("на весь экран молчит", panel(), "")
    ev("hl.dispatch(hl.dsp.window.fullscreen({ mode = 0 }))"); I("set", "keys.tap", "false"); time.sleep(.5); M(*tap); ok("выключено в настройках", panel(), ""); I("reset", "keys.tap"); time.sleep(.4)
def t_4():
    "4. Прежняя раскладка одним нажатием и обратно"
    layout("old"); ok("как было", one_each(OLD), {k: [v] for k, v in OLD.items()}); l = live(); ok("Super+D развернуть, Super+Tab окно, Alt+F4 свободно", (len(l.get((S, "d"), [])), len(l.get((S, "tab"), [])), (A, "f4") in l, (S | A, "r") in l, (S, "o") in l), (1, 1, False, True, True))
    M("kdown", "super", "wait", 70, "kup", "super", "wait", 600); ok("Super сам по себе молчит", panel(), ""); go(4); spawn("о", 4); key("super+d"); ok("Super+D развернул", wins()[0]["fullscreen"], 1); key("super+d"); layout("new"); ok("обратно", one_each(NEW), {k: [v] for k, v in NEW.items()})
def t_5():
    "5. Своё переназначение не сдвигается"
    # Сделано ещё в прежней раскладке: музыка на Super+N, обзор на Super+O вместо окна поверх, дашборд снят
    I("set", "keys.map", '{"super+x":"SUPER + code:57","super+g":"SUPER + code:32"}'); time.sleep(.6); l = live(); at = lambda k, c: [d for q in ((k, c), (k, f"code:{ {'n': 57, 'o': 32}.get(c, 0)}")) for d in l.get(q, [])]
    ok("дашборд на Super+N, обзор на Super+O вместо окна поверх", (at(S, "n"), at(S, "o")), (["Дашборд"], ["Обзор окон"])); ok("островок остался на Super+I, настройки на Super+Z", (at(S, "i"), at(S, "z")), (["Раскрыть островок"], ["Окно настроек"])); ok("оверлей на Super+G", at(S, "g"), ["Игровой оверлей"]); ok("Super+Tab никому не нужен", at(S, "tab"), [])
    I("set", "keys.map", '{"super+x":"SUPER + code:42"}'); time.sleep(.6); l = live(); ok("занял Super+G: оверлей без клавиш", (l.get((S, "code:42"), []) + l.get((S, "g"), [])), ["Дашборд"]); I("reset", "keys.map"); time.sleep(.5); ok("сброс вернул раскладку", one_each(NEW), {k: [v] for k, v in NEW.items()})
def t_6():
    "6. Настройки: таблица и кнопка"
    page("keys", 1120, 900); t = texts(); ok("кнопка на месте", "Прежняя раскладка" in t); grab("keys"); press("Прежняя раскладка"); ok("настройка записалась", IJ("get", "keys.layout"), "old"); time.sleep(.6); ok("кнопка сменилась", "Привычная раскладка" in texts()); press("Привычная раскладка"); ok("вернулась", IJ("get", "keys.layout"), "new"); I("reset", "keys.layout"); close()
def t_7():
    "7. Перезагрузка Hyprland держит раскладку и правки"
    I("set", "keys.map", '{"super+b":"SUPER + code:32"}'); time.sleep(.6); f = open(CONF + "/keys.lua").read(); ok("правка в файле", 'code:32' in f)
    v = {}; H("eval", f"tacto_keys.load('{CONF}/keys.lua')"); time.sleep(.3); l = live(); ok("после перечитывания док на Super+O", l.get((S, "code:32")), ["Показать док"]); I("reset", "keys.map"); time.sleep(.5)
if __name__ == "__main__": one(); esc(); run(t_1, t_2, t_3, t_4, t_5, t_6, t_7)
