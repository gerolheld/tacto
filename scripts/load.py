#!/usr/bin/env python3
"""Кто нагружает компьютер. Запускается, только пока открыта карточка нагрузки (или один раз, чтобы назвать виновника).

  load.py watch [СЕК]            строка JSON каждые СЕК секунд: программы, видеопамять, чтение и запись диска
  load.py once                   одна строка и выход
  load.py gpu [СЕК]              доля занятости видеокарты строкой: у Intel драйвер сам её не говорит, складываем по программам
  load.py stop [-9] PID:СТАРТ…   завершить: просьбой, с -9 силой. Чужие процессы и сам рабочий стол не трогает
"""
import json, os, re, signal, sys, time

ME, SELF, PAGE = os.getuid(), os.getpid(), os.sysconf("SC_PAGE_SIZE")
# Без этого рабочий стол погаснет или останется без звука: завершать не предлагаем
CORE = re.compile(r"^(hyprland|start-hyprland|qs|quickshell|\.?quickshell-wrap.*|systemd.*|\(sd-pam\)|dbus-.*|pipewire.*|wireplumber|xwayland|xdg-.*|hypr.*|sddm.*|greetd|login|uwsm.*|gnome-keyring.*|polkit.*|agetty|init|seatd|gvfs.*|dconf.*|cava)$", re.I)
PLAIN = re.compile(r"^(python[\d.]*|perl|ruby|bash|sh|zsh|fish|dash|node|electron\d*|java|bwrap|gjs.*|lua.*|wine.*preloader|wine)$")

def read(p):
    try:
        with open(p, "rb") as f: return f.read().decode("utf-8", "replace")
    except OSError: return ""

def stat(pid):                      # (имя, родитель, такты, старт) или None
    s = read(f"/proc/{pid}/stat"); i = s.rfind(")")
    if i < 0: return None
    f = s[i + 2:].split()
    return s[s.find("(") + 1:i], int(f[1]), int(f[11]) + int(f[12]), f[19]

def owner(pid):
    try: return os.stat(f"/proc/{pid}").st_uid
    except OSError: return -1

def title(pid, comm):               # как называть программу: по файлу, у скриптов и Electron по тому, что запущено
    try: exe = os.path.basename(os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)"))
    except OSError: exe = ""
    if comm.lower().endswith(".exe"): return comm
    if not exe: return comm
    if not PLAIN.match(exe): return exe
    for a in read(f"/proc/{pid}/cmdline").split("\0")[1:]:
        if not a or a[0] == "-": continue
        if a.endswith("/scripts/load.py"): return "quickshell"      # это мы сами
        if a.lower().endswith(".exe"): return re.split(r"[/\\]", a)[-1]
        p = [x for x in a.split("/") if x not in ("", "app.asar", "app", "resources", "main.js", "index.js", "bin", "src")]
        if p and "/" in a: return os.path.splitext(p[-1])[0]
        break
    return exe if exe != comm and PLAIN.match(comm) else comm

