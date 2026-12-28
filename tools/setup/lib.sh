# Общее для install.sh, update.sh и uninstall.sh. Сам по себе ничего не делает.
# Shared by install.sh, update.sh and uninstall.sh. Does nothing on its own.
REPO="gerolheld/tacto"
CONF="$HOME/.config/tacto"; HYPR="$HOME/.config/hypr"; LINK="$HOME/.config/quickshell/tacto"
DATA="$HOME/.local/share/tacto"; VERS="$DATA/versions"; STATE="$HOME/.local/state/tacto"; CACHE="$HOME/.cache/tacto"
LINE='dofile(os.getenv("HOME") .. "/.config/quickshell/tacto/hypr/live.lua") -- tacto/hypr'
DRY="${DRY:-}"; YES="${YES:-}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Язык сообщений: русский для ru, uk и be, иначе английский
case "${TACTO_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}" in ru*|uk*|be*) RU=1;; *) RU="";; esac
t() { if [ -n "$RU" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then B=$'\e[1m'; D=$'\e[2m'; R=$'\e[31m'; N=$'\e[0m'; else B=; D=; R=; N=; fi
say() { printf '%s\n' "$(t "$1" "${2:-$1}")"; }
head_() { printf '\n%s%s%s\n' "$B" "$(t "$1" "$2")" "$N"; }
item() { printf '  • %s\n' "$(t "$1" "${2:-$1}")"; }
warn() { printf '%s! %s%s\n' "$R" "$(t "$1" "${2:-$1}")" "$N" >&2; }
die() { printf '%s✗ %s%s\n' "$R" "$(t "$1" "${2:-$1}")" "$N" >&2; exit 1; }
short() { printf '%s' "${1/#$HOME/\~}"; }

# Вопросы читаются с терминала, даже если сам скрипт пришёл по трубе
tty_ok() { { : < /dev/tty; } 2>/dev/null; }
ask() { # ask "вопрос" "question" [1: по умолчанию да]
    local def="${3:-}" a hint
    if [ -n "$YES$DRY" ]; then [ -n "$def" ]; return; fi
    if [ -n "$def" ]; then hint="$(t "[Да/нет]" "[Yes/no]")"; else hint="$(t "[да/Нет]" "[yes/No]")"; fi
    while :; do
        read -r -p "$(t "$1" "$2") $hint " a < /dev/tty || return 1
        case "${a,,}" in д|да|y|yes) return 0;; н|нет|n|no) return 1;; "") [ -n "$def" ]; return;; esac
    done
}
read_() { # read_ ПЕРЕМЕННАЯ "вопрос" "question" "ответ по умолчанию"
    local a=""; [ -n "$YES$DRY" ] || read -r -p "$(t "$2" "$3") [$4] " a < /dev/tty || true
    printf -v "$1" '%s' "${a:-$4}"
}

basic() { # то, без чего нельзя начинать
    [ "$(id -u)" != 0 ] || die "Запускай от своего имени, не от root и не через sudo. Пароль понадобится только для пакетов." "Run this as yourself, not as root and not with sudo. A password is only needed for packages."
    [ -n "${HOME:-}" ] && [ -d "$HOME" ] && [ -w "$HOME" ] || die "Не нашёл домашнюю папку" "No writable home directory"
    [ "${XDG_CONFIG_HOME:-$HOME/.config}" = "$HOME/.config" ] || die "XDG_CONFIG_HOME указывает на $XDG_CONFIG_HOME. tacto пока умеет только ~/.config." "XDG_CONFIG_HOME points to $XDG_CONFIG_HOME. tacto only supports ~/.config for now."
    [ -n "$DRY$YES" ] || tty_ok || die "Нет терминала, чтобы задать вопросы. Запусти в терминале или добавь --yes." "No terminal to ask questions. Run it in a terminal or add --yes."
}

