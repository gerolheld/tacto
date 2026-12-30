#!/usr/bin/env python3
"""Виджеты, экраны и мелочи: то, что чинили в 0.12.3. tools/box run python3 tools/sandbox/widgets_fix_test.py [номера]"""
from kit import *
import re
def put(*l): I("set", "widgets.layout", json.dumps([dict(id=f"w{i + 1}", type=t, x=x, y=y, w=w, h=h, o=o[0] if o else {}) for i, (t, x, y, w, h, *o) in enumerate(l)])); time.sleep(1.1)
def lay(): return IJ("get", "widgets.layout")
def box(x, y, w, h):
    """Где ячейки на экране: x, y, ширина, высота"""
    c, g = float(I("get", "widgets.cell")), float(I("get", "widgets.gap")); s = c + g; m = next(m for m in J("monitors") if m["name"] == "tacto-test"); W, H_ = m["width"] / m["scale"], m["height"] / m["scale"]; px = lambda n: n * c + (n - 1) * g; f = lambda a: (a - px(max(1, int((a + g) / s * 4) / 4))) / 2
    return round(f(W)) + x * s, round(f(H_)) + y * s, px(w), px(h)
def mid(*b): x, y, w, h = box(*b); return x + w / 2, y + h / 2
def lum(c): v = [int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]; v = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v]; return .2126 * v[0] + .7152 * v[1] + .0722 * v[2]
def cells(shot, b, n=25, pad=18):
    """Точечный экран со снимка: яркость каждой точки в ряд, 0..1"""
    x, y, w, h = box(*b); a = min(w, h) - pad; x += (w - a) / 2; y += (h - a) / 2
    r = subprocess.run(["magick", shot, "-crop", f"{a:.0f}x{a:.0f}+{x:.0f}+{y:.0f}", "+repage", "-resize", f"{n}x{n}!", "-colorspace", "Gray", "-depth", "8", "gray:-"], capture_output=True, stdin=subprocess.DEVNULL).stdout
    return [[r[j * n + i] / 255 for i in range(n)] for j in range(n)]
def reset(): [I("reset", k) for k in ("widgets.layout", "widgets.cell", "widgets.gap")]; time.sleep(.4)
def t_4():
    "4. Колесо листает календарь и лист"
    put(("calendar", 1, 1, 2, 2), ("calendar", 4, 1, 2, 2, {"face": "leaf"})); at = mid(1, 1, 2, 2); months = lambda: [t["t"] for t in seen("desk") if re.match(r"^(Январь|Февраль|Март|Апрель|Май|Июнь|Июль|Август|Сентябрь|Октябрь|Ноябрь|Декабрь)", t["t"]) and t["o"] > .5]
    a = months(); M("move", *at, "wheel", 1, "wait", 900); b = months(); ok(f"месяц сменился ({a[:1]} → {b[:1]})", bool(a) and a[:1] != b[:1])
    g = grab("л1"); x, y = mid(4, 1, 2, 2); M("move", x, y, "wait", 700); g = grab("л1"); M("wheel", 1, "wait", 900); q = box(4, 1, 2, 2); ok("лист перевернулся", differ(g, grab("л2"), "%dx%d+%d+%d" % (q[2], q[3], q[0], q[1])) > .02)
    vol = lambda: subprocess.run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"], capture_output=True, text=True).stdout.split()[1]; subprocess.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "0.5"]); time.sleep(.6)
    put(("spotify", 1, 1, 2, 2)); M("move", *mid(1, 1, 2, 2), "wait", 200, "wheel", 1, "wait", 700); a = vol(); M("wheel", -1, "wait", 700); ok(f"виджет Spotify меняет громкость (0.50 → {a} → {vol()})", (a != "0.50", vol()), (True, "0.50")); reset()
