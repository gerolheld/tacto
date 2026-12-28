#!/usr/bin/env bash
# Установка tacto, оболочки рабочего стола для Hyprland. / Installs tacto, a desktop shell for Hyprland.
#   ./install.sh             всё покажет, спросит и поставит / shows the plan, asks, installs
#   ./install.sh --dry-run   только показать, что будет сделано / only show the plan
#   ./install.sh --yes       принять ответы по умолчанию / accept the defaults
# Root не нужен, sudo только для пакетов. Перед правкой файла делается копия, при ошибке всё возвращается. / No root, sudo only for packages. Files are copied before any change, and an error undoes everything.
set -Eeuo pipefail
# Где лежит этот файл. Узнаём снаружи main: внутри функции bash и для скрипта из трубы называет источник,
# и установка через curl брала бы файлы из папки, где стоит человек, а не с GitHub
SELF="${BASH_SOURCE[0]:-}"

main() {
    local arg here="" tmp=""
    for arg in "$@"; do case "$arg" in
        --dry-run|-n) DRY=1;; --yes|-y) YES=1;;
        *) if [ -f "$SELF" ]; then sed -n '2,6s/^# \{0,1\}//p' "$SELF"; fi; [ "$arg" = --help ] || [ "$arg" = -h ]; exit;;
    esac; done
    # Скрипт пришёл по трубе или лежит один: скачать остальное и продолжить оттуда
    [ -z "$SELF" ] || here="$(cd "$(dirname "$SELF")" && pwd)"
    if [ -z "$here" ] || [ ! -f "$here/tools/setup/lib.sh" ]; then
        [ "$(id -u)" != 0 ] || { echo "Не от root / not as root" >&2; exit 1; }
        local src="${TACTO_SOURCE:-https://github.com/gerolheld/tacto/archive/refs/heads/main.tar.gz}" next
        tmp="$(mktemp -d)"; echo "tacto: $src"
        if [ -d "$src" ]; then rm -rf -- "$tmp"; src="$(cd "$src" && pwd)"; [ -f "$src/tools/setup/lib.sh" ] || { echo "В этой папке не tacto / this folder is not tacto" >&2; exit 1; }; exec bash "$src/install.sh" "$@"; fi
        if [ -f "$src" ]; then cp -- "$src" "$tmp/t.tar.gz"; else curl -fsSL --proto '=https' --retry 2 -o "$tmp/t.tar.gz" "$src" || { rm -rf -- "$tmp"; echo "Не скачалось. Проверь сеть. / Download failed." >&2; exit 1; }; fi
        tar xzf "$tmp/t.tar.gz" -C "$tmp" --no-same-owner 2>/dev/null || true; next="$(find "$tmp" -maxdepth 2 -name install.sh | head -1)"
        [ -n "$next" ] && [ -f "$(dirname "$next")/tools/setup/lib.sh" ] && [ -f "$(dirname "$next")/shell.qml" ] || { rm -rf -- "$tmp"; echo "В архиве не tacto / this archive is not tacto" >&2; exit 1; }
        local rc=0; bash "$next" "$@" || rc=$?; rm -rf -- "$tmp"; exit "$rc"
    fi
    SRC="$here"; . "$SRC/tools/setup/lib.sh"
    basic; is_tree "$SRC" || die "Папка $SRC неполная, скачай tacto заново" "$SRC is incomplete, download tacto again"
    printf '%stacto %s%s\n' "$B" "$(version_in "$SRC")" "$N"
    [ -z "$DRY" ] || say "Пробный прогон: ничего не меняю." "Dry run: nothing will be changed."
    hardware; packages; engines; config_plan; clashes; choices; plan
    if [ -n "$DRY" ]; then say $'\nЭто был пробный прогон, ничего не изменилось.' $'\nThis was a dry run, nothing was changed.'; exit 0; fi
    ask $'\nСтавить?' $'\nInstall?' "${YES:+1}" || { say "Ничего не изменено." "Nothing was changed."; exit 0; }
    apply
}

