#!/usr/bin/env python3
"""Свои виджеты: окно сборки, мышь, отмена, сохранение, порченый файл, сон и нагрузка. tools/box run python3 tools/sandbox/craft_test.py [номера]"""
from kit import *
P = lambda k, v: I("set", k, json.dumps(v))
C = lambda: IJ("crafted")
def open_(wid=""): I("craft", wid); wait(C, 4); time.sleep(1.1)
def shut(): I("close"); wait(lambda: not C(), 4); time.sleep(.3)
def lay(i): return next(l for l in C()["l"] if l["id"] == i)
def key(*k): M(*[x for q in k for x in ("key", q, "wait", 90)]); time.sleep(.35)
def pick(name): tap(name, "craft", rest=450)
def own(): return [w for w in IJ("get", "widgets.layout") if w["type"] == "own"]
def put(d, w=2, h=2, x=1, y=1, **o): P("widgets.layout", [{"id": "w1", "type": "own", "x": x, "y": y, "w": w, "h": h, "o": {"d": d, **o}}]); time.sleep(.8)
def drag(a, b, steps=8): M("move", *a, "wait", 120, "down", *[x for i in range(1, steps + 1) for x in ("move", a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps, "wait", 16)], "wait", 60, "up", "wait", 300)
def cpu(s): p = pid(); f = lambda: sum(map(int, open(f"/proc/{p}/stat").read().rsplit(") ", 1)[1].split()[11:13])); a = f(); time.sleep(s); return round((f() - a) / s, 1)

def t_1():
    "1. Открыть, выбрать, подвинуть, растянуть, отменить"
    P("widgets.layout", []); open_(); ok("новый открылся с заготовкой", [l["k"] for l in C()["l"]], ["ring", "cover"]); grab("craft-new")
    pick("Обложка"); ok("блок выбран слева", C()["sel"], "a2"); b = C()["box"]; c = (b["x"], b["y"]); near("рамка посередине", round(lay("a2")["x"], 2), .5, .001); grab("craft-sel")
    drag(c, (c[0] + 120, c[1] + 70)); a = lay("a2"); near("едет за мышью", round((a["x"] - .5) * b["W"]), 120, 4); near("и вниз", round((a["y"] - .5) * b["H"]), 70, 4); ok("один шаг истории", C()["past"], 1)
    b = C()["box"]; drag((b["x"], b["y"]), (b["x"] - 117, b["y"] - 67)); ok("прилип к середине", (lay("a2")["x"], lay("a2")["y"]), (.5, .5))
    b = C()["box"]; drag((b["x"] + b["w"] / 2 + 3, b["y"] + b["h"] / 2 + 3), (b["x"] + b["w"] / 2 + 43, b["y"] + b["h"] / 2 + 43)); n = C()["box"]; near("угол растянул", round(n["w"] - b["w"]), 40, 5); near("стороны ровные", round(n["w"] - n["h"]), 0, 1); near("другой угол стоял", round((n["x"] - n["w"] / 2) - (b["x"] - b["w"] / 2)), 0, 3)
    key("ctrl+z", "ctrl+z", "ctrl+z"); ok("отменили всё", (lay("a2")["x"], round(lay("a2")["w"], 2), C()["past"]), (.5, .54, 0)); key("ctrl+shift+z"); ok("вернули один", lay("a2")["x"] > .55); key("ctrl+z")
    pick("Обложка") if C()["sel"] != "a2" else None; key("right", "right", "down"); a = lay("a2"); ok("стрелки", (round(a["x"], 2), round(a["y"], 2)), (.52, .51)); key("ctrl+d"); ok("копия", len(C()["l"]), 3); key("delete"); ok("убрали", len(C()["l"]), 2); shut()
