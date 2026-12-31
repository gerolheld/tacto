"""Статичные фоны: настройки, вид в стилях, простой, смена стола, обзор, плавность. tools/box run python3 tools/sandbox/walls_test.py [1..5]"""
from kit import *
P = lambda k, v: I("set", k, json.dumps(v)); G = lambda k: json.loads(I("get", k))
STILL = ["folds", "heights", "raster", "arcs"]; NAMES = ["Складки", "Высоты", "Растр", "Дуги"]
KEYS = ("look.style", "look.mode", "wall.kind", "scene.kind", "scene.side", "widgets.on", "desks.drift"); was = {k: G(k) for k in KEYS}
def base(): one(); P("wall.kind", "theme"); P("scene.side", "auto")
def pix(f, x, y): return subprocess.run(["magick", f, "-format", f"%[hex:u.p{{{x},{y}}}]", "info:"], capture_output=True, text=True).stdout[:6]
def differ(a, b, box): w, h = box[2], box[3]; r = subprocess.run(["magick", a, b, "-crop", f"{w}x{h}+{box[0]}+{box[1]}", "+repage", "-compose", "difference", "-composite", "-colorspace", "gray", "-threshold", "4%", "-format", "%[fx:mean*w*h]", "info:"], capture_output=True, text=True).stdout; return round(float(r))
def cpu(sec):
    p = pid(); t = lambda: sum(map(int, open(f"/proc/{p}/stat").read().rsplit(") ", 1)[1].split()[11:13])); a = t(); time.sleep(sec); return (t() - a) / sec      # сотые доли ядра, то есть проценты

def t_1():
    """1. Полка в настройках"""
    base(); P("scene.kind", "auto"); page("walls"); time.sleep(.6); grab("walls-live"); l = texts()
    ok("открыта полка с движением", ("Затмение" in l, "Складки" in l), (True, False)); press("Статичные"); time.sleep(.5); l = texts(); grab("walls-still")
    ok("четыре статичных", [n for n in NAMES if n in l], NAMES); ok("живых рядом нет", "Затмение" in l, False); ok("сам фон от этого не сменился", G("scene.kind"), "auto")
    press("Дуги"); ok("щёлкнули плитку: фон сменился", wait(lambda: I("wall").split()[0] == "arcs")); time.sleep(1.4); grab("walls-arcs")
    press("Анимированные"); time.sleep(.4); press("Шары"); ok("обратно к живому", wait(lambda: I("wall").split()[0] == "balls")); close()

def t_2():
    """2. В простое не рисуется, живой после него оживает"""
    base(); P("widgets.on", False); P("scene.kind", "eclipse"); time.sleep(2.5); live = cpu(5); P("scene.kind", "heights"); time.sleep(3); quiet = cpu(5); print(f"  живой {live:.1f}% ядра, статичный {quiet:.1f}%")
    ok("статичный дешевле живого", quiet < live * .6); ok("всё спит", wait(lambda: I("busy") in ("всё спит", "all asleep"), 6)); a = grab("walls-a"); M("move", 700, 500, "wait", 300, "move", 1100, 700, "wait", 300); b = grab("walls-b")
    ok("от мыши не шевелится", differ(a, b, (300, 200, 400, 600)), 0); P("scene.kind", "eclipse"); time.sleep(2.5); a = grab("walls-a"); time.sleep(1); ok("живой снова движется", differ(a, grab("walls-b"), (1000, 300, 800, 600)) > 0)

def t_3():
    """3. Смена стиля и темы перекрашивает, выбор остаётся"""
    base(); P("widgets.on", False); seen_ = set()
    for st, m in (("nothing", "dark"), ("nothing", "light"), ("clay", "dark"), ("clay", "light")): P("look.style", st); P("look.mode", m); P("scene.kind", "folds"); time.sleep(1.8); seen_.add(pix(grab("walls-s"), 1800, 1000))
    ok("у каждого вида свои краски", len(seen_), 4); ok("фон тот же", I("wall").split()[0], "folds")

def t_5():
    """5. Плавность, пока рисунок отъезжает от виджетов"""
    base(); P("widgets.on", False)
    for w in ["eclipse"] + STILL:
        P("scene.kind", w); time.sleep(1.8); I("probe"); P("widgets.on", True); time.sleep(1.1); print(f"  {w}: {I('probed')}"); P("widgets.on", False); time.sleep(1.2)

def t_4():
    """4. Сторона, обзор окон, смена столов"""
    base(); P("look.style", "nothing"); P("look.mode", "dark"); P("widgets.on", False); P("scene.kind", "arcs"); P("scene.side", "left"); time.sleep(1.8); l = grab("walls-l"); P("scene.side", "right"); time.sleep(1.8); r = grab("walls-r"); ok("рисунок переходит на другую сторону", differ(l, r, (0, 500, 500, 500)) > 0)
    go(1); I("overview"); time.sleep(1.4); f = grab("walls-over"); red = subprocess.run(["magick", f, "-crop", "1400x800+260+260", "+repage", "-format", "%[fx:maxima.r-minima.g]|%[fx:mean.r-mean.g]", "info:"], capture_output=True, text=True).stdout.split("|")
    ok("в обзоре фон на месте, а не серое поле", float(red[1]) > .002); [(I("overview"), time.sleep(1)) for _ in range(3) if IJ("surveyed")["open"]]; ok("обзор закрыт", IJ("surveyed")["open"], False); ok("всё спит после обзора", wait(lambda: I("busy") in ("всё спит", "all asleep"), 6)); go(2); go(4); time.sleep(1.5); ok("и после смены столов", wait(lambda: I("busy") in ("всё спит", "all asleep"), 6))

try: run(t_1, t_2, t_3, t_4, t_5)
finally: [P(k, v) for k, v in was.items()]
