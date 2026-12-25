#!/usr/bin/env bash
# Выполняет команду внутри песочницы: tools/nested-run.sh hyprctl monitors
set -euo pipefail
pid="$(pgrep -n -f -- '^Hyprland --config .*/hypr/nested.lua' || true)"
[ -n "$pid" ] || { echo "песочница не запущена" >&2; exit 1; }
for d in "$XDG_RUNTIME_DIR"/hypr/*/; do
    [ -f "$d/hyprland.lock" ] || continue
    { read -r lp; read -r lw; } < "$d/hyprland.lock" || true
    if [ "$lp" = "$pid" ]; then sig="$(basename "$d")"; way="$lw"; fi
done
[ -n "${sig:-}" ] || { echo "не нашёл сеанс для pid $pid" >&2; exit 1; }
while IFS= read -r -d '' kv; do
    case "$kv" in DBUS_SESSION_BUS_ADDRESS=*|TACTO_*=*|PIPEWIRE_*=*|PULSE_*=*) export "${kv?}";; esac
done < "/proc/$pid/environ"
export HYPRLAND_INSTANCE_SIGNATURE="$sig" WAYLAND_DISPLAY="$way"; unset DISPLAY
exec "$@"