class Eye:
    def __init__(s): s.seen, s.cpu, s.gpu, s.dri, s.n, s.all, s.disk, s.at = {}, {}, {}, set(), 0, 0, None, 0
    def look(s):
        now = time.monotonic(); dt = max(.001, now - s.at); s.at = now
        head = [int(x) for x in read("/proc/stat").split("\n", 1)[0].split()[1:9]]; total = sum(head); span = max(1, total - s.all); s.all = total
        apps, cpu, gpu, seen, vram, clients, busy = {}, {}, {}, {}, 0, set(), 0.0
        full = s.n % 5 == 0; s.n += 1
        if full: s.dri = set()
        for pid in filter(str.isdigit, os.listdir("/proc")):
            st = stat(pid)
            if not st or int(pid) == SELF: continue
            comm, parent, ticks, start = st; key = (pid, start)
            old = s.seen.get(key)
            if not old or old[2] != comm:
                uid = owner(pid); old = (title(pid, comm) if uid == ME else comm, uid, comm)
            seen[key] = old; cpu[key] = ticks; name, uid, _ = old
            if parent == 2 or pid == "2": continue       # ядро
            m = read(f"/proc/{pid}/statm").split(); mem = max(0, int(m[1]) - int(m[2])) * PAGE if len(m) > 2 else 0
            a = apps.setdefault(name, {"id": name, "cpu": 0.0, "gpu": 0.0, "mem": 0, "vram": 0, "pids": [], "safe": True})
            a["cpu"] += max(0, ticks - s.cpu.get(key, ticks)) / span; a["mem"] += mem; a["pids"].append(f"{pid}:{start}")
            if uid != ME or CORE.match(name) or CORE.match(comm): a["safe"] = False
            if uid != ME: continue
            if full:
                try:
                    for fd in os.listdir(f"/proc/{pid}/fd"):
                        try:
                            if os.readlink(f"/proc/{pid}/fd/{fd}").startswith("/dev/dri/"): s.dri.add((pid, fd))
                        except OSError: pass
                except OSError: pass
            for fd in [f for p, f in s.dri if p == pid]:
                t = read(f"/proc/{pid}/fdinfo/{fd}"); c = re.search(r"drm-client-id:\s*(\d+)", t)
                if not c: continue
                card = re.search(r"drm-pdev:\s*(\S+)", t); c = (card[1] if card else "", c[1])
                if c in clients: continue
                clients.add(c)
                got = re.findall(r"drm-(?:resident|memory)-vram\d*:\s*(\d+)\s*(\w*)", t)
                if got: v = max(int(x) * {"KiB": 1024, "MiB": 1 << 20}.get(u, 1) for x, u in got); a["vram"] += v; vram += v
                cyc, tot = dict(re.findall(r"drm-cycles-(\w+):\s*(\d+)", t)), dict(re.findall(r"drm-total-cycles-(\w+):\s*(\d+)", t)); ns = dict(re.findall(r"drm-engine-(?!capacity)([\w-]+):\s*(\d+) ns", t)); best = 0.0
                for e, v in cyc.items():
                    k = (c, e); gpu[k] = (int(v), int(tot.get(e, 0)))
                    if k in s.gpu and gpu[k][1] > s.gpu[k][1]: best = max(best, (gpu[k][0] - s.gpu[k][0]) / (gpu[k][1] - s.gpu[k][1]))
                for e, v in ns.items():
                    k = (c, e); gpu[k] = (int(v), 0)
                    if k in s.gpu: best = max(best, (int(v) - s.gpu[k][0]) / 1e9 / dt)
                a["gpu"] += max(0.0, min(1.0, best))
        s.seen, s.cpu, s.gpu = seen, cpu, gpu
        r = w = 0
        for l in read("/proc/diskstats").splitlines():
            f = l.split()
            if len(f) > 9 and re.fullmatch(r"nvme\d+n\d+|sd[a-z]+|vd[a-z]+|mmcblk\d+", f[2]): r += int(f[5]) * 512; w += int(f[9]) * 512
        io = ((r - s.disk[0]) / dt, (w - s.disk[1]) / dt) if s.disk else (0, 0); s.disk = (r, w)
        l = list(apps.values()); keep = {}
        for k in ("cpu", "gpu", "mem"):
            for a in sorted(l, key=lambda a: -a[k])[:8]: keep[a["id"]] = a
        for a in keep.values(): a["cpu"], a["gpu"] = round(min(1, a["cpu"]), 4), round(min(1, a["gpu"]), 4)
        return {"apps": list(keep.values()), "vram": vram, "read": max(0, io[0]), "write": max(0, io[1])}

