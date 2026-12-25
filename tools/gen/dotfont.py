#!/usr/bin/env python3
"""Снимает с Matrix Sans (OFL) сетку 5x7 и пишет её таблицей для точечных экранов."""
import json, os
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.join(here, "../..")
path = os.path.join(root, "assets/fonts/MatrixSans-Regular.ttf")
chars = "0123456789:.,-+%°/!?*#()<>=_ ABCDEFGHIJKLMNOPQRSTUVWXYZАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
SZ = 80  # кегль, при котором одна точка шрифта равна 8 пикселям
f = ImageFont.truetype(path, SZ); out = {}
for c in chars:
    adv = round(f.getlength(c) / 8)
    im = Image.new("L", (adv * 8 + 32, 140), 0); ImageDraw.Draw(im).text((8, 20), c, font=f, fill=255)
    top = 20 + 24  # верх заглавной буквы
    g = lambda x, r: im.getpixel((8 + x * 8 + 4 + OFF, top + r * 8 + 4)) > 127
    OFF = 0
    cols = range(-1, adv + 2)
    rows = [["1" if g(x, r) else "0" for x in cols] for r in range(-2, 9)]
    used = [i for i in range(len(rows[0])) if any(r[i] == "1" for r in rows)]
    l, h = (used[0], used[-1] + 1) if used else (0, 2)
    rows = ["".join(r[l:h]) for r in rows]
    up, body, low = rows[:2], rows[2:9], rows[9:]
    out[c] = {"w": h - l, "r": body, **({"t": up} if any("1" in x for x in up) else {}), **({"b": low} if any("1" in x for x in low) else {})}
open(os.path.join(root, "ui/dotfont.js"), "w").write(".pragma library\n// Создано tools/gen/dotfont.py. Рисунок знаков снят со шрифта Matrix Sans.\n// Copyright 2026 The Matrix Sans Project Authors (https://github.com/FriedOrange/MatrixSans), SIL Open Font License 1.1: assets/fonts/OFL-MatrixSans.txt\nvar font = " + json.dumps(out, ensure_ascii=False, separators=(",", ":")) + ";\n")
print("знаков", len(out))
for c in "8AЖ:Й":
    print(c, out[c]["w"]); print("\n".join(x.replace("0", "·").replace("1", "█") for x in out[c].get("t", []) + out[c]["r"]))
