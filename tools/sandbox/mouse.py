#!/usr/bin/env python3
"""Виртуальная мышь для песочницы (zwlr_virtual_pointer_v1), без сторонних пакетов.

Работает только внутри вложенного сеанса: tools/nested-run.sh python3 tools/sandbox/mouse.py ...
Команды читаются из аргументов по порядку, координаты в пикселях экрана tacto-test:
  move X Y | glide X Y [мс] | rel DX DY | down | up | click [X Y] | rclick [X Y] | mclick [X Y] | hold МС | drag X1 Y1 X2 Y2 [мс] | wheel N [мс между щелчками] | wait МС | kdown super | kup super
  key СОЧЕТАНИЕ [мс удержания]: key super+r, key print, key super+shift+w, key XF86AudioPlay. Коды клавиш настоящие, раскладка us,ru.
"""
import array, os, socket, struct, sys, time, json, subprocess

# Коды клавиш evdev
KEYS = dict(zip("1234567890", range(2, 12)), **dict(zip("qwertyuiop", range(16, 26))), **dict(zip("asdfghjkl", range(30, 39))), **dict(zip("zxcvbnm", range(44, 51))),
    esc=1, minus=12, equal=13, backspace=14, tab=15, enter=28, comma=51, period=52, space=57, caps=58, num=69, home=102, end=107, up=103, left=105, right=106, down=108, delete=111, pageup=104, pagedown=109, print=99, kpminus=74, kpplus=78,
    **{"f%d" % n: c for n, c in zip(range(1, 13), [*range(59, 69), 87, 88])},
    XF86AudioMute=113, XF86AudioLowerVolume=114, XF86AudioRaiseVolume=115, XF86AudioNext=163, XF86AudioPlay=164, XF86AudioPrev=165, XF86MonBrightnessDown=224, XF86MonBrightnessUp=225)
MODS = {"shift": (42, 1), "ctrl": (29, 4), "alt": (56, 8), "super": (125, 64)}

class Wl:
    def __init__(self):
        self.s = socket.socket(socket.AF_UNIX)
        self.s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
        self.next = 2; self.buf = b""; self.globals = {}
    def new(self): i = self.next; self.next += 1; return i
    def send(self, obj, op, payload=b""):
        self.s.sendall(struct.pack("<IHH", obj, op, 8 + len(payload)) + payload)
    def events(self):
        self.buf += self.s.recv(65536)
        while len(self.buf) >= 8:
            o, op, ln = struct.unpack("<IHH", self.buf[:8])
            if len(self.buf) < ln: break
            yield o, op, self.buf[8:ln]; self.buf = self.buf[ln:]
    def sync(self, on=None):
        cb = self.new(); self.send(1, 0, struct.pack("<I", cb)); done = False
        while not done:
            for o, op, p in self.events():
                if o == cb: done = True
                elif o == 1 and op == 0: raise SystemExit("ошибка wayland: " + repr(p))
                elif on: on(o, op, p)

def s(x): b = x.encode() + b"\0"; return struct.pack("<I", len(b)) + b + b"\0" * (-len(b) % 4)

