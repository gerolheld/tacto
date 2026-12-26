#!/usr/bin/env python3
"""Лента окон и угол экрана. Запуск: tools/box keys, потом tools/box run python3 tools/sandbox/tape_test.py"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
H = lambda *a: subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
M = lambda *a: subprocess.run([sys.executable, "tools/sandbox/mouse.py", *map(str, a)], check=True)
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *map(str, a)], capture_output=True, text=True).stdout.strip()
S = lambda: json.loads(I("surveyed")); foc = lambda: json.loads(H("activewindow", "-j") or "{}").get("title", "")
mon = next(m for m in json.loads(H("monitors", "-j")) if m["name"] == "tacto-test")
mine = lambda: {w["title"]: (w["at"][0] - mon["x"], w["size"][0]) for w in json.loads(H("clients", "-j")) if w["title"].startswith("лента ")}
order = lambda: "".join(t[-1] for t, _ in sorted(mine().items(), key=lambda x: x[1][0]))
lay = lambda: json.loads(H("activeworkspace", "-j"))["tiledLayout"]
bad = 0
def ok(what, got, want=True):
    global bad; good = got == want; bad += not good; print(("✓" if good else "✗"), what, "" if good else f"получилось {got}, ждали {want}", flush=True)
def key(k, n=1): M(*["key", k, "wait", 150] * n); time.sleep(.25)
H("eval", "if hl.get_active_workspace().name ~= '6' then hl.dispatch(hl.dsp.focus({ workspace = 6 })) end"); I("reset", "win.layout"); I("set", "over.corner", "off"); M("move", 1200, 700); time.sleep(.3)
if S()["open"]: M("key", "esc", "wait", 60, "key", "esc", "wait", 700)
ps = []
for t in "АБВГД":
    ps.append(subprocess.Popen(["alacritty", "--config-file", "/dev/null", "-T", "лента " + t, "-e", "sleep", "900"], stderr=subprocess.DEVNULL)); time.sleep(.45)
try:
    ok("пять окон открылись", len(mine()), 5)
    key("super+y"); ok("Super+Y включает ленту", lay(), "scrolling"); ok("окна по половине экрана", all(850 < w < 960 for _, w in mine().values())); ok("в один ряд", len({x for x, _ in mine().values()}), 5)
    o = order(); key("super+alt+left", 1)
    H("eval", "for _, w in ipairs(hl.get_active_workspace():get_windows()) do if w.title == 'лента " + o[0] + "' then hl.dispatch(hl.dsp.focus({ window = w })) end end"); time.sleep(.3); o = order(); ok("начинаем с первого", foc()[-1], o[0])
    def spin(n): M("kdown", "super", "kdown", "alt", *(["wheel", -1 if n > 0 else 1, "wait", 160] * abs(n)), "kup", "alt", "kup", "super"); time.sleep(.3)
    spin(2); ok("Super, Alt и колесо вниз: на два вправо", foc()[-1], o[2]); x, w = mine()[foc()]; ok("окно видно целиком", x > 0 and x + w <= 1920)
    spin(5); ok("дальше конца не уходит", foc()[-1], o[4]); spin(-9); ok("и дальше начала тоже", foc()[-1], o[0])
    key("super+right"); ok("Super и стрелка", foc()[-1], o[1]); key("super+alt+right"); ok("переставить вправо", order(), o[0] + o[2] + o[1] + o[3:])
    w = mine()[foc()][1]; key("super+alt+up"); ok("окно шире", mine()[foc()][1] > w + 100); key("super+alt+down"); ok("и обратно", abs(mine()[foc()][1] - w) < 6)
    I("set", "tape.loop", "true"); time.sleep(.3); spin(-3); ok("по кругу", foc()[-1], order()[3 if False else (order().index(o[1]) - 3) % 5]); I("reset", "tape.loop")
    I("set", "tape.width", '"0.333"'); time.sleep(.5); ok("ширина в настройках меняет все окна", all(560 < w < 660 for _, w in mine().values())); I("reset", "tape.width"); time.sleep(.4)
    I("overview"); time.sleep(1); s = S(); ok("обзор показывает все пять", len(s["spots"]), 5); I("overview"); time.sleep(1.2)
    subprocess.run(["grim", "-o", "tacto-test", os.environ["XDG_RUNTIME_DIR"] + "/tacto-tape.png"]); M("key", "esc", "wait", 60, "key", "esc"); time.sleep(.8); ok("обзор закрыт", S()["open"], False)
    key("super+y"); ok("Super+Y выключает", lay(), "dwindle"); xs = mine(); ok("все окна снова на экране", all(0 <= x and x + w <= 1925 for x, w in xs.values()))
    for c, p in (("tl", (0, 0)), ("tr", (1919, 0)), ("bl", (0, 1079)), ("br", (1919, 1079))):
        I("set", "over.corner", f'"{c}"'); time.sleep(.5); M("move", 900, 500, "wait", 60, "glide", *p, 120, "wait", 500); ok(f"угол {c}: открылся", S()["open"])
        time.sleep(.6); ok("и сам не закрылся", S()["open"]); M("glide", 900, 500, 120, "wait", 80, "glide", *p, 120, "wait", 900); ok("второй раз: закрылся", S()["open"], False)
        time.sleep(.6); ok("и не открылся снова", S()["open"], False); M("move", 900, 500, "wait", 100)
    I("set", "over.corner", '"tl"'); time.sleep(.4); M("glide", 0, 0, 120, "wait", 700, "key", "esc", "wait", 900); ok("Esc, мышь осталась в углу: закрыт", S()["open"], False); time.sleep(.8); ok("и не открылся сам", S()["open"], False)
    M("move", 900, 500, "wait", 60, "glide", 0, 0, 60, "glide", 60, 60, 30, "wait", 500); ok("мимолётом угол не срабатывает", S()["open"], False)
finally:
    for p in ps: p.kill()
    I("reset", "win.layout"); I("reset", "tape.back"); I("reset", "over.corner"); I("reset", "tape.loop"); I("reset", "tape.width")
print("ошибок", bad); raise SystemExit(bad > 0)
