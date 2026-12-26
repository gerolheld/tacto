#!/usr/bin/env python3
"""Все ли буквы четырёх языков и цифры есть в шрифтах assets/fonts. Без посторонних библиотек: читает таблицу cmap. Запуск: tools/gen/letters.py [файлы]"""
import glob, os, struct, sys
NEED = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюяІіЇїЄєҐґĄąĆćĘęŁłŃńÓóŚśŹźŻżABCXYZabcxyz0123456789%°:.,«»…"
def chars(path):
    d = open(path, "rb").read(); n = struct.unpack(">H", d[4:6])[0]; tab = {d[12 + 16 * i:16 + 16 * i]: struct.unpack(">II", d[20 + 16 * i:28 + 16 * i]) for i in range(n)}
    at = tab[b"cmap"][0]; out = set()
    for i in range(struct.unpack(">H", d[at + 2:at + 4])[0]):
        o = at + struct.unpack(">I", d[at + 8 + 8 * i:at + 12 + 8 * i])[0]; kind = struct.unpack(">H", d[o:o + 2])[0]
        if kind == 4:
            c = struct.unpack(">H", d[o + 6:o + 8])[0] // 2; g = lambda k: struct.unpack(f">{c}H", d[k:k + 2 * c]); end, start, delta, rng = g(o + 14), g(o + 16 + 2 * c), g(o + 16 + 4 * c), g(o + 16 + 6 * c)
            for s in range(c):
                for u in range(start[s], end[s] + 1):
                    if rng[s]: p = o + 16 + 6 * c + 2 * s + rng[s] + 2 * (u - start[s]); v = struct.unpack(">H", d[p:p + 2])[0] if p + 2 <= len(d) else 0; v = v and (v + delta[s]) & 65535
                    else: v = (u + delta[s]) & 65535
                    if v: out.add(u)
        elif kind == 12:
            for g in range(struct.unpack(">I", d[o + 12:o + 16])[0]): a, b, _ = struct.unpack(">III", d[o + 16 + 12 * g:o + 28 + 12 * g]); out.update(range(a, b + 1))
    return out
for f in sys.argv[1:] or sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fonts/*.ttf"))):
    miss = "".join(c for c in NEED if ord(c) not in chars(f)); print(("✓" if not miss else "✗"), os.path.basename(f), "нет: " + miss if miss else "")
