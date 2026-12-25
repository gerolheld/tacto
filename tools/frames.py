#!/usr/bin/env python3
"""Потерянные кадры при смене рабочего стола. tools/frames.py СЕКУНДЫ [файл.json [сколько смен ждать]]
Спит, пока стол не сменят, потом 5 секунд держит невидимую точку 1×1 поверх всего и отмечает каждый кадр, который собрал Hyprland.
Время показа (wp_presentation) он для слоёв не отдаёт, поэтому считаем приглашения рисовать: пропуск в них это потерянный кадр.
Сам ничего не переключает: столы меняет человек или проверка в песочнице. Кто работает рядом: qs, рисовальщик обоев, игра."""
import array, json, os, re, select, signal, socket, struct, subprocess, sys, threading, time

class Wl:
    def __init__(self):
        self.s = socket.socket(socket.AF_UNIX); self.s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"])); self.n = 2; self.buf = b""
    def new(self): i = self.n; self.n += 1; return i
    def send(self, o, op, p=b"", fd=None):
        m = struct.pack("<IHH", o, op, 8 + len(p)) + p
        if fd is None: self.s.sendall(m)
        else: self.s.sendmsg([m], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))])
    def read(self, wait):
        self.s.settimeout(wait)
        try: d = self.s.recv(65536)
        except (socket.timeout, BlockingIOError): return
        if not d: raise SystemExit("Hyprland закрыл соединение")
        self.buf += d
        while len(self.buf) >= 8:
            o, op, n = struct.unpack("<IHH", self.buf[:8])
            if len(self.buf) < n: break
            p = self.buf[8:n]; self.buf = self.buf[n:]
            if o == 1 and op == 0: raise SystemExit("ошибка wayland: " + repr(p))
            yield o, op, p

def st(x): b = x.encode() + b"\0"; return struct.pack("<I", len(b)) + b + b"\0" * (-len(b) % 4)
D = float(sys.argv[1]) if len(sys.argv) > 1 else 30; OUT = sys.argv[2] if len(sys.argv) > 2 else ""; MOST = int(sys.argv[3]) if len(sys.argv) > 3 else 99
SPAN = 5      # столько секунд после смены стола смотрим
frames, events, load = [], [], []; stop = time.monotonic() + D; until = [0.0]; busy = threading.Event()

def usage():  # процессор и видеокарта по процессам
    names = {"qs": "qs", "Hyprland": "hypr", "owe-scene": "обои", "waywallen": "движок"}
    def snap():
        r = {}; seen = set()
        for p in filter(str.isdigit, os.listdir("/proc")):
            try:
                n = open(f"/proc/{p}/comm").read().strip(); c = open(f"/proc/{p}/cmdline", "rb").read(); f = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split()
                k = names.get(n) or ("обои" if b"/bin/owe-" in c else "игра" if b"steamapps/common" in c and n in ("MainThrd", "main") or n == "GameThread" else None)
                if not k: continue
                e = r.setdefault(k, [0, 0, 0]); e[0] += int(f[11]) + int(f[12])
                for d in os.listdir(f"/proc/{p}/fd"):
                    if "/dri/" not in os.readlink(f"/proc/{p}/fd/{d}"): continue
                    t = dict(re.findall(r"^(drm-[\w-]+):\s*(\S+)", open(f"/proc/{p}/fdinfo/{d}").read(), re.M)); i = t.get("drm-client-id")
                    if i in seen or "drm-cycles-rcs" not in t: continue
                    seen.add(i); e[1] += int(t["drm-cycles-rcs"]) + int(t.get("drm-cycles-ccs", 0)); e[2] = max(e[2], int(t.get("drm-total-cycles-rcs", 0)))
            except (OSError, IndexError): continue
        return time.monotonic(), r
    a = None
    while time.monotonic() < stop:
        if not busy.is_set(): a = None; busy.wait(1); continue       # между сменами спим
        if a is None: a = snap()
        time.sleep(0.25); b = snap(); dt = b[0] - a[0]
        load.append((b[0], {k: (round((v[0] - a[1][k][0]) / dt), round(100 * (v[1] - a[1][k][1]) / max(1, v[2] - a[1][k][2]))) for k, v in b[1].items() if k in a[1]})); a = b

