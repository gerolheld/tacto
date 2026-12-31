#!/usr/bin/env python3
"""Снимки для README: целый стол с фоном и виджетами. TACTO_BOX=имя, перед этим up, keys, fakes ОБЛОЖКА, sh.
tools/box run env LANG_=en BEAT=музыка.wav OUT=папка python3 tools/sandbox/shots.py [сцены]"""
from kit import *
P = lambda k, v: I("set", k, json.dumps(v)); LG = os.environ.get("LANG_", "ru"); OUT = os.environ["OUT"]; W = lambda ru, en: en if LG == "en" else ru
def own(x, y, a, b, l, mat="card", shape="card"): return ("own", x, y, a, b, {"d": {"l": [{"id": f"a{n+1}", **q} for n, q in enumerate(l)]}, "mat": mat, "shape": shape})
t = lambda src, x, y, a, b, **k: {"k": "text", "src": src, "x": x, "y": y, "w": a, "h": b, **k}
ic = lambda n, x, y, s, r=1, **k: {"k": "icon", "icon": n, "x": x, "y": y, "w": s, "h": s * r, **k}
player = lambda x, y, mat="dark": own(x, y, 4, 2, [{"k": "wave", "x": .5, "y": .86, "w": .92, "h": .2, "count": 56, "c": "ink2", "c2": "mark"}, {"k": "cover", "x": .2, "y": .4, "w": .3, "h": .6, "r": .16}, t("title", .67, .2, .56, .17, font="head", align=0), t("artist", .67, .36, .56, .1, font="ui", heavy=False, align=0, c="ink2"), {"k": "bar", "src": "progress", "x": .67, "y": .5, "w": .56, "h": .04}, ic("prev", .5, .64, .06, 2, tap="prev"), ic("play", .62, .64, .07, 2, tap="play", c="mark"), ic("next", .74, .64, .06, 2, tap="next")], mat)
ring = lambda x, y, mat="dark", shape="round": own(x, y, 2, 2, [{"k": "ring", "w": .96, "h": .96, "count": 72, "hole": .62, "c": "ink", "c2": "mark"}, {"k": "cover", "w": .52, "h": .52, "r": 1, "roll": True}], mat, shape)
temp = lambda x, y, mat="mesh": own(x, y, 2, 2, [{"k": "dial", "src": "temp", "skin": 1, "count": 44, "thick": .16, "w": .86, "h": .86, "c2": "mark"}, t("temp", .5, .5, .5, .26, font="dot"), ic("temp", .5, .8, .13)], mat)
day = lambda x, y, mat="card": own(x, y, 4, 1, [t("week", .3, .36, .5, .34, font="head", align=0), t("date", .3, .68, .5, .17, font="ui", heavy=False, align=0, c="ink2"), {"k": "dial", "src": "day", "sweep": 360, "thick": .16, "x": .88, "y": .5, "w": .2, "h": .72, "c": "mark"}, t("mem", .68, .4, .16, .3, font="num"), t("own", .68, .7, .16, .15, text=W("память", "memory"), font="ui", heavy=False, c="ink2")], mat)
btn = lambda x, y, n, mat: own(x, y, 1, 1, [ic(n, .5, .5, .46)], mat, "round")
four = lambda x, y: [btn(x, y, "search", "white"), btn(x + 1, y, "camera", "dark"), btn(x + 2, y, "moon", "dark"), btn(x + 3, y, "timer", "red")]
hero = [("clock", .5, .5, 6, 2), player(.5, 2.5), ring(4.5, 2.5), *four(.5, 4.5), temp(4.5, 4.5), day(.5, 5.5)]
SC = {
 "desktop": ("nothing", "dark", "eclipse", "gear", hero),
 "light": ("nothing", "light", "balls", "gear", [("clock", .5, .5, 4, 2), ("calendar", 4.5, .5, 2, 2), player(.5, 2.5, "card"), ("volume", 4.5, 2.5, 2, 2), ("meters", .5, 4.5, 2, 2), ("todo", 2.5, 4.5, 2, 2), ring(4.5, 4.5, "white", "card")]),
 "clay": ("clay", "light", "clay", "gear", [("clock", .5, .5, 6, 2), ("media", .5, 2.5, 2, 2, {"face": "cover"}), ("pulse", 2.5, 2.5, 2, 2), ("calendar", 4.5, 2.5, 2, 2), ("spectrum", .5, 4.5, 6, 1), day(.5, 5.5), ("toggles", 4.5, 5.5, 1, 1), ("volume", 5.5, 5.5, 1, 1)]),
 "folds": ("nothing", "dark", "folds", "swarm", [own(3.5, 1.25, 6, 2, [t("time", .5, .5, .96, .92, font="dot")], "air"), own(4.5, 3.25, 4, .5, [t("own", .5, .5, .9, .8, text=W("всё под рукой", "all within reach"), font="head", c="ink2")], "air"), own(3.5, 4, 6, 1, [{"k": "wave", "w": .98, "h": .9, "form": 2, "twin": True, "count": 72, "gap": .45, "c": "mark", "c2": "ink", "way": 1}], "air")]),
 "pins": ("nothing", "dark", "pins", "gear", [("poster", .5, .5, 4, 3), ("clock", 4.5, .5, 2, 3), ("cassette", .5, 3.5, 4, 2), ("focus", 4.5, 3.5, 2, 2), ("spectrum", .5, 5.5, 4, 1), btn(4.5, 5.5, "camera", "white"), btn(5.5, 5.5, "moon", "red")]),
 "arcs": ("nothing", "dark", "arcs", "gear", [("clock", .5, .5, 4, 2), ring(4.5, .5), player(.5, 2.5), temp(4.5, 2.5), *four(.5, 4.5), ("calendar", 4.5, 4.5, 2, 2), day(.5, 5.5)]),
}
def put(n):
    st, md, sc, lk, l = SC[n]; I("close"); P("widgets.layout", [])
    for k, v in (("look.style", st), ("look.mode", md), ("wall.kind", "theme"), ("scene.kind", sc), ("widgets.look", lk)): P(k, v)
    P("widgets.layout", [dict(id=f"w{i}", type=q[0], x=q[1], y=q[2], w=q[3], h=q[4], o=q[5] if len(q) > 5 else {}) for i, q in enumerate(l)]); time.sleep(5.5)
