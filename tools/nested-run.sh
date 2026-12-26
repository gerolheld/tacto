#!/usr/bin/env bash
# Выполняет команду внутри песочницы: tools/nested-run.sh hyprctl monitors
set -euo pipefail
pid="$(cat "$XDG_RUNTIME_DIR/${TACTO_BOX:-tacto-sandbox}/state/hyprland.pid" 2>/dev/null || true)"
{ [ -n "$pid" ] && tr '\0' ' ' < "/proc/$pid/cmdline" | grep -q 'hypr/nested.lua'; } 2>/dev/null || pid=""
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
