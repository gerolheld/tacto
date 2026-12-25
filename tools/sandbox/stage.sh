#!/usr/bin/env bash
# Наполнить столы песочницы окнами, чтобы панель и док были видны в работе. Это всё kitty, под чужими классами: значки настоящие,
# сами программы не запускаются. Вызывать после tools/box sh.
cd "$(dirname "$0")/../.."; k() { # стол, класс, название, файл
  tools/box run hyprctl dispatch "hl.dsp.focus({ workspace = $1 })" >/dev/null
  tools/box run setsid kitty --config NONE -o background=#101010 -o font_size=10 --class "$2" -T "$3" sh -c "head -60 '$PWD/$4'; exec sleep 86400" >/dev/null 2>&1 < /dev/null & sleep 0.55; }
k 1 zen "Quickshell: документация" services/Widgets.qml
k 2 kitty "nvim Bar.qml" modules/bar/Bar.qml
k 2 org.kde.dolphin "Документы" shell.qml
k 4 org.telegram.desktop "Телеграм" services/Isle.qml
k 5 steam "Библиотека" services/Hypr.qml
k 5 discord "Общий канал" services/Notifs.qml
tools/box run hyprctl dispatch "hl.dsp.focus({ workspace = ${1:-3} })" >/dev/null