def gpu(gap):
    """Самый занятый блок карты: сумма тактов всех программ к тактам карты. Список открытых карт обновляется раз в пять взглядов.
    Один и тот же клиент карты открыт у программы по нескольку раз, читаем его однажды: чтение здесь самое дорогое."""
    fds, old, n, at, idle, scan = [], {}, 0, time.monotonic(), {}, 0
    while True:
        if n % 5 == 0:
            fds, ids, here = [], set(), set(); scan += 1
            for pid in filter(str.isdigit, os.listdir("/proc")):
                # Программа трижды подряд была без карты: дальше заглядываем к ней в десять раз реже
                here.add(pid)
                if idle.get(pid, 0) >= 3 and (scan + int(pid)) % 10: continue
                if owner(pid) != ME: idle[pid] = 3; continue
                try: l = os.listdir(f"/proc/{pid}/fd")
                except OSError: continue
                got = False
                for fd in l:
                    try:
                        if not os.readlink(f"/proc/{pid}/fd/{fd}").startswith("/dev/dri/"): continue
                    except OSError: continue
                    got = True; p = f"/proc/{pid}/fdinfo/{fd}"; t = read(p); c = re.search(r"drm-client-id:\s*(\d+)", t); card = re.search(r"drm-pdev:\s*(\S+)", t)
                    if c and (k := (card[1] if card else "", c[1])) not in ids: ids.add(k); fds.append(p)
                idle[pid] = 0 if got else idle.get(pid, 0) + 1
            idle = {p: v for p, v in idle.items() if p in here}
        n += 1; now = time.monotonic(); dt = max(.001, now - at); at = now; new, use = {}, {}
        for p in fds:
            t = read(p); c = re.search(r"drm-client-id:\s*(\d+)", t)
            if not c: continue
            card = re.search(r"drm-pdev:\s*(\S+)", t); c = (card[1] if card else "", c[1])
            tot = dict(re.findall(r"drm-total-cycles-(\w+):\s*(\d+)", t))
            for e, v in re.findall(r"drm-cycles-(\w+):\s*(\d+)", t) or re.findall(r"drm-engine-(?!capacity)([\w-]+):\s*(\d+) ns", t):
                k = (c, e)
                if k in new: continue
                new[k] = (int(v), int(tot.get(e, 0))); o = old.get(k)
                if not o: continue
                d, span = new[k][0] - o[0], new[k][1] - o[1]
                x = d / span if span > 0 else d / 1e9 / dt if not tot else 0
                use[(c[0], e)] = use.get((c[0], e), 0) + max(0, x)
        if old or n > 1:
            try: print(f"{min(1, max(use.values(), default=0)):.4f}", flush=True)
            except BrokenPipeError: return
        old = new; time.sleep(.4 if n == 1 else gap)

def stop(args):
    force = "-9" in args; left = []
    for a in args:
        if ":" not in a: continue
        pid, start = a.split(":", 1); st = stat(pid) if pid.isdigit() else None
        # Номер мог достаться другому процессу: сверяем время запуска
        if not st or st[3] != start or owner(pid) != ME or CORE.match(st[0]) or CORE.match(title(pid, st[0])) or int(pid) in (SELF, os.getppid()): continue
        try: os.kill(int(pid), signal.SIGKILL if force else signal.SIGTERM); left.append((pid, start))
        except OSError: pass
    end = time.monotonic() + (1.5 if force else 4)
    while left and time.monotonic() < end:
        time.sleep(.1); left = [(p, t) for p, t in left if (x := stat(p)) and x[3] == t and not re.search(r"\) Z ", read(f"/proc/{p}/stat"))]
    print("ok" if not left else f"left {len(left)}")

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "once"
    if what == "stop": stop(sys.argv[2:])
    elif what == "gpu": gpu(float(sys.argv[2]) if len(sys.argv) > 2 else 2.0)
    else:
        e = Eye(); e.look(); time.sleep(.6)
        gap = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
        while True:
            try: print(json.dumps(e.look(), ensure_ascii=False), flush=True)
            except BrokenPipeError: break
            if what == "once": break
            time.sleep(gap)
