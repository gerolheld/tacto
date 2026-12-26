#!/usr/bin/env python3
"""Эмодзи и язык ввода: вставка не сбивает раскладку. Запуск: tools/box keys, потом tools/box run python3 tools/sandbox/emoji_test.py"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
H = lambda *a: subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
M = lambda *a: subprocess.run([sys.executable, "tools/sandbox/mouse.py", *map(str, a)], check=True)
pid = next(p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + os.environ["TACTO_CONFIG_DIR"]).encode() in open(f"/proc/{p}/environ", "rb").read())
I = lambda *a: subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *map(str, a)], capture_output=True, text=True).stdout.strip()
kb = lambda: next(k["active_layout_index"] for k in json.loads(H("devices", "-j"))["keyboards"] if not k["name"].startswith("hl-virtual"))
bad = 0
def ok(what, got, want=True):
    global bad; good = got == want; bad += not good; print(("✓" if good else "✗"), what, "" if good else f"получилось {got}, ждали {want}", flush=True)
out = os.path.join(os.environ["TACTO_CONFIG_DIR"], "emoji-probe"); open(out, "w").close()
H("eval", "hl.dispatch(hl.dsp.focus({ workspace = 4 }))")
p = subprocess.Popen(["kitty", "--config", "NONE", "-o", "confirm_os_window_close=0", "sh", "-c", f"cat > {out}"], stderr=subprocess.DEVNULL); time.sleep(1.2)
for idx, code in ((0, "us"), (1, "ru")):
    H("switchxkblayout", "all", str(idx)); time.sleep(.4); ok(f"оболочка видит {code}", I("language").split()[0], code)
    M("key", "super+period", "wait", 700, "key", "right", "wait", 100, "key", "enter", "wait", 900)
    ok(f"раскладка после вставки та же, {code}", (kb(), I("language").split()[0]), (idx, code)); ok("панель закрылась, окно в фокусе", json.loads(H("activewindow", "-j") or "{}").get("class"), "kitty")
    M("key", "enter", "wait", 200)
got = open(out).read().split("\n"); ok("эмодзи дошли до окна при обеих раскладках", len([x for x in got if x and not x.isascii()]), 2); print("  ", got)
subprocess.run(["timeout", "3", "wtype", "-s", "200", "😀"]); time.sleep(.4); ok("чужая виртуальная клавиатура язык не меняет", I("language").split()[0], "ru")
ok("поиск прощает раскладку", (I("emoji", "кот"), I("emoji", "кот") != ""), (I("emoji", "rjn"), True)); ok("поиск по-английски", I("emoji", "cat") != "")
H("switchxkblayout", "all", "0"); p.terminate(); raise SystemExit(bad > 0)