def main():
    w = Wl(); reg = w.new(); w.send(1, 1, struct.pack("<I", reg)); g = {}; cb = w.new(); w.send(1, 0, struct.pack("<I", cb)); ok = False
    while not ok:
        for o, op, p in w.read(2):
            if o == reg and op == 0: n, l = struct.unpack("<II", p[:8]); g[p[8:7 + l].decode()] = n
            elif o == cb: ok = True
    def bind(name, v): i = w.new(); w.send(reg, 0, struct.pack("<I", g[name]) + st(name) + struct.pack("<II", v, i)); return i
    comp, shm, shell = bind("wl_compositor", 4), bind("wl_shm", 1), bind("zwlr_layer_shell_v1", 1)
    fd = os.memfd_create("px"); os.write(fd, struct.pack("<I", 0x01000000)); pool = w.new(); w.send(shm, 0, struct.pack("<Ii", pool, 4), fd); px = w.new(); w.send(pool, 0, struct.pack("<IiiiiI", px, 0, 1, 1, 4, 0))
    ev = socket.socket(socket.AF_UNIX); ev.connect(f"{os.environ['XDG_RUNTIME_DIR']}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}/.socket2.sock"); left = b""
    sf = ls = 0; ready = False; wait = 0
    def prepare():  # точка готова, но на экран не поставлена: пока столы не меняют, она ничего не стоит
        nonlocal sf, ls, ready, wait
        sf = w.new(); w.send(comp, 0, struct.pack("<I", sf)); rg = w.new(); w.send(comp, 1, struct.pack("<I", rg)); w.send(sf, 5, struct.pack("<I", rg)); w.send(rg, 0); ready = False; wait = 0      # мышь проходит насквозь
        ls = w.new(); w.send(shell, 0, struct.pack("<IIII", ls, sf, 0, 3) + st("tacto-frames")); w.send(ls, 0, struct.pack("<II", 1, 1)); w.send(ls, 1, struct.pack("<I", 1 | 4)); w.send(ls, 2, struct.pack("<i", -1)); w.send(sf, 6)
    def draw():
        nonlocal wait
        wait = w.new(); w.send(sf, 1, struct.pack("<Iii", px, 0, 0)); w.send(sf, 2, struct.pack("<iiii", 0, 0, 1, 1)); w.send(sf, 3, struct.pack("<I", wait)); w.send(sf, 6)
    prepare(); now = os.environ.get("NOW")       # NOW=1: не ждать смены, сразу замерить 5 секунд
    while time.monotonic() < stop and (len(events) < MOST or time.monotonic() < until[0]):
        if busy.is_set() and time.monotonic() > until[0]: busy.clear(); w.send(ls, 7); w.send(sf, 0); prepare()
        if now and ready: now = ""; events.append((time.monotonic(), "сейчас")); until[0] = time.monotonic() + SPAN; busy.set(); draw()
        got = select.select([w.s, ev], [], [], 0.5)[0]
        if ev in got:
            left += ev.recv(4096); *l, left = left.split(b"\n")
            for x in l:
                k = x.decode(errors="replace").split(">>")
                if k[0] == "workspace": events.append((time.monotonic(), k[1])); until[0] = time.monotonic() + SPAN; busy.set(); (ready and not wait) and draw()      # названия окон не пишем
        if w.s in got:
            for o, op, p in w.read(0.01):
                if o == ls and op == 0: w.send(ls, 6, p[:4]); ready = True
                elif o == wait and op == 0: frames.append(time.monotonic()); draw()

def enough(*_): global stop; stop = 0      # kill: закончить раньше и всё равно записать итог
signal.signal(signal.SIGTERM, enough)
threading.Thread(target=usage, daemon=True).start()
main(); time.sleep(0.3)
if OUT: json.dump({"frames": frames, "events": events, "load": load}, open(OUT, "w"))
R = 1000 / max(m["refreshRate"] for m in json.loads(subprocess.check_output(["hyprctl", "monitors", "-j"])))      # длина кадра, мс
def cut(a, b):  # пропуски в промежутке: сколько кадров потеряно и самый долгий простой
    f = [t for t in frames if a <= t < b]; d = [(y - x) * 1000 for x, y in zip(f, f[1:])]; return (sum(max(0, round(x / R) - 1) for x in d), round(max(d)) if d else 0, len(f))
print(f"кадр {R:.1f} мс, показано {len(frames)}, смен стола {len(events)}")
for t, n in events:
    s = f"на «{n}»:"
    for a, b in ((0, .6), (.6, 1.6), (1.6, 4)): q = cut(t + a, t + b); s += f"  [{a}…{b} с] потеряно {q[0]}, простой {q[1]} мс"
    print(s)
    print("    ", "  ".join(f"{x - t:+.1f}: " + " ".join(f"{k} {c}/{v}" for k, (c, v) in sorted(l.items())) for x, l in load if -.3 < x - t < 3.2 and round((x - t) * 4) % 2 == 0))
