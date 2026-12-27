#!/usr/bin/env python3
"""Настройки, пресеты, цвета, эмодзи: то, что чинили в 0.12.3. tools/box keys, потом tools/box run python3 tools/sandbox/settings_fix_test.py [номера]"""
from kit import *
import glob, re
def lum(c): v = [int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]; v = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v]; return .2126 * v[0] + .7152 * v[1] + .0722 * v[2]
def contrast(a, b): x, y = sorted((lum(a), lum(b))); return (y + .05) / (x + .05)
def t_1():
    "1. После эмодзи печатается на том же языке"
    os.environ["GRP"] = "1"
    try:
        H("switchxkblayout", "all", "1"); out = RUN + "/typed.txt"; open(out, "w").close(); go(1)
        p = subprocess.Popen(["kitty", "--config", "NONE", "-o", "confirm_os_window_close=0", "sh", "-c", f"stty -icanon; tee {out}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); time.sleep(1.2)
        M("key", "a", "wait", 60, "key", "s", "wait", 200, "key", "super+period", "wait", 900, "key", "enter", "wait", 1200, "key", "a", "wait", 60, "key", "s", "wait", 300); t = open(out).read()
        ok(f"до и после фы ({t!r})", t[:2] + t[-2:], "фыфы"); ok("эмодзи вставился", len(t) > 4)
    finally: del os.environ["GRP"]; H("switchxkblayout", "all", "0")
def t_2():
    "2. Настройки в маленьком окне не разваливаются"
    for small in (False, True):
        if small: close(); go(3); [spawn(f"п{i}", 3) for i in range(3)]
        for id in ("windows", "look", "bar"):
            if small:       # четвёртая плитка: четверть экрана, меньше своего предела
                I("settings", id); time.sleep(1); sw, sh = next(x for x in wins() if "tacto" in x["title"])["size"]
            else: sw, sh = page(id, 760, 520)
            w = sw; l = [t for t in seen() if t["x"] > (60 if w < 640 else 220)]; bad_ = [t["t"][:30] for t in l if t["x"] + min(t["w"], t["cw"]) > sw + 2]; ok(f"{sw}×{sh} {id}: ничего не за краем {bad_[:3]}", len(bad_), 0)
            r = [t for t in l if t["t"] in ("Українська", "English", "Как в системе")]; ok(f"{sw}×{sh} {id}: языки не вылезли из рамки", not r or all(any(c["x"] <= t["x"] and c["y"] <= t["y"] and c["y"] + c["h"] >= t["y"] + t["h"] for c in seen(kind="Choice")) for t in r))
            thin = [t["t"][:30] for t in l if t["lines"] > 7 or t["cut"] and t["w"] < 60]; ok(f"{sw}×{sh} {id}: подписи читаются {thin[:3]}", len(thin), 0)
def t_7():
    "7. Свой пресет сохраняется каждый раз"
    d = CONF + "/presets"; src = RUN + "/п.tacto.json"; json.dump({"name": "Проба", "about": "", "set": {"look.style": "glass"}}, open(src, "w")); have = lambda: glob.glob(d + "/*.json")
    for f in have(): os.remove(f)
    for n in (1, 2, 3):
        I("presetfile", src); ok(f"раз {n}: файл есть", bool(wait(have))); time.sleep(.4); ok("и так сказано", "Проба" in I("presetnote")); [os.remove(f) for f in have()]; time.sleep(.4)
def t_14():
    "14. Крупный текст: подписи не столбиком, числа целиком"
    I("set", "look.fontScale", "1.3")
    try:
        for id in ("windows", "desks", "perf", "motion"):
            page(id); l = seen(); tall = [t["t"][:24] for t in l if t["lines"] > 6]; ok(f"{id}: нет столбиков {tall[:2]}", len(tall), 0); cut = [t["t"] for t in l if t["cut"] and re.match(r"^[\d.,]+", t["t"])]; ok(f"{id}: числа целиком {cut[:3]}", len(cut), 0)
    finally: I("reset", "look.fontScale")
def t_25():
    "25. «Вернуть базовый» возвращает цвет пресета"
    I("preset", "glass-blue"); time.sleep(.4); I("set", "look.glass", '"#1AFF39"'); page("look"); press("Вернуть базовый"); ok("снова голубой", IJ("get", "look.glass"), "blue"); I("preset", "nothing"); time.sleep(.3)
def t_26():
    "26. Выключенный системный автозапуск остаётся системным"
    f = sorted(glob.glob("/etc/xdg/autostart/*.desktop"))[0]; d = os.path.dirname(CONF) + "/state/autostart"; d = d if os.path.isdir(d) else next((x for x in glob.glob(os.path.dirname(CONF) + "/**/autostart", recursive=True)), d); os.makedirs(d, exist_ok=True)
    page("apps"); n = texts().count("Добавлено тобой"); close(); to = d + "/" + os.path.basename(f); open(to, "w").write(open(f).read().replace("[Desktop Entry]", "[Desktop Entry]\nHidden=true", 1)); page("apps"); time.sleep(.5); ok("«Добавлено тобой» не прибавилось", texts().count("Добавлено тобой"), n); os.remove(to)
def t_27():
    "27. С клавиатуры список едет за выбранным"
    w, h = page("windows"); [M(*["key", "tab", "wait", 25] * 12) for _ in range(4)]; time.sleep(.6); f = [x for x in seen(kind="focus") if x["w"] < w - 40 and x["h"] < 200]; ok(f"выбранное видно {[(round(x['y']), round(x['h'])) for x in f][-1:]}", bool(f) and all(-2 <= x["y"] and x["y"] + x["h"] <= h + 2 for x in f))
def t_32():
    "32. Очень тёмный акцент не пропадает на фоне"
    for c in ("#000000", "#101040"): I("set", "look.accent", f'"{c}"'); time.sleep(.9); t = IJ("seen", "theme", ""); ok(f"{c} виден: {contrast(t['accent'], t['base']):.1f}", contrast(t["accent"], t["base"]) > 1.9)
    I("set", "look.accent", '"#E5263A"'); time.sleep(.9); ok("обычный цвет не тронут", IJ("seen", "theme", "")["accent"].lower(), "#e5263a"); I("reset", "look.accent")
def t_33():
    "33. Поиск настроек: служебного нет, «Свои пресеты» находятся"
    page("home"); M("key", "ctrl+f", "wait", 200); subprocess.run(["wtype", "пресет"]) if subprocess.run(["which", "wtype"], capture_output=True).returncode == 0 else None
    l = [r["n"] for r in IJ("lookup", "пресет") or []]; ok(f"служебного нет {l[:4]}", not [x for x in l if x in ("Облик до последнего пресета", "Что переставил пресет", "Облик до первого пресета")]); ok("«Свои пресеты» найдены", "Свои пресеты" in l); l = [r["n"] for r in IJ("lookup", "правки") or []]; ok("«Правки профилей» спрятаны", "Правки профилей" not in l)
def t_34():
    "34. Кнопки мыши названы словами"
    t = open("services/keys.js").read(); ok("колесо вбок подписано", "mouse_left:" in t and "mouse_right:" in t)
def t_35():
    "35. «С обоев» у «Фонов tacto» не говорит про точки"
    I("preset", "glass-red"); I("set", "scene.kind", '"balls"'); I("set", "look.glass", '"#1AFF39"'); page("look"); press("С обоев"); l = texts(); ok("не про точки", not any("точечных" in t for t in l)); ok("объяснение есть", any("берут цвет из темы" in t for t in l)); I("reset", "scene.kind"); I("preset", "nothing"); time.sleep(.3)
def t_36():
    "36. «Поделиться» не затирает чужой файл"
    d = CONF + "/presets"; os.makedirs(d, exist_ok=True); [os.remove(f) for f in glob.glob(d + "/*.json")]; src = RUN + "/п.tacto.json"
    for n, s in (("日本", "glass"), ("漢字", "clay")): json.dump({"name": n, "about": "", "set": {"look.style": s}}, open(src, "w")); I("presetfile", src); time.sleep(.8)
    page("look")
    if "日本" not in texts(): press("Свои пресеты")
    out = lambda: set(glob.glob(os.path.dirname(CONF) + "/**/*.tacto.json", recursive=True)); was = out() - {src}; [os.remove(f) for f in was]
    for n in ("日本", "漢字"):
        for _ in range(8):
            p = spot(n)
            if p and p[1] < 700: break
            M("move", page.at[0] + 700, page.at[1] + 400, "wheel", -2, "wait", 350)
        press(n, "rclick"); press("Поделиться"); time.sleep(.5)
    ok("два файла", len(out() - {src}), 2); [os.remove(f) for f in glob.glob(d + "/*.json")]
def t_40():
    "40. У вкладок эмодзи разные значки"
    i = ["clock"] + [g["i"] for g in json.load(open("assets/emoji.json"))]; ok("без повторов", len(set(i)), len(i))
def one_page(f):
    def g():
        try: f()
        finally: close()
    g.__name__, g.__doc__ = f.__name__, f.__doc__; return g
if __name__ == "__main__": one(); run(*map(one_page, (t_1, t_2, t_7, t_14, t_25, t_26, t_27, t_32, t_33, t_34, t_35, t_36, t_40)))