# --- Что за компьютер -------------------------------------------------------
hardware() {
    local gpu=() v; NVIDIA=""; LAPTOP=""
    for v in $(cat /sys/class/drm/card*/device/vendor 2>/dev/null | sort -u); do case "$v" in 0x8086) gpu+=(Intel);; 0x1002) gpu+=(AMD);; 0x10de) gpu+=(NVIDIA); [ -e /proc/driver/nvidia/version ] && NVIDIA=1;; esac; done
    ls /sys/class/power_supply/BAT* >/dev/null 2>&1 && LAPTOP=1
    HYPRV="$(hypr_version)"; QSV="$(qs_version)"
    ONLY_NVIDIA=""; [ -z "$NVIDIA" ] || [ "${#gpu[@]}" != 1 ] || ONLY_NVIDIA=1
    head_ "Компьютер" "This computer"
    item "$(t "Видеокарта" "Graphics"): ${gpu[*]:-?}"
    item "$([ -n "$LAPTOP" ] && t "Ноутбук: будут заряд и яркость экрана" "Laptop: battery and screen brightness are shown" || t "Настольный компьютер" "Desktop computer")"
    item "Hyprland ${HYPRV:-$(t "не установлен" "not installed")}, Quickshell ${QSV:-$(t "не установлен" "not installed")}"
}

