#!/usr/bin/env python3
"""Окно настроек по разделам: каждая настройка на своём месте, старые имена ведут куда надо, «Сбросить» трогает только видимое.
tools/box keys, потом tools/box run python3 tools/sandbox/parts_test.py [номера]"""
from kit import *
import re
S = open("core/schema.js", encoding="utf-8").read()
ITEMS = []
body = S[S.index("var items = ["):S.index("// Строки профилей")]
for m in re.finditer(r'\{ k: "([\w.]+)"', body):
    nxt = body.find('{ k: "', m.end()); t = body[m.start():nxt if nxt > 0 else len(body)]
    f = lambda n: (re.search(r'\b' + n + r': "([^"]*)"', t) or [0, ""])[1]
    ITEMS.append(dict(k=m[1], p=f("p"), g=f("g"), hid="hid: true" in t, old=" old: 1" in t))
PAGES, TABS = [], {}
for m in re.finditer(r'\{ id: "(\w+)", sec: "(\w+)", n: "([^"]+)"', S[S.index("var pages = ["):S.index("var styleTabs")]):
    PAGES.append((m[1], m[2], m[3]))
block = S[S.index("var pages = ["):S.index("var styleTabs")]
for pid_, _, _ in PAGES:
    a = block.index(f'{{ id: "{pid_}", sec:'); b = block.find('\n    { id: "', a + 5); t = block[a:b if b > 0 else len(block)]
    TABS[pid_] = [(m[1], m[2], re.findall(r'"([^"]+)"', m[3]), re.findall(r'"([^"]+)"', m[4] or "")) for m in re.finditer(r'\{ id: "(\w+)", n: "([^"]+)", g: \[([^\]]*)\](?:, k: \[([^\]]*)\])? \}', t)]
SECTION = {m[1]: m[2] for m in re.finditer(r'\{ id: "(\w+)", n: "([^"]+)", i: "\w+" \}', S[S.index("var sections = ["):S.index("var pages = [")])}
def tab_of(it):
    t = TABS.get(it["p"], [])
    return next((x[0] for x in t if it["k"] in x[3]), None) or next((x[0] for x in t if it["g"] in x[2]), t[0][0] if t else "")
# строки со своим видом: настройка спрятана из списка, но место у неё есть
OWN = ["bar.parts", "load.items", "island.order", "widgets.layout", "widgets.sets", "perf.apps", "look.lang", "sfx.set"]
def rows(): return {t["name"][4:] for t in seen(kind="SetRow") if t["name"].startswith("row:")}
def has(key): return bool(seen(kind="row:" + key))
def on_screen(text):
    p = spot(text); return p and 0 < p[1] < 760 and p
def reach(text):
    """Долистать до надписи и щёлкнуть"""
    for _ in range(14):
        if on_screen(text): return press(text)
        M("move", page.at[0] + 700, page.at[1] + 500, "wheel", -3, "wait", 300)
    raise AssertionError(f"не долистать до «{text}»")
def top(): M("move", page.at[0] + 700, page.at[1] + 400, "wheel", 40, "wait", 500)
def folds():
    for name in ("Как он живёт", "Дополнительно"):
        if wait(lambda: spot(name), .3): reach(name); time.sleep(.4)
def view(pid_, tab=""):
    page(pid_)
    if tab and tab != TABS[pid_][0][0]: press(next(x[1] for x in TABS[pid_] if x[0] == tab)); time.sleep(.4)
def expect(p, tab="", skip=()):
    return {i["k"] for i in ITEMS if i["p"] == p and tab_of(i) == tab and not i["hid"] and not i["old"] and i["k"] not in skip}

def t_1():
    "1. Каждая настройка на своей вкладке, и только там"
    for p, _, name in PAGES:
        if p in ("home", "look"): continue
        for tab in [t[0] for t in TABS[p]] or [""]:
            view(p, tab); folds()
            want = expect(p, tab, ("keys.map",)); got = rows() - set(OWN)
            ok(f"{p}{'/' + tab if tab else ''}: строк {len(want)}; нет {sorted(want - got)}, лишних {sorted(got - want)}", (want - got, got - want), (set(), set()))
            for k in OWN:
                it = next(i for i in ITEMS if i["k"] == k)
                if it["p"] == p and tab_of(it) == tab: ok(f"{k} на месте", has(k))
    close()
