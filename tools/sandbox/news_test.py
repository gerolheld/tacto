#!/usr/bin/env python3
"""Окно «Что нового». Перезапускает оболочку песочницы. tools/box run python3 tools/sandbox/news_test.py [номера]"""
from kit import *
import re, shutil, signal
STATE = os.environ["TACTO_STATE_DIR"]; MARK = STATE + "/news.json"; DATA = RUN + "/news-data"; NOW = open("VERSION").read().split()[0]
num = lambda v: [int(x) for x in v.split(".")]
def since(v): return [x for x in re.findall(r"^## (\d+\.\d+\.\d+)", open("CHANGELOG.md").read(), re.M) if num(x) > num(v)]      # что должно быть показано после версии v
def boot(prev="0.12.3", lang="ru_RU.UTF-8"):
    p = pid(); p and os.kill(int(p), signal.SIGTERM); wait(lambda: not pid(), 5); shutil.rmtree(DATA, ignore_errors=True)
    if prev: os.makedirs(DATA + "/previous"); open(DATA + "/previous/VERSION", "w").write(prev + "\n")
    subprocess.Popen(["tools/start.sh"], env={**os.environ, "TACTO_NEWS_DATA": DATA, "LANG": lang, "LC_ALL": lang}, stdout=open(RUN + "/shell.log", "w"), stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True); wait(lambda: I("news").startswith("{"), 10)
def news(): return IJ("news")
def forget(): os.path.exists(MARK) and os.remove(MARK)
def up(): return wait(lambda: news()["open"], 6)
def seen_(): return json.load(open(MARK))["seen"] if os.path.exists(MARK) else None
def t_1():
    "1. Обновление: один раз, перезапуск до закрытия, Esc, больше не появляется"
    forget(); go(8); boot(); n = up(); ok("открылось само", n); ok("что показано", (news()["from"], news()["parts"], news()["lang"]), ("0.12.3", since("0.12.3"), "ru")); time.sleep(1.2); t = texts("news"); ok("сверху клавиши и кнопка", ("Клавиши как в других конфигах Hyprland" in t, "Прежняя раскладка" in t), (True, True)); grab("news-ru"); M("click", 60, 700, "wait", 700); ok("щелчок мимо не закрывает", news()["open"])
    boot(); ok("не закрыли до перезапуска: снова открылось", up()); time.sleep(.6); M("key", "esc", "wait", 900); ok("Esc закрыл и записал", (news()["open"], seen_()), (False, NOW)); boot(); time.sleep(4.5); ok("больше не появляется", news()["open"], False); I("close"); I("open", "news"); time.sleep(.8); ok("из настроек открывается", news()["open"]); I("close")
def t_2():
    "2. Прыжок через версии, прокрутка, английский и третий язык"
    forget(); go(8); boot("0.11.0", "en_US.UTF-8"); ok("открылось", up()); n = news(); ok("английский, всё с прежней, новое сверху", (n["lang"], n["parts"][0], "0.12.0" in n["parts"], "0.11.0" in n["parts"], len(n["parts"]) >= 5), ("en", NOW, True, False, True)); time.sleep(1); grab("news-en"); y = seen("news", "HabitCard")[0]["y"]; M("move", 960, 560, "wheel", -4, "wait", 900); ok("листается", seen("news", "HabitCard") == [] or seen("news", "HabitCard")[0]["y"] < y - 100); ok("русского нет", [x for x in texts("news") if re.search("[а-яё]", x, re.I)] if (re := __import__("re")) else 0, [])
    b = next(x for x in seen("news") if x["t"] == "Got it"); M("click", b["x"] + 10, b["y"] + 8, "wait", 900); ok("кнопка закрыла", (news()["open"], seen_()), (False, NOW)); I("set", "look.lang", "pl"); time.sleep(.5); ok("польский: текст английский", news()["lang"], "en"); I("set", "look.lang", "ru"); time.sleep(.5); ok("выбран русский: русский", news()["lang"], "ru"); I("reset", "look.lang")
def t_3():
    "3. Первая установка, откат и повторное обновление"
    forget(); f = CONF + "/settings.json"; keep = open(f).read() if os.path.exists(f) else None; go(8); p = pid(); os.kill(int(p), signal.SIGTERM); wait(lambda: not pid(), 5); keep is not None and os.remove(f); boot(None); time.sleep(5); ok("чистая установка: тихо, но отмечено", (news()["open"], seen_()), (False, NOW))
    json.dump({"seen": "9.0.0"}, open(MARK, "w")); boot("9.0.0"); time.sleep(4); ok("откат на старую: тихо, отметка новее цела", (news()["open"], seen_()), (False, "9.0.0")); json.dump({"seen": NOW}, open(MARK, "w")); boot("0.12.3"); time.sleep(4); ok("повторное обновление: уже видел", news()["open"], False); json.dump({"seen": "0.12.2"}, open(MARK, "w")); boot("0.12.3"); ok("видел только 0.12.2: показать с неё", (up(), news()["parts"]), (True, since("0.12.2"))); I("close")
    if keep is not None: open(f, "w").write(keep)
def t_4():
    "4. Не поверх игры"
    from game_test import game
    forget(); game(); boot(); time.sleep(4.5); ok("игра на весь экран: ждёт", (news()["due"], news()["open"]), (True, False)); go(8); ok("ушёл на обычный стол: открылось", up()); M("key", "esc", "wait", 600)
if __name__ == "__main__": one(); run(t_1, t_2, t_3, t_4)