# --- Пакеты -----------------------------------------------------------------
packages() {
    local c
    ADD=(); EXTRA=(); NOTES=()
    if command -v pacman >/dev/null; then
        deps
        ! has pulseaudio || warn "У тебя PulseAudio. Громкость в tacto работает только через PipeWire (пакет pipewire-pulse), сам я его не меняю." "You use PulseAudio. Volume in tacto needs PipeWire (pipewire-pulse), I will not replace it for you."
        has networkmanager || NOTES+=("$(t "Сетью у тебя управляет не NetworkManager: tacto покажет, есть ли сеть, но список Wi-Fi будет пуст" "Your network is not run by NetworkManager: tacto shows whether you are online, but the Wi-Fi list stays empty")")
        mapfile -t ADD < <(pacman -T "${NEED[@]}" || true)
        mapfile -t EXTRA < <(pacman -T "${MORE[@]}" || true)
        head_ "Пакеты" "Packages"
        if [ ${#ADD[@]} = 0 ]; then item "Всё нужное уже стоит" "Everything needed is already installed"; else item "Не хватает: ${ADD[*]}" "Missing: ${ADD[*]}"; fi
        for c in "${NOTES[@]}"; do printf '  • %s\n' "$c"; done
        if [ ${#EXTRA[@]} -gt 0 ]; then
            item "По желанию: ${EXTRA[*]} (swappy правит снимки, gpu-screen-recorder пишет экран, slurp выбирает область записи, pacman-contrib считает обновления для виджета, ddcutil меняет яркость монитора, gnome-keyring хранит вход в Spotify, thunar открывает папки)" "Optional: ${EXTRA[*]} (swappy edits screenshots, gpu-screen-recorder records the screen, slurp picks the area, pacman-contrib counts updates for the widget, ddcutil changes monitor brightness, gnome-keyring keeps the Spotify sign-in, thunar opens folders)"
            ask "Поставить и дополнительные?" "Install the optional ones too?" 1 || EXTRA=()
        fi
        ADD+=("${EXTRA[@]}")
        # Hyprland может стоять, но быть старым
        if [ -n "$HYPRV" ] && ! at_least "$HYPRV" 0.57; then die "Hyprland $HYPRV старый, нужен 0.57 или новее. Обнови систему (sudo pacman -Syu) и запусти снова." "Hyprland $HYPRV is too old, 0.57 or newer is needed. Update the system (sudo pacman -Syu) and run this again."; fi
        if [ -n "$QSV" ] && ! at_least "$QSV" 0.3; then die "Quickshell $QSV старый, нужен 0.3 или новее. Обнови систему (sudo pacman -Syu) и запусти снова." "Quickshell $QSV is too old, 0.3 or newer is needed. Update the system (sudo pacman -Syu) and run this again."; fi
    else
        # Не Arch: сами пакеты не ставим, говорим, чего нет
        head_ "Программы" "Programs"
        local miss=()
        [ -n "$HYPRV" ] || die "Нет Hyprland. Поставь версию 0.57 или новее по инструкции wiki.hypr.land и запусти снова. Сам я ставлю пакеты только на Arch Linux и производных." "Hyprland is not installed. Install 0.57 or newer (see wiki.hypr.land) and run this again. Packages are only installed automatically on Arch Linux and derivatives."
        at_least "$HYPRV" 0.57 || die "Hyprland $HYPRV старый: tacto использует настройки на Lua, нужен 0.57 или новее." "Hyprland $HYPRV is too old: tacto uses Lua configs, 0.57 or newer is needed."
        [ -n "$QSV" ] || die "Нет Quickshell. Поставь версию 0.3 или новее: quickshell.org/docs, раздел Install." "Quickshell is not installed. Install 0.3 or newer: quickshell.org/docs, Install section."
        at_least "$QSV" 0.3 || die "Quickshell $QSV старый, нужен 0.3 или новее." "Quickshell $QSV is too old, 0.3 or newer is needed."
        for c in grim magick wl-copy cliphist hyprpicker notify-send cava curl python3 xdg-open xdg-user-dir gsettings gtk-launch ip lspci pgrep kitty secret-tool nmcli wpctl slurp gpu-screen-recorder; do command -v "$c" >/dev/null || miss+=("$c"); done
        if [ ${#miss[@]} = 0 ]; then item "Всё нужное есть" "Everything needed is there"; else
            warn "Не нашёл: ${miss[*]}. Поставь их сам, без них часть кнопок не сработает." "Not found: ${miss[*]}. Install them yourself, some buttons will not work without them."; fi
        emoji_font || warn "Не нашёл шрифта с эмодзи: выбор эмодзи будет из пустых квадратов. Поставь Noto Color Emoji." "No emoji font found: the emoji picker will show empty boxes. Install Noto Color Emoji."
        file_portal || warn "Нет портала с выбором файлов: в браузере не откроется окно выбора файла. Поставь xdg-desktop-portal-gtk." "No portal with a file chooser: file dialogs in browsers will not open. Install xdg-desktop-portal-gtk."
        vault || warn "Не нашёл хранилища паролей. Без него не сохранится вход в Spotify: поставь gnome-keyring или другое с поддержкой Secret Service." "No password store found. The Spotify sign-in will not be saved without one: install gnome-keyring or another Secret Service provider."
    fi
}
engines() { # живые обои не нужны большинству, поэтому по умолчанию «нет»
    ENGINE=""; [ -z "$DRY$YES" ] && [ ! -d "$CONF/engine/app" ] && [ "$(uname -m)" = x86_64 ] || return 0
    head_ "По желанию" "Optional"
    say "Живые обои из Wallpaper Engine: сторонний движок waywallen, 217 МБ с GitHub, 560 МБ на диске. Поставить можно и потом." "Live Wallpaper Engine wallpapers: the third-party waywallen engine, 217 MB from GitHub, 560 MB on disk. You can add it later."
    ask "Поставить движок живых обоев?" "Install the live wallpaper engine?" && ENGINE=1 || true
}

# --- Настройки Hyprland -----------------------------------------------------
plain() { grep -vE '^-- (-- )*--$|AUTOGENERATED|EDIT THIS CONFIG|autogenerated *=|^\s*$' "$1"; }
hooked() { grep -qE '^[^-]*tacto/hypr' "$HYPR/hyprland.lua" 2>/dev/null; }      # закомментированная строка не считается
config_plan() { # HOW: linked | line | base
    HOW=line; WHYBASE=""; LAYOUT=us; VARIANT=""; OPTIONS=""; ERR0=""
    if [ -f "$HYPR/hyprland.lua" ]; then
        if hooked; then HOW=linked
        elif [ -f /usr/share/hypr/hyprland.lua ] && [ "$(plain "$HYPR/hyprland.lua")" = "$(plain /usr/share/hypr/hyprland.lua)" ]; then HOW=base; WHYBASE=example; fi
    else HOW=base; [ ! -f "$HYPR/hyprland.conf" ] || WHYBASE=conf; fi
    # Файл может быть только для чтения: NixOS, home-manager и подобное
    if [ "$HOW" != linked ] && [ -e "$HYPR/hyprland.lua" ] && [ ! -w "$HYPR/hyprland.lua" ]; then
        die "~/.config/hypr/hyprland.lua только для чтения. Добавь в его конец эту строку сам и запусти снова: $LINE" "~/.config/hypr/hyprland.lua is read-only. Add this line to its end yourself and run this again: $LINE"; fi
    # tacto уже стоит и работает, а здесь другая версия: это обновление, у него своя копия настроек, проверка и откат
    UPD=""; if [ "$HOW" = linked ] && is_tree "$LINK" && one_session && [ -n "$(shell_pids)" ] && [ "$(tree_id "$SRC")" != "$(basename "$(readlink -f "$LINK")")" ]; then UPD=1; fi
    if [ "$HOW" != base ]; then own_errors; return 0; fi
    head_ "Настройки Hyprland" "Hyprland config"
    case "$WHYBASE" in
        example) say "У тебя стоит заготовка, которую Hyprland создал сам, её никто не менял." "You have the sample config that Hyprland generated, unchanged.";;
        conf) say "У тебя hyprland.conf. С версии 0.57 Hyprland его не читает, ему нужен hyprland.lua. Твой файл я не трону, но перенести его сам не могу." "You have hyprland.conf. Since 0.57 Hyprland does not read it, it needs hyprland.lua. Your file stays as it is, but I cannot convert it.";;
        *) say "Настроек Hyprland ещё нет." "There is no Hyprland config yet.";;
    esac
    if ! ask "Положить готовый базовый конфиг от tacto (окна, столы, звук, программы)?" "Install the ready base config from tacto (windows, workspaces, sound, programs)?" 1; then
        if [ -f "$HYPR/hyprland.lua" ]; then HOW=line; own_errors; return 0; fi
        die "Без hyprland.lua подключить tacto некуда. Создай его и запусти снова." "There is no hyprland.lua to hook tacto into. Create it and run this again."
    fi
    # Раскладка клавиатуры: из системы, иначе по языку
    local x; x="$(localectl status 2>/dev/null || true)"; got() { printf '%s\n' "$x" | sed -n "s/^ *X11 $1: *//p" | head -1 | tr -cd 'a-zA-Z0-9_:,()-'; }
    LAYOUT="$(got Layout)"; VARIANT="$(got Variant)"; OPTIONS="$(got Options)"
    if [ -z "$LAYOUT" ]; then case "${LC_ALL:-${LANG:-}}" in ru*) LAYOUT=us,ru;; uk*) LAYOUT=us,ua;; be*) LAYOUT=us,by;; pl*) LAYOUT=pl;; de*) LAYOUT=de;; fr*) LAYOUT=fr;; es*) LAYOUT=es;; *) LAYOUT=us;; esac; fi
    read_ x "Раскладки клавиатуры через запятую" "Keyboard layouts, comma separated" "$LAYOUT"
    case "$x" in *[!a-z,]*|"") warn "Странная раскладка, беру $LAYOUT" "That looks wrong, using $LAYOUT";; *) [ "$x" = "$LAYOUT" ] || VARIANT=""; LAYOUT="$x";; esac
    # Буквы в сочетаниях Hyprland ищет в первой раскладке: с ru первой Super+Q и остальные не сработают
    if foreign "${LAYOUT%%,*}"; then if [ -n "$VARIANT" ]; then LAYOUT="us,$LAYOUT"; VARIANT=",$VARIANT"; else LAYOUT="us,$(tr , '\n' <<< "$LAYOUT" | grep -vx us | paste -sd,)"; fi; item "Первой ставлю us: иначе сочетания с буквами не работают" "us goes first: letter shortcuts do not work otherwise"; fi
    case "$LAYOUT" in *,*) [ -n "$OPTIONS" ] || OPTIONS=grp:alt_shift_toggle;; esac
}

