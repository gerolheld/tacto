#!/usr/bin/env python3
"""Листание столов: клавиши, колесо и панель должны вести себя одинаково. Запуск: tools/box keys, потом tools/box run python3 tools/sandbox/desks_test.py"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
H = lambda *a: subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
M = lambda *a: subprocess.run([sys.executable, "tools/sandbox/mouse.py", *map(str, a)], check=True)
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *map(str, a)], capture_output=True, text=True).stdout.strip()
at = lambda: next(m for m in json.loads(H("monitors", "-j")) if m["name"] == "tacto-test")["activeWorkspace"]["name"]
go = lambda n: (H("eval", f"if tostring(hl.get_active_workspace().id) ~= '{n}' then hl.dispatch(hl.dsp.focus({{ workspace = {n} }})) end"), time.sleep(.15))
bad = 0
def ok(what, got, want):
    global bad; good = got == want; bad += not good; print(("✓" if good else "✗"), what, "" if good else f"получилось {got}, ждали {want}")
n = int(I("get", "bar.wsCount")); KEY, WHEEL = 0.14, 130
spot = json.loads(I("barspy", "tacto-test") or "{}"); pan = spot.get("at", {}).get("desks")
start = 3; steps = [1, 1, 1, -1, 1, 1, 1, 1, 1, 1, -1, -1, -1, 1, -1, -1, -1, -1, -1, 1]       # 20 шагов, по дороге упирается в край
want = start
for d in steps: want = min(n, max(1, want + d))
M("move", 1200, 620)
go(start); M(*[x for d in steps for x in ("key", "super+ctrl+right" if d > 0 else "super+ctrl+left", "wait", 60)]); time.sleep(.2); ok("клавиши, 20 шагов", at(), str(want))
def spin(l): return [x for d in l for x in ("wheel", -1 if d > 0 else 1, WHEEL)]
go(start); M("kdown", "super", *spin(steps), "kup", "super"); time.sleep(.2); ok("Super и колесо, 20 шагов", at(), str(want))
go(start); M("kdown", "super", "kdown", "ctrl", *spin(steps), "kup", "ctrl", "kup", "super"); time.sleep(.2); ok("Super, Ctrl и колесо, 20 шагов", at(), str(want))
if pan: go(start); M("move", *pan, "wait", 300, "move", pan[0] + 1, pan[1] + 1, "wait", 300, *spin(steps)); time.sleep(.3); ok("колесо на панели, 20 шагов", at(), str(want))
M("move", 1200, 620)
go(start); M("kdown", "super", "wheel", -6, 20, "kup", "super"); time.sleep(.2); ok("рывок колеса на 6 щелчков за 0,1 с: не больше двух столов", int(at()) - start in (1, 2), True)
go(n); M("key", "super+ctrl+right"); time.sleep(.3); ok("край: стоит на последнем", at(), str(n))
ok("край: отступы вернулись", H("repl", "local g=hl.get_config('general.gaps_out') return g.top==g.bottom and g.left==g.right").strip(), "true")
go(5); go(2); M("key", "super+2"); time.sleep(.2); ok("повторный номер вернул на прежний", at(), "5")
I("set", "desks.back", "false"); time.sleep(.3); M("key", "super+5"); time.sleep(.2); ok("возврат выключен", at(), "5"); I("reset", "desks.back")
I("set", "desks.loop", "true"); time.sleep(.3); go(n); M("key", "super+ctrl+right"); time.sleep(.2); ok("по кругу вперёд", at(), "1"); M("key", "super+ctrl+left"); time.sleep(.2); ok("по кругу назад", at(), str(n)); I("reset", "desks.loop")
I("set", "desks.wheel", "up"); time.sleep(.3); go(4); M("kdown", "super", "wheel", -1, "kup", "super"); time.sleep(.2); ok("колесо наоборот", at(), "3"); I("reset", "desks.wheel")
if "win" in sys.argv:       # окна: пропуск пустых, фокус, курсор, перенос окна
    for w in (2, 2, 6): H("eval", f"hl.exec_cmd(\"kitty --config NONE --title t{w} sh -c 'sleep 3000'\", {{ workspace = '{w} silent' }})"); time.sleep(.7)
    foc = lambda: json.loads(H("activewindow", "-j") or "{}").get("address")
    go(2); H("eval", "hl.dispatch(hl.dsp.focus({ direction = 'left' }))"); time.sleep(.1); a = foc(); M("move", 1500, 500); time.sleep(.1); b = foc(); p = H("cursorpos").strip()
    M("key", "super+ctrl+right", "wait", 100, "key", "super+ctrl+left"); time.sleep(.6); ok("фокус остался на том же окне", foc(), b); ok("курсор не прыгнул", H("cursorpos").strip(), p)
    I("set", "desks.skip", "true"); time.sleep(.3); go(2); M("key", "super+ctrl+right"); time.sleep(.2); ok("пустые пропущены", at(), "6"); M("key", "super+ctrl+right"); time.sleep(.2); ok("дальше только край", at(), "6"); I("reset", "desks.skip"); time.sleep(.3)
    M("key", "super+ctrl+shift+left"); time.sleep(.3); ok("окно унесли на стол 5", json.loads(H("activewindow", "-j")).get("workspace", {}).get("name"), "5")
    H("eval", "hl.dispatch(hl.dsp.window.move({ workspace = 'name:gaming' }))"); time.sleep(.3); go(n); M("key", "super+ctrl+right"); time.sleep(.2); ok("после последнего номера идёт gaming, как на панели", at(), "gaming"); M("key", "super+ctrl+left"); time.sleep(.2); ok("и обратно", at(), str(n))
    for c in json.loads(H("clients", "-j")):
        if c["title"] in ("t2", "t6"): os.kill(c["pid"], 15)
raise SystemExit(bad > 0)
