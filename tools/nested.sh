#!/usr/bin/env bash
# Песочница: вложенный Hyprland со своей шиной D-Bus, своим звуком и своими настройками оболочки.
# Живой сеанс, громкость и настройки пользователя не трогает.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
box="$XDG_RUNTIME_DIR/${TACTO_BOX:-tacto-sandbox}"; mkdir -p "$box/pw" "$box/config" "$box/state" "$box/cache"
export HYPRLAND_NO_SD_VARS=1 TACTO_SANDBOX=1
export TACTO_CONFIG_DIR="$box/config" TACTO_STATE_DIR="$box/state" TACTO_CACHE_DIR="$box/cache"
export PIPEWIRE_RUNTIME_DIR="$box/pw" PULSE_SERVER="unix:$box/pw/pulse/native"
export PULSE_RUNTIME_PATH="$box/pw/pulse"; mkdir -p "$box/pw/pulse"
unset HYPRLAND_INSTANCE_SIGNATURE PIPEWIRE_REMOTE
exec dbus-run-session -- bash -c '
  here="$1"
  pipewire -c "$here/tools/sandbox/pipewire.conf" & p1=$!
  sleep 0.4; XDG_STATE_HOME="$TACTO_STATE_DIR" wireplumber -p policy & p2=$!
  pipewire -c pipewire-pulse.conf & p3=$!
  trap "kill $p1 $p2 $p3 2>/dev/null" EXIT
  Hyprland --config "$here/hypr/nested.lua" & h=$!
  echo $h > "$TACTO_STATE_DIR/hyprland.pid"; wait $h
' _ "$here"
