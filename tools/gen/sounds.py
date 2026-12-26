#!/usr/bin/env python3
"""Синтезирует звуки интерфейса: пять наборов в assets/sounds/<набор>/. Все звуки свои, записей нет.

Имена: press_{l,c,r}{0..2} и release_… (сторона и три чуть разных удара, чтобы повторы не строчили), tick0..8 (от низкого
к высокому, по значению ползунка), остальные по одному. Громкость наборов выровнена по набору dot."""
import math, os, random, shutil, struct, sys, wave
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds"); SR = 48000; TAU = 2 * math.pi
rnd = random.Random(7); noise = lambda: rnd.uniform(-1, 1)

def modes(t, parts): return sum(a * math.sin(TAU * f * t) * math.exp(-t * d) for f, a, d in parts) if t >= 0 else 0.0
def hit(t, d): return noise() * math.exp(-t * d) if t >= 0 else 0.0
def bubble(t, f, up, d):          # пузырёк: тон забирается вверх (up > 0) или вниз
    if t < 0: return 0.0
    return math.sin(TAU * f * (t + up * t * t / 0.08)) * math.exp(-t * d) * min(1, t / .0015)
def soft(d, cut):                 # срезать резкий верх: два простых фильтра подряд
    k = 1 - math.exp(-TAU * cut / SR)
    for _ in range(2):
        y = 0.0
        for i, x in enumerate(d): y += (x - y) * k; d[i] = y
    return d
def make(ms, fn, cut=0):
    n = int(SR * ms / 1000); d = [fn(i / SR) for i in range(n)]
    if cut: soft(d, cut)
    f = int(SR * .003)
    for i in range(min(f, n)): d[-1 - i] *= i / f
    return d
def loud(d, w=240):               # самое громкое окно в 5 мс: по нему уши и судят о коротком звуке
    return max((math.sqrt(sum(x * x for x in d[i:i + w]) / w) for i in range(0, max(1, len(d) - w), w // 2)), default=0)
def save(path, d, pan=None):
    ch = [d] if pan is None else [[0.0] * (int(max(0, pan) * 14)) + [x * (1 - .38 * max(0, pan)) for x in d], [0.0] * (int(max(0, -pan) * 14)) + [x * (1 - .38 * max(0, -pan)) for x in d]]
    n = max(len(c) for c in ch); ch = [c + [0.0] * (n - len(c)) for c in ch]
    with wave.open(path, "wb") as w:
        w.setnchannels(len(ch)); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, c[i])) * 32767)) for i in range(n) for c in ch))

def pair(t, at, a, b): return a(t) + (b(t - at) if t >= at else 0)

# ---- Точка: сухие щелчки приборов
def click(f, dec, nz, f2=0): return lambda t: modes(t, [(f, 1, dec), (f2 or f * 2.7, .5, dec)]) + nz * hit(t, dec * 4)
def two(a, b, dec): return lambda t: math.sin(TAU * (a if t < .028 else b) * t) * math.exp(-(t if t < .028 else t - .028) * dec) + .3 * hit(t, 900)
def dot(q): return {
    "press": (26, click(1150 * q, 260, .7)), "release": (22, click(1750 * q, 330, .45)), "tick": (12, click(2600 * (.62 + .5 * (q - 1)), 620, .5)),
    "hover": (9, click(2100, 900, .4)), "stop": (45, click(210, 95, .5, 340)), "on": (70, two(880, 1320, 85)), "off": (70, two(1175, 784, 85)),
    "lift": (60, lambda t: math.sin(TAU * (320 + 2600 * t) * t) * math.exp(-t * 55)), "drop": (70, lambda t: math.sin(TAU * (520 - 2400 * t) * t) * math.exp(-t * 60) + .5 * hit(t, 700)),
    "open": (90, lambda t: (noise() * .25 + math.sin(TAU * (240 + 10000 * t) * t)) * math.sin(math.pi * min(1, t / .09)) ** 2), "close": (80, lambda t: (noise() * .25 + math.sin(TAU * (760 - 5200 * t) * t)) * math.sin(math.pi * min(1, t / .08)) ** 2),
    "notify": (260, lambda t: modes(t, [(1046, 1, 22)]) + modes(t - .085, [(1568, 1, 22)])), "error": (180, lambda t: math.sin(TAU * (196 if t < .07 else 165) * t) * math.exp(-(t if t < .07 else t - .07) * 34)),
    "shutter": (90, lambda t: click(900, 300, 1)(t) + (click(620, 260, 1)(t - .045) if t > .045 else 0)) }