def t_2():
    "2. Вкладки стиля: всё, что было про вид, обои, анимации и звук"
    I("preset", "nothing"); time.sleep(.6)
    for tab, skip, wall in (("walls", ("wall.engineVolume", "wall.engineMouse", "wall.dir", "wall.fill"), "theme"), ("walls", ("scene.paint", "scene.move", "scene.side", "scene.react", "scene.music", "wall.engineVolume", "wall.engineMouse"), "image"), ("colors", (), ""), ("shape", (), ""), ("motion", (), ""), ("sounds", (), "")):
        if wall: I("set", "wall.kind", wall); time.sleep(.3)
        close(); view(tab); folds()      # заново: раскрытое «Дополнительно» иначе щелчком закроется
        want = expect(tab, "", skip); got = rows() - set(OWN) - set(skip)
        ok(f"{tab} {wall}: строк {len(want)}; нет {sorted(want - got)}, лишних {sorted(got - want)}", (want - got, got - want), (set(), set()))
    ok("наборы звуков на месте", has("sfx.set")); I("reset", "wall.kind"); close()
def t_3():
    "3. Старые имена открывают нужный раздел и вкладку"
    sec = {p: SECTION[s] for p, s, _ in PAGES}
    style = {"wall": "walls", "walls": "walls", "motion": "motion", "sound": "sounds", "colors": "colors", "shape": "shape"}
    mark = {"walls": "wall.kind", "colors": "look.accent", "shape": "look.fontScale", "motion": "motion.speed", "sounds": "sfx.volume"}
    for name, tab in style.items():
        page(name); ok(f"{name} → «Внешний вид», вкладка {tab}", (has(mark[tab]), "Стиль" in texts()), (True, True))
    for name in [p[0] for p in PAGES] + ["presets", "bt", "defaults", "autostart"]:
        to = {"presets": "look", "bt": "net", "defaults": "apps", "autostart": "apps"}.get(name, name)
        page(name); t = texts(); ok(f"{name} → {sec[to]}", sec[to] in t)
    page("presets"); ok("свои пресеты раскрыты", "Сохранить как свой" in texts())
    page("autostart"); ok("автозапуск: своя вкладка", "Запускается вместе с сеансом" in texts())
    page("defaults"); ok("чем открывать: своя вкладка", "Запускается вместе с сеансом" not in texts())
    close()
def t_4():
    "4. «Сбросить» называет, что сбрасывает, и не трогает соседей"
    I("set", "dock.mono", "true"); I("set", "island.size", "44"); I("set", "dock.pins", '["kitty"]'); page("dock")
    ok("кнопка названа по части", "Сбросить «Док»" in texts()); press("Сбросить «Док»"); time.sleep(.3)
    ok("сброшено только видимое", (IJ("get", "dock.mono"), IJ("get", "island.size"), IJ("get", "dock.pins")), (False, 44, ["kitty"]))
    page("island"); ok("на другой вкладке своя кнопка", "Сбросить «Капсула»" in texts()); I("reset", "island.size"); I("reset", "dock.pins")
    I("preset", "clay"); time.sleep(.5); I("set", "look.accent", '"#118833"'); I("set", "motion.speed", "1.5"); page("colors"); press("Сбросить «Цвета»"); time.sleep(.3)
    ok("цвета сброшены, скорость и стиль на месте", (IJ("get", "look.accent"), IJ("get", "motion.speed"), I("style").split()[0]), ("", 1.5, "clay")); I("reset", "motion.speed")
    close()
def t_5():
    "5. «Внешний вид» открывается сразу с вкладками; стиль меняется на «Стиле», вкладки не уезжают из-под мыши"
    I("preset", "nothing"); time.sleep(.6); page("look"); ok("вкладки и оба стиля", ("Обои" in texts(), "Точка" in texts(), "Пластилин" in texts()), (True, True, True))
    was = spot("Цвета"); press("Пластилин"); time.sleep(1); ok("щелчок по карточке включил стиль", I("style").split()[0], "clay")
    now = spot("Цвета"); ok(f"вкладки не уехали из-под мыши {was} {now}", abs(was[0] - now[0]) < 6 and abs(was[1] - now[1]) < 6)
    press("Цвета"); time.sleep(.6); ok("вкладка открылась", (has("look.accent"), "Пластилин" in texts()), (True, False))
    M("key", "esc", "wait", 900); ok("Esc закрывает окно", bool(win("Настройки tacto")), False); I("preset", "nothing"); time.sleep(.5)
def t_6():
    "6. Быстрые щелчки по вкладкам посреди движения"
    page("look")
    xy = {n: tuple(a + b for a, b in zip(spot(n), page.at)) for n in ("Стиль", "Обои", "Цвета", "Форма и текст", "Анимации", "Звуки")}
    M(*[x for n in ("Цвета", "Звуки", "Обои", "Анимации", "Форма и текст") * 2 for x in ("click", *xy[n], "wait", 60)], "wait", 900)
    ok("открыта последняя нажатая", (has("look.fontScale"), has("motion.speed")), (True, False))
    M("click", *xy["Стиль"], "wait", 900); ok("назад на «Стиль»", ("Пластилин" in texts(), has("look.fontScale")), (True, False))
    page("bar"); two = [tuple(a + b for a, b in zip(spot(n), page.at)) for n in ("Модули", "Вид и место")]
    M(*[x for p in two * 3 for x in ("click", *p, "wait", 50)], "wait", 900); ok("вкладки панели сошлись", (has("bar.side"), has("bar.lead")), (True, False))
    ok("в простое всё спит", wait(lambda: "всё спит" in I("busy"), 6)); close()
