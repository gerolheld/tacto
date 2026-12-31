#!/usr/bin/env python3
"""Вкладки раскрытого островка и уведомления в игре. tools/box run python3 tools/sandbox/isle_tabs_test.py [номера]"""
from kit import *
from spotify_isle_test import player, do
from game_test import game
def isle(): return I("isle")
def tabs(): return I("isletabs").split()
def shut():
    M("move", 300, 900, "wait", 100)
    if isle().startswith("card"): I("island"); time.sleep(.5)
def tabat(id): t = next((t for t in seen("island", "tab:" + id) if t["w"]), None); return t and (t["x"] + 19, t["y"] + 19)
def click(id, rest=600, settle=.3): ox, oy, *_ = corner(); p = wait(lambda: tabat(id)); time.sleep(settle); p = tabat(id); assert p, f"нет вкладки {id}"; M("move", p[0] + ox, p[1] + oy, "wait", 60, "click", p[0] + ox, p[1] + oy, "wait", rest)
def ways(): return ("top", "side", "loose")
def t_1():
    "1. Играет музыка: мониторинг одним щелчком и обратно, во всех видах"
    go(8); p = player(); time.sleep(3)
    for w in ways():
        I("set", "island.tabsAt", w); shut(); ok(f"{w}: в капсуле музыка", isle().split("|")[0].strip(), "small music"); ox, oy, W, _ = corner(); M("move", ox + W / 2, oy + 26, "wait", 300, "click", ox + W / 2, oy + 26, "wait", 900)
        ok(f"{w}: раскрылась музыка", isle().split("|")[0].strip(), "card music"); ok("вкладки под рукой", set(tabs()) >= {"music", "load", "timer"}); click("load"); ok("нагрузка", isle().split("|")[0].strip(), "card load"); ok("числа есть", "Процессор" in texts("island"))
        a = tabat("music"); click("music"); ok("обратно", isle().split("|")[0].strip(), "card music"); b = tabat("load"); click("timer"); ok("таймер с быстрым запуском", (isle().split("|")[0].strip(), "15 мин" in texts("island")), ("card timer", True)); near("кнопки не уезжают из-под курсора", tabat("music")[0], a[0], 1)
        x, y = tabat("timer"); M("move", x + ox, y + oy, "wait", 100, "wheel", 1, "wait", 500); ok("колесо вверх: соседняя", isle().split("|")[0].strip(), "card load"); M("move", ox + W / 2, oy + 800, "wait", 1500); ok("мышь ушла: снова капсула", isle().split("|")[0].strip(), "small music")
def t_2():
    "2. Быстрые щелчки и сон"
    go(8); p = player(); time.sleep(3); I("set", "island.tabsAt", "top"); I("island"); time.sleep(.8)
    for i in range(4): click("load", 30, 0); click("timer", 30, 0); click("music", 30, 0)
    time.sleep(1); ok("после очереди щелчков там, где щёлкнули последним", isle().split("|")[0].strip(), "card music"); l = texts("island"); ok("на месте одна карточка", ("Ночной поезд" in l, "Процессор" in l, "Пуск" in l), (True, False, False)); do("tactotest", "Pause"); shut(); time.sleep(2.5); ok("в покое всё спит", I("busy"), "всё спит")
def t_3():
    "3. Уведомление не перебивает карточку, на вкладке точка, потом видно прошлые"
    go(8); I("set", "island.tabsAt", "top"); p = player(); time.sleep(3); I("island"); time.sleep(.6); I("load"); time.sleep(.7); note("Почта", "Письмо", "текст письма"); time.sleep(.8); ok("карточка на месте", isle().split("|")[0].strip(), "card load"); ok("вкладка появилась", "notif" in tabs()); click("notif"); ok("открылось", (isle().split("|")[0].strip(), "Письмо" in texts("island")), ("card notif", True))
    click("load"); time.sleep(6.5); click("notif"); ok("ушедшее видно во вкладке", "Письмо" in texts("island")); tap("Убрать", "island", rest=900); 
    while "Убрать" in texts("island"): tap("Убрать", "island", rest=700)
    ok("убрали последнее: вкладки нет", "notif" in tabs(), False)
def t_4():
    "4. Без плеера, без событий и с выключенными вкладками"
    go(8); time.sleep(.5); I("set", "island.paused", 0); shut(); I("set", "load.show", "busy"); time.sleep(.6); ok("показывать нечего", isle().split(" ")[0], "none"); I("island"); time.sleep(.8); ok("с клавиши открылась первая вкладка", isle().split("|")[0].strip(), "card music"); ok("говорит, что тихо", "Сейчас ничего не играет" in texts("island")); p = player(); time.sleep(1); ok("заиграло: карточка сменилась сама", "Ночной поезд" in texts("island"))
    I("set", "island.tabs", '[["music", true], ["load", false], ["timer", false]]'); time.sleep(.6); ok("остались выбранные", [t for t in tabs() if t != "notif"], ["music"]); shut(); I("load"); time.sleep(.6); ok("нагрузка из панели и без вкладки", isle().split(" ")[0] in ("none", "small", "card")); shut()
    for k in ("island.tabs", "island.paused", "load.show"): I("reset", k)
