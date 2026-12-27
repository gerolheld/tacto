#!/usr/bin/env python3
"""Уведомления, быстрые настройки, снимок, запись, микрофон: то, что чинили в 0.12.3. tools/box run python3 tools/sandbox/notif_fix_test.py [номера]"""
from kit import *
PIC = ROOT + "/tools/sandbox/cover.png"
def toasts(): I("set", "island.on", "false"); I("close"); time.sleep(.6)
def bye(): I("close"); [I("set", *a) for a in ()]; time.sleep(.3)
def gd(hints, icon="kitty", app="Путь"): subprocess.run(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications", "--object-path", "/org/freedesktop/Notifications", "--method", "org.freedesktop.Notifications.Notify", app, "0", icon, "заголовок", "текст", "[]", hints, "9000"], capture_output=True)
def t_3():
    "3. Уведомление обновляется вместе с программой"
    toasts(); id = note("Замена", "Шаг 1", "первый текст", "-t", "30000"); wait(lambda: "Шаг 1" in texts("notifs")); note("Замена", "Шаг 2", "второй текст", "-r", id, "-t", "30000"); time.sleep(.5); l = texts("notifs")
    ok("на экране новый текст", "Шаг 2" in l and "второй текст" in l); ok("старого нет, уведомление одно", "Шаг 1" not in l and l.count("Замена") == 1)
    id = note("Ход", "Загрузка", "10%", "-t", "2000"); time.sleep(3.2); ok("само ушло", "Загрузка" not in texts("notifs")); note("Ход", "Загрузка", "20%", "-r", id, "-t", "2000"); time.sleep(.6); ok("сменились одни числа: не выскакивает", "Загрузка" not in texts("notifs"))
    note("Ход", "Загрузка", "Готово", "-r", id, "-t", "2000"); time.sleep(.6); ok("новые слова: показано", "Готово" in texts("notifs"))
def t_28():
    "28. Картинка, присланная файлом, видна"
    toasts(); gd("{'image-path': <'" + PIC + "'>}"); time.sleep(1); big = [i for i in seen("notifs", "QQuickImage") if i["w"] > 200 and i["h"] > 80]; ok("крупная картинка на месте", len(big), 1); I("close")
    f = RUN + "/моя картинка.png"; subprocess.run(["cp", PIC, f]); gd("{'image-path': <'file://" + f.replace(" ", "%20") + "'>}", app="Вторая"); time.sleep(1); ok("и по адресу file://", len([i for i in seen("notifs", "QQuickImage") if i["w"] > 200 and i["h"] > 80]), 2)
def t_29():
    "29. Длинная кнопка не вылезает из уведомления"
    toasts(); p = subprocess.Popen(["notify-send", "-a", "Кнопки", "-t", "9000", "-A", "yes=Да", "-A", "later=Напомнить позже, когда буду дома и освобожусь совсем", "С кнопками", "выбери"], stdout=subprocess.DEVNULL); procs.append(p); time.sleep(1)
    l = [t for t in seen("notifs") if t["t"].startswith("Напомнить")]; ok("подпись внутри окна", len(l) == 1 and l[0]["x"] + min(l[0]["w"], l[0]["cw"]) <= 402); ok("короткая целиком", not next(t for t in seen("notifs") if t["t"] == "Да")["cut"])
def t_38():
    "38. Текст между «<» и «>» не пропадает"
    toasts(); note("Почта", "Разметка", 'a <b>жирный</b> x<5 и y>3, <a href="#">ссылка</a>', "-t", "9000"); time.sleep(.6); ok("текст цел", "a жирный x<5 и y>3, ссылка" in texts("notifs"))
def t_42():
    "42. Раскрытую пачку видно всю"
    I("set", "notif.dnd", "true"); [note(f"Куча {os.getpid()}", f"Письмо {os.getpid()}-{i}", f"номер {i}") for i in range(1, 26)]; show("quick"); tap("ещё 24"); time.sleep(.8); have = lambda: len([t for t in texts("quick") if t.startswith(f"Письмо {os.getpid()}-")]); n = have()
    if n < 25:
        s = [t for t in seen("quick") if t["t"] == "ещё 5"]; ok("сказано, сколько осталось", len(s), 1)
        ox, oy, *_ = corner(); M("move", ox + 200, oy + 900, "wait", 100)
        for _ in range(30):
            y = spot("ещё 5", "quick")[1]
            if 80 < y < 1000: break
            M("wheel", 2 if y < 80 else -2, "wait", 320)
        tap("ещё 5", rest=900)
    ok("видны все 25", have(), 25); I("set", "notif.dnd", "false")
def t_43():
    "43. «Фокус»: первое уведомление после перезапуска тоже ждёт"
    st = os.path.dirname(CONF) + "/state"; f = st + "/focus.json"; I("set", "island.on", "false"); time.sleep(.4)
    json.dump({"phase": "work", "round": 0, "running": True, "until": int(time.time() * 1000) + 600000, "left": 600, "today": 0, "day": ""}, open(f, "w")); old = pid(); os.kill(int(old), 15); wait(lambda: not pid())
    subprocess.Popen(["tools/start.sh"], stdout=open(RUN + "/restart.log", "w"), stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True); wait(lambda: pid() and I("language"), 8); time.sleep(1.5)
    note("Помеха", "Первое", "раз"); time.sleep(.6); ok("первое молчит", "Первое" not in texts("notifs")); note("Помеха", "Второе", "два"); time.sleep(.5); ok("второе тоже", "Второе" not in texts("notifs")); show("quick"); ok("оба в списке", "Помеха" in texts("quick")); I("close")
    os.kill(int(pid()), 15); wait(lambda: not pid()); os.remove(f)      # иначе заход глушил бы уведомления и в следующих проверках
def t_5():
    "5. «Снимок» и «Пипетка» снимают экран без панели"
    I("set", "quick.tiles", json.dumps([["shot", 2], ["picker", 2], ["wall", 2]])); I("close"); go(8); time.sleep(.8); clean = grab("clean"); box = "300x500+30+200"
    show("quick"); full = grab("full"); ok("панель там есть", differ(clean, full, box) > .05); tap("Снимок", rest=100); wait(lambda: "tacto-shot" in layers(), 4); time.sleep(.3); d = differ(clean, SYS + "/tacto-shot-box.ppm", box); ok(f"в снимке панели нет {d:.3f}", d < .03); M("key", "esc", "wait", 400)
    if subprocess.run(["which", "hyprpicker"], capture_output=True).returncode: return
    show("quick"); tap("Пипетка", rest=50); up = wait(lambda: any("picker" in l for l in layers()), 4); ok("пипетка открылась", bool(up)); time.sleep(.3); d = differ(clean, grab("picker"), box); ok(f"под пипеткой панели нет {d:.3f}", d < .03); M("key", "esc", "wait", 400)
def t_6():
    "6. Запись области на пустом столе начинается"
    I("set", "rec.area", '"region"'); I("set", "quick.tiles", json.dumps([["record", 2]])); go(9); show("quick"); tap("Запись экрана", rest=900); tap("Начать запись", rest=100); up = wait(lambda: "selection" in layers(), 3); ok("рамка появилась", bool(up))
    if up: ox, oy, *_ = corner(); M("drag", ox + 300, oy + 300, ox + 700, oy + 600, 300, "wait", 500); ok("рамка принята", bool(wait(lambda: "selection" not in layers()))); I("get", "rec.area")
    I("reset", "rec.area")
def t_12():
    "12. Без мини-плеера ползунки обычные"
    I("set", "quick.media", "false"); show("quick"); s = [x for x in seen("quick", "Slider") if x["y"] > 0]; ok("два ползунка", len(s), 2); ok(f"не круги {[(round(x['w']), round(x['h'])) for x in s]}", all(max(x["w"], x["h"]) > 2 * min(x["w"], x["h"]) for x in s))
    x = s[0]; k = .5; flat = x["w"] > x["h"]; tap((x["x"] + x["w"] * k, x["y"] + x["h"] / 2) if flat else (x["x"] + x["w"] / 2, x["y"] + x["h"] * k)); v = float(subprocess.run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"], capture_output=True, text=True).stdout.split()[1]); near("щелчок посередине: половина громкости", round(v * 100), 50, 6)
    I("set", "quick.media", "true"); show("quick"); s = seen("quick", "Slider"); ok("с плеером прежние", [(round(x["w"]), round(x["h"])) for x in s], [(62, 158)] * 2); I("reset", "quick.media")
def t_13():
    "13. На невысоком экране быстрые настройки листаются"
    m = J("monitors")[0]; ev(f"hl.monitor({{ output = 'tacto-test', mode = '1920x1080@60', position = '0x0', scale = 1.5 }})"); time.sleep(1.2); I("set", "quick.tiles", json.dumps([["net", 2], ["sound", 2], ["dnd", 1], ["mode", 1], ["perf", 1], ["awake", 1], ["record", 2], ["shot", 1], ["wall", 1]])); note("Пачка", "Одно", "уведомление"); time.sleep(.2)
    try:
        show("quick"); tap("Запись экрана", rest=1200); h = corner()[3]; ox, oy, *_ = corner(); ok("меню открыто", "Начать запись" in texts("quick"))
        for _ in range(8): M("move", ox + 200, oy + 330, "wheel", -3, "wait", 120)
        time.sleep(.7); s = [x for x in seen("quick", "Slider")]; low = max(x["y"] + x["h"] for x in s); ok(f"ползунки видны (низ {low:.0f} из {h:.0f})", low < h - 60); t = {t["t"]: t["y"] for t in seen("quick")}; ok("уведомления видны", "Одно" in t and t["Одно"] < h - 20)
        for _ in range(8): M("move", ox + 200, oy + 330, "wheel", 3, "wait", 120)
        time.sleep(.7); ok("и обратно к плиткам", min(t["y"] for t in seen("quick")) > 0)
    finally: ev(f"hl.monitor({{ output = 'tacto-test', mode = '1920x1080@60', position = '0x0', scale = {m['scale']} }})"); time.sleep(1); I("close")
def t_37():
    "37. «Пластилин»: у плеера мягкая тень целиком"
    I("set", "look.style", '"clay"'); time.sleep(1.2); show("quick"); c = next(iter(seen("quick", "MediaCard")), None); f = grab("clay"); x, y, w, h = c["x"], c["y"], c["w"], c["h"]
    px = lambda X, Y: [int(v) for v in subprocess.run(["magick", f, "-crop", f"1x1+{round(X)}+{round(Y)}", "+repage", "-depth", "8", "rgb:-"], capture_output=True).stdout]
    a, b = px(x + w / 2, y + h + 4), px(x + w / 2, y + h + 1); far = px(x + w / 2, y - 7); d = sum(abs(p - q) for p, q in zip(a, far)); ok(f"под карточкой тень {a} против {far}", d >= 6); I("set", "look.style", '"nothing"'); time.sleep(.6)
def t_41():
    "41. Правый щелчок по «Снимку» ведёт к снимкам"
    I("set", "quick.tiles", json.dumps([["shot", 2], ["wall", 2]])); show("quick"); tap("Снимок", button="rclick", rest=1200); ok("страница про снимки", "Снимки, запись и буфер" in [t["t"] for t in seen() if t["w"] > 0 and t["x"] > 250]); close()
def vol(): return subprocess.run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"], capture_output=True, text=True).stdout.strip()
def t_21():
    "21. Виртуальный микрофон слушается"
    I("set", "quick.tiles", json.dumps([["mic", 2], ["wall", 2]])); show("quick"); ok("сначала слышно", "MUTED" not in vol() and "Слышно" in texts("quick")); tap("Микрофон"); ok(f"заглушен ({vol()})", "MUTED" in vol()); ok("и подписано", "Выключен" in texts("quick")); tap("Микрофон"); ok("снова слышно", "MUTED" not in vol()); I("close"); I("set", "island.on", "true")
    p = subprocess.Popen(["pw-record", "-P", '{ application.name = "Проба", application.process.binary = "proba" }', "/dev/null"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); time.sleep(1.5); subprocess.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "1"]); time.sleep(.3); ox, oy, w, h = corner()
    M("move", ox + w / 2, oy + 24, "wait", 200, "click", ox + w / 2, oy + 24, "wait", 1200); l = texts("island"); ok(f"заголовок говорит правду {l[:4]}", "Микрофон включён" not in l and "Микрофон выключен" in l); s = seen("island", "Slider"); ok("ползунок не на нуле", bool(s) and s[0]["value"] > 50); subprocess.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "0"]); M("key", "esc")
def t_22():
    "22. Светлое «Стекло»: за окнами размыто"
    I("set", "look.style", '"glass"'); I("set", "look.mode", '"light"'); I("set", "island.on", "true"); time.sleep(2); go(8)
    def sharp(f): r = subprocess.run(["magick", f, "-crop", "760x700+1120+300", "+repage", "-colorspace", "gray", "(", "+clone", "-blur", "0x3", ")", "-metric", "RMSE", "-compare", "-format", "%[distortion]", "info:"], capture_output=True, text=True); return float(r.stdout or 1)
    I("close"); time.sleep(.6); base = sharp(grab("base"))
    for n in ("quick", "launcher"): show(n); s = sharp(grab(n)); ok(f"{n}: резкость {s:.4f} против {base:.4f}", s < base * .35)
    I("close"); I("set", "look.mode", '"dark"'); I("set", "look.style", '"nothing"'); time.sleep(.5)
if __name__ == "__main__": one(); run(t_3, t_28, t_29, t_38, t_42, t_5, t_6, t_12, t_13, t_37, t_41, t_21, t_22, t_43)
