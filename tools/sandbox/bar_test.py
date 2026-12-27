#!/usr/bin/env python3
"""Проверка перестановки панели мышью: tools/box run python3 tools/sandbox/bar_test.py PID [облик,облик] [сторона,сторона]
Берёт модуль, несёт в разные места и сверяет, что он встал туда, куда его отпустили. Ещё выносит модуль за край. Только в песочнице."""
import json, os, subprocess, sys, time
pid = sys.argv[1]; here = os.path.dirname(os.path.abspath(__file__))
looks = sys.argv[2].split(",") if len(sys.argv) > 2 else ["drawers", "edge", "caps", "parts", "board", "thread"]
sides = sys.argv[3].split(",") if len(sys.argv) > 3 else ["left", "top", "right", "bottom"]
W, H = 1920, 1080
def ipc(*a): return subprocess.run(["qs", "ipc", "--pid", pid, "call", "tacto", *a], capture_output=True, text=True).stdout.strip()
def mouse(*a): subprocess.run(["python3", here + "/mouse.py", *map(str, a)], check=True)
def spy(): return json.loads(ipc("barspy", "tacto-test"))
bad = n = 0
def fail(t):
    global bad; bad += 1; print("  ✗", t)
def dial(side):
    """«Дуга»: каждый модуль несём в середину, на внутреннее и внешнее кольцо, потом наружу, отмена и Escape"""
    global n
    import math
    ipc("reset", "bar.drawers"); ipc("barset", "Дуга"); ipc("set", "bar.hide", "never"); ipc("set", "bar.side", side); time.sleep(.3)
    if not spy()["edit"]: ipc("bar")
    time.sleep(.6); cx = W if side in ("top", "right") else 0; cy = H if side in ("right", "bottom") else 0
    pt = lambda r, a: (abs(cx - math.cos(a) * r), abs(cy - math.sin(a) * r))
    zone = lambda who: dict(map(tuple, spy()["list"])).get(who)
    for who, r, a, want in (("volume", 26, .78, "start"), ("clock", 80, .1, "center"), ("clock", 110, 1.45, "end"), ("desks", 110, .78, "end"), ("desks", 80, .78, "center"), ("clock", 26, .78, "start")):
        n += 1; q = spy()["at"].get(who)
        if not q: fail(f"dial {side}: {who} пропал"); continue
        mouse("drag", *q, *pt(r, a), 150); time.sleep(.3); z = zone(who)
        if z != want: fail(f"dial {side}: {who} на радиус {r}, ждали {want}, стоит в {z}")
    s = spy(); q = s["at"]["net"]; n += 3; mouse("drag", *q, *pt(330, .78), 150); time.sleep(.3)
    if zone("net"): fail(f"dial {side}: вынесенный модуль не убрался")
    mouse("key", "ctrl+z"); time.sleep(.3)
    if not zone("net"): fail(f"dial {side}: Ctrl+Z не вернул модуль")
    s = spy(); mouse("move", *s["at"]["net"], "down", "glide", *pt(26, .78), 120, "key", "esc", "up"); time.sleep(.25)
    if spy()["list"] != s["list"]: fail(f"dial {side}: Escape не отменил перенос")
for look in looks:
    if look == "dial":
        for side in sides: dial(side)
        continue
    for side in sides:
        ipc("reset", "bar.parts"); ipc("reset", "bar.drawers"); ipc("set", "bar.side", side); ipc("set", "bar.look", look); time.sleep(.3)
        if not spy()["edit"]: ipc("bar")
        time.sleep(.45); s = spy(); v = side in ("left", "right") or side == "free" and ipc("get", "bar.freeVert") == "true"; ax = 1 if v else 0; room = H if v else W
        on = [p[0] for p in s["list"]]; miss = [i for i in on if i not in s["at"]]
        if miss: fail(f"{look} {side}: в правке не видно {miss}")
        for who, goal in (("clock", .97), ("clock", .42), ("status", .06), ("desks", .8)):
            s = spy(); at = s["at"]
            if who not in at: fail(f"{look} {side}: {who} пропал"); continue
            n += 1; rest = sorted((q[ax], i) for i, q in at.items() if i != who); a = goal * room
            if side == "free": lo, hi = rest[0][0] - 30, rest[-1][0] + 30; a = lo + goal * (hi - lo)
            to = [at[who][0], a] if v else [a, at[who][1]]
            mouse("drag", *at[who], *to, 150); time.sleep(.25); t = spy()["at"]
            if who not in t: fail(f"{look} {side}: {who} на {goal} исчез"); continue
            order = [i for _, i in sorted((q[ax], i) for i, q in t.items())]; want = sum(1 for c, _ in rest if c < a); got = order.index(who)
            if got != want and abs(t[who][ax] - a) > 60: fail(f"{look} {side}: {who} отпущен на {a:.0f}, ждали место {want}, стоит {got} на {t[who][ax]:.0f}: {order}")
            # Порядок считается по местам до переноса, поэтому главное, что модуль лёг под курсор
            # у лежачих ящиков середина стоит сразу после начала: посередине края живёт островок
            elif abs(t[who][ax] - a) > room * .22 and not (look in ("drawers", "wire", "mercury") and not v): fail(f"{look} {side}: {who} отпущен на {a:.0f}, а уехал на {t[who][ax]:.0f}")
        at = spy()["at"]; q = at["clock"]; n += 1        # вынести за край
        to = {"left": (q[0] + 260, q[1]), "right": (q[0] - 260, q[1]), "top": (q[0], q[1] + 220), "bottom": (q[0], q[1] - 220), "free": (q[0], q[1] + (-220 if q[1] > 240 else 220))}[side]
        mouse("drag", *q, *to, 150); time.sleep(.25)
        if any(p[0] == "clock" for p in spy()["list"]): fail(f"{look} {side}: вынесенные часы не убрались")
        n += 2; mouse("key", "ctrl+z"); time.sleep(.3)
        if not any(p[0] == "clock" for p in spy()["list"]): fail(f"{look} {side}: Ctrl+Z не вернул часы")
        s = spy(); q = s["at"]["clock"]; a = q[ax] + (200 if q[ax] < room / 2 else -200)      # Escape посреди переноса
        mouse("move", *q, "down", "glide", *([q[0], a] if v else [a, q[1]]), 120, "key", "esc", "up"); time.sleep(.25); t = spy()
        if t["list"] != s["list"] or not t["edit"]: fail(f"{look} {side}: Escape не отменил перенос")
if spy()["edit"]: ipc("bar")
for k in ("parts", "drawers", "look", "side", "hide"): ipc("reset", "bar." + k)
print(f"проверок {n}, ошибок {bad}")