# ---- Стекло: ноготь по бокалу, тонкий короткий звон
G = [(1, 1, 1), (2.32, .42, 1.7), (4.25, .12, 3)]
def tap(f, d, nz=.35): return lambda t: modes(t, [(f * r, a, d * k) for r, a, k in G]) + nz * hit(t, 1500)
def glass(q): return {
    "press": (60, tap(1240 * q, 120)), "release": (45, tap(1690 * q, 170, .2)), "tick": (26, tap(1080 * (.8 + .55 * (q - 1)), 300, .25)), "hover": (16, tap(1900, 420, .1)),
    "stop": (80, lambda t: tap(420, 70, .5)(t) + modes(t, [(150, .9, 90)])), "on": (190, lambda t: pair(t, .05, tap(1175, 60), tap(1760, 34, .15))), "off": (170, lambda t: pair(t, .05, tap(1480, 70), tap(988, 44, .15))),
    "lift": (90, lambda t: bubble(t, 880, .5, 45) + .25 * modes(t, [(2300, 1, 80)])), "drop": (90, lambda t: tap(720, 90, .6)(t) + modes(t, [(190, .7, 90)])),
    "open": (230, lambda t: sum(modes(t - i * .032, [(f, .8 - .15 * i, 26), (f * 2.32, .16, 60)]) for i, f in enumerate((880, 1174, 1568)))), "close": (200, lambda t: sum(modes(t - i * .032, [(f, .8 - .15 * i, 30), (f * 2.32, .14, 70)]) for i, f in enumerate((1396, 1046, 784)))),
    "notify": (620, lambda t: pair(t, .12, tap(1318, 11, .1), tap(1975, 8, .08))), "error": (260, lambda t: pair(t, .09, lambda x: modes(x, [(311, 1, 34), (329, .8, 34), (760, .2, 80)]), lambda x: modes(x, [(262, 1, 30), (277, .8, 30)]))),
    "shutter": (120, lambda t: pair(t, .05, tap(980, 160, .9), tap(700, 130, .9))) }
# ---- Вода: пузырёк идёт вверх, капля падает вниз
def water(q): return {
    "press": (75, lambda t: bubble(t, 560 * q, .55, 62)), "release": (60, lambda t: bubble(t, 820 * q, .7, 85)), "tick": (34, lambda t: bubble(t, 760 * (.72 + .62 * (q - 1)), .5, 130)), "hover": (26, lambda t: bubble(t, 1150, .6, 180)),
    "stop": (110, lambda t: bubble(t, 210, -.18, 42) + .2 * hit(t, 260)), "on": (170, lambda t: pair(t, .055, lambda x: bubble(x, 560, .5, 55), lambda x: bubble(x, 860, .7, 40))), "off": (170, lambda t: pair(t, .055, lambda x: bubble(x, 860, .3, 60), lambda x: bubble(x, 480, .15, 42))),
    "lift": (100, lambda t: bubble(t, 420, 1.1, 36)), "drop": (150, lambda t: bubble(t, 640, .8, 40) + .5 * bubble(t - .03, 980, .9, 60) + .22 * hit(t, 130)),
    "open": (240, lambda t: sum(bubble(t - i * .038, f, .5, 48) * (.9 - .1 * i) for i, f in enumerate((430, 560, 720, 930)))), "close": (220, lambda t: sum(bubble(t - i * .038, f, .25, 52) * (.9 - .1 * i) for i, f in enumerate((880, 680, 520, 400)))),
    "notify": (520, lambda t: bubble(t, 700, .45, 22) + .9 * bubble(t - .13, 1050, .4, 15) + .06 * hit(t - .13, 40)), "error": (320, lambda t: bubble(t, 250, -.1, 28) + .9 * bubble(t - .12, 196, -.12, 24)),
    "shutter": (130, lambda t: bubble(t, 900, .4, 90) + bubble(t - .05, 600, .4, 80)) }
