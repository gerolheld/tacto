#!/usr/bin/env bash
# Ложная игра на весь экран и три программы со звуком в ложные колонки, для показа оверлея. Вызывать после tools/box sh. Звук наружу не идёт
cd "$(dirname "$0")/../.."; B="$XDG_RUNTIME_DIR/${TACTO_BOX:-tacto-sandbox}"
G="Игра" M="Музыка" T="Разговор" V="Видео"; [ "${DEMO:-}" = en ] && { G="Game"; M="Music"; T="Voice chat"; V="Video"; }      # DEMO=en: английские снимки README
tools/box run hyprctl dispatch "hl.dsp.focus({ workspace = 3 })" >/dev/null
tools/box run setsid kitty --config NONE -o background=#101010 -o confirm_os_window_close=0 --class zen -T "$V" sh -c "head -60 '$PWD/shell.qml'; exec sleep 86400" >/dev/null 2>&1 < /dev/null & sleep 1
tools/box run setsid mpv --no-config --no-audio --wayland-app-id=steam_app_1 --title="$G" --fs --loop av://lavfi:gradients=s=1280x720:speed=0.008:n=3:c0=0x16324f:c1=0x6b3a5b:c2=0xd98a5b >/dev/null 2>&1 < /dev/null &
for n in "$G" "$M" "$T"; do
  tools/box run setsid mpv --no-config --no-video --ao=pulse --loop --audio-client-name="$n" av://lavfi:sine=frequency=180:duration=3600 >/dev/null 2>&1 < /dev/null &
done
for t in "Первая строка из буфера" "https://example.com/длинная/ссылка/для/примера" "ещё одна копия"; do tools/box run wl-copy -- "$t" >/dev/null 2>&1 < /dev/null; sleep 0.4; done
