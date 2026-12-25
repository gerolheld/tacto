#!/usr/bin/env python3
"""Посредник между оболочкой и движком живых обоев waywallen.

  engine.py find   ПАПКА                       есть ли движок
  engine.py run    ПАПКА STEAM fps громкость мышь   запустить службу (процесс заменяется на waywallen)
  engine.py apply  ПАПКА ОБОИ '{"ключ": "значение"}'  показать обои, дождаться первых кадров
  engine.py ctl    ПАПКА команда...            передать команду waywallen-switch
  engine.py list   STEAM                       все обои Wallpaper Engine списком JSON
  engine.py props  STEAM ОБОИ                  свойства одних обоев

У движка свои папки настроек внутри ПАПКА/home, чужой waywallen не задевается.
"""
import json, os, re, shutil, signal, sqlite3, subprocess, sys, time

PLUGIN = "org.waywallen.open-wallpaper-engine"


def where(home):
    app = home + "/app/usr"
    if os.path.exists(app + "/bin/waywallen"):
        return app + "/bin", app + "/lib"
    p = shutil.which("waywallen")
    return (os.path.dirname(p), None) if p else (None, None)


def env(home):
    e = dict(os.environ)
    for k in ("CONFIG", "DATA", "STATE", "CACHE"):
        e["XDG_%s_HOME" % k] = "%s/home/%s" % (home, k.lower())
    lib = where(home)[1]
    if lib:
        e["LD_LIBRARY_PATH"] = lib
    # Замок и сокеты движок кладёт в XDG_RUNTIME_DIR. В песочнице он свой, иначе второй движок упрётся в живой
    run = e.get("XDG_RUNTIME_DIR", "")
    if e.get("TACTO_SANDBOX") == "1" and run:
        for k in ("WAYLAND_DISPLAY", "PIPEWIRE_REMOTE"):
            if e.get(k) and not e[k].startswith("/"):
                e[k] = run + "/" + e[k]
        e.setdefault("PIPEWIRE_RUNTIME_DIR", run)
        e.setdefault("PULSE_RUNTIME_PATH", run + "/pulse")
        e["XDG_RUNTIME_DIR"] = run + "/tacto-sandbox/r"    # коротко: путь к сокету ограничен 107 знаками
        os.makedirs(e["XDG_RUNTIME_DIR"], mode=0o700, exist_ok=True)
    return e


def ctl(home, *args, timeout=10):
    b = where(home)[0]
    r = subprocess.run([b + "/waywallen-switch", "--json", *args], env=env(home), capture_output=True, text=True, timeout=timeout)
    try:
        return r.returncode, json.loads(r.stdout or "{}")
    except ValueError:
        return r.returncode, {"error": (r.stderr or r.stdout).strip()}


def libraries(steam):
    roots = [steam]
    try:
        roots += re.findall(r'"path"\s+"([^"]+)"', open(steam + "/steamapps/libraryfolders.vdf", encoding="utf-8").read())
    except OSError:
        pass
    seen = []
    for r in roots:
        r = os.path.realpath(r)
        if r not in seen and os.path.isdir(r + "/steamapps"):
            seen.append(r)
    return seen


def configure(home, fps, volume, mouse):
    p = home + "/home/config/waywallen/config.toml"
    s = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
    want = {
        "global": {"manual_muted": "false" if volume > 0 else "true", "rotation_secs": "0", "pointer_forwarding_enabled": "true" if mouse else "false", "hide_tray_icon": "true", "autostart_enabled": "false"},
        "global.renderer": {"enable_audio": "true", "volume": str(volume)},
        "global.auto_replay": {"fullscreen": '"pause"', "session_locked": '"stop"'},
        "global.transition": {"kind": '"none"'},
    }
    for r in ("waywallen-image", "waywallen-video", "weweb-renderer", "wescene-renderer"):
        want["plugin." + r] = {"fps": '"%d"' % fps}
    out, cur, left = [], None, {k: dict(v) for k, v in want.items()}

    def flush():
        for k, v in left.pop(cur, {}).items():
            out.append("%s = %s" % (k, v))

    for line in s.splitlines():
        h = re.match(r"\s*\[([^\]]+)\]", line)
        if h:
            flush()
            cur = h.group(1)
        else:
            k = re.match(r"\s*([\w-]+)\s*=", line)
            if k and k.group(1) in left.get(cur, {}):
                line = "%s = %s" % (k.group(1), left[cur].pop(k.group(1)))
        out.append(line)
    flush()
    for sec in list(left):
        cur = sec
        out.append("\n[%s]" % sec)
        flush()
    os.makedirs(os.path.dirname(p), exist_ok=True)
    tmp = p + ".new"
    open(tmp, "w", encoding="utf-8").write("\n".join(out) + "\n")
    os.replace(tmp, p)


