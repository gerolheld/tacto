#!/usr/bin/env bash
# Посмотреть tacto в окне. Закрыть: tools/try.sh stop
# С файлом вариантов внизу окна появится переключатель: tools/try.sh tools/sandbox/pick-panel.json
# TRY_WS=5 положит окно на пятый стол и не переключит на него
cd "$(dirname "$0")/.."
[ "${1:-}" = stop ] && { rm -f "$XDG_RUNTIME_DIR/tacto-sandbox/config/pick.json"; exec tools/box down; }
# Экран один, само окно. Песочница разработки со вторым экраном для показа не годится
tools/box run hyprctl monitors 2>/dev/null | grep -q tacto-test && { tools/box down >/dev/null; for i in $(seq 40); do tools/box run true 2>/dev/null || break; sleep 0.1; done; }
export TACTO_SCREEN=WAYLAND-1; P="$XDG_RUNTIME_DIR/tacto-sandbox/config/pick.json"; mkdir -p "${P%/*}"; rm -f "$P"; [ -f "${1:-}" ] && cp "$1" "$P"
rm -f "$XDG_RUNTIME_DIR/tacto-sandbox/state/updates.json"; tools/box up >/dev/null && tools/box sh 1 >/dev/null 2>&1; tools/box fakes "$PWD/tools/sandbox/cover.png" >/dev/null 2>&1; tools/box lyrics >/dev/null 2>&1
if grep -qs '"stage": true' "$P"; then tools/sandbox/stage.sh 3; elif grep -qs '"stage": "game"' "$P"; then tools/sandbox/stage-game.sh; else tools/box run hyprctl dispatch 'hl.dsp.focus({ workspace = 1 })' >/dev/null 2>&1; fi
w=$(hyprctl clients -j | jq -r '.[]|select(.class=="aquamarine")|.address' | head -1); ws=${TRY_WS:-$(hyprctl activeworkspace -j | jq .id)}
[ -n "$w" ] && hyprctl dispatch "hl.dsp.window.move({ window = 'address:$w', workspace = $ws, follow = $([ -n "${TRY_WS:-}" ] && echo false || echo true) })" >/dev/null
cat <<'T'
tacto открыта в окне. Наведи на него мышь. Вместо Super здесь Alt:
  Alt+R лаунчер        Alt+A быстрые настройки   Alt+X дашборд     Alt+I настройки
  Alt+V буфер          Alt+. эмодзи              Alt+C питание     Alt+S снимок области
  Alt+B док            Alt+N островок            Alt+1…9 столы     Alt+Enter терминал
  Alt+Tab обзор окон     Alt+G игровой оверлей   Alt+O окно поверх всего
Музыка и уведомления внутри поддельные, звук наружу не идёт. Настройки отдельные.
Закрыть: tools/try.sh stop
T
