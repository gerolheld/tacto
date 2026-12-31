"""Столы без ограничения и игровой стол. Перед ней tools/box keys и sh 2. tools/box run python3 tools/sandbox/gamedesk_test.py [1..7]
Настоящих игр нет: игра это kitty с классом steam_app_1"""
from kit import *
P = lambda k, v: I("set", k, json.dumps(v)); G = lambda k: json.loads(I("get", k))
KEYS = ("bar.wsCount", "game.desk", "game.deskShow", "game.deskFull", "game.tear", "perf.apps", "perf.notGames", "desks.back"); was = {k: G(k) for k in KEYS}
# kitty сама открывается развёрнутой (fullscreen 1), полный экран это 2
def app(cls, t, color="#0000ff"):
    p = subprocess.Popen(["kitty", "--config", "NONE", "-o", "background=" + color, "-o", "confirm_os_window_close=0", "--class", cls, "--title", t, "sh", "-c", "sleep 900"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); wait(lambda: win(t), 6); time.sleep(.7); return p
def off(p, t, s=1.2): p.kill(); wait(lambda: not win(t)); time.sleep(s)
def base(n=8, on=True): one(); P("bar.wsCount", n); P("game.desk", on); P("game.deskShow", False); P("game.deskFull", True); P("game.tear", False); P("perf.apps", []); P("perf.notGames", []); time.sleep(.6)
def keys(): return json.loads(ev_("local l = tacto_spaces.list() local o = {} for i, k in ipairs(l) do o[i] = '\"' .. k .. '\"' end return '[' .. table.concat(o, ',') .. ']'"))
def ev_(lua): return H("repl", lua).strip()
def marks(): return [k for k in IJ("desks")["shown"]]
def dot(x, y): f = grab("gd"); return subprocess.run(["magick", f, "-format", f"%[hex:p{{{int(x)},{int(y)}}}]", "info:"], capture_output=True, text=True).stdout[:6]

def t_1():
    "1. Игра сама на своём столе, закрыли: вернулись"
    base(); go(3); p = app("steam_app_1", "Игра"); w = win("Игра"); ok("стол игровой, экран там", (w["workspace"]["name"], desk()), ("gaming", "gaming")); ok("на весь экран, хоть сама не просила", (w["fullscreen"], w["size"]), (2, [1920, 1080]))
    ok("стол последний и у клавиш, и на панели", (keys()[-1], marks()[-1], len(marks())), ("gaming", "gaming", 9)); time.sleep(1.2); ok("tacto на паузе", I("paused").startswith("пауза")); q = app("steam_app_1", "Второе окно", "#00ff00"); ok("вторая игра следом тоже во весь экран и в фокусе", (win("Второе окно")["fullscreen"], active()), (2, "Второе окно")); off(q, "Второе окно", 1.4); ok("закрыли одно окно из двух: игра осталась", desk(), "gaming")
    off(p, "Игра", 3); ok("закрыли игру: снова третий стол", desk(), "3"); ok("пустого игрового стола нет", ("gaming" in keys(), "gaming" in marks()), (False, False)); ok("пауза снята", wait(lambda: not I("paused").startswith("пауза"), 4))

def t_2():
    "2. Цифры, колесо, своя клавиша"
    base(); go(2); p = app("steam_app_1", "Игра"); M("key", "super+4", "wait", 700); ok("Super+4", desk(), "4"); M("key", "super+9", "wait", 700); ok("Super+9 ведёт на игровой", desk(), "gaming"); M("key", "super+9", "wait", 700); ok("ещё раз: обратно", desk(), "4")
    go(8); ev("tacto_spaces.step(1)"); time.sleep(.6); ok("после восьмого игровой", desk(), "gaming"); ev("tacto_spaces.step(1)"); time.sleep(.5); ok("дальше края нет", desk(), "gaming"); ev("tacto_spaces.step(-1)"); time.sleep(.6); ok("назад на восьмой", desk(), "8")
    ev("tacto_game.toggle()"); time.sleep(.6); ok("действие «Игровой стол»", desk(), "gaming"); go(5); off(p, "Игра", 3); ok("игру закрыли с другого стола: остались где были", desk(), "5"); M("key", "super+9", "wait", 700); ok("без игры Super+9 это обычный девятый", desk(), "9"); go(1)

def t_3():
    "3. Лаунчер, своя игра, не игра, окно"
    base(); P("perf.notGames", ["launcher.exe"]); P("perf.apps", ["osu!"]); time.sleep(.6); go(3); a = app("launcher.exe", "Лаунчер"); ok("из списка «не считать»: остался", win("Лаунчер")["workspace"]["name"], "3"); b = app("osu!", "Своя"); ok("своя игра уехала", win("Своя")["workspace"]["name"], "gaming"); off(b, "Своя", 3); ok("вернулись", desk(), "3")
    c = app("Setup.exe", "Установщик"); w = win("Установщик"); ok("программа Windows на игровом, но не растянута", (w["workspace"]["name"], w["fullscreen"] < 2), ("gaming", True)); off(c, "Установщик", .8); ok("закрылась быстро: ждём игру", desk(), "gaming"); d = app("steam_app_1", "Игра"); ok("игра следом: экран не прыгал", desk(), "gaming"); off(d, "Игра", 3.2); ok("теперь вернулись", desk(), "3")
    P("game.deskFull", False); time.sleep(.5); e = app("steam_app_1", "Игра"); w = win("Игра"); ok("растягивать выключено", w["fullscreen"] < 2); time.sleep(1.4); ok("пауза и для игры в окне", I("paused").startswith("пауза")); ok("панели нет", (lambda l: max(l) - min(l) < 6)([int(dot(x, 14)[:2], 16) for x in (600, 660, 700, 760, 900)])); grab("gd-window"); off(e, "Игра", 3)

def t_4():
    "4. Выключено: всё как раньше. Показывать всегда"
    base(on=False); go(3); p = app("steam_app_1", "Игра"); ok("игра осталась на своём столе", (win("Игра")["workspace"]["name"], win("Игра")["fullscreen"] < 2), ("3", True)); off(p, "Игра"); P("game.desk", True); P("game.deskShow", True); time.sleep(.6)
    ok("пустой виден", (keys()[-1], marks()[-1]), ("gaming", "gaming")); M("key", "super+9", "wait", 700); ok("Super+9 на пустой", desk(), "gaming"); grab("gd-empty"); P("game.tear", True); time.sleep(.5); ok("разрывы разрешены", ev_("return tostring(hl.get_config('general.allow_tearing'))"), "true"); P("game.tear", False); time.sleep(.5); ok("вернули как было", ev_("return tostring(hl.get_config('general.allow_tearing'))"), "false"); go(1)

def t_5():
    "5. Много столов, потом меньше"
    base(40); ok("сорок столов", (len(keys()), len(marks())), (40, 10)); go(1); a = marks(); ok("видно с первого", a[0], "1"); go(25); time.sleep(.5); ok("нынешний виден вместе с соседями", all(str(n) in marks() for n in (24, 25, 26)), True); grab("gd-many"); go(40); time.sleep(.4); ok("последний", marks()[-1], "40")
    p = app("окно", "Окно"); go(3); P("bar.wsCount", 8); time.sleep(1); ok("на сороковом окно: стол остался", (keys()[-1], win("Окно")["workspace"]["name"]), ("40", "40")); off(p, "Окно"); ok("закрыли: стол ушёл", wait(lambda: keys()[-1] == "8")); M("key", "super+0", "wait", 700); ok("Super+0 это десятый", desk(), "10"); go(1)

def t_6():
    "6. Обзор: добавить плюсом, убрать крестиком, много столов"
    base(); go(1); I("overview"); time.sleep(1.4); s = IJ("desks"); ok("плюс прибавит девятый", s["next"], "9"); I("plus"); time.sleep(1.6); ok("добавлен и открыт", (G("bar.wsCount"), desk()), (9, "9")); go(1); I("overview"); time.sleep(1.3); I("cut", "9"); time.sleep(.8); ok("убран", G("bar.wsCount"), 8); I("close"); [(I("overview"), time.sleep(1)) for _ in range(3) if IJ("surveyed")["open"]]
    P("bar.wsCount", 40); time.sleep(.8); go(20); time.sleep(.5); a = time.time(); I("overview"); wait(lambda: IJ("surveyed")["calm"], 5); print(f"  обзор на сорока столах открылся за {time.time() - a:.2f} с"); time.sleep(.6); grab("gd-over"); I("overview"); time.sleep(1.4); grab("gd-grid"); [(I("overview"), time.sleep(1)) for _ in range(3) if IJ("surveyed")["open"]]; ok("обзор закрыт", IJ("surveyed")["open"], False)

def t_8():
    "8. Убрать любой стол: окна переезжают на соседний, следующие сдвигаются"
    base(); where = lambda: {t: win(t)["workspace"]["name"] for t in ("Два", "Три А", "Три Б", "Пять")}; ps = []
    for n, l in ((2, ["Два"]), (3, ["Три А", "Три Б"]), (5, ["Пять"])): go(n); ps += [(app("окно", t), t) for t in l]
    for t in ("Два", "Три А", "Три Б", "Пять"): ev(f"hl.dispatch(hl.dsp.window.fullscreen_state({{ internal = 0, client = 0, window = 'address:{win(t)['address']}' }}))"); time.sleep(.2)
    print("  до:", {t: (win(t)["at"], win(t)["size"]) for t in ("Два", "Три А", "Три Б")})
    x = lambda t: win(t)["at"][0]; first, then = sorted(("Три А", "Три Б"), key=x); go(5); time.sleep(.4); M("move", 960, 540); I("overview"); time.sleep(1.2); I("overview"); time.sleep(1.4); grab("cut-0")
    M("move", 400, 560, "wait", 500); grab("cut-h"); M("move", 600, 460, "wait", 250, "move", 662, 432, "wait", 400, "click", 662, 432); time.sleep(1.2); ok("пустой из середины", (G("bar.wsCount"), where(), desk()), (7, {"Два": "2", "Три А": "3", "Три Б": "3", "Пять": "4"}, "4")); grab("cut-1")
    I("cut", "3"); time.sleep(1.2); ok("с окнами: уехали на второй", (G("bar.wsCount"), where(), desk()), (6, {"Два": "2", "Три А": "2", "Три Б": "2", "Пять": "3"}, "3")); ok("порядок окон", x("Два") < x(first) <= x(then) and win(first)["at"][1] < win(then)["at"][1], True); print("  после:", {t: (win(t)["at"], win(t)["size"]) for t in ("Два", "Три А", "Три Б")}); ok("курсор на месте", all(abs(a - b) < 3 for a, b in zip((J("cursorpos")["x"], J("cursorpos")["y"]), (662, 432))), True)
    I("cut", "1"); time.sleep(1.2); ok("первый", (G("bar.wsCount"), where(), desk()), (5, {"Два": "1", "Три А": "1", "Три Б": "1", "Пять": "2"}, "2")); grab("cut-2"); [(I("overview"), time.sleep(1)) for _ in range(3) if IJ("surveyed")["open"]]; ok("после обзора стол тот же", desk(), "2")
    P("bar.wsCount", 1); [off(p, t) for p, t in ps]; go(1); time.sleep(1); I("overview"); time.sleep(1.2); I("cut", "1"); time.sleep(.6); ok("единственный не уберёшь", G("bar.wsCount"), 1); [(I("overview"), time.sleep(1)) for _ in range(3) if IJ("surveyed")["open"]]

def t_7():
    "7. Перечитать конфиг, перезапуск, чужие правила рядом"
    base(); ev("PRIMARY_MONITOR = 'tacto-test'; hl.window_rule({ match = { class = '^(steam_app.*|gamescope)$' }, workspace = 'name:gaming', fullscreen_state = 2 }); hl.workspace_rule({ workspace = 'name:gaming', monitor = 'tacto-test', default = false })"); go(3); p = app("steam_app_1", "Игра"); ok("два правила не спорят", (win("Игра")["workspace"]["name"], win("Игра")["fullscreen"]), ("gaming", 2)); ok("чужое правило стола цело", [r.get("monitor") for r in J("workspacerules") if r["workspaceString"] == "name:gaming"], ["tacto-test"]); off(p, "Игра", 3); ok("вернулись", desk(), "3")

try: run(t_1, t_2, t_3, t_4, t_5, t_6, t_7, t_8)
finally: [P(k, v) for k, v in was.items()]