def t_2():
    "2. Блоки, источник, ползунки, цвет"
    open_(); pick("Готовые"); pick("Минимум"); ok("заготовка", [l["k"] for l in C()["l"]], ["text", "text"]); pick("Блоки"); pick("Дуга"); d = C(); ok("дуга добавлена и выбрана", (len(d["l"]), d["l"][-1]["k"], d["sel"]), (3, "dial", d["l"][-1]["id"])); i = d["sel"]
    M("move", 960, 40); tap("Процессор", "craft") if False else None; r = [t for t in seen("craft") if t["t"] == "Процессор"]; r = max(r, key=lambda t: t["x"]); tap((r["x"] + 20, r["y"] + 8), "craft"); time.sleep(.5); grab("craft-src"); pick("Память"); ok("источник сменили", lay(i)["src"], "mem"); time.sleep(.6); ok("список закрылся", spot("Как выглядит", "craft")[1] < 300)
    pick("Деления"); ok("рисунок", lay(i)["skin"], 2); n = C()["past"]; r = spot("Размах", "craft"); y = r[1] + 34; x = 1600; drag((x + 30, y), (x + 230, y)); ok("ползунок тянется", lay(i)["sweep"] != 270); ok("и это один шаг", C()["past"], n + 1); M("move", 1700, 700, "wait", 80, "wheel", 5, 60, "wait", 700); pick("Акцент"); ok("цвет", lay(i)["c"], "mark"); grab("craft-dial"); shut()
def t_3():
    "3. «Перемешать», запертый блок, «Мои», нагрузка"
    P("widgets.mine", []); open_(); pick("Звук кольцом"); I("close") if False else None; a = C(); pick("Перемешать"); ok("шесть вариантов", C()["tries"], 6); time.sleep(1); grab("craft-mix"); r = spot("Перемешать", "craft"); M("move", 480, 930, "wait", 100, "click", 480, 930, "wait", 500); ok("щелчок берёт вариант", C()["l"] != a["l"] and [l["k"] for l in C()["l"]] == [l["k"] for l in a["l"]]); ok("места те же", [(l["x"], l["w"]) for l in C()["l"]], [(l["x"], l["w"]) for l in a["l"]])
    key("esc"); ok("Esc закрыл варианты, не окно", C() and C()["tries"], 0); pick("В мои"); m = IJ("get", "widgets.mine"); ok("сохранён", [x["n"] for x in m], ["Мой виджет"]); pick("Мои"); time.sleep(.6); ok("виден в «Моих»", "Мой виджет" in texts("craft")); grab("craft-mine")
    for _ in range(8): pick("Блоки") if _ == 0 else None; f = max((t for t in seen("craft") if t["t"] == "Фигура"), key=lambda t: t["y"]); tap((f["x"] + f["w"] / 2, f["y"] + 8), "craft", rest=350)
    ok("больше восьми не даёт", (len(C()["l"]), "восьми" in C()["said"]), (8, True)); shut(); I("reset", "widgets.mine")
def t_4():
    "4. На стол и обратно, черновик, правка стоящего"
    P("widgets.layout", []); open_(); [pick(x) for x in ("Начать заново",) if x in texts("craft")]; pick("Поставить на стол"); wait(lambda: not C()); w = own(); ok("встал на стол", len(w), 1); ok("рисунок короткий", len(json.dumps(w[0]["o"]["d"])) < 420); was = (w[0]["x"], w[0]["y"], w[0]["w"], w[0]["h"]); time.sleep(.8); grab("own-desk")
    open_("w1"); ok("открылся он же", C()["wid"], "w1"); pick("Обложка"); key("delete"); shut(); ok("закрыли без «Готово»: на столе прежний", len(own()[0]["o"]["d"]["l"]), 2); open_("w1"); ok("есть «Начать заново»", "Начать заново" in texts("craft")); ok("правка ждала", (len(C()["l"]), "незаконченная" in C()["said"]), (1, True)); pick("Готово"); wait(lambda: not C()); w = own()[0]; ok("записалась, место то же", (len(w["o"]["d"]["l"]), w["x"], w["y"], w["w"], w["h"]), (1, *was)); open_("w1"); ok("черновика больше нет", C()["said"], ""); shut()