def t_5():
    "5. Запись, микрофон и Discord сами приходят и уходят"
    go(8); p = player(); time.sleep(3); I("island"); time.sleep(.7); r = subprocess.Popen(["pw-record", "-P", '{ application.name = "WEBRTC VoiceEngine", application.process.binary = "Discord", node.name = "Discord" }', "/dev/null"], stderr=subprocess.DEVNULL); procs.append(r); ok("Discord пришёл", wait(lambda: "discord" in tabs(), 4)); click("discord"); ok("его карточка", "Разговор в Discord" in texts("island")); r.kill(); ok("разговор кончился: ушёл", wait(lambda: "discord" not in tabs(), 4)); shut()
def up(): return "tacto-gamenote" in layers()
def said(t): return t in texts("gamenote")
def t_6():
    "6. Уведомления в игре: никакие, важные, выбранные, все"
    go(7); I("set", "island.on", "true"); I("set", "notif.time", 3); game(7); ok("пауза", "пауза:" in I("paused")); ok("без уведомлений окна нет", up(), False)
    note("Чат", "Обычное", "текст"); time.sleep(.8); ok("по умолчанию обычное ждёт", up(), False); note("Чат", "Важное", "срочно", "-u", "critical"); ok("важное выехало", wait(lambda: up() and said("Важное"))); ok("обычное окно уведомлений молчит", "tacto-notifs" in layers(), False); grab("game-urgent")
    ok("игра в фокусе", active(), "Игра"); I("set", "notif.game", "none"); time.sleep(11); ok("и важное ушло само", wait(lambda: not up(), 4)); note("Чат", "Важное 2", "срочно", "-u", "critical"); time.sleep(.8); ok("никакие: тихо", up(), False)
    I("set", "notif.game", "apps"); I("set", "notif.gameApps", '["Друг"]'); note("Чат", "Чужое", "текст"); time.sleep(.7); ok("не из списка: тихо", up(), False); note("Друг", "Го играть", "через пять минут"); ok("из списка: видно", wait(lambda: said("Го играть"))); I("set", "notif.gameText", "false"); time.sleep(.5); ok("текст скрыт", (said("Го играть"), said("Друг"), said("Новое уведомление")), (False, True, True)); time.sleep(4.5); ok("ушло", up(), False); I("reset", "notif.gameText")
def t_7():
    "7. Все, несколько сразу, место, выход из игры"
    go(7); I("set", "notif.time", 3); game(7); I("set", "notif.game", "all"); [note("Чат", f"Сообщение {i}", "текст " * 30) for i in range(3)]; ok("видно последнее и сколько ещё", wait(lambda: said("Сообщение 2") and said("+2"))); time.sleep(.6); grab("game-many"); ok("влезло по высоте", all(t["y"] + t["h"] <= 104 for t in seen("gamenote")))
    for s in ("left", "right"): I("set", "notif.gamePlace", s); time.sleep(.3)
    x = min(t["x"] for t in seen("gamenote")); ok(f"справа ({x:.0f})", x > 60); time.sleep(4.5); ok("ушли все разом", up(), False); ok("в списке остались", IJ("get", "notif.keep") > 0); time.sleep(.5); ok("после ухода анимации снова стоят", "анимации стоят" in I("paused")); clear(); time.sleep(2.5); note("Чат", "После игры", "текст"); time.sleep(.8); ok("игры нет: показывает островок", ("notif" in isle(), up()), (True, False))
    for k in ("notif.game", "notif.gameApps", "notif.gamePlace", "notif.time"): I("reset", k)
def t_8():
    "8. Вид кнопок выбирают в настройках, выбор переживает перезапуск настроек"
    go(8); I("set", "island.on", "true"); I("reset", "island.tabsAt"); ok("сначала ряд", IJ("get", "island.tabsAt"), "top"); p = player(); page("island"); press("Вкладки")
    for name, v in (("Столбик", "side"), ("Капли", "loose"), ("Ряд", "top"), ("Капли", "loose")): press(name); ok(name, IJ("get", "island.tabsAt"), v)
    ok("подписи целиком", [t["t"] for t in seen() if t["cut"]], []); grab("s-tabs"); close(); time.sleep(.6); ok("записано в файл", '"island.tabsAt": "loose"' in open(CONF + "/settings.json").read()); I("island"); time.sleep(.9); ok("капли снаружи карточки", tabat("music")[0] > 1190); shut()
if __name__ == "__main__":
    one(); I("close"); I("set", "island.on", "true"); time.sleep(.6); had = I("get", "island.tabsAt")
    try: run(t_1, t_2, t_3, t_4, t_5, t_6, t_7, t_8)
    finally: [I("reset", k) for k in ("notif.game", "notif.gameApps", "notif.gameText", "notif.gamePlace", "notif.time", "island.tabs", "island.paused", "load.show")]; I("set", "island.tabsAt", had.strip(chr(34)))
