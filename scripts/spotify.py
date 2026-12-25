#!/usr/bin/env python3
"""Spotify Web API: вход через браузер (OAuth с PKCE, без секрета) и запросы. Ответ всегда одна строка JSON.
Постоянный ключ лежит в системном хранилище паролей, часовой во временной папке сеанса. Документация прочитана 24.12.2026."""
import base64, hashlib, http.server, json, os, secrets, subprocess, sys, time, urllib.error, urllib.parse, urllib.request
BOX = os.environ.get("TACTO_SANDBOX") == "1"
ACC = os.environ.get("TACTO_SPOTIFY_ACC", "") if BOX else ""   # в песочнице говорим только с поддельным сервером
API = os.environ.get("TACTO_SPOTIFY_API", "") if BOX else ""
if not BOX: ACC, API = "https://accounts.spotify.com", "https://api.spotify.com/v1"
RUN = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "tacto-sandbox" if BOX else "tacto")
SCOPES = "user-library-read user-library-modify playlist-read-private user-read-playback-state user-modify-playback-state"
KEY = ["app", "tacto", "service", "spotify"]
class Fail(Exception):
    def __init__(self, text, relogin=False): super().__init__(text); self.relogin = relogin
def out(**k): print(json.dumps(k, ensure_ascii=False), flush=True)
def private(path, text):
    os.makedirs(os.path.dirname(path), 0o700, exist_ok=True)
    with os.fdopen(os.open(path + ".new", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: f.write(text)
    os.replace(path + ".new", path)
def read(path):
    try:
        with open(path) as f: return f.read()
    except OSError: return ""
def keep(tok):
    if BOX: private(RUN + "/spotify-refresh", tok); return
    if subprocess.run(["secret-tool", "store", "--label=tacto: вход в Spotify", *KEY], input=tok, text=True, capture_output=True).returncode: raise Fail("Вход не сохранился. Нужно хранилище паролей, например gnome-keyring")
def kept(): return read(RUN + "/spotify-refresh") if BOX else subprocess.run(["secret-tool", "lookup", *KEY], text=True, capture_output=True).stdout.strip()
def forget():
    for f in ("/spotify-token", "/spotify-refresh"):
        try: os.remove(RUN + f)
        except OSError: pass
    if not BOX: subprocess.run(["secret-tool", "clear", *KEY], capture_output=True)
def send(url, method="GET", data=None, head=None):
    if not url.startswith("http"): raise Fail("В песочнице вход выключен")
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data=data, method=method, headers=head or {}), timeout=12) as r:
            b = r.read(); return json.loads(b) if b[:1] in (b"{", b"[") else {}
    except urllib.error.HTTPError as e:
        try: d = json.loads(e.read())
        except ValueError: d = {}
        er = d.get("error"); why = er.get("message", "") if isinstance(er, dict) else er or ""
        if why == "invalid_grant": forget(); raise Fail("Вход устарел, войди заново", True)
        if why == "invalid_client": raise Fail("Spotify не узнал Client ID")
        if e.code == 401: raise Fail("Spotify не принял ключ")
        if e.code == 403: raise Fail("Spotify запретил: нужен Premium или разрешение")
        if e.code == 404: raise Fail("Нет активного устройства: включи Spotify")
        if e.code == 429: raise Fail("Слишком много запросов, подожди")
        raise Fail(f"Spotify ответил {e.code} {why}".strip())
    except (urllib.error.URLError, TimeoutError, OSError): raise Fail("Нет связи со Spotify")
def token(cid, form):
    t = send(ACC + "/api/token", "POST", urllib.parse.urlencode({"client_id": cid, **form}).encode(), {"Content-Type": "application/x-www-form-urlencoded"})
    if not t.get("access_token"): raise Fail("Spotify не выдал ключ")
    if t.get("refresh_token"): keep(t["refresh_token"])           # новый приходит не всегда, тогда годится прежний
    private(RUN + "/spotify-token", json.dumps({"t": t["access_token"], "until": time.time() + t.get("expires_in", 3600) - 60, "id": cid}))
    return t["access_token"]
def access(cid):
    try: c = json.loads(read(RUN + "/spotify-token"))
    except ValueError: c = {}
    if c.get("id") == cid and c.get("until", 0) > time.time(): return c["t"]
    r = kept()
    if not r: raise Fail("Сначала войди в Spotify", True)
    return token(cid, {"grant_type": "refresh_token", "refresh_token": r})
def api(cid, method, path, query=None, body=None):
    u = API + path + ("?" + urllib.parse.urlencode(query) if query else ""); h = {"Authorization": "Bearer " + access(cid)}
    if body is not None: h["Content-Type"] = "application/json"
    return send(u, method, json.dumps(body).encode() if body is not None else (b"" if method != "GET" else None), h)