def t_5():
    "5. Порченый рисунок не ломает ни стол, ни окно"
    for d in (None, 5, {"l": 7}, {"l": [None, 3, {"k": "нет"}, {"k": "wave", "count": "много", "gap": 99, "w": -4, "how": "size", "c": 7, "id": "../x"}, {"k": "text", "src": "нет", "id": "a1"}, {"k": "dial", "id": "a1", "src": "constructor", "by": "toString"}]}, {"l": [{"k": "shape", "id": f"a{i}"} for i in range(40)]}): put(d); ok(f"стоит {str(d)[:30]}", len(own()), 1)
    open_("w1"); ok("не больше восьми", len(C()["l"]), 8); shut(); put({"l": [{"k": "wave", "gap": 99, "w": -4, "how": "size", "c": 7}, {"k": "text", "src": "нет"}]}); open_("w1"); l = C()["l"]; ok("числа в границах", (l[0]["gap"], l[0]["w"], l[0]["c"], len({x["id"] for x in l})), (.85, .03, "ink", 2)); shut()
def t_6():
    "6. Берёт только нужное, под окном спит"
    W = lambda: {k: v for k, v in IJ("crafting").items() if k != "on"}; P("widgets.layout", []); go(4); time.sleep(1); z = W()
    d = lambda *l: {"l": list(l)}; more = lambda: {k: v - z[k] for k, v in W().items() if v != z[k]}
    put(d({"k": "shape"})); ok("фигура не просит ничего", more(), {}); put(d({"k": "text", "src": "time"})); ok("часы: раз в минуту", more(), {"min": 1}); put(d({"k": "text", "src": "times"})); ok("секунды", more(), {"sec": 1})
    put(d({"k": "dial", "src": "cpu"}, {"k": "text", "src": "cpu"}, {"k": "dial", "src": "mem"})); ok("три прибора, один опрос", more(), {"sys": 1}); put(d({"k": "shape", "by": "down"})); ok("сеть", more(), {"net": 1}); put(d({"k": "wave"}, {"k": "ring"})); ok("звук", set(more()), {"cava"}); put(d({"k": "wave", "hide": True})); ok("спрятанный блок спит", more(), {})
    put(d({"k": "wave"}, {"k": "dial"})); spawn("Окно", 4); ev("hl.dispatch(hl.dsp.window.fullscreen({}))"); time.sleep(1.6); ok("под окном во весь экран спит", [v for v in more().values() if v > 0], []); clear(); time.sleep(1.2); ok("проснулся", set(more()), {"cava", "sys"}); P("widgets.layout", []); time.sleep(.6); ok("убрали: всё выключено", more(), {})
def t_7():
    "7. Нагрузка"
    WAV = os.environ.get("BEAT"); go(4); P("widgets.life", "full"); I("close"); M("move", 1900, 1000); ring = {"l": [{"id": "a1", "k": "ring", "w": .96, "h": .96, "count": 72, "hole": .62, "c2": "mark"}, {"id": "a2", "k": "shape", "w": .5, "h": .5, "by": "bass"}]}; clock = {"l": [{"id": "a1", "k": "dial", "src": "min"}, {"id": "a2", "k": "text", "src": "time"}]}
    two = lambda t, o: [{"id": f"w{i}", "type": t, "x": 1, "y": 1 + 2.5 * i, "w": 4 if t == "spectrum" else 2, "h": 1 if t == "spectrum" else 2, "o": o} for i in (0, 1)]
    P("wall.kind", "color"); r = {}
    for n, l in (("пустой стол", []), ("два своих с часами", two("own", {"d": clock}))): P("widgets.layout", l); time.sleep(3); r[n] = cpu(6)
    if WAV:
        s = subprocess.Popen(["pw-play", WAV], stderr=subprocess.DEVNULL); procs.append(s)
        for n, l in (("музыка, два «Спектра»", two("spectrum", {})), ("музыка, два своих кольца", two("own", {"d": ring}))): P("widgets.layout", l); time.sleep(3); r[n] = cpu(6)
        ok("музыка шла", (s.poll(), IJ("crafting")["on"]), (None, True))
    print("% ядра:", r); ok("в простое как пустой стол", r["два своих с часами"] - r["пустой стол"] < .6); I("reset", "wall.kind"); I("reset", "widgets.life"); P("widgets.layout", [])
if __name__ == "__main__": one(); I("set", "island.on", "false"); run(*[v for k, v in sorted(globals().items()) if k.startswith("t_")])