def save(n): f = grab("shot-" + n); subprocess.run(["magick", f, "-resize", "1920x1080", "-quality", "88", f"{OUT}/{LG}-{n}.webp"], check=True); print(n, "снято", flush=True)
def term(title, n, cmd, bg): ev(f"hl.exec_cmd([[kitty --config NONE -o background={bg} -o foreground=#d8d8d8 -o font_size=10 -o window_padding_width=12 -o remember_window_size=no -o confirm_os_window_close=0 --class {title} --title {title} sh -c '{cmd}; sleep 300']], {{ workspace = '{n} silent' }})"); names.append(title); wait(lambda: win(title), 6); time.sleep(.5); w = win(title); w and ev(f"hl.dispatch(hl.dsp.window.fullscreen_state({{ internal = 0, client = 0, window = 'address:{w['address']}' }}))")
names = []
one(); ev("hl.monitor({ output = 'tacto-test', mode = '2880x1620@60', position = 'auto', scale = '1.5' })"); time.sleep(1.5)
for k, v in (("look.lang", LG), ("notif.dnd", True), ("widgets.on", True), ("widgets.life", "full"), ("island.on", True), ("weather.on", False), ("todo.list", [{"id": i, "t": q} for i, q in enumerate(W(["Полить цветы", "Собрать свой виджет", "Позвонить бабушке", "Купить лампу"], ["Water the plants", "Build a widget", "Call grandma", "Buy a lamp"]))])):
    if v is not None: P(k, v)
snd = subprocess.Popen(["sh", "-c", f"while :; do pw-play '{os.environ['BEAT']}'; done"], stderr=subprocess.DEVNULL, start_new_session=True); go(1); M("move", 1915, 1075)
try:
    for n in sys.argv[1:] or [*SC, "craft", "widgets", "overview"]:
        if n in SC: put(n); save(n)
        elif n == "craft": put("desktop"); I("craft", "w1"); time.sleep(2.2); M("move", 1300, 900); time.sleep(1); save(n); I("close"); time.sleep(.8)
        elif n == "widgets": put("desktop"); I("widgets"); time.sleep(2); save(n); I("widgets"); time.sleep(.8)
        elif n == "overview":
            put("clay"); P("look.mode", "dark"); time.sleep(1.5); r = "sed -n \"%s\" " + os.getcwd() + "/%s"
            for a in (("README", 1, r % ("16,70p", "README.md"), "#141414"), ("Changelog", 1, r % ("1,60p", "CHANGELOG.md"), "#1a1a22"), ("Notes", 2, r % ("1,50p", "LICENSE"), "#141414"), ("Code", 3, r % ("1,60p", "hypr/spaces.lua"), "#101820"), ("Shell", 3, r % ("1,60p", "shell.qml"), "#1c1418"), ("Plans", 5, r % ("60,120p", "README.md"), "#141414")): term(*a)
            time.sleep(1); I("overview"); time.sleep(1.8); I("overview"); time.sleep(2); M("move", 960, 540); time.sleep(.8); save(n)
finally:
    os.killpg(snd.pid, 15)
    for _ in range(3):
        if IJ("surveyed")["open"]: I("overview"); time.sleep(1)
    for w in wins():
        if w["title"] in names or w["class"] in names: ev(f"hl.dispatch(hl.dsp.window.close({{ window = 'address:{w['address']}' }}))")