GR = [0]      # GRP=1: клавиатура сама держит вторую раскладку (русскую), как настоящая после Super+Пробел
def main():
    if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
    name = os.environ.get("TACTO_OUTPUT", "tacto-test")
    mons = json.loads(subprocess.check_output(["hyprctl", "monitors", "-j"]))
    m = next(m for m in mons if m["name"] == name)
    W = max(a["x"] + int(a["width"] / a["scale"]) for a in mons); H = max(a["y"] + int(a["height"] / a["scale"]) for a in mons)
    w = Wl(); reg = w.new(); w.send(1, 1, struct.pack("<I", reg)); g = {}
    def on(o, op, p):
        if o == reg and op == 0:
            n, ln = struct.unpack("<II", p[:8]); g[p[8:8 + ln - 1].decode()] = n
    w.sync(on)
    mgr = w.new(); w.send(reg, 0, struct.pack("<I", g["zwlr_virtual_pointer_manager_v1"]) + s("zwlr_virtual_pointer_manager_v1") + struct.pack("<II", 2, mgr))
    ptr = w.new(); w.send(mgr, 0, struct.pack("<II", 0, ptr))
    t = lambda: int(time.monotonic() * 1000) & 0xffffffff
    cur = [None, None]
    def move(x, y):
        cur[0], cur[1] = x, y
        w.send(ptr, 1, struct.pack("<IIIII", t(), int(m["x"] + x), int(m["y"] + y), W, H)); w.send(ptr, 4)
    def btn(code, st): w.send(ptr, 2, struct.pack("<III", t(), code, st)); w.send(ptr, 4); w.sync()
    def glide(x, y, ms):
        x0, y0 = cur if cur[0] is not None else (x, y); n = max(1, int(ms / 10))
        for i in range(1, n + 1):
            k = i / n; k = k * k * (3 - 2 * k); move(x0 + (x - x0) * k, y0 + (y - y0) * k); w.sync(); time.sleep(.01)
    kb = None; lock = [0]
    def board():
        nonlocal kb
        if kb is None:
            seat = w.new(); w.send(reg, 0, struct.pack("<I", g["wl_seat"]) + s("wl_seat") + struct.pack("<II", 1, seat))
            km = w.new(); w.send(reg, 0, struct.pack("<I", g["zwp_virtual_keyboard_manager_v1"]) + s("zwp_virtual_keyboard_manager_v1") + struct.pack("<II", 1, km))
            kb = w.new(); w.send(km, 0, struct.pack("<II", seat, kb))
            text = subprocess.check_output(["xkbcli", "compile-keymap", "--layout", "us,ru"]) + b"\0"
            fd = os.memfd_create("keymap"); os.write(fd, text)
            w.s.sendmsg([struct.pack("<IHHII", kb, 0, 16, 1, len(text))], [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))]); w.sync(); os.close(fd); time.sleep(.1)
            if os.environ.get("GRP"): GR[0] = int(os.environ["GRP"]); w.send(kb, 2, struct.pack("<IIII", 0, 0, 0, GR[0])); w.sync(); time.sleep(.05)
    held = [0]
    def mod(n, st):      # зажать и отпустить Super, Ctrl, Alt, Shift: для колеса
        c, bit = MODS[n]; board(); held[0] = held[0] | bit if st else held[0] & ~bit
        w.send(kb, 1, struct.pack("<III", t(), c, st)); w.send(kb, 2, struct.pack("<IIII", held[0], 0, lock[0], GR[0])); w.sync()
    def key(combo, ms):
        for n in combo.split("+")[:-1]: MODS[n]
        KEYS[combo.split("+")[-1]]        # опечатка должна всплыть до нажатия, иначе Super останется зажатым
        board()
        *mods, k = combo.split("+"); press = lambda c, st: (w.send(kb, 1, struct.pack("<III", t(), c, st)), w.sync()); mask = 0
        for n in mods: press(MODS[n][0], 1); mask |= MODS[n][1]; w.send(kb, 2, struct.pack("<IIII", mask, 0, 0, GR[0])); w.sync()
        press(KEYS[k], 1); time.sleep(ms / 1000); press(KEYS[k], 0)
        if k == "caps": lock[0] ^= 2; w.send(kb, 2, struct.pack("<IIII", mask, 0, lock[0], GR[0])); w.sync()
        for n in reversed(mods): press(MODS[n][0], 0); mask &= ~MODS[n][1]; w.send(kb, 2, struct.pack("<IIII", mask, 0, 0, GR[0])); w.sync()
    a = sys.argv[1:]; i = 0
    def num(d=None):
        nonlocal i
        if i < len(a):
            try: v = float(a[i]); i += 1; return v
            except ValueError: pass
        return d
    while i < len(a):
        c = a[i]; i += 1
        if c == "move": move(num(), num()); w.sync()
        elif c == "rel":        # сдвиг без места, как у настоящей мыши: его видят игры, захватившие курсор
            for _ in range(10): w.send(ptr, 0, struct.pack("<Iii", t(), int(a[i]) * 256, int(a[i + 1]) * 256)); w.send(ptr, 4); w.sync(); time.sleep(.01)
            i += 2
        elif c == "glide": glide(num(), num(), num(250))
        elif c in ("click", "rclick", "mclick"):
            x, y = num(), num()
            if x is not None: glide(x, y, 80); time.sleep(.05)
            b = {"click": 272, "rclick": 273, "mclick": 274}[c]; btn(b, 1); time.sleep(.06); btn(b, 0)
        elif c == "down": btn(272, 1)
        elif c == "up": btn(272, 0)
        elif c == "hold": btn(272, 1); time.sleep(num() / 1000); btn(272, 0)
        elif c == "drag":
            x1, y1, x2, y2 = num(), num(), num(), num(); ms = num(400)
            move(x1, y1); w.sync(); time.sleep(.08); btn(272, 1); time.sleep(.08); glide(x2, y2, ms); time.sleep(.08); btn(272, 0)
        elif c == "wheel":
            n = int(num()); gap = num(30) / 1000
            for _ in range(abs(n)):
                d = -1 if n > 0 else 1  # плюс: колесо вверх
                w.send(ptr, 5, struct.pack("<I", 0)); w.send(ptr, 7, struct.pack("<IIii", t(), 0, 15 * 256 * d, d)); w.send(ptr, 4); w.sync(); time.sleep(gap)
        elif c in ("kdown", "kup"): mod(a[i], c == "kdown"); i += 1
        elif c == "key": k = a[i]; i += 1; key(k, num(40))
        elif c == "wait": time.sleep(num() / 1000)
        else: raise SystemExit("не знаю команду " + c)
    w.sync(); time.sleep(.03)
main()