# 0.57.2 против 0.57: первое не меньше второго
at_least() { [ -n "$1" ] && [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }
hypr_version() { command -v Hyprland >/dev/null && Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true; }
qs_version() { command -v qs >/dev/null && qs --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true; }

# --- Пакеты: что нужно оболочке. Список один на установку и обновление. Новую программу в коде дописывать сюда ---
has() { pacman -Qq "$1" >/dev/null 2>&1; }
# Кто-нибудь хранит пароли? Нужно только для входа в Spotify
vault() {
    local d; for d in "${XDG_DATA_HOME:-$HOME/.local/share}" /usr/local/share /usr/share; do ! grep -qsxr 'Name=org.freedesktop.secrets' "$d/dbus-1/services" || return 0; done
    busctl --user status org.freedesktop.secrets >/dev/null 2>&1
}
fonts_for() { command -v fc-list >/dev/null && [ -n "$(fc-list ":lang=$1" family 2>/dev/null | head -1)" ]; }
emoji_font() { fonts_for und-zsye; }
# Окно выбора файла и светлая или тёмная тема приложений: портал Hyprland этого не умеет
file_portal() { grep -qs 'impl.portal.FileChooser' "${XDG_DATA_HOME:-$HOME/.local/share}"/xdg-desktop-portal/portals/*.portal /usr/share/xdg-desktop-portal/portals/*.portal; }
deps() { # NEED: без чего часть оболочки не работает, MORE: по желанию
    NEED=(hyprland quickshell qt6-multimedia qt6-multimedia-ffmpeg qt6-svg qt6-imageformats grim imagemagick wl-clipboard cliphist hyprpicker libnotify cava curl python xdg-utils xdg-user-dirs glib2 gtk3
        pipewire wireplumber upower hyprpolkitagent iproute2 pciutils libsecret kitty procps-ng xdg-desktop-portal-hyprland fontconfig)
    MORE=(swappy gpu-screen-recorder slurp pacman-contrib)
    ls /sys/class/power_supply/BAT* >/dev/null 2>&1 || MORE+=(ddcutil)
    # Службы, у которых бывает замена: чужую не вытесняем
    has pulseaudio || NEED+=(pipewire-pulse)
    has tlp || has tuned || NEED+=(power-profiles-daemon)
    [ -z "$(ls -A /sys/class/bluetooth 2>/dev/null)" ] || NEED+=(bluez)
    emoji_font || NEED+=(noto-fonts-emoji)
    file_portal || NEED+=(xdg-desktop-portal-gtk)
    case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in zh*) fonts_for zh-cn || NEED+=(noto-fonts-cjk);; esac
    vault || MORE+=(gnome-keyring)
    [ -n "$(xdg-mime query default inode/directory 2>/dev/null || true)" ] || MORE+=(thunar)
}

# Новая папка для копии: backup_dir НАЧАЛО [ХВОСТ]
backup_dir() { local d n=""; while d="$CONF/backups/$1-$(date +%Y%m%d-%H%M%S)$n${2:+-$2}"; [ -e "$d" ]; do n=".$((${n#.} + 1))"; done; printf '%s' "$d"; }
version_in() { head -1 "$1/VERSION" 2>/dev/null | tr -cd '0-9A-Za-z.-'; }
is_tree() { [ -f "$1/shell.qml" ] && [ -f "$1/VERSION" ] && [ -f "$1/hypr/live.lua" ] && [ -f "$1/tools/start.sh" ]; }
# Имя папки версии: номер и отпечаток содержимого. Та же версия второй раз не копируется
tree_id() { printf '%s-%s' "$(version_in "$1")" "$(cd "$1" && find . -type f ! -path './.git/*' ! -name '*.pyc' ! -name '*.qmlc' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum | cut -c1-8)"; }
managed() { [ -d "$VERS" ] || return 1; case "$(readlink -f "$LINK" 2>/dev/null)" in "$(readlink -f "$VERS" 2>/dev/null)"/?*) return 0;; esac; return 1; }

# Папка версии на месте и не испорчена: отпечаток в её имени сходится с содержимым
whole() { [ -d "$1" ] && is_tree "$1" && [ "$(tree_id "$1")" = "$(basename "$1")" ]; }
# Кладёт дерево в папку версий целиком или никак, печатает её путь
put_version() {
    local id new; id="$(tree_id "$1")"; new="$VERS/$id"; mkdir -p "$VERS"
    if ! whole "$new"; then
        local tmp; tmp="$(mktemp -d "$VERS/.new-XXXXXX")"
        (cd "$1" && tar cf - --exclude=./.git --exclude='__pycache__' --exclude='*.pyc' .) | tar xf - -C "$tmp" || { rm -rf -- "$tmp"; return 1; }
        chmod 755 "$tmp"
        [ ! -e "$new" ] || mv -T "$new" "$VERS/.new-spoiled-$$" || { rm -rf -- "$tmp"; return 1; }
        mv -T "$tmp" "$new" || { rm -rf -- "$tmp"; [ ! -e "$VERS/.new-spoiled-$$" ] || mv -T "$VERS/.new-spoiled-$$" "$new"; return 1; }
        rm -rf -- "$VERS/.new-spoiled-$$"
    fi
    printf '%s' "$new"
}
# Ссылка меняется одним действием: полуготового состояния не бывает
point() { mkdir -p "$(dirname "$LINK")"; ln -sfn -- "$1" "$LINK.new.$$" && mv -T -- "$LINK.new.$$" "$LINK"; }

# Скачать и распаковать исходники. TACTO_SOURCE: папка, архив или адрес вместо GitHub
fetch() { # fetch ПАПКА_КУДА, печатает путь к дереву
    local src="${TACTO_SOURCE:-https://github.com/$REPO/archive/refs/heads/main.tar.gz}" dir
    if [ -d "$src" ]; then printf '%s' "$(cd "$src" && pwd)"; return; fi
    if [ -f "$src" ]; then cp -- "$src" "$1/tacto.tar.gz"; else curl -fsSL --proto '=https' --retry 2 --max-time 300 -o "$1/tacto.tar.gz" "$src" || return 1; fi
    mkdir -p "$1/tree"; tar xzf "$1/tacto.tar.gz" -C "$1/tree" --no-same-owner 2>/dev/null || return 1
    dir="$(find "$1/tree" -maxdepth 2 -name shell.qml -printf '%h\n' | head -1)"; [ -n "$dir" ] && is_tree "$dir" || return 1
    printf '%s' "$dir"
}

# --- Сеанс и оболочка -------------------------------------------------------
# Сеанс Hyprland этого пользователя: из окружения, иначе (скрипт запущен из TTY) единственный найденный
session() {
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl version >/dev/null 2>&1; then return 0; fi
    local d p w found="" with="" n=0
    for d in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/hypr/*/; do
        [ -f "$d/hyprland.lock" ] || continue
        { read -r p; read -r w; } < "$d/hyprland.lock" || true
        [ -d "/proc/$p" ] && ! tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -q 'nested.lua' || continue
        n=$((n + 1)); found="$(basename "$d")|$w"; [ -z "$(HYPRLAND_INSTANCE_SIGNATURE="$(basename "$d")" shell_pids)" ] || with+="$found "
    done
    # Сеансов несколько: подходит тот единственный, где работает tacto
    if [ "$n" -gt 1 ]; then case "$with" in *" "*" "*|"") MANY=1; return 1;; esac; found="${with% }"; fi
    [ "$n" -gt 0 ] || return 1
    export HYPRLAND_INSTANCE_SIGNATURE="${found%%|*}" WAYLAND_DISPLAY="${found#*|}"; hyprctl version >/dev/null 2>&1
}
# То же, но если сеансов несколько и непонятно, какой нужен, дальше не идём: иначе стол поменяется без проверки и отката
one_session() {
    MANY=""; session && return 0
    [ -z "$MANY" ] || die "Сеансов Hyprland несколько. Запусти команду из терминала внутри нужного." "There are several Hyprland sessions. Run this from a terminal inside the right one."
    return 1
}
# Какой Hyprland работает сейчас: после обновления пакетов он прежний, пока не войдёшь заново
hypr_running() { hyprctl version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true; }
# Запустить программу из сеанса Hyprland. Путь может быть с пробелом или апострофом
hypr_exec() { hyprctl dispatch "hl.dsp.exec_cmd([==[$(printf %q "$1")]==])" >/dev/null 2>&1; }
# Номера процессов tacto именно в этом сеансе
shell_pids() {
    local p; for p in $(pgrep -u "$(id -u)" -f '^([^ ]*/)?(qs|quickshell) (-c tacto|-p .*/quickshell/tacto)( |$)' || true); do
        { tr '\0' '\n' < "/proc/$p/environ" | grep -qxF "HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-}"; } 2>/dev/null && printf '%s\n' "$p"; done; return 0
}
stop_shell() {
    local p i; for p in $(shell_pids); do kill "$p" 2>/dev/null || true; done
    for i in $(seq 50); do [ -z "$(shell_pids)" ] && return 0; sleep 0.1; done
    for p in $(shell_pids); do kill -9 "$p" 2>/dev/null || true; done; sleep 0.3
}
# Запустить и убедиться, что оболочка загрузилась, жива и отвечает. Не вышло: причина уже напечатана
start_shell() {
    local i p="" log="" why; why="$(t "Процесс оболочки не появился за 15 секунд" "The shell process did not appear within 15 seconds")"
    hypr_exec "$LINK/tools/start.sh" || { warn "Hyprland не выполнил команду запуска" "Hyprland did not run the start command"; return 1; }
    for i in $(seq 150); do
        sleep 0.1; p="$(shell_pids | head -1)"; [ -n "$p" ] || continue
        log="$(qs log --pid "$p" --no-color 2>/dev/null || true)"; why="$(t "Оболочка не загрузилась за 15 секунд" "The shell did not load within 15 seconds")"
        case "$log" in *"Failed to load configuration"*) why="$(t "Quickshell не смог загрузить оболочку" "Quickshell could not load the shell")"; break;; *"Configuration Loaded"*)
            sleep "${SETTLE:-4}"; [ -d "/proc/$p" ] && timeout 5 qs ipc --pid "$p" call tacto problems >/dev/null 2>&1 && return 0
            why="$(t "Оболочка загрузилась, но упала или не отвечает" "The shell loaded, but then crashed or does not respond")"; break;; esac
    done
    { printf '  %s\n' "$why"; printf '%s\n' "$log" | grep -aE 'ERROR|Failed|caused by' | head -5 | sed 's/^/  /'; } >&2; return 1
}
locked() { [ -s "$STATE/locked" ] && [ -n "$(shell_pids)" ]; }
# Что Hyprland думает о настройках. CONF_ERR: ошибки, пусто значит всё хорошо. CONF_HIT: дошёл до строки tacto.
# Если он упал, а не ответил, спрашиваем ещё раз
conf_check() {
    CONF_ERR=""; CONF_HIT=""; [ -f "$HYPR/hyprland.lua" ] || return 0
    local o i p; p="$(mktemp -u)"
    for i in 1 2; do
        if o="$(TACTO_PROBE="$p" timeout 20 Hyprland --verify-config --config "$HYPR/hyprland.lua" 2>&1)"; then o=""; break; fi
        case "$o" in *"Config parsing result"*) o="$(printf '%s\n' "$o" | sed '1,/Config parsing result/d' | grep -vE '^([[:space:]]|stack traceback|$)' || true)"; [ -n "$o" ] || o="?"; break;; *) o="Hyprland --verify-config: ?";; esac
    done
    CONF_ERR="$o"; [ ! -e "$p" ] || { CONF_HIT=1; rm -f -- "$p"; }
}
# Не появилось ли новых ошибок по сравнению со списком $1. Свои прежние ошибки человека обновлению и удалению не мешают
conf_same() {
    conf_check; local new="" l old; old="$(printf '%s\n' "$1" | sed -E 's/:[0-9]+:/:/')"
    # Номер строки не сравниваем: без нашей строки всё, что ниже, сдвигается
    while IFS= read -r l; do [ -z "$l" ] || printf '%s\n' "$old" | grep -qxF -- "$(sed -E 's/:[0-9]+:/:/' <<< "$l")" || new+="$l"$'\n'; done <<< "$CONF_ERR"
    [ -n "$new" ] || return 0; printf '%s\n' "$new" | head -6 | sed 's/^/  /' >&2; return 1
}
# Какие сочетания человека займёт tacto из папки $1, по строке: наше, его, наша подпись, его действие. Код 1: не вышло узнать
clash_list() { # clash_list ПАПКА [keys.lua с правками человека]
    local w rc=1; w="$(mktemp -d)"; printf 'dofile(os.getenv("TACTO_CLASH_LUA"))\n' > "$w/c.lua"
    TACTO_CONFIG_DIR="$w" TACTO_CLASH_LUA="$HERE/hypr/clash.lua" TACTO_CLASH_OUT="$w/out" TACTO_CLASH_CONF="$HYPR" TACTO_CLASH_SRC="$1/hypr" TACTO_CLASH_MAP="${2:-}" \
        timeout 20 Hyprland --verify-config --config "$w/c.lua" >/dev/null 2>&1 || true
    if grep -qx = "$w/out" 2>/dev/null; then rc=0; grep -v '^[=!]' "$w/out" || true; fi
    rm -rf -- "$w"; return "$rc"
}
word() { # подпись tacto на языке пользователя
    [ -n "$RU" ] && { printf '%s' "$1"; return; }
    local n="${1##*[!0-9]}" k="$1" r; case "$1" in *" стол $n"|"Стол $n") [ -n "$n" ] && k="${1%"$n"}" || n="";; *) n="";; esac
    r="$(sed -n "s/^\"$(printf '%s' "$k" | sed 's/[][\.*^$/]/\\&/g')\": \"\(.*\)\",\{0,1\}\$/\1/p" "$HERE/assets/lang/en.json" | head -1)"; printf '%s%s' "${r:-$k}" "$n"
}
keep_binds() { # keep_binds СОЧЕТАНИЕ[=false]…: дописать решения. true остаётся за человеком, false отдано tacto
    local k f="$CONF/binds-keep.lua" old=""
    [ ! -f "$f" ] || old="$(sed 's/--.*//' "$f" | grep -oE "\\[[\"'][^]\"']+[\"']\\] *= *(true|false)" || true)"
    { echo "-- $(t "Занятые сочетания: true остаётся за тобой, false отдано tacto. Поменял здесь, выполни hyprctl reload" "Shortcuts you already had: true stays yours, false is given to tacto. After a change here run hyprctl reload")"; echo "return {"
        [ -z "$old" ] || printf '%s\n' "$old" | sed 's/^/    /; s/$/,/'
        for k in "$@"; do printf '    ["%s"] = %s,\n' "${k%=false}" "$(case "$k" in *=false) echo false;; *) echo true;; esac)"; done; echo "}"; } > "$f.new"
    mv -- "$f.new" "$f"
}
decided() { grep -qsE "^[^-]*\\[[\"']$(printf '%s' "$1" | sed 's/[][\\.*^$+?(){}|/]/\\&/g')[\"']\\]" "$CONF/binds-keep.lua"; }        # про это сочетание человек уже решил
# Светлое или тёмное у программ: вернуть то, что стояло до tacto. Если с тех пор человек выбрал сам, не трогаем
tone_back() {
    local f="$STATE/color-scheme" was="" ours="" k="org.gnome.desktop.interface color-scheme"
    [ -f "$f" ] && command -v gsettings >/dev/null || return 0
    sleep 0.4; { read -r was; read -r ours; } < "$f" || true
    case "$was" in default|prefer-dark|prefer-light) ;; *) return 0;; esac
    # shellcheck disable=SC2086
    [ "$(gsettings get $k 2>/dev/null | tr -d "'")" != "$ours" ] || gsettings set $k "$was" 2>/dev/null || true
    rm -f -- "$f"
}

# Копия настроек без движка обоев (он большой), созданного и прежних копий
save_settings() { # save_settings ПАПКА
    mkdir -p "$1" 2>/dev/null || return 1; [ -d "$CONF" ] || return 0
    (cd "$CONF" && find . -mindepth 1 -maxdepth 1 ! -name engine ! -name generated ! -name backups -print0 | tar cf - --null -T -) | tar xf - -C "$1"
}
restore_settings() { # всё из копии обратно; чего в копии нет, то остаётся
    [ -d "$1" ] || return 0; (cd "$1" && tar cf - .) | tar xf - -C "$CONF"
}
trim() { # trim НАЧАЛО СКОЛЬКО: оставить столько последних копий
    local d; { ls -1d "$CONF/backups/$1"* 2>/dev/null || true; } | sort | head -n -"$2" | while read -r d; do [ -e "$d/tacto" ] || rm -rf -- "$d"; done      # tacto внутри: прежняя папка пользователя
}