def prepare(home, steam):
    """Плагин на место, папка Steam в библиотеку. Команды для библиотеки у движка нет, поэтому пишем в его базу до запуска."""
    data = home + "/home/data/waywallen"
    os.makedirs(data + "/plugins", exist_ok=True)
    for src in (home + "/plugins/" + PLUGIN, os.path.expanduser("~/.local/share/waywallen/plugins/" + PLUGIN)):
        dst = data + "/plugins/" + PLUGIN
        if os.path.isdir(src) and not os.path.exists(dst):
            os.symlink(src, dst)
    db = data + "/waywallen-v2.db"

    def ready():
        try:
            c = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
            ok = c.execute("select count(*) from sqlite_master where name in ('library','source_plugin')").fetchone()[0] == 2
            c.close()
            return ok
        except sqlite3.Error:
            return False

    if not ready():  # первый запуск: пусть служба сама создаст базу
        b = where(home)[0]
        p = subprocess.Popen([b + "/waywallen", "--no-ui", "--no-tray", "--no-display", "--no-restore"], env=env(home), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(80):
            if ready():
                break
            time.sleep(0.1)
        time.sleep(0.4)
        p.send_signal(signal.SIGTERM)
        try:
            p.wait(5)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()
    c = sqlite3.connect(db)
    names = [r[0] for r in c.execute("select name from source_plugin")]
    name = next((n for n in names if "wallpaper" in n.lower() and "engine" in n.lower() or "wallpaper_engine" in n), "wallpaper_engine")
    row = c.execute("select id from source_plugin where name=?", (name,)).fetchone()
    pid = row[0] if row else c.execute("insert into source_plugin(name,version) values(?,'')", (name,)).lastrowid
    for lib in libraries(steam):
        if not c.execute("select 1 from library where plugin_id=? and path=?", (pid, lib)).fetchone():
            c.execute("insert into library(plugin_id,path) values(?,?)", (pid, lib))
    c.commit()
    c.close()


def fail(why):
    print(json.dumps({"ok": False, "error": why}, ensure_ascii=False))
    sys.exit(1)


def wallpapers(home):
    """Весь список. По умолчанию движок отдаёт только первые 100, страницы считаются с нуля."""
    out, page = [], 0
    while True:
        rc, j = ctl(home, "wallpaper", "list", "--page-size", "1000", "--page", str(page))
        part = j.get("wallpapers") or j.get("items") or []
        out += part
        page += 1
        if rc or not part or len(out) >= j.get("count", 0):
            return rc, out


def apply(home, folder, props):
    end = time.time() + 20
    wid = None
    seen, since = -1, time.time()   # сколько обоев знает движок и давно ли это число не меняется
    while time.time() < end and not wid:
        rc, known = wallpapers(home)
        if rc == 0:
            for w in known:
                if os.path.dirname(w.get("resource", "")) == folder or w.get("external_id") and w["external_id"] == os.path.basename(folder):
                    wid = str(w["id"])
                    break
            if not wid:
                if len(known) != seen:
                    seen, since = len(known), time.time()
                # Счётчик задач у службы и в покое не ноль, поэтому смотрим, растёт ли список
                if time.time() - since > 5 and time.time() > end - 12 and not ctl(home, "status")[1].get("scan_in_progress"):
                    fail("Движок не видит эти обои")
        if not wid:
            time.sleep(0.25)
    if not wid:
        fail("Движок не ответил")
    for k, v in props.items():
        ctl(home, "property", "set", wid, k, str(v))
    rc, j = ctl(home, "wallpaper", "apply", wid)
    if rc:
        fail(j.get("error", "Обои не запустились"))
    while time.time() < end:  # ждём настоящих кадров, чтобы не мигнуть чёрным
        r = ctl(home, "renderer", "list")[1].get("renderers", [])
        if r and r[0].get("frames", 0) > 3:
            print(json.dumps({"ok": True, "id": wid, "pid": r[0].get("pid", 0)}))
            return
        time.sleep(0.1)
    fail("Обои не нарисовали ни одного кадра")


def project(d):
    try:
        with open(d + "/project.json", encoding="utf-8-sig", errors="replace") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def kind(j):
    t = str(j.get("type") or "").lower()
    if t in ("scene", "video", "web", "application"):
        return t
    ext = os.path.splitext(str(j.get("file") or ""))[1].lower()  # поле бывает пустым, это не ошибка
    return {".json": "scene", ".pkg": "scene", ".mp4": "video", ".webm": "video", ".mkv": "video", ".html": "web", ".htm": "web", ".exe": "application"}.get(ext, "preset" if j.get("preset") is not None else "other")


def listing(steam):
    out, dirs = [], []
    for lib in libraries(steam):
        base = lib + "/steamapps/"
        for sub in ("workshop/content/431960", "common/wallpaper_engine/projects/myprojects", "common/wallpaper_engine/projects/defaultprojects"):
            try:
                dirs += [(e.path, sub) for e in os.scandir(base + sub) if e.is_dir()]
            except OSError:
                pass
    for d, sub in dirs:
        j = project(d)
        if not j:
            continue
        pv = d + "/" + str(j.get("preview") or "")
        out.append({"dir": d, "title": str(j.get("title") or os.path.basename(d)), "type": kind(j), "preview": pv if os.path.isfile(pv) else "", "mine": "defaultprojects" not in sub, "tags": j.get("tags") or [], "at": os.path.getmtime(d)})
    out.sort(key=lambda w: (not w["mine"], -w["at"] if w["mine"] else 0, w["title"].lower()))
    print(json.dumps(out, ensure_ascii=False))


def props(steam, folder, lang="ru"):
    words = {}
    for lib in libraries(steam):
        for lang in ("en-us", {"ru": "ru-ru", "uk": "uk-ua", "pl": "pl-pl", "zh": "zh-chs"}.get(lang, "en-us")):
            try:
                words.update(json.load(open(lib + "/steamapps/common/wallpaper_engine/locale/ui_%s.json" % lang, encoding="utf-8-sig")))
            except (OSError, ValueError):
                pass
    clean = lambda s: re.sub(r"\s+", " ", re.sub(r"<style.*?</style>|<[^>]+>", " ", str(s), flags=re.S | re.I)).strip()
    name = lambda s, k: clean(words.get(s, s)) or k
    j = project(folder) or {}
    raw = (j.get("general") or {}).get("properties") or {}
    out = []
    for k, p in sorted(raw.items(), key=lambda x: (x[1].get("order", 0) if isinstance(x[1], dict) else 0, x[0])):
        if not isinstance(p, dict):
            continue
        t, v = p.get("type"), p.get("value")
        it = {"k": k, "n": name(p.get("text") or k, k), "if": p.get("condition") or ""}
        if k == "schemecolor":
            it["n"] = "Основной цвет"
        if t == "bool":
            it.update(t="bool", d=v in (True, "true", "1", 1))
        elif t == "slider":
            lo, hi = float(p.get("min", 0)), float(p.get("max", 100))
            step = float(p.get("step") or (1 if p.get("fraction") is False or hi - lo > 20 else 0.01))
            it.update(t="real", d=float(v or 0), min=lo, max=hi if hi > lo else lo + 1, step=step)
        elif t == "color":
            c = [min(1, max(0, float(x))) for x in str(v or "1 1 1").split()[:3]]
            it.update(t="color", d="#" + "".join("%02x" % round(x * 255) for x in (c + [1, 1, 1])[:3]))
        elif t == "combo":
            it.update(t="enum", d=str(v), o=[[str(o.get("value")), name(o.get("label") or o.get("value"), str(o.get("value")))] for o in p.get("options") or []])
        elif t in ("textinput", "text") and t == "textinput":
            it.update(t="string", d=str(v or ""))
        elif t in ("text", "group"):
            it.update(t="head")
        else:
            continue
        out.append(it)
    print(json.dumps(out, ensure_ascii=False))


def main():
    cmd, a = sys.argv[1], sys.argv[2:]
    if cmd == "list":
        listing(os.path.expanduser(a[0]))
    elif cmd == "props":
        props(os.path.expanduser(a[0]), *a[1:3])
    elif cmd == "find":
        b = where(a[0])[0]
        plug = any(os.path.isdir(p + PLUGIN) for p in (a[0] + "/plugins/", os.path.expanduser("~/.local/share/waywallen/plugins/")))
        print(json.dumps({"bin": b or "", "plugin": plug}))
    elif cmd == "run":
        home, steam, fps, volume, mouse = a[0], os.path.expanduser(a[1]), int(a[2]), int(a[3]), a[4] == "1"
        if not where(home)[0]:
            sys.exit("движок не найден")
        prepare(home, steam)
        configure(home, fps, volume, mouse)
        b = where(home)[0]
        os.execve(b + "/waywallen", [b + "/waywallen", "--no-ui", "--no-tray", "--display-backend", "layer-shell", "--no-restore"], env(home))
    elif cmd == "apply":
        apply(a[0], a[1], json.loads(a[2]) if len(a) > 2 else {})
    elif cmd == "ctl":
        if a[1:] == ["nudge"]:      # перезапустить рисовальщик, последний кадр остаётся на экране
            ctl(a[0], "stop")
            a = [a[0], "start"]
        rc, j = ctl(a[0], *a[1:])
        print(json.dumps(j, ensure_ascii=False))
        sys.exit(rc)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