DONE, STOP = {"ru": ("Готово, вкладку можно закрыть", "Вход отменён"), "uk": ("Готово, вкладку можна закрити", "Вхід скасовано"), "pl": ("Gotowe, możesz zamknąć tę kartę", "Logowanie anulowane"), "zh": ("完成，可以关闭此标签页", "登录已取消")}.get(os.environ.get("TACTO_LANG"), ("Done, you can close this tab", "Login cancelled"))
def login(cid):
    ver = secrets.token_urlsafe(64); state = secrets.token_urlsafe(16); got = {}
    class H(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            u = urllib.parse.urlparse(self.path); q = dict(urllib.parse.parse_qsl(u.query)); ok = u.path == "/callback" and secrets.compare_digest(q.get("state", ""), state)
            if ok: got.update(q)
            self.send_response(200 if ok else 404); self.send_header("Content-Type", "text/html; charset=utf-8"); self.end_headers()
            self.wfile.write(("<title>tacto</title><body style='background:#000;color:#fff;font:20px sans-serif;display:grid;place-items:center;height:90vh'>" + (DONE if ok and "code" in q else STOP)).encode())
        def log_message(self, *a): pass
    srv = http.server.HTTPServer(("127.0.0.1", 0), H); srv.timeout = 1; back = f"http://127.0.0.1:{srv.server_port}/callback"
    ch = base64.urlsafe_b64encode(hashlib.sha256(ver.encode()).digest()).rstrip(b"=").decode()
    url = ACC + "/authorize?" + urllib.parse.urlencode({"client_id": cid, "response_type": "code", "redirect_uri": back, "scope": SCOPES, "state": state, "code_challenge_method": "S256", "code_challenge": ch})
    if BOX:
        if not ACC: raise Fail("В песочнице вход выключен")
        subprocess.Popen(["curl", "-sL", url], stdout=subprocess.DEVNULL)
    else: subprocess.Popen(["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    end = time.time() + 180
    while not got and time.time() < end: srv.handle_request()
    if not got: raise Fail("Не дождался подтверждения в браузере")
    if "code" not in got: raise Fail("Вход отменён")
    token(cid, {"grant_type": "authorization_code", "code": got["code"], "redirect_uri": back, "code_verifier": ver}); return {"ok": True}
def pic(l): return l[-1]["url"] if l else ""
def song(t): return {"uri": t["uri"], "name": t["name"], "sub": ", ".join(a["name"] for a in t.get("artists", [])) or (t.get("show") or {}).get("name", ""), "pic": pic((t.get("album") or t).get("images") or [])}
def run(cmd, cid, a):
    if cmd == "login": return login(cid)
    if cmd == "logout": forget(); return {"ok": True}
    if cmd == "saved": return {"saved": api(cid, "GET", "/me/library/contains", {"uris": a[0]})[0]}
    if cmd in ("like", "unlike"): api(cid, "PUT" if cmd == "like" else "DELETE", "/me/library", {"uris": a[0]})
    elif cmd == "playlists": return {"items": [{"uri": p["uri"], "name": p["name"], "sub": str((p.get("items") or p.get("tracks") or {}).get("total", "")), "pic": pic(p.get("images") or [])} for p in api(cid, "GET", "/me/playlists", {"limit": 30})["items"] if p]}
    elif cmd == "queue": return {"items": [song(t) for t in api(cid, "GET", "/me/player/queue").get("queue", [])[:12]]}
    elif cmd == "devices": return {"items": [{"id": d["id"], "name": d["name"], "type": d.get("type", ""), "active": d.get("is_active", False)} for d in api(cid, "GET", "/me/player/devices").get("devices", []) if d.get("id")]}
    elif cmd == "search": return {"items": [song(t) for t in api(cid, "GET", "/search", {"q": a[0][:250], "type": "track", "limit": 5})["tracks"]["items"] if t]}
    elif cmd == "add": api(cid, "POST", "/me/player/queue", {"uri": a[0]})
    elif cmd == "device": api(cid, "PUT", "/me/player", body={"device_ids": [a[0]], "play": True})
    elif cmd == "track": api(cid, "PUT", "/me/player/play", body={"uris": [a[0]]})
    elif cmd == "context": api(cid, "PUT", "/me/player/play", body={"context_uri": a[0]})
    else: raise Fail("Неизвестная команда")
    return {"ok": True}
try: out(**run(sys.argv[1], sys.argv[2], sys.argv[3:]))
except Fail as e: out(error=str(e), relogin=e.relogin)
except (IndexError, KeyError, TypeError, ValueError) as e: out(error="Spotify ответил непонятно")