# ---- Керамика: чашка о блюдце через салфетку
def cup(f, d, nz=.25): return lambda t: (modes(t, [(f, 1, d), (f * 2.61, .42, d * 1.6), (f * 4.7, .1, d * 2.6)]) + nz * hit(t, 900)) * min(1, t / .0012) if t >= 0 else 0.0
def ceramic(q): return {
    "press": (45, cup(430 * q, 130)), "release": (36, cup(570 * q, 180, .15)), "tick": (22, cup(600 * (.72 + .5 * (q - 1)), 300, .2)), "hover": (14, cup(820, 420, .1)),
    "stop": (80, cup(160, 60, .4)), "on": (120, lambda t: pair(t, .05, cup(470, 100), cup(705, 70))), "off": (120, lambda t: pair(t, .05, cup(640, 110), cup(400, 80))),
    "lift": (70, lambda t: bubble(t, 360, .4, 60) + .2 * hit(t, 500)), "drop": (90, lambda t: pair(t, .028, cup(330, 80, .5), cup(390, 150, .2))),
    "open": (170, lambda t: sum(cup(f, 70, .1)(t - i * .034) for i, f in enumerate((392, 494, 587)))), "close": (160, lambda t: sum(cup(f, 75, .1)(t - i * .034) for i, f in enumerate((587, 466, 370)))),
    "notify": (380, lambda t: pair(t, .11, cup(622, 26, .15), cup(932, 20, .12))), "error": (220, lambda t: pair(t, .08, cup(220, 46, .3), cup(185, 40, .3))),
    "shutter": (110, lambda t: pair(t, .045, cup(520, 120, .7), cup(380, 110, .7))) }
# ---- Механика: клавиша доходит до дна, реле перекидывается
def key(f, low, d=520): return lambda t: (.7 * hit(t, 900) + modes(t, [(f, .5, d), (f * 1.62, .22, d * 1.3), (low, .8, 110)])) if t >= 0 else 0.0
def mech(q): return {
    "press": (55, lambda t: .5 * key(1700 * q, 320)(t) + key(1150 * q, 175)(t - .009)), "release": (40, lambda t: .7 * key(2000 * q, 420)(t)), "tick": (18, lambda t: key(1500 * (.75 + .5 * (q - 1)), 380, 800)(t)), "hover": (10, lambda t: key(1900, 600, 1100)(t)),
    "stop": (90, lambda t: key(700, 120, 300)(t) + modes(t, [(92, .9, 55)])), "on": (95, lambda t: pair(t, .024, key(1350, 260), key(1900, 340))), "off": (95, lambda t: pair(t, .024, key(1750, 300), key(980, 190))),
    "lift": (70, lambda t: sum(.6 * key(1300 + 260 * i, 380, 800)(t - i * .016) for i in range(3))), "drop": (85, lambda t: key(800, 130, 300)(t) + .4 * key(1200, 240)(t - .02)),
    "open": (150, lambda t: sum((.45 + .15 * i) * key(1050 + 170 * i, 240, 700)(t - i * .024) for i in range(4))), "close": (140, lambda t: sum((.9 - .12 * i) * key(1560 - 170 * i, 210, 700)(t - i * .024) for i in range(4))),
    "notify": (460, lambda t: .5 * key(1400, 260)(t) + modes(t - .03, [(1244, .8, 13), (2990, .12, 30)]) + .7 * modes(t - .15, [(1244, .8, 12), (2990, .1, 30)])), "error": (230, lambda t: (sum(math.sin(TAU * 118 * k * t) / k for k in (1, 3, 5)) * (1 if t < .07 or .11 < t < .19 else 0)) * .7),
    "shutter": (120, lambda t: pair(t, .05, key(1500, 260), key(900, 180))) }
