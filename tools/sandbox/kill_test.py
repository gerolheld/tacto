#!/usr/bin/env python3
"""Super+Esc закрывает зависшее окно щелчком и не убивает tacto. Перед ней tools/box keys. tools/box run python3 tools/sandbox/kill_test.py [номера]"""
from kit import *
def aim(x, y, *more): M("move", x, y, "wait", 150, "key", "super+esc", "wait", 700, *more, "click", x, y, "wait", 900)
def mid(w): return w["at"][0] + w["size"][0] / 2, w["at"][1] + w["size"][1] / 2
def sub(): return H("submap").strip()
def t_1():
    "1. Обычное окно убивается, соседнее живо, режим кончился"
    go(4); a = spawn("левое", 4); b = spawn("правое", 4); p = pid(); aim(*mid(win("левое"))); ok("левое убито", wait(lambda: a.poll() is not None)); ok("правое живо", b.poll(), None); ok("оболочка та же", pid(), p); ok("режим кончился", sub(), "default")
    M("click", *mid(win("правое")), "wait", 500); ok("второй щелчок обычный", b.poll(), None)
def t_2():
    "2. Настройки tacto закрываются, оболочка жива"
    go(4); I("settings", "keys"); w = wait(lambda: next((x for x in wins() if x["class"] == "tacto"), None), 5); time.sleep(1); p = pid(); aim(*mid(w)); ok("оболочка та же", (bool(p), pid()), (True, p)); ok("окно настроек закрыто", wait(lambda: not [x for x in wins() if x["class"] == "tacto"]))
    I("settings", "keys"); ok("открывается снова", bool(wait(lambda: [x for x in wins() if x["class"] == "tacto"], 5))); time.sleep(.6); I("settings", "keys"); ev("for _, w in ipairs(hl.get_windows()) do if w.class == 'tacto' then hl.dispatch(hl.dsp.window.close({ window = 'address:' .. w.address })) end end"); time.sleep(.6)
def t_3():
    "3. Щелчок по панели и по пустому столу ничего не убивает"
    go(4); p = pid(); aim(12, 500); ok("панель", pid(), p); aim(960, 540); ok("обои", pid(), p); ok("режим кончился", sub(), "default")
def t_4():
    "4. Отмена: Esc, правая кнопка, то же сочетание, время"
    go(4); a = spawn("окно", 4); x, y = mid(win("окно")); M("move", x, y)
    for what, c in (("Esc", ("key", "esc")), ("правая кнопка", ("rclick", x, y)), ("ещё раз", ("key", "super+esc"))):
        M("key", "super+esc", "wait", 500); ok(what + ": режим и подпись", (sub(), "tacto-kill" in layers()), ("tacto-kill", True)); grab("kill") if what == "Esc" else None; M(*c, "wait", 900); ok("отменён, подпись ушла", (sub(), "tacto-kill" in layers()), ("default", False)); M("click", x, y, "wait", 400); ok("окно живо", a.poll(), None)
    M("key", "super+esc"); ok("сам кончился за 10 секунд", wait(lambda: sub() == "default", 12)); time.sleep(.8); M("click", x, y, "wait", 400); ok("окно живо", a.poll(), None)
def t_5():
    "5. Плавающее поверх другого и русская раскладка"
    go(4); a = spawn("нижнее", 4); b = spawn("верхнее", 4); s = win("верхнее")["address"]; ev(f"hl.dispatch(hl.dsp.window.float({{ window = 'address:{s}' }}))"); time.sleep(.3); ev(f"hl.dispatch(hl.dsp.window.center({{ window = 'address:{s}' }}))"); time.sleep(.5); os.environ["GRP"] = "1"
    aim(*mid(win("верхнее"))); os.environ["GRP"] = "0"; ok("убито верхнее, нижнее живо", (wait(lambda: b.poll() is not None), a.poll()), (True, None))
def t_6():
    "6. Короткое и долгое нажатие: щелчок по настройкам оболочку не убивает"
    # «hyprctl kill» отменялся отпусканием Esc, поэтому tacto гибла только от быстрого нажатия
    go(4); p = pid()
    for hold in (1, 400):
        I("settings", "keys"); w = wait(lambda: next((x for x in wins() if x["class"] == "tacto"), None), 5); time.sleep(1); M("move", *mid(w), "wait", 150, "key", "super+esc", hold, "wait", 600); ok(f"{hold} мс: режим включён", sub(), "tacto-kill")
        M("click", *mid(w), "wait", 900); ok("оболочка та же, настройки закрыты", (bool(p), pid(), [x for x in wins() if x["class"] == "tacto"]), (True, p, []))
if __name__ == "__main__": one(); I("close"); time.sleep(.4); run(t_1, t_2, t_3, t_4, t_5, t_6)
