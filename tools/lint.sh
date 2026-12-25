#!/usr/bin/env bash
# Проверка перед коммитом: зашитые цвета, радиусы, длительности и шрифты в modules/ и ui/, затем qmllint.
cd "$(dirname "$0")/.."; bad=0
chk() { r=$(grep -rnE "$2" ui modules services widgets --include=*.qml 2>/dev/null | grep -vE '// *тема:ok'); [ -n "$r" ] && { echo "✗ $1"; echo "$r" | cut -c1-170; bad=1; }; }
chk "цвет числом" '#[0-9a-fA-F]{6,8}"|"#[0-9a-fA-F]{3}"|Qt\.(rgba|hsla|hsva)\( *[0-9.]+ *,'
chk "цвет именем" '[cC]olor: *"[a-z]+"'
chk "радиус числом" '\b(radius|topLeftRadius|topRightRadius|bottomLeftRadius|bottomRightRadius): *[2-9][0-9]*( |;|$)'
chk "длительность числом" 'duration: *[0-9]+'
chk "шрифт строкой" 'font\.family: *"'
chk "толщина рамки числом" 'border\.width: *[2-9]'
T="${XDG_RUNTIME_DIR:-/tmp}/tacto-lint"; mkdir -p "$T/qs"
# qmllint не знает модулей qs.*, поэтому собираем ему описание папок
while read -r d; do
  d=${d#./}; m="$T/qs/$d"; mkdir -p "$m"; { echo "module qs.${d//\//.}"; for f in "$d"/*.qml; do n=$(basename "$f" .qml); [[ $n =~ ^[A-Z] ]] || continue; ln -sf "$PWD/$f" "$m/$n.qml"; grep -q '^pragma Singleton' "$f" && echo "singleton $n 1.0 $n.qml" || echo "$n 1.0 $n.qml"; done; } > "$m/qmldir"
  for f in "$d"/*.js; do [ -f "$f" ] && ln -sf "$PWD/$f" "$m/"; done
done < <(find core services ui modules -name '*.qml' -printf '%h\n' 2>/dev/null | sort -u)
rm -f "$T"/qs/ui/Zz.qml
out=$(find core services ui modules widgets shell.qml -name '*.qml' -print0 2>/dev/null | xargs -0 -P 6 -n 10 /usr/lib/qt6/bin/qmllint -I "$T" --unqualified disable 2>&1 | grep -E '^(Warning|Error)|^Unknown' | grep -vE 'not declared as singleton|^Warning: core/.*missing-property|is listed as component|PanelWindow is not creatable|PostReloadHook|GlobalShortcut is used|Type Key is used|Type margins is used|^Warning: services/.*missing-property' | cut -c1-200)
[ -n "$out" ] && { echo "✗ qmllint: $(echo "$out" | wc -l)"; echo "$out" | head -${1:-25}; bad=1; }
tools/defaults.sh || bad=1
python3 tools/langs.py || bad=1
[ $bad = 0 ] && echo "✓ проверка чистая"
exit $bad
