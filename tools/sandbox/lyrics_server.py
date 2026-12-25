#!/usr/bin/env python3
"""Поддельный lrclib для песочницы. «Ночной поезд» с временем, «Signal» без времени и только через поиск, остального нет."""
import json, os, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
W = ["За окном огни", "бегут по стеклу,", "и город из точек остался внизу.", "", "Колёса считают мосты <и столбы>,", "а я считаю окна, где ещё не спят, где чайник и лампа, и чей-то халат.", "Ночной поезд,", "ночной поезд."]
if os.environ.get("DEMO"): W[4] = "Колёса считают мосты,"   # снимки README: без проверочных скобок
if os.environ.get("DEMO") == "en": W = ["Lights in the window", "run down the glass,", "a city of dots is staying below.", "", "The wheels count the bridges,", "and I count the windows still awake.", "Night train,", "night train."]
sync = "\n".join(f"[{(i * 4) // 60:02}:{(i * 4) % 60:02}.50] {W[i % 8]}" for i in range(50))
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        u = urlparse(self.path); t = parse_qs(u.query).get("track_name", [""])[0]; print(self.path, flush=True)
        r = {"duration": 214, "syncedLyrics": sync, "plainLyrics": ""} if t in ("Ночной поезд", "Night train") else None
        if u.path.endswith("search"): r = [{"duration": 251, "syncedLyrics": None, "plainLyrics": "\n".join(W * 3)}] if t == "Signal" else []
        b = json.dumps(r if r is not None else {"code": 404}).encode(); self.send_response(200 if r is not None else 404); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
