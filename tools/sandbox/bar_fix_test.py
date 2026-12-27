#!/usr/bin/env python3
"""Панель, островок, док, лаунчер: то, что чинили в 0.12.3. tools/box run python3 tools/sandbox/bar_fix_test.py [номера]"""
from kit import *
import glob, socket, threading
def spy(): return json.loads(I("barspy", "tacto-test") or "{}").get("at", {})
def away(t=1.6): ox, oy, w, h = corner(); M("move", ox + w * .4, oy + h * .45); time.sleep(t)
def bar(name, **kw): I("barset", name); [I("set", "bar." + k, json.dumps(v)) for k, v in kw.items()]; time.sleep(1); away()
def drift(what, axis):
    """На сколько уедет модуль, если подвести к нему мышь"""
    def edge(): r = seen("bar", what.capitalize())[0]; a = "xy"[axis]; return r[a] + (r["wh"[axis]] if what == "status" else 0)      # край, у которого ручка громкости или часы
    away(); a = spy()[what]; e = edge(); ox, oy, *_ = corner(); M("move", ox + a[0], oy + a[1]); time.sleep(1.1); return round(edge() - e)
def tray(n):
    for i in range(n): procs.append(subprocess.Popen([sys.executable, "tools/sandbox/tray.py", f"Доп{i}", "kitty"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    time.sleep(2)
def body():
    """Места модулей панели и островка на экране, вдоль верхнего края"""
    parts = {k: next(iter(seen("bar", k)), None) for k in ("Desks", "Status", "Clock", "Logo", "Power", "Tray", "Spotify", "Discord", "Title")}; l = [t for t in seen("island") if t["y"] < 60 and t["o"] > .5]
    return {k: (v["x"], v["x"] + v["w"]) for k, v in parts.items() if v and v["o"] > .3}, (min(t["x"] for t in l) - 14, max(t["x"] + t["w"] for t in l) + 14) if l else None
def clear_of(what):
    p, i = body(); assert i, "островка нет"; over = [k for k, (a, b) in p.items() if min(b, i[1]) - max(a, i[0]) > 2]; ok(f"{what}: островок никого не закрыл {[(k, [round(v) for v in p[k]]) for k in over]}", over, [])
def t_15():
    "15. Модуль под мышью не убегает, когда панель раскрывается"
    bar("Нить справа"); ok(f"громкость на месте ({drift('status', 1)})", abs(drift("status", 1)) <= 3); ok("часы на месте", abs(drift("clock", 1)) <= 3); ok("столы на месте", abs(drift("desks", 1)) <= 3)
    bar("Плавающая"); [ok(f"плавающая: {k} на месте", abs(drift(k, 0)) <= 3) for k in ("status", "desks")]
def t_34():
    "15б. Много значков в трее: столы не уезжают"
    bar("Тихая"); tray(17); d = drift("desks", 1); ok(f"столы на месте ({d})", abs(d) <= 3)
def t_16():
    "16. Панель сверху: островок не закрывает столы"
    I("set", "island.on", "true"); I("timer", 900); time.sleep(.5)
    for look in ("thread", "board", "parts", "caps", "edge"):
        bar("Нить справа", side="top", look=look); clear_of(look); ox, oy, w, h = corner(); a = spy()["desks"]; M("move", ox + a[0], oy + a[1]); time.sleep(1.1); clear_of(look + ", раскрыта"); ok(f"{look}: столы под мышью стоят", abs(spy()["desks"][0] - a[0]) <= 3)
        s = spy().get("status")
        if s: ok(f"{look}: громкость под мышью стоит ({drift('status', 0)})", abs(drift("status", 0)) <= 3)
    bar("Тихая", side="top", hide="always"); ox, oy, w, h = corner(); M("move", ox + 300, oy + 300, "wait", 50, "move", ox + 300, oy); time.sleep(1.3); clear_of("прячется, выехала"); I("set", "bar.hide", '"never"'); I("timer", 1)
def t_51():
    "51. Без «покоя» от наведения ничего не прыгает"
    for n in ("Тихая", "Лёгкие детали"):       # под часами выезжает дата, сами они стоят
        bar(n, calm=False); a = spy(); ox, oy, *_ = corner(); M("move", ox + a["desks"][0], oy + a["desks"][1]); time.sleep(1.1); b = spy(); l = {k: round(b[k][1] - a[k][1]) for k in a if k in b and abs(b[k][1] - a[k][1]) > (12 if k == 'clock' else 3)}; ok(f"{n}: все на местах {l}", l, {}); I("set", "bar.calm", "true")
def t_45():
    "45. Переход на «Дугу» без ошибок в журнале"
    log = os.path.dirname(CONF) + "/shell.log"; bar("Тихая"); n = open(log, errors="replace").read().count("Cannot assign [undefined]"); I("barset", "Дуга"); time.sleep(1.5); ok("ошибок не прибавилось", open(log, errors="replace").read().count("Cannot assign [undefined]") - n, 0); I("barset", "Тихая"); time.sleep(.5)
def isle(rest=1000): ox, oy, w, h = corner(); M("move", ox + w / 2, oy + 24, "wait", 250, "click", ox + w / 2, oy + 24, "wait", rest)
def t_46():
    "46. Таймер закончился: кнопка в островке запускает его снова"
    I("barset", "Ящики"); I("set", "island.on", "true"); I("timer", 2); time.sleep(3); isle(); l = texts("island"); b = next((t for t in ("Ещё раз", "Пуск") if t in l), None); ok("кнопка есть", bool(b))
    if b: tap(b, "island", rest=900); ok("таймер пошёл", "Пауза" in texts("island") or any(t["t"] == "0:01" or t["t"] == "0:02" for t in seen("island")))
    I("timer", 1); time.sleep(1.4)
def t_52():
    "52. Разговор Discord: «не слышат» только у заглушённого"
    I("set", "island.on", "true"); p = subprocess.Popen(["pw-record", "-P", '{ application.name = "WEBRTC VoiceEngine", application.process.binary = "Discord", node.name = "Discord", media.name = "RecordStream" }', "/dev/null"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); time.sleep(2)
    isle(1200); l = texts("island"); say = lambda: any("тебя не слышат" in t for t in texts("island")); ok(f"карточка открыта {l[:3]}", "Тебя слышно" in l); ok("не пугает", not say()); tap("Заглушить", "island", rest=1000); ok("заглушил: предупреждает", say()); tap("Включить микрофон", "island", rest=900); ok("включил: снова молчит", not say())
def t_53():
    "53. Низкий островок: уведомление помещается"
    I("barset", "Ящики"); I("set", "island.on", "true"); I("set", "island.size", "30"); I("timer", 900); time.sleep(.6); p = subprocess.Popen(["notify-send", "-u", "critical", "-a", "Проба", "Важное сообщение", "текст"]); procs.append(p); time.sleep(1.2)
    ox, oy, w, h = corner()
    for _ in range(4):       # щелчок по кружку справа меняет местами капсулу и кружок
        l = seen("island"); t = next((t for t in l if t["t"] == "Важное сообщение"), None)
        if t and I("isle").split()[0] == "small": break
        r = max([t["x"] + t["w"] for t in l if t["o"] > .5] or [w / 2]); M("move", ox + r + 34, oy + 25, "wait", 150, "click", ox + r + 34, oy + 25, "wait", 900); M("move", ox + 300, oy + 600, "wait", 700)
    l = [t for t in seen("island") if t["t"] in ("Важное сообщение", "текст")]; ok(f"уведомление в капсуле ({I('isle')[:40]})", bool(l)); hgt = max(t["y"] + t["h"] for t in l) - min(t["y"] for t in l) if l else 99; ok(f"строки в 30 точек ({hgt:.0f})", hgt <= 30); I("reset", "island.size"); I("timer", 1)
def apps(n): l = sorted(os.path.basename(f)[:-8] for f in glob.glob("/usr/share/applications/*.desktop") if "NoDisplay=true" not in open(f, errors="replace").read() and "\nIcon=" in open(f, errors="replace").read()); return l[:n]
def t_55():
    "55. Большой док помещается на экран"
    l = apps(25); I("set", "dock.size", "72"); I("set", "dock.hide", '"never"'); I("set", "dock.pins", json.dumps(l)); time.sleep(1.5); away(.8); w = corner()[2]
    def ends(): t = seen("dock", "Tab"); return (round(min(x["x"] for x in t)), round(max(x["x"] + x["w"] for x in t)), len(t)) if t else (0, 0, 0)
    a, b, n = ends(); ok(f"{n} значков от {a} до {b}", n >= len(l) and a >= 0 and b <= w); ox, oy, _, h = corner(); M("move", ox + 60, oy + h - 40, "wait", 700); a, b, n = ends(); ok(f"под курсором от {a} до {b}", a >= 0 and b <= w); I("set", "dock.pins", "[]"); time.sleep(1); t = seen("dock", "Tab"); ok("мало значков: размер прежний", not t or round(t[0]["w"]) == 72); I("reset", "dock.size"); I("reset", "dock.hide"); I("reset", "dock.pins"); away(.3)
def t_11():
    "11. Закреплённая строка лаунчера возвращается на место"
    l = apps(60); n = [x for x in ("kitty", "Alacritty", "alacritty") if x in l] + l[:3]; got = None
    for mk in (lambda x: "app:" + x, lambda x: x): I("set", "launcher.pins", json.dumps([mk(x) for x in dict.fromkeys(n)][:3])); show("launcher"); names = texts("launcher"); got = got or ("Закреплённые" in names and mk)
    ok("закреплённые видны", bool(got))
    if not got: return
    I("set", "launcher.pins", json.dumps([got(x) for x in dict.fromkeys(n)][:3])); show("launcher"); l = seen("launcher"); i = next(k for k, t in enumerate(l) if t["t"] == "Закреплённые"); y0 = l[i]["y"]; r = min((t for t in l if t["y"] > y0 + 10), key=lambda t: t["y"]); ox, oy, *_ = corner(); x, y = r["x"] + 40, r["y"] + r["h"] / 2
    M("drag", ox + x, oy + y, ox + x, oy + y - 120, 400, "wait", 900); z = next((t for t in seen("launcher") if t["t"] == r["t"]), None); near(f"«{r['t']}» вернулась", round(z["y"] - r["y"]) if z else 999, 0); I("close"); I("reset", "launcher.pins")
def t_39():
    "39. Калькулятор не копирует Infinity"
    f = RUN + "/calc.qml"; open(f, "w").write('import QtQml\nimport "file://' + ROOT + '/core/calc.js" as C\nQtObject { Component.onCompleted: { console.info("R " + ["10^300", "10^298", "0.1+0.2", "2+2", "10/4", "10^20+1"].map(q => C.solve(q)?.value).join(" ")); Qt.quit(); } }')
    o = subprocess.run(["qml6", f], capture_output=True, text=True, env=dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_FORCE_STDERR_LOGGING="1", QT_LOGGING_RULES="qml.info=true"), timeout=20); r = (o.stderr.split("R ", 1) + [""])[1].split("\n")[0].split(); ok("ответы", r, ["1e+300", "1e+298", "0.3", "4", "2.5", "100000000000000000000"])
def t_47():
    "47. «Пластилин»: закрытая панель не собирается заново"
    I("set", "look.style", '"clay"'); I("set", "motion.feel", '"rubber"'); time.sleep(1); got = []; s = socket.socket(socket.AF_UNIX); s.connect(f"{SYS}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}/.socket2.sock"); s.settimeout(.2); on = True
    def listen():
        while on:
            try: got.extend(l for l in s.recv(65536).decode(errors="replace").split("\n") if l.startswith("openlayer>>"))
            except TimeoutError: pass
    th = threading.Thread(target=listen); th.start()
    for n in ("launcher", "emoji", "quick", "clip"):
        for _ in range(2):
            got.clear(); I("open", n); time.sleep(.9); I("close"); time.sleep(1.3); c = sum(l == "openlayer>>tacto-" + n for l in got)
            if c != 1: break
        ok(f"{n}: открылась один раз", c, 1)
    on = False; th.join(); s.close(); I("set", "look.style", '"nothing"'); I("reset", "motion.feel"); time.sleep(.5)
if __name__ == "__main__": one(); run(t_15, t_34, t_16, t_51, t_45, t_52, t_46, t_53, t_55, t_11, t_39, t_47)
