#!/usr/bin/env python3
"""Собирает assets/emoji.json из данных Unicode (лицензия в assets/LICENSE-UNICODE.txt): emoji.py ПАПКА

В папке нужны emoji-test.txt (unicode.org/Public/emoji/16.0) и аннотации CLDR из github.com/unicode-org/cldr-json:
annotations/ru и annotations/en под именами ru.json и en.json, annotationsDerived/ru под именем ru-derived.json.
"""
import json, os, re, sys
if len(sys.argv) != 2: raise SystemExit(__doc__)
here = os.path.dirname(os.path.abspath(__file__)); src = sys.argv[1] + "/"
ru = json.load(open(src + "ru.json"))["annotations"]["annotations"]
ru.update(json.load(open(src + "ru-derived.json"))["annotationsDerived"]["annotations"])
en = json.load(open(src + "en.json"))["annotations"]["annotations"]
names = {"Smileys & Emotion": ["Лица", "emoji"], "People & Body": ["Люди", "user"], "Animals & Nature": ["Природа", "leaf"], "Food & Drink": ["Еда", "cup"], "Travel & Places": ["Места", "globe"], "Activities": ["Игры", "game"], "Objects": ["Вещи", "clock"], "Symbols": ["Знаки", "bolt"], "Flags": ["Флаги", "star"]}
out, cur = [], None
for line in open(src + "emoji-test.txt", encoding="utf-8"):
    if line.startswith("# group:"):
        g = line.split(":", 1)[1].strip(); cur = None
        if g in names: cur = {"n": names[g][0], "i": names[g][1], "l": []}; out.append(cur)
        continue
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E([\d.]+) (.+)", line)
    if not m or not cur or float(m[3]) > 16 or any(0x1F3FB <= int(c, 16) <= 0x1F3FF for c in m[1].split()): continue
    e = m[2]; k = e if e in ru else e.replace("\ufe0f", ""); r = ru.get(k, {}); w = en.get(k, {})
    name = (r.get("tts") or [m[4]])[0]
    words = [x for x in dict.fromkeys((r.get("default") or []) + [m[4]] + (w.get("default") or [])[:6]) if x != name]
    cur["l"].append([e, name, " ".join(words).lower()])
json.dump(out, open(here + "/../../assets/emoji.json", "w"), ensure_ascii=False, separators=(",", ":"))
print([(g["n"], len(g["l"])) for g in out])