# --- Совпадения сочетаний ---------------------------------------------------
foreign() { case "$1" in ru|ua|by|bg|mk|rs|gr|il|ir|ara|am|ge|kz|kg|mn|tj|th|in|bd|np|la|kh|mm|lk|et) return 0;; esac; return 1; }        # в раскладке нет латинских букв
own_errors() { # ошибки в файлах человека, которые были ещё до tacto
    command -v Hyprland >/dev/null || return 0; conf_check; ERR0="$CONF_ERR"; [ -n "$ERR0" ] || return 0
    head_ "Настройки Hyprland" "Hyprland config"; warn "В твоих настройках Hyprland уже есть ошибки, они не от tacto:" "Your Hyprland config already has errors, not caused by tacto:"
    printf '%s\n' "$ERR0" | head -6 | sed "s|$HOME/|~/|g; s/^/    /"
    [ -z "$CONF_HIT" ] || return 0        # tacto стоит, и до неё Hyprland доходит
    local w; w="$(mktemp -d)"
    printf '%s\n' 'local c = os.getenv("TACTO_CONF"); package.path = c .. "/?.lua;" .. c .. "/?/init.lua;" .. package.path; dofile(c .. "/hyprland.lua"); io.open(os.getenv("TACTO_OUT"), "w"):close()' > "$w/c.lua"
    TACTO_CONF="$HYPR" TACTO_OUT="$w/end" timeout 20 Hyprland --verify-config --config "$w/c.lua" >/dev/null 2>&1 || true
    if [ ! -e "$w/end" ]; then rm -rf -- "$w"; die "На этой ошибке Hyprland останавливается и до строки tacto в конце файла не дойдёт. Исправь её и запусти снова." "Hyprland stops at this error and will not reach the tacto line at the end of the file. Fix it and run this again."; fi
    rm -rf -- "$w"; item "Ставить это не мешает, но лучше исправить" "This does not block the install, but is worth fixing"
}
clashes() {
    KEEP=(); SHOW=(); GIVE=(); FIRST=""; [ "$HOW" != base ] && [ -z "$UPD" ] && command -v Hyprland >/dev/null || return 0
    local ids=() his=() ours=() acts=() a b c d i w held=""
    # tacto уже подключена: сочетания, которые сейчас за ней, за ней и остаются. Иначе повторная установка вернула бы их прежней оболочке
    if [ "$HOW" = linked ] && is_tree "$LINK"; then held="$(clash_list "$(readlink -f "$LINK")" "$CONF/keys.lua" | cut -f1)" || held=""; fi
    if ! w="$(clash_list "$SRC")"; then warn "Не смог проверить совпадения сочетаний, продолжаю. Поменять их можно в настройках tacto." "Could not check for shortcut clashes, continuing. You can change shortcuts in tacto settings."; return 0; fi
    while IFS=$'\t' read -r a b c d; do case "$a" in "") ;; "~") FIRST="${b%%,*}";; *) decided "$a" || printf '%s\n' "$held" | grep -qxF -- "$a" || { ids+=("$a"); his+=("$b"); ours+=("$c"); acts+=("$d"); };; esac; done <<< "$w"        # второй раз о том же не спрашиваем
    if [ -n "$FIRST" ] && foreign "$FIRST"; then warn "Первой у тебя стоит раскладка $FIRST. Буквы в сочетаниях Hyprland ищет в первой, поэтому Super+Z и другие не сработают: поставь us первой в kb_layout." "Your first keyboard layout is $FIRST. Hyprland looks up shortcut letters in the first one, so Super+Z and others will not work: put us first in kb_layout."; fi
    [ ${#ids[@]} -gt 0 ] || return 0
    head_ "Эти сочетания у тебя уже заняты" "These shortcuts are already taken"
    for i in "${!ids[@]}"; do printf '  %2d. %-24s %s%s%s  →  tacto: %s\n' $((i + 1)) "${his[i]}" "$D" "${acts[i]}" "$N" "$(word "${ours[i]}")"; done
    say "Твои файлы не изменятся: tacto назначит своё поверх. Оставить прежним можно любое, вернуть потом тоже." "Your files stay unchanged: tacto binds on top of them. Any of these can stay yours, and you can change your mind later."
    local def=1; [ ! -f "$CONF/settings.json" ] || def=2          # tacto здесь уже была: по умолчанию ничего не отбираем
    read_ c "1 отдать tacto, 2 оставить все мои, 3 решить по одному" "1 give them to tacto, 2 keep all mine, 3 decide one by one" "$def"
    case "$c" in
        2) KEEP=("${ids[@]}"); SHOW=("${his[@]}");;
        1) GIVE=("${ids[@]}");;
        3) for i in "${!ids[@]}"; do ask "  ${his[i]}: отдать tacto ($(word "${ours[i]}"))?" "  ${his[i]}: give to tacto ($(word "${ours[i]}"))?" 1 && GIVE+=("${ids[i]}") || { KEEP+=("${ids[i]}"); SHOW+=("${his[i]}"); }; done;;
        *) KEEP=("${ids[@]}"); SHOW=("${his[@]}");;
    esac
}
choices() { # свои окна оставить как есть
    OWN=""; [ "$HOW" = line ] && [ ! -f "$CONF/settings.json" ] || return 0
    head_ "Вид окон" "Window look"
    say "tacto задаёт окнам свои отступы, рамки, скругления и размытие. Это меняется в настройках, раздел «Окна»." "tacto sets its own gaps, borders, rounding and blur for windows. You can change it in settings, Windows section."
    ask "Взять вид окон от tacto? Иначе останется твой." "Use the tacto window look? Otherwise yours stays." 1 || OWN=1
}

