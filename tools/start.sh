#!/usr/bin/env bash
# Запуск tacto. Распределитель памяти быстрее возвращает свободное: 220 МБ вместо 320. thp:never: без страниц по 2 МБ, они наполовину пустые, это ещё 12 МБ
export MALLOC_CONF="background_thread:true,narenas:2,dirty_decay_ms:1500,muzzy_decay_ms:0,thp:never"
# В песочнице работает своя копия кода, на живом столе всегда ~/.config/quickshell/tacto. Путём, а не именем (-c tacto):
# если у человека есть свой ~/.config/quickshell/shell.qml, Quickshell папки рядом с ним не видит
# Чужой шум в журнал не пишем: программы в трее без имени значка, ПК без Bluetooth, регистрация в портале. Свои ошибки остаются
Q="quickshell.dbus.properties.warning=false;quickshell.dbus.objectmanager.warning=false;qt.qpa.services.warning=false"
P="$HOME/.config/quickshell/tacto"; [ -z "${TACTO_SANDBOX:-}" ] || P="$(cd "$(dirname "$0")/.." && pwd)"
exec qs -p "$P" --no-color --log-rules "$Q" "$@"
