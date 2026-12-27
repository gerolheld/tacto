"""Общее для проверок: команды, мышь, оболочка, счёт ошибок. Только в песочнице: from kit import *"""
import json, os, subprocess, sys, time
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); os.chdir(ROOT)
CONF = os.environ["TACTO_CONFIG_DIR"]; RUN = os.path.dirname(CONF); SYS = os.environ["XDG_RUNTIME_DIR"]      # своя папка песочницы: рядом могут идти другие; SYS общая
def H(*a): return subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
def J(*a): return json.loads(H(*a, "-j") or "null")
def ev(lua): return H("eval", lua)
def M(*a): subprocess.run([sys.executable, "tools/sandbox/mouse.py", *map(str, a)], check=True)
def _env(p):
    try: return open(f"/proc/{p}/environ", "rb").read()
    except OSError: return b""
def pid(): return next((p for p in subprocess.run(["pgrep", "-x", "quickshell|qs"], capture_output=True, text=True).stdout.split() if ("TACTO_CONFIG_DIR=" + CONF).encode() in _env(p)), "")
def I(*a, target="tacto"): return subprocess.run(["qs", "ipc", "--pid", pid(), "call", target, *(" " + s if s[:1] == "[" else s for s in map(str, a))], capture_output=True, text=True).stdout.strip()      # «[1, 2]» qs разбирает на части, пробел спереди это отменяет
def IJ(*a): return json.loads(I(*a) or "null")
def go(n): ev(f"if hl.get_active_workspace().name ~= '{n}' then hl.dispatch(hl.dsp.focus({{ workspace = {n} }})) end"); time.sleep(.25)
def desk(): return next(m for m in J("monitors") if m["focused"])["activeWorkspace"]["name"]
def wins(): return J("clients") or []
def win(t): return next((w for w in wins() if w["title"] == t), None)
def active(): return (J("activewindow") or {}).get("title")
def wait(f, t=3.0):
    e = time.time() + t
    while time.time() < e:
        r = f()
        if r: return r
        time.sleep(.04)
    return f()
bad = 0; procs = []
def ok(what, got, want=True):
    global bad; good = got == want; bad += not good; print("✓" if good else "✗", what, "" if good else f"| получилось {got}, ждали {want}", flush=True); return good
def near(what, got, want, d=2): return ok(what + f" ({got})", abs(got - want) <= d)
def spawn(title, n, sh="cat", rules=""):
    """Окно alacritty с названием на столе n"""
    p = subprocess.Popen(["alacritty", "--config-file", "/dev/null", "-T", title, "-e", "sh", "-c", sh], stderr=subprocess.DEVNULL); procs.append(p)
    w = wait(lambda: next((w for w in wins() if w["pid"] == p.pid), None))
    if w and w["workspace"]["name"] != str(n): ev(f"hl.dispatch(hl.dsp.window.move({{ workspace = {n}, follow = false, window = 'address:{w['address']}' }}))")
    time.sleep(.25); return p
def one():
    """Оставить один экран: второй мешает считать места"""
    ev("hl.monitor({ output = 'WAYLAND-1', disabled = true })"); wait(lambda: len(J("monitors")) == 1); time.sleep(.3)
def clear():
    for p in procs: p.kill()
    procs.clear(); wait(lambda: not wins()); time.sleep(.2)
def seen(where="settings", kind=""): return IJ("seen", where, kind) or []
def texts(where="settings"): return [t["t"] for t in seen(where)]
def spot(text, where="settings", off=(0, 0)):
    """Где на экране середина надписи: для щелчков"""
    r = next((t for t in seen(where) if t["t"] == text), None)
    return r and (r["x"] + r["w"] / 2 + off[0], r["y"] + r["h"] / 2 + off[1])
def page(id, w=1120, h=780):
    """Настройки плавающим окном в левом верхнем углу экрана, чтобы места надписей были местами на экране"""
    I("settings", id); a = wait(lambda: next((x for x in wins() if x["class"] == "tacto" or "tacto" in x["title"]), None))["address"]; r = f"window = 'address:{a}'"
    ev(f"hl.dispatch(hl.dsp.window.float({{ action = 'enable', {r} }})); hl.dispatch(hl.dsp.window.resize({{ x = {w}, y = {h}, {r} }})); hl.dispatch(hl.dsp.window.move({{ x = 100, y = 100, {r} }}))"); time.sleep(.9)
    x = next(x for x in wins() if x["address"] == a); page.at = x["at"]; return x["size"]
def press(text, button="click"):
    p = wait(lambda: spot(text)); assert p, f"нет надписи «{text}»"; x, y = p[0] + page.at[0], p[1] + page.at[1]; M("move", x, y, "wait", 120, button, x, y, "wait", 500)
def close():
    if any("tacto" in w["title"] or w["class"] == "tacto" for w in wins()): I("settings", "home"); [ev(f"hl.dispatch(hl.dsp.window.close({{ window = 'address:{w['address']}' }}))") for w in wins() if "tacto" in w["title"] or w["class"] == "tacto"]; time.sleep(.5)
def corner(): m = J("monitors")[0]; return m["x"], m["y"], m["width"] / m["scale"], m["height"] / m["scale"]
def tap(what, where="quick", button="click", rest=500):
    """Щёлкнуть по надписи или по месту (x, y) в окне оболочки во весь экран"""
    p = wait(lambda: spot(what, where)) if isinstance(what, str) else what; assert p, f"нет надписи «{what}»"
    ox, oy, *_ = corner(); x, y = p[0] + ox, p[1] + oy; M("move", x, y, "wait", 100, button, x, y, "wait", rest)
def show(name): I("close"); time.sleep(.5); I("open", name); time.sleep(1)
def grab(name="now"): f = f"{RUN}/{name}.png"; subprocess.run(["grim", "-o", "tacto-test", f], check=True); return f
def differ(a, b, box):
    """Насколько не похожи два снимка в прямоугольнике ШxВ+X+Y, 0..1"""
    r = subprocess.run(["magick", "(", a, "-crop", box, "+repage", ")", "(", b, "-crop", box, "+repage", ")", "-metric", "RMSE", "-compare", "-format", "%[distortion]", "info:"], capture_output=True, text=True); return float(r.stdout or 1)
def layers(): return {l["namespace"] for m in (J("layers") or {}).values() for v in m["levels"].values() for l in v}
def note(app, title, body, *a): return subprocess.run(["notify-send", "-p", "-a", app, *a, title, body], capture_output=True, text=True).stdout.strip()
def run(*tests):
    """Все проверки или названные в командной строке; падение одной остальным не мешает"""
    global bad
    for t in tests:
        if len(sys.argv) > 1 and not any(a in t.__name__.split("_") for a in sys.argv[1:]): continue
        print("—", (t.__doc__ or t.__name__).strip(), flush=True)
        try: t()
        except Exception as e: bad += 1; print("✗", t.__name__, "сорвалась:", type(e).__name__, e, flush=True)
        finally: clear()
    print("ошибок", bad); sys.exit(bad > 0)