def t_7():
    "7. С клавиатуры: Tab и стрелки ходят по частям"
    page("windows")
    for _ in range(14):
        M("key", "tab", "wait", 80)
        f = [x for x in seen(kind="Choice") if x["focus"]]
        if f: break
    ok("переключатель частей берёт фокус", bool(f)); M("key", "right", "wait", 700); ok("стрелка открыла соседнюю часть", has("win.layout")); M("key", "left", "wait", 700); ok("и обратно", has("win.gapsIn")); close()
def t_8():
    "8. Узкое окно, все языки, крупный текст: ничего не за краем и не обрезано"
    names = ["look", "walls", "colors", "windows", "bar", "island", "widgets", "perf", "net", "keys", "rec", "general", "about"]
    for lang, scale in (("ru", 1.0), ("uk", 1.3), ("en", 1.0), ("pl", 1.3), ("zh", 1.0)):
        I("set", "look.lang", lang); I("set", "look.fontScale", scale); time.sleep(.6); bad_ = []
        for n in names:
            w, h = page(n, 760, 520); time.sleep(.5); l = [t for t in seen() if t["x"] > 215]      # мерим, когда страница доехала
            bad_ += [(n, t["t"][:24]) for t in l if t["x"] + min(t["w"], t["cw"]) > w + 2]
            bad_ += [(n, "столбиком", t["t"][:24]) for t in l if t["lines"] > 7]
            chips = seen(kind="Choice")
            bad_ += [(n, "вкладка за краем") for c in chips if c["x"] + c["w"] > w + 2]
            bad_ += [(n, "раздел обрезан", t["t"]) for t in seen() if t["x"] < 215 and t["cut"]]
            bad_ += [(n, "подпись вкладки шире кнопки", t["t"]) for t in l for c in chips if c["y"] < t["y"] < c["y"] + c["h"] and c["x"] < t["x"] < c["x"] + c["w"] and t["x"] + t["cw"] > c["x"] + c["w"] + 1]
        ok(f"{lang} ×{scale}: {bad_[:4]}", len(bad_), 0)
    I("reset", "look.lang"); I("reset", "look.fontScale"); close()
def typ(q):
    """Набрать по кускам: тринадцатую разную букву wtype ставит на код 21, а это «Лупа ближе», и дальше щелчки летят мимо"""
    for i in range(0, len(q), 12): subprocess.run(["wtype", "-s", "250", q[i:i + 12]]); time.sleep(.15)
def t_9():
    "9. Поиск ведёт в нужную вкладку"
    I("preset", "clay"); time.sleep(.6)
    for q, key, sect in (("громкость щелчков", "sfx.volume", "Внешний вид"), ("акцент", "look.accent", "Внешний вид"), ("задержка ухода", "bar.hideMs", "Рабочий стол"), ("запись микрофон", "rec.mic", "Клавиши и программы"), ("красить терминал", "look.syncApps", "Система"), ("обратная прокрутка", "input.natural", "Устройства")):
        page("home"); M("key", "ctrl+f", "wait", 250); typ(q); time.sleep(.6); M("key", "enter", "wait", 1500)
        ok(f"«{q}» → {sect}", (has(key), sect in texts()), (True, True))
    I("preset", "nothing"); time.sleep(.5); close()
def t_10():
    "10. Горячие клавиши по видам, а поиск ищет во всех"
    page("keys"); ok("сначала оболочка", ("Окно настроек" in texts(), "Закрыть окно" in texts()), (True, False))
    reach("Остальное"); time.sleep(.5); ok("«Остальное»: звук и лупа вместе", ("Громче" in texts(), "Лупа ближе" in texts()), (True, True))
    reach("Окна"); time.sleep(.5); ok("вкладка окон", "Закрыть окно" in texts())
    top(); press("Клавиша или действие"); subprocess.run(["wtype", "-s", "250", "терминал"]); time.sleep(.8); ok("найдено из другой вкладки", "Терминал" in texts()); close()
def closing(f):
    def g():
        try: f()
        finally: close()
    g.__name__, g.__doc__ = f.__name__, f.__doc__; return g
if __name__ == "__main__": one(); run(*map(closing, (t_1, t_2, t_3, t_4, t_5, t_6, t_7, t_8, t_9, t_10)))
