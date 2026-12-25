#!/usr/bin/env python3
"""Каких надписей нет в словарях assets/lang. Без ключей: список недостающего. Зовёт tools/lint.sh."""
import glob, json, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
RU = re.compile("[а-яёА-ЯЁ]")
STR = r'"((?:[^"\\]|\\.)*)"'
need = {}
def add(s, where):
    s = json.loads('"' + s + '"') if "\\" in s else s
    if RU.search(s): need.setdefault(s, where)
def read(p): return open(p, encoding="utf-8").read()
def files(*pats): return [f for p in pats for f in sorted(glob.glob(p, recursive=True))]
for f in files("shell.qml", "ui/**/*.qml", "modules/**/*.qml", "services/*.qml", "widgets/**/*.qml", "core/*.qml", "styles/**/*.qml"):
    for m in re.finditer(r"\bL\.t\(" + STR + r"\)", read(f)): add(m[1], f)
# Схема: подписи, пояснения, группы, варианты, причины отказа
s = read("core/schema.js").split("function prop(k)")
for m in re.finditer(r"\b(?:n|h|g|u): " + STR, s[0]): add(m[1], "core/schema.js")
for m in re.finditer(r"\[" + STR + r", " + STR + r"\]", s[0]): add(m[2], "core/schema.js")
for f in ("core/schema.js", "core/Settings.qml"):
    for m in re.finditer(r"why: " + STR + r"(?! \+)", read(f)): add(m[1], f)
for f in files("widgets/*/widget.json"):
    w = json.load(open(f)); [add(x, f) for x in (w["name"], w.get("about", ""))]
    for o in w.get("settings", []): [add(x, f) for x in [o["n"], o.get("h", "")] + [q[1] for q in o.get("o", [])]]
for f in files("presets/*.json", "styles/*/style.json"):
    w = json.load(open(f)); [add(w.get(k, ""), f) for k in ("name", "about")]
# Подписи действий на странице клавиш
k = read("services/keys.js")
for m in re.finditer(STR, k[k.index("var known"):]): add(m[1], "services/keys.js")
for f, pat in (("hypr/live.lua", r'put\([^\n]*?, ' + STR + r","), ("hypr/live.lua", r"description = " + STR), ("hypr/base/config/binds.lua", r"description = " + STR), ("scripts/spotify.py", r"Fail\(" + STR), ("scripts/spotify.py", r"error=" + STR), ("scripts/engine.py", r"fail\(" + STR), ("scripts/engine.py", r'"error", ' + STR)):
    for m in re.finditer(pat, read(f)): add(m[1], f)
for m in re.finditer(STR + r"(?:, hl| \.\. d)", read("hypr/live.lua")): add(m[1], "hypr/live.lua")
for w in ("Русский", "Українська"): need.pop(w, 0)        # языки называются на самих себе
bad = 0
for lang in ("uk", "en", "pl", "zh"):
    d = json.load(open(f"assets/lang/{lang}.json", encoding="utf-8"))
    miss = [w for w in need if not d.get(w)]
    if miss: bad = 1; print(f"✗ перевод {lang}: нет {len(miss)}")
    if miss and (lang == "en" or "-v" in sys.argv): print("\n".join(f"  {need[w]}: {w}" for w in miss))
sys.exit(bad)