def t_8():
    "8. Заметка едет за курсором"
    put(("note", 1, 1, 2, 2)); x, y = mid(1, 1, 2, 2); M("move", x, y, "click", x, y, "wait", 700); subprocess.run(["wtype", "-d", "4", "Строка за строкой. " * 34 + "конец"]); time.sleep(1.4)
    def cur():
        l = [t for t in seen("desk", "TextEdit")] or [t for t in seen("desk") if "Строка" in t["t"]]; return l[0] if l else None
    t = cur(); q = box(1, 1, 2, 2); ok("текст длиннее виджета", bool(t) and t["h"] > q[3]); ok(f"низ текста виден ({t['y'] + t['h']:.0f}, край {q[1] + q[3]:.0f})", t["y"] + t["h"] <= q[1] + q[3] + 2)
    M("key", "ctrl+home", "wait", 700); t = cur(); ok("Ctrl+Home вернул к началу", t["y"] >= q[1]); M("key", "esc"); time.sleep(.9); reset()
def t_9():
    "9. Таймер: цифры не лежат на кольце"
    I("timer", 300); put(("timer", 1, 1, 1, 1), ("timer", 2.5, 1, 2, 1), ("glyph", 5, 1, 2, 2, {"face": "timer"})); M("move", 900, 700); time.sleep(1.2); f = grab("таймер")
    # кольцо горит почти всё: в рядах с цифрами между ними и кольцом с каждой стороны есть тёмная точка
    for name, b in (("1×1", (1, 1, 1, 1)), ("2×1", (2.5, 1, 1, 1)), ("точечный экран", (5, 1, 2, 2))):
        g = cells(f, b); top = max(map(max, g)); on = lambda v: v > top * .5; good = 0
        for j in range(9, 16): r = "".join("#" if on(v) else "." for v in g[j]); good += bool(re.match(r"^\.{0,2}#{1,2}\.+#.*#\.+#{1,2}\.{0,2}$", r))
        ok(f"{name}: цифры отдельно ({good} из 7 рядов)", good >= 6)
    I("timer", 1); time.sleep(1.5); reset()
