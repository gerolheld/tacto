#!/usr/bin/env python3
"""Игровой оверлей, прицел, микшер, окно поверх. Перед ней tools/box keys. tools/box run python3 tools/sandbox/game_test.py [номера]
Настоящие игры и программы не нужны: игра это kitty с классом steam_app_1, звук даёт mpv в ложные колонки"""
from kit import *
import wave
TONE = RUN + "/tone.wav"
def tone():
    if not os.path.exists(TONE):
        with wave.open(TONE, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000); w.writeframes(b"\x40\x02\xc0\xfd" * 48000 * 20)
def sound(name):
    tone(); p = subprocess.Popen(["mpv", "--no-config", "--no-video", "--ao=pulse", "--loop", f"--audio-client-name={name}", TONE], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); return p
def game(n=4, full=True):
    go(n); p = subprocess.Popen(["kitty", "--config", "NONE", "-o", "background=#0000ff", "-o", "confirm_os_window_close=0", "--class", "steam_app_1", "--title", "Игра", "sh", "-c", "sleep 900"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); wait(lambda: win("Игра")); time.sleep(.4)
    if full: ev(f"hl.dispatch(hl.dsp.window.fullscreen({{ mode = 0, action = 'set', window = 'address:{win('Игра')['address']}' }}))"); wait(lambda: win("Игра")["fullscreen"] == 2); time.sleep(1.4)
def opened(): return "tacto-game" in layers()
def dot(x, y, f=None): f = f or grab("dot"); return subprocess.run(["magick", f, "-format", f"%[hex:p{{{int(x)},{int(y)}}}]", "info:"], capture_output=True, text=True).stdout[:6]
def mix(): return {a["name"]: a for a in IJ("mixer")}
def mini(t): ev(f"tacto_mini.toggle('{win(t)['address']}', true)"); time.sleep(.6)
def t_1():
    "1. Оверлей поверх игры: открыть, закрыть, много раз, на середине"
    spawn("другое", 5); game(); a = active(); M("key", "super+g", "wait", 800); ok("открыт, игра на весь экран", (opened(), win("Игра")["fullscreen"]), (True, 2)); ok("надписи есть", "Громкость" in texts("game")); M("key", "esc", "wait", 900); ok("Esc закрыл, фокус у игры", (opened(), active()), (False, a))
    for _ in range(9): M("key", "super+g", "wait", 70)
    time.sleep(1.1); ok("девять нажатий подряд: открыт", opened()); M("key", "super+g", "wait", 1000); ok("закрыт, игра на месте", (opened(), active(), win("Игра")["fullscreen"]), (False, a, 2)); ok("обои на паузе", I("paused").startswith("пауза")); ok("ничего не крутится", I("busy"), "всё спит")
    M("key", "super+g", "wait", 700); M("key", "super+v", "wait", 700); ok("Super+V заменил оверлей", "tacto-clip" in layers()); M("key", "super+a", "wait", 700); M("key", "super+g", "wait", 900); ok("Super+G заменил быстрые настройки", (opened(), "tacto-quick" in layers()), (True, False)); M("key", "super+tab", "wait", 1100); ok("обзор заменил оверлей", (IJ("surveyed")["open"], opened()), (True, False)); M("key", "esc", "wait", 1000); ok("игра цела", (win("Игра")["fullscreen"], active()), (2, "Игра"))
def t_2():
    "2. Прицел: центр, щелчок насквозь, перезапуск, масштаб"
    ok("по умолчанию выключен", (IJ("get", "cross.on"), "tacto-cross" in layers()), (False, False)); game(full=False); I("set", "cross.color", "#FF0000"); I("set", "cross.on", "true"); time.sleep(.8)
    x, y, w, h = corner(); l = next(l for m in J("layers").values() for v in m["levels"].values() for l in v if l["namespace"] == "tacto-cross"); ok("ровно по центру", (l["x"] + l["w"] / 2 - x, l["y"] + l["h"] / 2 - y), (w / 2, h / 2)); f = grab("cross"); ok("цвет в центре", dot(960, 540, f), "FF0000")
    for shape in ("gap", "dot", "ring", "tee", "cross"): I("set", "cross.shape", shape); time.sleep(.5); ok("форма " + shape, (dot(960, 540) == "FF0000", bool(seen("cross", "CrossMark") is not None)), (shape != "gap" and shape != "tee", True))
    for s in ("1.25", "1.5", "2", "1"):
        ev(f"hl.monitor({{ output = 'tacto-test', mode = '1920x1080@100', position = '0x0', scale = '{s}' }})"); time.sleep(.9); x, y, w, h = corner(); l = next(l for m in J("layers").values() for v in m["levels"].values() for l in v if l["namespace"] == "tacto-cross"); near(f"масштаб {s}, по ширине", l["x"] + l["w"] / 2 - x, w / 2, 1); near("по высоте", l["y"] + l["h"] / 2 - y, h / 2, 1)
    got = RUN + "/click"; open(got, "w").close(); clear(); go(6); p = spawn("цель", 6, f"printf '\\033[?1000h'; stty raw -echo; head -c 6 > {got}; sleep 60"); M("move", 960, 540, "wait", 200, "click", 960, 540, "wait", 500); ok("щелчок прошёл сквозь прицел", os.path.getsize(got) > 0); ok("прицел мышь не берёт", active(), "цель")
    I("set", "look.style", "clay"); time.sleep(1); ok("после смены стиля на месте", "tacto-cross" in layers()); I("reset", "look.style"); ok("записан в файл", json.load(open(CONF + "/settings.json")).get("cross.on")); I("set", "cross.where", "full"); time.sleep(.6); ok("«поверх полного экрана»: на обычном столе нет", "tacto-cross" in layers(), False)
    for k in ("on", "color", "shape", "where"): I("reset", "cross." + k)
    time.sleep(.5)
def t_3():
    "3. Микшер: программа ушла под пальцем, ноль и много, длинное имя, пауза"
    go(4); I("open", "game"); time.sleep(1.1); ok("пусто: так и сказано", "Сейчас никто не играет" in texts("game")); a = sound("Альфа"); long_ = "Очень длинное название программы, которое никуда не помещается целиком"; b = sound(long_); ok("обе видны", wait(lambda: {"Альфа", long_} <= set(mix()), 6)); time.sleep(.8); t = {x["t"]: x for x in seen("game")}; ok("длинное обрезано многоточием", t[long_]["dots"])
    s = {x["y"]: x for x in seen("game", "fader")}; y = t["Альфа"]["y"]; sl = min((x for x in s.values() if x["y"] > y), key=lambda x: x["y"] - y); cy = sl["y"] + sl["h"] / 2; M("click", sl["x"] + sl["w"] * .5, cy, "wait", 500); near("щелчок посередине", mix()["Альфа"]["v"], .5, .06); ok("второй не тронут", mix()[long_]["v"], 1)
    q = subprocess.Popen([sys.executable, "tools/sandbox/mouse.py", *map(str, ("move", sl["x"] + 40, cy, "wait", 80, "down", "glide", sl["x"] + 160, cy, 700, "glide", sl["x"] + 60, cy, 700, "up"))]); time.sleep(.6); a.kill(); q.wait(); time.sleep(.9); ok("ушла под пальцем: строки нет, оболочка жива", ("Альфа" in texts("game"), bool(pid())), (False, True))
    more = [sound(f"Программа {i}") for i in range(12)]; ok("двенадцать разом", wait(lambda: len(mix()) == 13, 8)); time.sleep(.8)
    grab("many"); ok("оверлей жив", opened())
    clear(); ok("все ушли", wait(lambda: mix() == {}, 5) or mix() == {}); time.sleep(.9); ok("строк нет", [t for t in texts("game") if t.startswith("Программа")], []); I("close"); time.sleep(.5)
def t_4():
    "4. Буфер в оверлее: пустой, текст, картинка"
    db = os.environ["TACTO_STATE_DIR"] + "/clip.db"; store = lambda d: subprocess.run(["cliphist", "-db-path", db, "store"], input=d); subprocess.run(["cliphist", "-db-path", db, "wipe"]); go(4); I("open", "game"); time.sleep(1); ok("пусто", "Буфер пуст" in texts("game")); I("close"); time.sleep(.7)
    store(b"kot"); store(("длинный текст " * 90).encode()); store(open("tools/sandbox/cover.png", "rb").read()); I("open", "game"); time.sleep(1.5); t = seen("game"); ok("текст и картинка", (any(x["t"] == "kot" for x in t), len(seen("game", "Photo")) > 0), (True, True)); grab("clip"); p = next(x for x in t if x["t"] == "kot")
    M("click", p["x"] + 20, p["y"] + 8, "wait", 600); ok("скопировано, оверлей открыт", (subprocess.run(["wl-paste", "-n"], capture_output=True, text=True).stdout, opened()), ("kot", True)); I("close"); time.sleep(.5)
def t_5():
    "5. Окно поверх: над игрой, назад, место и размер"
    go(4); spawn("А", 4); spawn("Б", 4); old = {k: (win(k)["at"], win(k)["size"]) for k in "АБ"}; ev(f"hl.dispatch(hl.dsp.focus({{ window = 'address:{win('А')['address']}' }}))"); time.sleep(.3)
    M("key", "super+o", "wait", 700); a = win("А"); x, y, w, h = corner(); ok("маленькое, закреплено", (a["pinned"], a["floating"], a["size"][0] < w * .3), (True, True, True)); ok("в нижнем правом углу", (a["at"][0] + a["size"][0] > w * .9, a["at"][1] + a["size"][1] > h * .85), (True, True))
    go(5); ok("на другом столе тоже", win("А")["workspace"]["name"], "5"); M("move", a["at"][0] + 60, a["at"][1] + 60, "wait", 150, "kdown", "super", "down", "glide", a["at"][0] - 240, a["at"][1] - 140, 250, "up", "kup", "super", "wait", 400); ok("двигается мышью", win("А")["at"][0] < a["at"][0] - 200)
    go(4); ev(f"tacto_mini.toggle('{win('А')['address']}')"); time.sleep(.8); ok("вернулось на место и в размер", {k: (win(k)["at"], win(k)["size"]) for k in "АБ"}, old); ok("меток не осталось", win("А")["tags"], [])
def t_6():
    "6. Окно поверх игры на весь экран видно и с чужого стола"
    subprocess.Popen; p = subprocess.Popen(["alacritty", "--config-file", "/dev/null", "-o", "colors.primary.background='#ff0000'", "-T", "красное", "-e", "sleep", "900"], stderr=subprocess.DEVNULL); procs.append(p); wait(lambda: win("красное")); ev(f"hl.dispatch(hl.dsp.window.move({{ workspace = 6, follow = false, window = 'address:{win('красное')['address']}' }}))"); time.sleep(.3)
    mid = lambda: (lambda a: (a["at"][0] + a["size"][0] / 2, a["at"][1] + a["size"][1] * .6))(win("красное")); red = lambda: dot(*mid())[:2] > "E0" and dot(*mid())[2:4] < "20"
    game(); M("key", "super+g", "wait", 1200); t = next(x for x in seen("game") if x["t"] == "красное"); M("click", t["x"] + 10, t["y"] + 8, "wait", 900); M("key", "esc", "wait", 1000); ok("закреплено из оверлея, игра не вышла из полного экрана", (win("красное")["pinned"], win("Игра")["fullscreen"], active()), (True, 2, "Игра")); ok("видно поверх игры", red()); grab("over")
    go(7); go(4); ok("ушли и вернулись: видно", (red(), win("Игра")["fullscreen"]), (True, 2)); ev("hl.dispatch(hl.dsp.window.fullscreen({ window = 'address:%s' }))" % win("Игра")["address"]); time.sleep(.5); ev("hl.dispatch(hl.dsp.window.fullscreen({ window = 'address:%s' }))" % win("Игра")["address"]); time.sleep(.8); ok("игра заново на весь экран: видно", red())
    spawn("второе", 6); mini("второе"); a, b = win("красное"), win("второе"); hit = a["at"][0] < b["at"][0] + b["size"][0] and b["at"][0] < a["at"][0] + a["size"][0] and a["at"][1] < b["at"][1] + b["size"][1] and b["at"][1] < a["at"][1] + a["size"][1]; ok("два подряд не лежат друг на друге", (hit, b["pinned"]), (False, True)); mini("красное"); ok("вернулось на свой стол, человек остался", (win("красное")["workspace"]["name"], desk()), ("6", "4"))
    procs[-1].kill(); time.sleep(.6); ok("закрыли закреплённое: всё живо", (win("второе"), bool(pid()), I("minis")), (None, True, "[]"))
def t_7():
    "7. Окно поверх, обзор и лента"
    go(4); spawn("А", 4); spawn("Б", 4); spawn("В", 4); mini("А"); I("overview"); time.sleep(1.2); s = IJ("surveyed"); ok("обзор спокоен", (s["open"], s["calm"], s["stages"]), (True, True, 1)); grab("over-mini"); M("key", "right", "wait", 300, "key", "enter", "wait", 1100); ok("обзор закрылся", IJ("surveyed")["open"], False)
    I("set", "win.layout", "scrolling"); time.sleep(.9); f = lambda t: (win(t)["at"], win(t)["size"]); a = f("А"); ev(f"hl.dispatch(hl.dsp.focus({{ window = 'address:{win('Б')['address']}' }}))"); time.sleep(.3); M("key", "super+alt+right", "wait", 600); ok("лента работает, маленькое не едет", (win("Б")["floating"], f("А")), (False, a)); ev("tacto_mini.desktop()"); time.sleep(.8); ok("рабочий стол: ушли, маленькое с нами", (desk() != "4", win("А")["workspace"]["name"]), (True, desk())); ev("tacto_mini.desktop()"); time.sleep(.8); ok("вернулись", desk(), "4"); I("reset", "win.layout"); time.sleep(.6)
def t_8():
    "8. Два монитора разного размера: оверлей и прицел там, где человек, окно в свой угол"
    ev("hl.monitor({ output = 'tacto-test', mode = '1920x1080@100', position = '0x0', scale = '1' })"); H("output", "create", "headless", "second"); time.sleep(.5); ev("hl.monitor({ output = 'second', mode = '1280x720@60', position = '1920x0', scale = '1' })"); time.sleep(1)
    at = lambda ns: next((k for k, m in J("layers").items() for v in m["levels"].values() for l in v if l["namespace"] == ns), None); I("set", "cross.on", "true")
    for name, x, w, h in (("second", 1920, 1280, 720), ("tacto-test", 0, 1920, 1080)):
        ev(f"hl.dispatch(hl.dsp.focus({{ monitor = '{name}' }}))"); time.sleep(.7); M("key", "super+g", "wait", 1000); ok(f"{name}: оверлей и прицел", (at("tacto-game"), at("tacto-cross")), (name, name)); subprocess.run(["grim", "-o", name, f"{RUN}/two-{name}.png"]); M("key", "esc", "wait", 800)
        spawn("А" + name, desk()); ev(f"hl.dispatch(hl.dsp.focus({{ window = 'address:{win('А' + name)['address']}' }}))"); time.sleep(.3); M("key", "super+o", "wait", 800); a = win("А" + name); ok("маленькое в углу этого экрана", (x + w * .6 < a["at"][0] + a["size"][0] <= x + w, h * .7 < a["at"][1] + a["size"][1] <= h), (True, True)); near("ширина от своего экрана", a["size"][0], max(280, w * .26), 40)
    I("reset", "cross.on"); clear(); H("output", "remove", "second"); time.sleep(.5)
def t_9():
    "9. Карточки не налезают друг на друга и на капсулу, узкий экран тоже"
    go(4)
    for sc in ("1", "1.5", "2"):
        ev(f"hl.monitor({{ output = 'tacto-test', mode = '1920x1080@100', position = '0x0', scale = '{sc}' }})"); time.sleep(1.2); I("open", "game"); time.sleep(1.4); W, H_ = 1920 / float(sc), 1080 / float(sc)
        r = [(x["x"], x["y"], x["w"], x["h"]) for x in seen("game", "Box") + seen("game", "Top")]
        hit = [(a, b) for n, a in enumerate(r) for b in r[n + 1:] if a[0] < b[0] + b[2] - 1 and b[0] < a[0] + a[2] - 1 and a[1] < b[1] + b[3] - 1 and b[1] < a[1] + a[3] - 1]
        ok(f"масштаб {sc}: пять частей, не налезают, на экране", (len(r), hit, [a for a in r if a[0] < 0 or a[1] < 0 or a[0] + a[2] > W + 1 or a[1] + a[3] > H_ + 1]), (5, [], [])); grab(f"isles-{sc}"); I("close"); time.sleep(.8)
    ev("hl.monitor({ output = 'tacto-test', mode = '1920x1080@100', position = '0x0', scale = '1' })"); time.sleep(1)
if __name__ == "__main__": one(); I("close"); time.sleep(.4); run(t_1, t_2, t_3, t_4, t_5, t_6, t_7, t_8, t_9)
