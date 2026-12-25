#!/usr/bin/env python3
"""Поддельный Spotify для песочницы: вход с проверкой PKCE и нужные адреса Web API. Наружу ничего не уходит."""
import base64, hashlib, http.server, json, os, sys, urllib.parse
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
S = {"code": {}, "liked": set(), "refresh": "R1", "queue": 3}
def track(i, n): return {"uri": f"spotify:track:{'4uLU6hMCjMI75M1A2tKUQ' + 'CDEFGH'[i % 6]}", "name": n, "artists": [{"name": "Поддельный исполнитель"}], "album": {"images": []}}
class H(http.server.BaseHTTPRequestHandler):
    def go(self):
        u = urllib.parse.urlparse(self.path); q = dict(urllib.parse.parse_qsl(u.query)); n = int(self.headers.get("Content-Length") or 0); b = self.rfile.read(n).decode(); p = u.path
        print(self.command, p, q if p != "/authorize" else "", b if p != "/api/token" else urllib.parse.parse_qs(b).get("grant_type"), flush=True)
        if p == "/authorize":
            assert q["code_challenge_method"] == "S256" and q["redirect_uri"].startswith("http://127.0.0.1:") and q["response_type"] == "code"
            S["code"]["C1"] = q; self.send_response(302); self.send_header("Location", q["redirect_uri"] + "?" + urllib.parse.urlencode({"code": "C1", "state": q["state"]})); self.end_headers(); return
        if p == "/api/token":
            f = dict(urllib.parse.parse_qsl(b))
            if f["grant_type"] == "authorization_code":
                a = S["code"].pop(f["code"], None); ok = a and a["redirect_uri"] == f["redirect_uri"] and a["client_id"] == f["client_id"] and base64.urlsafe_b64encode(hashlib.sha256(f["code_verifier"].encode()).digest()).rstrip(b"=").decode() == a["code_challenge"]
                return self.js(200, {"access_token": "A1", "token_type": "Bearer", "expires_in": 3600, "refresh_token": S["refresh"]}) if ok else self.js(400, {"error": "invalid_grant"})
            return self.js(200, {"access_token": "A1", "expires_in": 3600}) if f["refresh_token"] == S["refresh"] else self.js(400, {"error": "invalid_grant"})
        if self.headers.get("Authorization") != "Bearer A1": return self.js(401, {"error": {"status": 401, "message": "Invalid access token"}})
        k = (self.command, p)
        if k == ("GET", "/v1/me/library/contains"): return self.js(200, [x in S["liked"] for x in q["uris"].split(",")])
        if k == ("PUT", "/v1/me/library"): S["liked"].add(q["uris"]); return self.js(200)
        if k == ("DELETE", "/v1/me/library"): S["liked"].discard(q["uris"]); return self.js(200)
        if k == ("GET", "/v1/me/playlists"): return self.js(200, {"items": [{"uri": "spotify:playlist:1", "name": "Для работы", "items": {"total": 48}, "images": []}, {"uri": "spotify:playlist:2", "name": "Ночь", "items": {"total": 17}, "images": []}]})
        if k == ("GET", "/v1/me/player/queue"): return self.js(200, {"currently_playing": None, "queue": [track(i, f"Трек из очереди {i + 1}") for i in range(S["queue"])]})
        if k == ("GET", "/v1/me/player/devices"): return self.js(200, {"devices": [{"id": "d1", "name": "Этот компьютер", "type": "Computer", "is_active": True}, {"id": "d2", "name": "Телефон", "type": "Smartphone", "is_active": False}]})
        if k == ("GET", "/v1/search"): return self.js(200, {"tracks": {"items": [track(i, q["q"] + f", находка {i + 1}") for i in range(int(q["limit"]))]}}) if int(q["limit"]) <= 10 else self.js(400, {"error": {"message": "Invalid limit"}})
        if k == ("POST", "/v1/me/player/queue"): S["queue"] += 1; return self.js(204)
        if k in (("PUT", "/v1/me/player"), ("PUT", "/v1/me/player/play")): return self.js(204)
        self.js(404, {"error": {"message": "нет такого адреса"}})
    do_GET = do_PUT = do_POST = do_DELETE = go
    def js(self, code, d=None):
        self.send_response(code); b = json.dumps(d).encode() if d is not None else b""; self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