def t_10():
    "10. Дата под часами читается на картинке не под тему"
    was = {k: I("get", k) for k in ("look.style", "look.mode", "wall.kind", "wall.path")}; pics = {}
    for n, c in (("тёмная", "#26262b"), ("светлая", "#dcdce2")): pics[n] = f"{RUN}/{n}.png"; subprocess.run(["magick", "-size", "960x540", f"xc:{c}", pics[n]], check=True, stdin=subprocess.DEVNULL)
    try:
        for mode, pic in (("light", "тёмная"), ("dark", "светлая"), ("light", "светлая")):
            for st in ("nothing", "clay") if pic != "светлая" or mode == "dark" else ("nothing",):
                I("set", "look.style", st); I("set", "look.mode", mode); I("set", "wall.path", pics[pic]); I("set", "wall.kind", "image"); put(("clock", 3, 2, 4, 2, {"mat": "air"})); M("move", 60, 900); time.sleep(1.4)
                d = next((t for t in seen("desk") if re.search(r"(день|ник|рг|да|ца|та|ье),? ", t["t"])), None)
                if not d: ok(f"{st} {mode}: дата есть", False); continue
                w = d["cw"]; x = d["x"] + (d["w"] - w) / 2; r = subprocess.run(["magick", grab("дата"), "-crop", f"{w:.0f}x{d['h']:.0f}+{x:.0f}+{d['y']:.0f}", "+repage", "-depth", "8", "txt:-"], capture_output=True, text=True, stdin=subprocess.DEVNULL).stdout
                l = sorted(lum(c) for c in re.findall(r"#[0-9A-F]{6}", r)); lo, hi = (l[len(l) // 100], l[len(l) // 2]) if mode == "light" else (l[len(l) // 2], l[-len(l) // 100]); k = (hi + .05) / (lo + .05); ok(f"{st}, тема {mode}, картинка {pic}: контраст {k:.1f}", k >= 4)
    finally:
        for k, v in was.items(): I("set", k, v) if v else I("reset", k)
        reset()
def t_19():
    "19. Сменил частоту одного экрана: второй стоит где стоял"
    names = lambda: {m["name"]: (m["x"], m["y"]) for m in J("monitors")}; a = names(); I("settings", "display"); time.sleep(1.2)
    m = next(m for m in J("monitors") if m["name"] == "tacto-test"); hz = {int(round(float(s.split("@")[1][:-2]))) for s in m["availableModes"]}; now = round(m["refreshRate"])
    page("display"); lab = [t["t"] for t in seen() if re.match(r"^\d+ Гц$", t["t"])]; pick = next((t for t in lab if t != f"{now} Гц"), None); assert pick, f"нет другой частоты: {lab} {hz}"
    x, y = spot(pick); M("move", x + page.at[0] - m["x"], y + page.at[1] - m["y"], "wait", 200, "click", x + page.at[0] - m["x"], y + page.at[1] - m["y"], "wait", 1200); b = names(); ok(f"после смены на {pick}", b, a); ok("частота сменилась", round(next(m for m in J("monitors") if m["name"] == "tacto-test")["refreshRate"]) != now)
    time.sleep(15.5); ok("после отката", names(), a); close()
def t_20():
    "20. Два экрана разного размера: сетка с большого"
    H("output", "create", "headless", "second"); ev("hl.monitor({ output = 'second', mode = '1280x720@60', position = 'auto', scale = 1 })"); time.sleep(1.2)
    try:
        s = 132 + 14; put(("clock", 1, 0.5, 2, 1)); I("widgets"); time.sleep(.8); x, y = mid(1, .5, 2, 1); tx, ty = mid(1, 5.25, 2, 1); M("drag", x, y, tx, ty, 600, "wait", 700); w = lay()[0]; ok(f"виджет встал внизу большого экрана (y = {w['y']})", w["y"] >= 5)
    finally: I("widgets"); H("output", "remove", "second"); time.sleep(1); reset()
def t_23():
    "23. Ctrl+Z отменяет настройку виджета, а перенос остаётся"
    put(("calendar", 1, 1, 2, 2)); I("widgets"); time.sleep(.9); x, y = mid(1, 1, 2, 2); M("drag", x, y, x + 146, y, 500, "wait", 1200); ok("перенесли", lay()[0]["x"], 2)
    x, y = mid(2, 1, 2, 2); M("click", x, y, "wait", 700)
    x0, y0, w, h = box(2, 1, 2, 2); t = min((t for t in seen("desk", "Btn") if 20 < t["w"] < 45 and t["o"] > .4), key=lambda t: abs(t["x"] + t["w"] - x0 - w) + abs(t["y"] - y0)); M("click", t["x"] + t["w"] / 2, t["y"] + t["h"] / 2, "wait", 1200)
    p = spot("Белый", "desk"); assert p, "список настроек не раскрылся"; M("click", *p, "wait", 900); ok("материал сменился", lay()[0]["o"].get("mat"), "white"); M("key", "ctrl+z", "wait", 700); w = lay()
    ok("отменился только материал", (len(w), w and w[0]["x"], w and w[0]["o"].get("mat")), (1, 2, None)); M("key", "ctrl+z", "wait", 700); ok("второй раз вернул перенос", lay()[0]["x"], 1); I("widgets"); time.sleep(.5); reset()
def t_24():
    "24. Мировое время в широком виджете: точки не выше места под подписью"
    c = ["Europe/London", "America/New_York", "Asia/Tokyo", "Europe/Kyiv", "Asia/Dubai", "Europe/Berlin"]
    for w, h, n in ((6, 1, 3), (5, 1, 3), (6, 2, 6), (2, 2, 3)):
        put(("world", 1, 1, w, h, {"cities": c[:n]})); time.sleep(.5); g = [t for t in seen("desk", "DotGrid")]; l = [t for t in seen("desk") if re.match(r"\d\d:\d\d$", t["t"]) or t["t"].split("  ")[0] in ("Лондон", "Нью-Йорк", "Токио", "Киев", "Київ", "Дубай", "Берлин")]
        hit = [(a["t"], round(b["y"])) for a in l for b in g if min(a["y"] + a["h"], b["y"] + b["h"]) - max(a["y"], b["y"]) > 2 and min(a["x"] + a["cw"], b["x"] + b["w"]) - max(a["x"], b["x"]) > 0]; ok(f"{w}×{h}: {len(l)} подписей, {len(g)} полос", (len(g) > 0, hit[:2]), (True, [])); q = box(1, 1, w, h); ok(f"{w}×{h}: полосы внутри", all(b["y"] + b["h"] <= q[1] + q[3] + 1 and b["x"] + b["w"] <= q[0] + q[2] + 1 for b in g))
    reset()
def t_30():
    "30. Выключил тексты песен: строки ушли сразу"
    put(("lyrics", 1, 1, 4, 2)); I("set", "lyrics.on", "true"); ok("текст показан", bool(wait(lambda: any("город" in t["t"] or "огни" in t["t"] for t in seen("desk")), 8)))
    at = lambda: {t["t"]: round(t["y"]) for t in seen("desk") if t["o"] > .3}; M("move", *mid(1, 1, 4, 2), "wait", 500); a = at(); M("wheel", 2, "wait", 350); b = at(); both = [abs(a[k] - b[k]) for k in a if k in b]; ok(f"колесо заглядывает вперёд по тексту ({max(both or [0])})", max(both or [0]) > 20); time.sleep(3)
    I("set", "lyrics.on", "false"); time.sleep(1.4); l = [t["t"] for t in seen("desk") if t["o"] > .3]
    ok("пишет «выключены»", any("выключены" in t for t in l)); ok("строк песни нет", [t for t in l if "огни" in t or "мосты" in t or "стеклу" in t], [])
    I("set", "lyrics.on", "true"); ok("включил снова: текст вернулся", bool(wait(lambda: any("город" in t["t"] or "огни" in t["t"] for t in seen("desk") if t["o"] > .3), 6))); I("reset", "lyrics.on"); reset()
def t_31():
    "31. Мелкая ячейка: в «Нагрузке» и «Температурах» ничего не налезает"
    for cell in (96, 132):
        I("set", "widgets.cell", cell); c = {"mat": "card"}; put(("system", 1, 0, 2, 2, c), ("temps", 4, 0, 2, 1, c), ("temps", 7, 0, 2, 2, c)); time.sleep(1.5); grab(f"ячейка{cell}"); q = box(1, 0, 2, 2); l = [t for t in seen("desk") if q[0] <= t["x"] <= q[0] + q[2] and q[1] <= t["y"] <= q[1] + q[3] and t["o"] > .3]
        ends = lambda t: (t["x"], t["x"] + t["cw"]); hit = [(a["t"], b["t"]) for i, a in enumerate(l) for b in l[i + 1:] if abs(a["y"] - b["y"]) < 6 and min(ends(a)[1], ends(b)[1]) - max(ends(a)[0], ends(b)[0]) > -4]; ok(f"ячейка {cell}: строки «Нагрузки» врозь", hit, [])
        for x, h in ((4, 1), (7, 2)):
            q = box(x, 0, 2, h); inside = lambda t: q[0] <= t["x"] <= q[0] + q[2] and q[1] - 1 <= t["y"] <= q[1] + q[3]; deg = [t for t in seen("desk") if inside(t) and re.match(r"\d+°$", t["t"])]; tubes = [t for t in seen("desk", "DotGrid") if inside(t)]
            ok(f"ячейка {cell}, 2×{h}: градусы под столбиками", (bool(deg and tubes), [round(t["y"] + t["h"]) for t in tubes if deg and t["y"] + t["h"] > min(d["y"] for d in deg) + 2]), (True, []))
    reset()
def t_44():
    "44. Длинное дело кончается многоточием"
    was = I("get", "todo.list"); put(("todo", 1, 1, 2, 2)); M("click", *spot("Новое дело", "desk"), "wait", 700); subprocess.run(["wtype", "-d", "3", "Очень длинное дело про всё на свете " * 9]); subprocess.run(["wtype", "-k", "Return"]); time.sleep(1.2); M("key", "esc")
    t = next((t for t in seen("desk") if t["t"].startswith("Очень длинное")), None); ok("дело обрезано с многоточием", bool(t) and t["dots"]); grab("дела"); ok("не больше четырёх строк", bool(t) and t["lines"] <= 4)
    p = t and (t["x"] - 18, t["y"] + 10); p and M("click", *p, "wait", 1800); reset()
if __name__ == "__main__": run(*[v for k, v in list(globals().items()) if k.startswith("t_")])
