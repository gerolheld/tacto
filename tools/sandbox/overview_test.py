#!/usr/bin/env python3
"""Обзор окон: мышь, клавиши, перенос, поиск. Запуск: tools/box keys, потом tools/box run python3 tools/sandbox/overview_test.py"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
H = lambda *a: subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
M = lambda *a: subprocess.run([sys.executable, "tools/sandbox/mouse.py", *map(str, a)], check=True)
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *map(str, a)], capture_output=True, text=True).stdout.strip()
at = lambda: next(m for m in json.loads(H("monitors", "-j")) if m["name"] == "tacto-test")["activeWorkspace"]["name"]
go = lambda n: (H("eval", f"if hl.get_active_workspace().name ~= '{n}' then hl.dispatch(hl.dsp.focus({{ workspace = {n} }})) end"), time.sleep(.15))
S = lambda: json.loads(I("surveyed")); foc = lambda: json.loads(H("activewindow", "-j") or "{}").get("title"); wins = lambda: json.loads(H("clients", "-j"))
adr = lambda t: next((w["address"][2:] for w in wins() if w["title"] == "проба " + t), ""); desk = lambda t: next((w["workspace"]["name"] for w in wins() if w["title"] == "проба " + t), None)
bad = 0
def ok(what, got, want=True):
    global bad; good = got == want; bad += not good; print(("✓" if good else "✗"), what, "" if good else f"получилось {got}, ждали {want}", flush=True)
def wait(f, t=2.0):
    e = time.time() + t
    while time.time() < e:
        if f(): return True
        time.sleep(.03)
    return False
def show(d=1):
    if S()["open"]: M("key", "esc", "wait", 60, "key", "esc")
    shut(); go(d); M("move", 1200, 1050, "key", "super+tab"); rest()
mid = lambda r: (r["x"] + r["w"] / 2, r["y"] + r["h"] / 2)
win = lambda t: mid(S()["spots"][adr(t)]); mini = lambda k: mid(S()["desks"][k])
def rest(): wait(lambda: S()["open"] and S()["calm"]); time.sleep(.05)
def shut(): r = wait(lambda: not S()["open"] and S()["calm"]); time.sleep(.06); return r
subprocess.run(["bash", "tools/sandbox/windows.sh"]); time.sleep(.6)

show(); ok("Super+Tab открыл", S()["open"]); M("click", *win("Почта")); ok("щелчок по окну закрыл обзор", shut()); ok("и дал фокус окну", foc(), "проба Почта")
show(); M("move", *win("Музыка"), "wait", 80, "move", win("Музыка")[0] + 9, win("Музыка")[1] + 9, "wait", 120); ok("наведение выбирает", S()["title"], "проба Музыка"); M("key", "enter"); shut(); ok("Enter открывает выбранное", foc(), "проба Музыка")
M("move", 1200, 1050, "wait", 200); f0 = foc(); show(); M("key", "esc"); ok("Esc закрывает", shut()); ok("фокус остался прежним", foc(), f0)      # мышь сама могла сменить фокус до обзора
show(); M("click", 1000, 1060); ok("щелчок по пустому месту закрывает", shut())
show(); M("click", *mini("3")); time.sleep(.6); ok("щелчок по столу в ленте ведёт на него", (at(), S()["open"]), ("3", True)); M("click", *win("Чат")); shut(); ok("окно на другом столе", foc(), "проба Чат")
show(); M("wheel", -1, "wait", 300); ok("колесо листает столы внутри", (at(), S()["open"]), ("2", True)); M("key", "pageup", "wait", 250); ok("PageUp назад", at(), "1"); M("key", "super+2", "wait", 250); ok("Super+2 внутри обзора", (at(), S()["open"]), ("2", True)); M("key", "esc"); shut()
show(); M("key", "super+2", "wait", 60, "key", "super+3", "wait", 60, "key", "super+2", "wait", 60, "key", "super+1"); ok("листали быстро: прежние столы не остались позади", wait(lambda: S()["stages"] == 1 and S()["calm"], 4)); M("key", "esc"); shut()
show(); a, b = win("Почта"), mini("4"); M("drag", *a, *b, 300); time.sleep(.35); ok("перенос на стол в ленте", desk("Почта"), "4"); ok("обзор остался открыт, стол прежний", (S()["open"], at()), (True, "1"))
a, b = win("Калькулятор"), mini("+"); M("drag", *a, *b, 300); time.sleep(.35); ok("перенос на «+»: первый пустой стол", desk("Калькулятор"), "6")
a = win("Код"); M("drag", *a, a[0] + 200, a[1] + 60, 300); time.sleep(.3); ok("бросили мимо: окно осталось", (desk("Код"), S()["open"]), ("1", True)); M("key", "esc"); shut()
show(); M("move", *win("Музыка"), "wait", 60, "mclick", *win("Музыка")); ok("средняя кнопка закрывает окно", wait(lambda: not adr("Музыка"), 3)); ok("обзор остался", S()["open"]); M("key", "esc"); shut()

def typ(t): subprocess.run(["wtype", t]); time.sleep(.2)
show(); typ("брауз"); ok("поиск по названию", S()["hits"][:1], ["проба Браузер"]); M("key", "enter"); shut(); ok("Enter уводит к найденному", (at(), foc()), ("2", "проба Браузер"))
show(); typ("telegram"); ok("поиск по программе", "проба Чат" in S()["hits"]); M("key", "esc", "wait", 250); ok("первый Esc стирает поиск", (S()["open"], S()["query"]), (True, "")); typ("lrevtyn"); ok("чужая раскладка", S()["hits"][:1], ["проба Документ"]); M("key", "esc", "wait", 250); typ("докумнет"); ok("опечатка", S()["hits"][:1], ["проба Документ"])
M("key", "esc", "wait", 250); typ("dolphin"); s = S(); ok("окна нет: предложен запуск", (s["hits"], len(s["offers"]) > 0), ([], True)); M("key", "esc", "wait", 200, "key", "esc"); shut()

show(); M("key", "super+tab", "wait", 450); ok("вторая Super+Tab: все столы", S()["view"], "all"); M("click", *mini("5")); shut(); ok("щелчок по столу в сетке", at(), "5")
show(); M("key", "super+tab", "wait", 450, "key", "right", "wait", 100, "key", "enter"); shut(); ok("сетка: стрелка и Enter", at(), "2")
# Курсор над панелью или доком: Hyprland вернул бы фокус окну прежнего стола, и стол прыгнул бы назад
for x, y in ((6, 400), (960, 1074), (6, 400), (1200, 1050)):
    show(); M("move", x, y, "wait", 60, "key", "super+tab", "wait", 450, "key", "right", "wait", 100, "key", "enter"); shut(); time.sleep(.1); ok(f"из сетки на стол 2, курсор {x},{y}", (at(), next((w["workspace"]["name"] for w in wins() if w["title"] == foc()), None)), ("2", "2"))
show(); M("key", "super+tab", "wait", 450, "key", "super+tab"); ok("третья Super+Tab закрывает", shut())
show(); M("key", "super+tab", "wait", 450); s = S()["desks"]; q = s["2"]; W = next(w for w in wins() if w["title"] == "проба Документ"); m = next(m for m in json.loads(H("monitors", "-j")) if m["name"] == "tacto-test"); k = q["w"] / m["width"]
p = (q["x"] + (W["at"][0] - m["x"] + W["size"][0] / 2) * k, q["y"] + (W["at"][1] - m["y"] + W["size"][1] / 2) * k); M("drag", *p, *mid(s["7"]), 300); time.sleep(.35); ok("сетка: перенос между столами", desk("Документ"), "7"); M("key", "esc"); shut()
ok("всё спит после закрытия", wait(lambda: I("busy") in ("всё спит", "all asleep"), 8)); print(I("busy"))
raise SystemExit(bad > 0)
