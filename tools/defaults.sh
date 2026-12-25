#!/usr/bin/env bash
# Умолчания и сочетания клавиш под присмотром: обновление не должно двигать чужой стол.
#   tools/defaults.sh [check ФАЙЛ]  сравнить с tools/defaults.json или с другим снимком (зовёт tools/lint.sh)
#   tools/defaults.sh save    записать новый снимок, делается только при выпуске версии
cd "$(dirname "$0")/.." || exit 1
q=$(command -v qml6 || command -v qml || echo /usr/lib/qt6/bin/qml); f=tools/defaults.json; o=$(mktemp); trap 'rm -f "$o"' EXIT
ask() { env -u WAYLAND_DISPLAY -u DISPLAY -u QT_QPA_PLATFORMTHEME -u QT_STYLE_OVERRIDE QT_QPA_PLATFORM=offscreen QML_XHR_ALLOW_FILE_READ=1 QT_LOGGING_RULES='qml.debug=true' QT_FORCE_STDERR_LOGGING=1 QT_MESSAGE_PATTERN='%{message}' timeout 20 "$q" tools/gen/defaults.qml -- "$@" "$PWD"/styles/*/style.json "$PWD"/widgets/*/widget.json > "$o" 2>&1; }
# Сочетания клавиш: правка человека в keys.map привязана к исходному сочетанию, поэтому прежние не меняем, только добавляем новые
b=tools/binds.txt; lua_=$(command -v lua || command -v lua5.5 || command -v luajit)
binds() { env -u TACTO_CONFIG_DIR HOME=/nonexistent "$lua_" tools/gen/binds.lua; }
case "${1:-check}" in
  print) ask print; sed -n 's/^@//p' "$o";;
  save) ask print && grep -q '^@' "$o" && sed -n 's/^@//p' "$o" > $f && binds > "$o" && [ -s "$o" ] && cat "$o" > $b && echo "снимок записан";;
  check) rc=0; was="${2:-$PWD/$f}"; old="$(dirname "$was")/binds.txt"
      ask check "$was" || { rc=1
          echo "✗ умолчания: у тех, кто обновится, стол изменится сам. Подними VERSION в core/schema.js и впиши прежние значения в was"
          grep -q '^@' "$o" && sed -n 's/^@/  /p' "$o" || sed 's/^/  /' "$o"; }
      if [ -f "$old" ]; then
          binds > "$o" 2>&1 || { echo "✗ сочетания не прочитались"; cat "$o"; exit 1; }
          gone=$(cut -f1,2,4 "$old" | sort | comm -23 - <(cut -f1,2,4 "$o" | sort))
          [ -z "$gone" ] || { rc=1; echo "✗ сочетания: эти пропали или делают другое. У людей к ним привыкли руки и привязаны правки, оставь их и добавь новое рядом"; echo "$gone" | sed 's/^/  /'; }
      fi; exit $rc;;
esac