# --- План и работа ----------------------------------------------------------
others() { # соседние панели и службы уведомлений: двое на одном месте мешают друг другу
    local p l=(); for p in waybar dunst mako swaync ags eww hyprpaper hyprpanel swww-daemon awww-daemon noctalia nwg-panel; do ! pgrep -u "$(id -u)" -x "$p" >/dev/null || l+=("$p"); done
    pgrep -u "$(id -u)" -f '^([^ ]*/)?(qs|quickshell) .*-c (caelestia|noctalia|dms|ii)' >/dev/null && l+=("$(t "другая оболочка на Quickshell" "another Quickshell shell")") || true; printf '%s\n' "${l[@]}"
}
plan() {
    local v x; v="$(version_in "$SRC")"
    head_ "Что будет сделано" "What will be done"
    [ ${#ADD[@]} = 0 ] || item "sudo pacman -S --needed ${ADD[*]}"
    item "Программа: ~/.local/share/tacto/versions/$v-…, ссылка на неё ~/.config/quickshell/tacto" "Program: ~/.local/share/tacto/versions/$v-…, linked from ~/.config/quickshell/tacto"
    if managed && [ "$(version_in "$LINK")" != "$v" ]; then item "Сейчас стоит $(version_in "$LINK"), она останется для возврата: update.sh --back" "$(version_in "$LINK") is installed now and is kept: update.sh --back returns to it"; fi
    if managed; then :
    elif [ -L "$LINK" ]; then item "Сейчас там ссылка на $(short "$(readlink "$LINK")"): папка останется на месте как есть" "It links to $(short "$(readlink "$LINK")") now: that folder stays where it is, untouched"
    elif [ -e "$LINK" ]; then item "Сейчас там обычная папка: отложу в копию, не удалю" "There is a plain folder now: it goes to the backup, not deleted"; fi
    case "$HOW" in
        linked) item "~/.config/hypr/hyprland.lua: tacto уже подключена, файл не меняю" "~/.config/hypr/hyprland.lua: tacto is already hooked in, no change";;
        line) item "~/.config/hypr/hyprland.lua: добавлю в конец одну строку, остальное не трону" "~/.config/hypr/hyprland.lua: one line is added at the end, the rest stays"; printf '      %s%s%s\n' "$D" "$LINE" "$N";;
        base) item "~/.config/hypr/hyprland.lua и config/binds.lua: базовый конфиг, раскладки $LAYOUT${OPTIONS:+, $OPTIONS}" "~/.config/hypr/hyprland.lua and config/binds.lua: base config, layouts $LAYOUT${OPTIONS:+, $OPTIONS}";;
    esac
    [ ${#KEEP[@]} = 0 ] || { x="$(printf ', %s' "${SHOW[@]}")"; item "Останутся твоими: ${x:2}" "These stay yours: ${x:2}"; }
    [ -z "$OWN" ] || item "Вид окон останется твой" "Your window look stays"
    [ ! -f "$CONF/settings.json" ] || item "Настройки tacto уже есть (~/.config/tacto), останутся как были" "tacto settings already exist (~/.config/tacto) and stay as they are"
    [ -z "$ENGINE" ] || item "Движок живых обоев: ~/.config/tacto/engine" "Live wallpaper engine: ~/.config/tacto/engine"
    item "Копии всего, что меняется: ~/.config/tacto/backups" "Copies of everything that changes: ~/.config/tacto/backups"
    local o; o="$(others | paste -sd, | sed 's/,/, /g')"
    [ -z "$o" ] || warn "Сейчас работают: $o. Убери их из автозапуска: панели лягут друг на друга, а уведомления показывает только одна программа." "Already running: $o. Remove them from autostart: panels will overlap, and only one program can show notifications."
}

hint() { # главные клавиши, кроме оставленных человеку
    local a k r e out=(); for a in "super+z|Super+Z|настройки|settings" "super+r|Super+R|программы|apps" "super+a|Super+A|быстрые настройки|quick settings"; do
        IFS='|' read -r k a r e <<< "$a"; grep -qsE "^[^-]*\\[\"${k/+/\\+}\"\\] *= *true" "$CONF/binds-keep.lua" || out+=("$a $(t "$r" "$e")"); done
    [ ${#out[@]} -gt 0 ] || { t "Главные сочетания остались твоими. Назначить свои для tacto: ~/.config/tacto/binds-keep.lua" "The main shortcuts stayed yours. To give them to tacto edit ~/.config/tacto/binds-keep.lua"; return; }
    printf '%s' "${out[0]}"; [ ${#out[@]} = 1 ] || printf ', %s' "${out[@]:1}"
}
engine() { # engine ПАПКА_TACTO
    [ -z "$ENGINE" ] || "$1/tools/install-engine.sh" --yes || warn "Движок обоев не поставился, остальное работает. Повторить: ~/.config/quickshell/tacto/tools/install-engine.sh" "The wallpaper engine was not installed, the rest works. Retry: ~/.config/quickshell/tacto/tools/install-engine.sh"
}

UNDO=()
relive() { # последний шаг отката: вернуть живой стол к прежнему
    [ -n "$LIVE" ] || return 0; hyprctl reload >/dev/null || true; [ -z "$RAN" ] || { sleep 0.5; start_shell; }
}
undo() { # вернуть всё в обратном порядке
    [ "$BASHPID" = "$$" ] || exit 1; trap - ERR; trap '' INT TERM HUP; set +e; local i;      # терминал мог закрыться, откат всё равно дойдёт до конца
     [ ${#UNDO[@]} = 0 ] || warn "Не получилось. Возвращаю как было." "Something failed. Putting everything back."
    for ((i = ${#UNDO[@]} - 1; i >= 0; i--)); do eval "${UNDO[i]}" || true; done
    [ ${#UNDO[@]} = 0 ] || say "Вернул. Копии лежат в $(short "$KEEPDIR")" "Done. Copies are in $(short "$KEEPDIR")"
    exit 1
}
apply() {
    if [ ${#ADD[@]} -gt 0 ]; then
        # Когда скрипт пришёл по трубе, ввод занят ею, и pacman на свой вопрос прочитал бы «нет»
        local in; if tty_ok; then exec {in}< /dev/tty; else exec {in}<&0; fi
        head_ "Пакеты" "Packages"; sudo pacman -S --needed ${YES:+--noconfirm} "${ADD[@]}" <&"$in" || die "Пакеты не поставились, больше ничего не изменено. Если pacman пишет про ошибку 404, сначала обнови систему: sudo pacman -Syu" "Packages were not installed, nothing else was changed. If pacman reports a 404, update the system first: sudo pacman -Syu"
        HYPRV="$(hypr_version)"; QSV="$(qs_version)"
        at_least "$HYPRV" 0.57 && at_least "$QSV" 0.3 || die "После установки пакетов Hyprland $HYPRV и Quickshell $QSV, а нужны 0.57 и 0.3" "After installing packages there is Hyprland $HYPRV and Quickshell $QSV, but 0.57 and 0.3 are needed"
    fi
    local before=""; ! is_tree "$LINK" || before="$(readlink -f "$LINK")"
    if [ -n "$UPD" ]; then
        bash "$SRC/update.sh" --yes --from "$SRC" || exit $?; engine "$LINK"; exit 0; fi
    head_ "Ставлю" "Installing"
    KEEPDIR="$(backup_dir install)"; mkdir -p "$KEEPDIR" "$HYPR"
    trap undo ERR INT TERM HUP
    local dir f had=""; LIVE=""; RAN=""; if session && [ -n "$(shell_pids)" ]; then RAN=1; fi
    UNDO=('relive')
    if [ -f "$CONF/settings.json" ]; then save_settings "$KEEPDIR/settings"; UNDO+=("restore_settings $(printf %q "$KEEPDIR/settings")")
    else UNDO+=("rm -f -- $(printf '%q ' "$CONF"/{settings.json,hypr.lua,keys.lua}); tone_back"); fi        # следов первого запуска не остаётся
    f="$VERS/$(tree_id "$SRC")"; [ -d "$f" ] || UNDO+=("rm -rf -- $(printf %q "$f")")
    dir="$(put_version "$SRC")"; item "$(short "$dir")"

    # Прежнее содержимое ссылки
    if [ -L "$LINK" ]; then had="$(readlink "$LINK")"; printf '%s\n' "$had" > "$KEEPDIR/link"; UNDO+=("ln -sfn -- $(printf %q "$had") $(printf %q "$LINK")")
    elif [ -e "$LINK" ]; then UNDO+=("rm -f -- $(printf %q "$LINK"); mv -T -- $(printf %q "$KEEPDIR/tacto") $(printf %q "$LINK")"); mv -T -- "$LINK" "$KEEPDIR/tacto"
    else UNDO+=("rm -f -- $(printf %q "$LINK")"); fi
    point "$dir"

    # Ответы для первого запуска
    if [ -n "$OWN" ]; then
        printf '{ "win.own": true }\n' > "$CONF/first.json"; UNDO+=("rm -f -- $(printf %q "$CONF/first.json")")
    fi
    if [ $((${#KEEP[@]} + ${#GIVE[@]})) -gt 0 ]; then
        if [ -f "$CONF/binds-keep.lua" ]; then cp -p -- "$CONF/binds-keep.lua" "$KEEPDIR/"; UNDO+=("cp -p -- $(printf '%q ' "$KEEPDIR/binds-keep.lua" "$CONF/binds-keep.lua")"); else UNDO+=("rm -f -- $(printf %q "$CONF/binds-keep.lua")"); fi
        keep_binds "${KEEP[@]}" "${GIVE[@]/%/=false}"
    fi

    # Hyprland
    [ ! -f "$HYPR/hyprland.lua" ] || cp -pL -- "$HYPR/hyprland.lua" "$KEEPDIR/hyprland.lua"
    if [ "$HOW" = base ]; then
        for f in hyprland.lua config/binds.lua; do
            if [ -e "$HYPR/$f" ]; then mkdir -p "$KEEPDIR/$(dirname "$f")"; cp -pL -- "$HYPR/$f" "$KEEPDIR/$f"; UNDO+=("cp -p -- $(printf %q "$KEEPDIR/$f") $(printf %q "$HYPR/$f")"); else UNDO+=("rm -f -- $(printf %q "$HYPR/$f")"); fi
        done
        mkdir -p "$HYPR/config"; cp -- "$SRC/hypr/base/config/binds.lua" "$HYPR/config/binds.lua"
        sed -e "s/@LAYOUT@/$LAYOUT/; s/@VARIANT@/$VARIANT/; s/@OPTIONS@/$OPTIONS/" -e "$([ -n "$ONLY_NVIDIA" ] && echo 's/^--nvidia //' || echo 's/^--nvidia /-- NVIDIA: /')" "$SRC/hypr/base/hyprland.lua" > "$KEEPDIR/new.lua"
        printf '\n%s\n' "$LINE" >> "$KEEPDIR/new.lua"; cat "$KEEPDIR/new.lua" > "$HYPR/hyprland.lua"; rm -f -- "$KEEPDIR/new.lua"
    elif [ "$HOW" = line ]; then
        UNDO+=("cat -- $(printf %q "$KEEPDIR/hyprland.lua") > $(printf %q "$HYPR/hyprland.lua")")
        printf '\n%s\n' "$LINE" >> "$HYPR/hyprland.lua"
    fi
    if ! conf_same "$ERR0"; then warn "Hyprland не принял настройки (сообщение выше)." "Hyprland rejected the config (see above)."; false; fi
    if [ -z "$CONF_HIT" ]; then warn "Hyprland не дошёл до строки tacto в конце hyprland.lua: перед ней return или ошибка." "Hyprland did not reach the tacto line at the end of hyprland.lua: there is a return or an error before it."; false; fi
    item "Hyprland принял настройки" "Hyprland accepted the config"

    # Запуск
    local old=""; if session; then old="$(hypr_running)"; at_least "$old" 0.57 && old=""; fi
    if [ -n "$old" ]; then NEXT="$(t "Сейчас ещё работает прежний Hyprland $old. Выйди и войди снова, tacto запустится сама." "The old Hyprland $old is still running. Log out and back in, tacto starts by itself.")"
    elif session; then
        if ask "Запустить tacto сейчас?" "Start tacto now?" 1; then
            LIVE=1; UNDO+=("stop_shell"); stop_shell; hyprctl reload >/dev/null; sleep 0.5
            if ! start_shell; then warn "Оболочка не запустилась (сообщение выше)." "The shell did not start (see above)."; false; fi
            item "tacto работает" "tacto is running"
        fi
        NEXT="$(hint)"
    else NEXT="$(t "Выйди и выбери при входе Hyprland или набери в консоли start-hyprland. tacto запустится сама." "Log out and pick Hyprland on the login screen, or run start-hyprland on a console. tacto starts by itself.")"; fi
    trap - ERR INT TERM HUP
    [ -z "$before" ] || [ "$before" = "$dir" ] || ln -sfn -- "$before" "$DATA/previous"
    trim install- 5; engine "$dir"
    head_ "Готово" "Done"; printf '%s\n' "$NEXT"
    if [ -n "$(ls -A /sys/class/bluetooth 2>/dev/null)" ] && [ "$(systemctl is-enabled bluetooth 2>/dev/null)" = disabled ]; then say "Bluetooth выключен. Включить: sudo systemctl enable --now bluetooth" "Bluetooth is off. To enable it: sudo systemctl enable --now bluetooth"; fi
    say "Spotify и Discord подключаются в настройках, раздел «Spotify и Discord»." "Spotify and Discord are set up in settings, Spotify and Discord section."
    say "Обновить: ~/.config/quickshell/tacto/update.sh   Удалить: ~/.config/quickshell/tacto/uninstall.sh" "Update: ~/.config/quickshell/tacto/update.sh   Remove: ~/.config/quickshell/tacto/uninstall.sh"
}
main "$@"; exit