# ---- Пластилин: мягкий «чпок», воздух выходит из-под пальца
def pop(f, d, up=1.4, nz=.12): return lambda t: ((math.sin(TAU * f * (t + up * t * t / .05)) + .28 * math.sin(TAU * f * 2 * (t + up * t * t / .05))) * math.exp(-t * d) * min(1, t / .003) + nz * hit(t, 420) * min(1, t / .002)) if t >= 0 else 0.0
def clay(q): return {
    "press": (80, lambda t: pop(230 * q, 60, -.35, .3)(t)), "release": (70, pop(330 * q, 75, 1.5, .1)), "tick": (30, pop(420 * (.72 + .55 * (q - 1)), 160, .8, .1)), "hover": (22, pop(560, 220, .8, .05)),
    "stop": (110, pop(130, 40, -.2, .35)), "on": (160, lambda t: pair(t, .06, pop(260, 70, .6), pop(430, 48, 1.5))), "off": (160, lambda t: pair(t, .06, pop(400, 70, .3), pop(230, 50, -.3, .25))),
    "lift": (110, pop(240, 34, 2.1, .1)), "drop": (140, lambda t: pop(170, 38, -.3, .5)(t) + .35 * pop(330, 60, .9)(t - .05)),
    "open": (240, lambda t: sum(pop(f, 46, .9, .06)(t - i * .045) for i, f in enumerate((262, 349, 440)))), "close": (220, lambda t: sum(pop(f, 50, .1, .1)(t - i * .045) for i, f in enumerate((415, 311, 233)))),
    "notify": (440, lambda t: pop(523, 24, .25, .05)(t) + .95 * pop(784, 18, .2, .04)(t - .13)), "error": (300, lambda t: pop(185, 28, -.2, .3)(t) + .95 * pop(147, 26, -.2, .25)(t - .12)),
    "shutter": (130, lambda t: pair(t, .05, pop(520, 90, .6), pop(330, 80, -.2, .3))) }
SETS = {"dot": (dot, 0), "glass": (glass, 6200), "water": (water, 4200), "ceramic": (ceramic, 4200), "mech": (mech, 4800), "clay": (clay, 3600)}
PEAK = {"press": .32, "release": .20, "tick": .20, "hover": .10, "stop": .40, "on": .26, "off": .24, "lift": .26, "drop": .34, "open": .16, "close": .14, "notify": .30, "error": .38, "shutter": .30}

if __name__ == "__main__":
    ref = {}
    for name, (fn, cut) in SETS.items():
        d = os.path.join(OUT, name); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
        def put(what, file, q, pan=None):
            ms, f = fn(q)[what]; x = make(ms, f, cut); top = max(map(abs, x)) or 1
            if name == "dot": g = PEAK[what] / top; ref.setdefault(what, loud(x) * g)
            else: g = min(ref[what] / (loud(x) or 1), .62 / top)
            save(os.path.join(d, file + ".wav"), [v * g for v in x], pan)
        for what in PEAK:
            if what in ("press", "release"):
                for i, q in enumerate((1, .955, 1.05)):
                    for side, pan in (("l", -1), ("c", 0), ("r", 1)): put(what, f"{what}_{side}{i}", q, pan)
            elif what == "tick":
                for i in range(9): put(what, f"tick{i}", 1 + i / 8)
            else: put(what, what, 1)
        print(name, len(os.listdir(d)), "файлов", sum(os.path.getsize(os.path.join(d, f)) for f in os.listdir(d)) // 1024, "КБ")
