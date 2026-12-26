#!/usr/bin/env bash
# Набор окон для проверки обзора. tools/box run tools/sandbox/windows.sh [off]
[ "${TACTO_SANDBOX:-}" = 1 ] || { echo "только внутри песочницы" >&2; exit 1; }
for p in $(hyprctl clients -j | jq '.[]|select(.initialTitle|startswith("проба ")).pid'); do kill "$p"; done; [ "${1:-}" = off ] && exit 0
T='while :; do date +%T.%N; sleep .04; done'
mk() { hyprctl eval "hl.exec_cmd([[kitty --config NONE -o confirm_os_window_close=0 -o background=$3 -o font_size=${5:-13} --class ${6:-kitty} --title 'проба $1' sh -c '$4']], { workspace = '$2 silent' $7 })" >/dev/null; sleep .28; }
mk Код 1 '#1d2a3a' "$T"; mk Почта 1 '#3a2a1d' 'cat /etc/os-release; sleep 9000' 15; mk Музыка 1 '#203a24' 'ls /usr/bin | head -200; sleep 9000'
mk Калькулятор 1 '#3a1d30' 'echo 42; sleep 9000' 30 org.kde.kcalc ', float = true, size = { 420, 520 }, move = { 1300, 420 }'
mk Браузер 2 '#1d3a3a' "$T" 16 firefox; mk Документ 2 '#38381d' 'cat /etc/fstab; sleep 9000'
mk Чат 3 '#2a1d3a' "$T" 14 org.telegram.desktop; mk Фильм 5 '#101010' "$T" 40 mpv
for a in $(hyprctl clients -j | jq -r '.[]|select(.fullscreen==1).address'); do hyprctl eval "hl.dispatch(hl.dsp.window.fullscreen({ mode = 1, window = 'address:$a' }))" >/dev/null; done
