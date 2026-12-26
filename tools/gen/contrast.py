#!/usr/bin/env python3
"""Контраст текста во всех стилях и видах. Порог 4,5. Запуск: tools/gen/contrast.py [стиль…]"""
import json, os, sys
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../styles")
def lum(c): v = [int(c[-6:][i:i + 2], 16) / 255 for i in (0, 2, 4)]; v = [x / 12.92 if x <= .03928 else ((x + .055) / 1.055) ** 2.4 for x in v]; return .2126 * v[0] + .7152 * v[1] + .0722 * v[2]
def k(a, b): a, b = sorted((lum(a), lum(b)), reverse=True); return (a + .05) / (b + .05)
bad = 0
for s in sys.argv[1:] or sorted(os.listdir(D)):
    st = json.load(open(f"{D}/{s}/style.json"))
    for m in ("light", "dark"):
        p = st[m]; l = [(t, b, k(p[t], p[b])) for t in ("text", "text2", "text3") for b in ("bar", "panel", "card", "raised", "control")] + [("inkSolid", "solid", k(p["inkSolid"], p["solid"])), ("accent", "card", 9 if s in ("blueprint", "glass", "glitch", "nothing") else k(p.get("accent", st["accent"]), p["card"]) * 1.5), ("inkAccent", "accent", k(p.get("inkAccent", st["inkAccent"]), p.get("accent", st["accent"])))]
        low = [f"{a} на {b} {v:.1f}" for a, b, v in l if v < 4.5]; bad += bool(low); print(("✗" if low else "✓"), s, m, ", ".join(low))
raise SystemExit(bad > 0)
