#!/usr/bin/env python3
"""Закреплённые окна и уведомления, скрытые от показа экрана. tools/box run python3 tools/sandbox/hush_test.py [номера]
Снимок grim идёт той же дорогой, что показ экрана в Discord через портал: что видит он, то видят зрители."""
from kit import *
from game_test import game, dot, mini, opened
def tags(t): return [x.rstrip("*") for x in win(t)["tags"]]
def hush(t): return "tacto-hush" in tags(t)
def red(t="красное", n=6):
    p = subprocess.Popen(["alacritty", "--config-file", "/dev/null", "-o", "colors.primary.background='#ff0000'", "-T", t, "-e", "sleep", "900"], stderr=subprocess.DEVNULL); procs.append(p); wait(lambda: win(t)); ev(f"hl.dispatch(hl.dsp.window.move({{ workspace = {n}, follow = false, window = 'address:{win(t)['address']}' }}))"); time.sleep(.3)
def look(t="красное"): time.sleep(.4); a = win(t); ox, oy, *_ = corner(); c = dot(a["at"][0] - ox + a["size"][0] / 2, a["at"][1] - oy + a["size"][1] * .6); return "видно" if c[:2] > "A0" and c[2:4] < "20" else "чёрное" if c == "000000" else c
def eye(n=0): return [v for v in seen("game", "veil")][n]
def poke(n=0): e = eye(n); ox, oy, *_ = corner(); M("click", ox + e["x"] + e["w"] / 2, oy + e["y"] + e["h"] / 2, "wait", 700)
def t_1():
    "1. Глаз в оверлее поверх игры"
    red(); game(); M("key", "super+g", "wait", 1200); ok("у незакреплённых глаза нет", len(seen("game", "veil")), 0); t = next(x for x in seen("game") if x["t"] == "красное"); M("click", t["x"] + 10, t["y"] + 8, "wait", 900); ok("закрепили: глаз появился", len(seen("game", "veil")), 1); ev(f"hl.dispatch(hl.dsp.window.move({{ x = {corner()[0] + 700}, y = {corner()[1] + 400}, window = 'address:{win('красное')['address']}' }}))"); grab("hush-0")
    ok("сначала окно видно всем", (hush("красное"), look()), (False, "видно")); poke(); ok("нажали глаз: спрятано", (hush("красное"), win("красное")["pinned"], look()), (True, True, "чёрное")); l = texts("game"); ok("подпись и честная подсказка", ("Скрыто от показа" in l, any("чёрный прямоугольник" in x for x in l)), (True, True)); ok("подписи не обрезаны", [x["t"] for x in seen("game") if x["cut"] and "красное" in x["t"]], []); grab("hush-1")
    poke(); ok("ещё раз: снова видно", (hush("красное"), look()), (False, "видно")); poke(); M("key", "esc", "wait", 900); ok("оверлей закрыт: спрятано, игра в фокусе", (look(), active(), win("Игра")["fullscreen"]), ("чёрное", "Игра", 2)); grab("hush-2")
    go(7); ok("на другом столе тоже спрятано", look(), "чёрное"); go(4)
def t_2():
    "2. Открепили: метки нет, окно снова видно"
    red(); go(6); mini("красное"); ev(f"tacto_mini.veil('{win('красное')['address']}')"); time.sleep(.5); ok("спрятано", look(), "чёрное"); mini("красное"); ok("открепили: чисто и видно", (tags("красное"), look()), ([], "видно")); ev(f"tacto_mini.veil('{win('красное')['address']}')"); time.sleep(.3); ok("обычное окно не прячется", hush("красное"), False)
def t_3():
    "3. Настройка «сразу» и обзор окон"
    red(); go(6); I("set", "mini.hush", "true"); time.sleep(.6); mini("красное"); ok("закрепили: уже спрятано", (hush("красное"), look()), (True, "чёрное")); I("set", "mini.hush", "false"); time.sleep(.6); ok("настройка назад, это окно остаётся как было", hush("красное")); red("второе"); mini("второе"); ok("новое не прячется", hush("второе"), False)
    mini("второе"); I("overview"); time.sleep(1.3); ok("в обзоре заглушка, а не отказ Hyprland", (IJ("surveyed")["calm"], IJ("surveyed")["stages"]), (True, 1)); grab("hush-over"); I("overview"); time.sleep(.8); ok("обзор закрылся, спрятано по-прежнему", look(), "чёрное"); I("reset", "mini.hush")
def t_4():
    "4. Уведомление поверх игры, скрытое от зрителей"
    I("set", "island.on", "true"); I("set", "notif.game", "all"); I("set", "notif.time", 3); game(); ox, oy, w, h = corner(); at = lambda: dot(w / 2, 30)
    note("Чат", "Секрет", "текст"); ok("обычное видно зрителям", wait(lambda: "tacto-gamenote" in layers())); time.sleep(.8); grab("note-0"); time.sleep(4); I("set", "notif.gameHush", "true"); note("Чат", "Секрет", "текст"); ok("скрытое своим слоем", wait(lambda: "tacto-secret" in layers())); time.sleep(.8); f = grab("note-1")
    n = lambda x, y: dot(x, y, f); ok("на месте капсулы черно", {n(w / 2 + d, 34) for d in (-60, -20, 0, 30, 60)}, {"000000"}); ok("рядом игра", n(w / 2 - 300, 34)[4:] > "E0"); ok("человек его видит: текст на месте", "Секрет" in texts("gamenote")); time.sleep(4); ok("ушло", "tacto-secret" in layers(), False)
    for k in ("notif.game", "notif.time", "notif.gameHush"): I("reset", k)
if __name__ == "__main__": one(); I("close"); run(t_1, t_2, t_3, t_4)
