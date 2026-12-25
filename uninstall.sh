#!/usr/bin/env bash
# Удаление tacto. / Removes tacto.
#   ./uninstall.sh             спросит и удалит, настройки можно оставить / asks first, settings can stay
#   ./uninstall.sh --dry-run   только показать / only show
#   ./uninstall.sh --yes       без вопросов, настройки остаются / no questions, settings stay
#   ./uninstall.sh --purge     вместе с настройками, копиями и движком обоев / also settings, backups and the wallpaper engine
set -Eeuo pipefail
main() {
    local arg PURGE="" here; here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    for arg in "$@"; do case "$arg" in --dry-run|-n) DRY=1;; --yes|-y) YES=1;; --purge) PURGE=1;; *) sed -n '2,6s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit;; esac; done
    . "$here/tools/setup/lib.sh"; basic
    # Наша строка с меткой или без неё: останется она, Hyprland будет ругаться на пропавший файл
    local line="" own="" p ours='^[^-]*quickshell/tacto/hypr/live\.lua|-- tacto/hypr$'
    grep -qE -- "$ours" "$HYPR/hyprland.lua" 2>/dev/null && line=1; managed && own=1 || true
    if [ -z "$PURGE$YES$DRY" ] && [ -d "$CONF" ]; then ask "Удалить и твои настройки tacto (виджеты, пресеты, копии, движок обоев)?" "Also delete your tacto settings (widgets, presets, backups, wallpaper engine)?" && PURGE=1 || true; fi
    one_session || true; if locked; then die "Экран заблокирован tacto. Сначала разблокируй." "tacto is holding the screen lock. Unlock first."; fi
    head_ "Что будет удалено" "What will be removed"
    [ -z "$line" ] || item "Строка tacto из ~/.config/hypr/hyprland.lua (остальное в файле останется)" "The tacto line from ~/.config/hypr/hyprland.lua (the rest of the file stays)"
    [ ! -L "$LINK" ] || item "Ссылка ~/.config/quickshell/tacto" "The link ~/.config/quickshell/tacto"
    [ ! -d "$DATA" ] || item "Программа ~/.local/share/tacto" "The program ~/.local/share/tacto"
    [ -L "$LINK" ] && [ -z "$own" ] && item "Папка $(short "$(readlink -f "$LINK")") останется: её ставил не установщик" "$(short "$(readlink -f "$LINK")") stays: the installer did not create it"
    item "Кэш и состояние: ~/.cache/tacto, ~/.local/state/tacto" "Cache and state: ~/.cache/tacto, ~/.local/state/tacto"
    if [ -n "$PURGE" ]; then item "Настройки ~/.config/tacto вместе с копиями и движком обоев, ключ Spotify" "Settings ~/.config/tacto with backups and the wallpaper engine, the Spotify key"
        for p in "$CONF"/backups/*/tacto; do [ ! -d "$p" ] || warn "В копиях лежит прежняя папка $(short "$p"). Если она нужна, сначала забери её." "The backups hold an older folder $(short "$p"). Move it out first if you need it."; done
    else item "Настройки ~/.config/tacto ОСТАНУТСЯ: после новой установки всё будет как было" "Settings ~/.config/tacto STAY: a new install will look the same"; fi
    item "Пакеты останутся. Ненужные убери сам через pacman -Rs" "Packages stay. Remove the ones you do not need with pacman -Rs"
    [ -z "$DRY" ] || exit 0
    ask $'\nУдалить?' $'\nRemove?' "${YES:+1}" || { say "Ничего не изменено." "Nothing was changed."; exit 0; }
    if [ -n "$line" ]; then
        [ -w "$HYPR/hyprland.lua" ] || die "~/.config/hypr/hyprland.lua только для чтения. Убери из него строку tacto сам и запусти снова: $LINE" "~/.config/hypr/hyprland.lua is read-only. Remove the tacto line yourself and run this again: $LINE"
        conf_check; ERR0="$CONF_ERR"
        # Копия рядом с файлом: папка настроек может сейчас исчезнуть
        p="$HYPR/hyprland.lua.before-tacto-removal"; cp -pL -- "$HYPR/hyprland.lua" "$p"
        grep -vE -- "$ours" "$p" | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' > "$p.new" || true
        cat "$p.new" > "$HYPR/hyprland.lua"; rm -f -- "$p.new"
        if ! conf_same "$ERR0"; then cat "$p" > "$HYPR/hyprland.lua"; die "Без нашей строки Hyprland не принял файл, вернул как было. Дальше ничего не удалял." "Hyprland rejected the file without our line, it was put back. Nothing else was removed."; fi
        item "Прежний файл: ~/.config/hypr/hyprland.lua.before-tacto-removal" "Previous file: ~/.config/hypr/hyprland.lua.before-tacto-removal"
    fi
    if session; then stop_shell; fi
    tone_back
    [ -z "$PURGE" ] || ! command -v secret-tool >/dev/null || timeout 5 secret-tool clear app tacto service spotify 2>/dev/null || true
    [ ! -L "$LINK" ] || rm -f -- "$LINK"
    rm -rf -- "$DATA" "$CACHE" "$STATE"; [ -z "$PURGE" ] || rm -rf -- "$CONF"
    if session; then hyprctl reload >/dev/null || true; fi
    head_ "tacto удалена" "tacto is removed"
    if grep -qs 'tacto' "$HYPR/hyprland.lua"; then say "Базовый конфиг Hyprland остался у тебя: ~/.config/hypr" "The base Hyprland config stays: ~/.config/hypr"; fi
    say "Терминал: Super+Enter, если это сочетание есть в твоём конфиге." "Terminal: Super+Enter, if your config has this shortcut."
}
main "$@"; exit
