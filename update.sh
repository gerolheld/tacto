#!/usr/bin/env bash
# Обновление tacto. Настройки и расстановка остаются, перед обновлением делается копия, не запустилась новая версия: вернётся прежняя.
# Updates tacto. Settings and layout stay, a copy is made first, and if the new version does not start the old one comes back.
#   ./update.sh             проверить и обновить / check and update
#   ./update.sh --check     только проверить; код 10, если есть новая / only check; exit code 10 if there is a new one
#   ./update.sh --back      вернуться на прежнюю версию / go back to the previous version
#   ./update.sh --yes       не спрашивать / no questions
set -Eeuo pipefail
main() {
    local arg mode=up from="" here; here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    while [ $# -gt 0 ]; do arg="$1"; case "$arg" in --check) mode=check;; --back) mode=back;; --yes|-y) YES=1;; --from) [ -n "${2:-}" ] || { echo "--from ПАПКА / --from FOLDER" >&2; exit 1; }; from="$(cd "$2" && pwd)"; shift;; *) sed -n '2,7s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit;; esac; shift; done
    . "$here/tools/setup/lib.sh"; [ "$mode" != check ] || DRY=1; basic
    [ -L "$LINK" ] || die "tacto не установлена: нет ~/.config/quickshell/tacto. Запусти install.sh." "tacto is not installed: no ~/.config/quickshell/tacto. Run install.sh."
    managed || [ "$mode" = back ] || adopt
    CUR="$(readlink -f "$LINK")"
    if [ "$mode" = back ]; then back; exit; fi

    local was new; was="$(version_in "$CUR")"
    if [ -z "$from" ]; then
        # Новое качает прежний скрипт, а переключает уже новый: так исправления установщика доходят сразу
        if [ -z "${TACTO_SOURCE:-}" ]; then
            new="$(curl -fsSL --proto '=https' --max-time 20 "https://raw.githubusercontent.com/$REPO/main/VERSION" | head -1 | tr -cd '0-9A-Za-z.-')" || new=""
            [ -n "$new" ] || die "Не смог узнать новую версию. Проверь сеть." "Could not check for a new version. Check your network."
            if [ "$new" = "$was" ] || at_least "$was" "$new"; then say "Стоит последняя версия: $was" "You have the latest version: $was"; exit 0; fi
            say "Стоит $was, есть $new" "You have $was, $new is available"; [ "$mode" != check ] || exit 10
        fi
        local tmp tree rc=0; tmp="$(mktemp -d)"; trap 'rm -rf -- "$tmp"' EXIT
        tree="$(fetch "$tmp")" || die "Новая версия не скачалась или в архиве не хватает файлов. Ничего не изменено." "The new version did not download or the archive is incomplete. Nothing was changed."
        if [ "$mode" = check ]; then
            if [ "$(tree_id "$tree")" = "$(basename "$CUR")" ]; then say "Стоит последняя версия: $was" "You have the latest version: $was"; exit 0; fi
            say "Стоит $was, есть $(version_in "$tree")" "You have $was, $(version_in "$tree") is available"; exit 10; fi
        YES="$YES" bash "$tree/update.sh" --from "$tree" || rc=$?; exit "$rc"
    fi
    switch "$from"
}

adopt() { # здесь папка, которую ставил не установщик: чаще всего рабочая копия git. Перейти с неё можно, сама она остаётся на месте
    local d; d="$(readlink -f "$LINK")"; is_tree "$d" || die "В $(short "$d") не tacto. Запусти install.sh." "$(short "$d") is not tacto. Run install.sh."
}
ready() { # можно ли переключать прямо сейчас
    ! locked || die "Экран заблокирован. Сначала разблокируй." "The screen is locked. Unlock first."
    ! pgrep -u "$(id -u)" -x 'gpu-screen-reco|gpu-screen-recorder|wf-recorder' >/dev/null || die "Идёт запись экрана, она бы оборвалась. Останови её и запусти снова." "The screen is being recorded and that would stop. Finish recording and run this again."
}
switch() {
    local src="$1" was now new h q; was="$(version_in "$CUR")"; now="$(version_in "$src")"
    is_tree "$src" || die "Новая версия неполная. Ничего не изменено." "The new version is incomplete. Nothing was changed."
    if [ "$(tree_id "$src")" = "$(basename "$CUR")" ]; then say "Стоит последняя версия: $was" "You have the latest version: $was"; exit 0; fi
    h="$(hypr_version)"; q="$(qs_version)"
    at_least "$h" 0.57 && at_least "$q" 0.3 || die "Новой версии нужны Hyprland 0.57 и Quickshell 0.3, а стоят $h и $q. Сначала обнови систему." "The new version needs Hyprland 0.57 and Quickshell 0.3, you have $h and $q. Update your system first."
    if one_session; then h="$(hypr_running)"; at_least "$h" 0.57 || die "Сейчас ещё работает прежний Hyprland $h. Выйди, войди снова и обнови." "The old Hyprland $h is still running. Log out, log back in and update."; fi
    session || die "Обновлять нужно из рабочего стола: иначе не проверить, что новая версия запускается." "Update from inside your desktop session: otherwise there is no way to check that the new version starts."
    ready
    printf '%stacto %s → %s%s\n' "$B" "$was" "$now" "$N"
    # Раздел новой версии из CHANGELOG
    [ ! -f "$src/CHANGELOG.md" ] || sed -n "/^## $(printf '%s' "$now" | sed 's/\./\\./g')\b/,/^## /p" "$src/CHANGELOG.md" | { grep -v '^## ' || true; } | awk -v l="$([ -n "$RU" ] && echo ru || echo en)" '/^### /{on = ($2 == l); next} on && NF' | head -25
    managed || item "Сейчас tacto работает из папки $(short "$CUR"). Она останется как есть, новая версия ляжет в ~/.local/share/tacto" "tacto now runs from $(short "$CUR"). That folder stays as it is, the new version goes to ~/.local/share/tacto"
    local add=(); if command -v pacman >/dev/null; then deps; mapfile -t add < <(pacman -T "${NEED[@]}" || true); fi
    [ ${#add[@]} = 0 ] || item "Новой версии нужны пакеты, поставлю их через sudo: ${add[*]}" "The new version needs packages, installed with sudo: ${add[*]}"
    ask "Обновить? Оболочка перезапустится, программы останутся открыты." "Update? The shell restarts, your programs stay open." 1 || { say "Ничего не изменено." "Nothing was changed."; exit 0; }
    [ ${#add[@]} = 0 ] || more "${add[@]}"
    # Новые сочетания tacto не отбирают клавиши, которые у человека уже заняты
    local mine=() old a b c rest; conf_check; ERR0="$CONF_ERR"
    if old="$(clash_list "$CUR" "$CONF/keys.lua")" && new="$(clash_list "$src" "$CONF/keys.lua")"; then
        while IFS=$'\t' read -r a b c rest; do
            [ -n "$a" ] && [ "$a" != "~" ] && ! printf '%s\n' "$old" | cut -f1 | grep -qxF -- "$a" && ! decided "$a" || continue
            mine+=("$a"); item "$b остаётся за тобой, новое действие «$c» ждёт в настройках, раздел «Горячие клавиши»" "$b stays yours, the new action \"$(word "$c")\" waits in settings, Shortcuts section"; done <<< "$new"
    fi
    KEEPDIR="$(backup_dir update "$was")"; save_settings "$KEEPDIR" || nocopy
    local dir had; had="$VERS/$(tree_id "$src")"; [ -d "$had" ] || FRESH="$had"; [ -e "$CONF/binds-keep.lua" ] || KEEPNEW=1
    dir="$(put_version "$src")" || die "Не хватило места или прав в ~/.local/share/tacto. Ничего не изменено." "No space or permission in ~/.local/share/tacto. Nothing was changed."
    trap 'undo' ERR INT TERM HUP
    [ ${#mine[@]} = 0 ] || keep_binds "${mine[@]}"
    stop_shell; point "$dir"
    conf_same "$ERR0" || { warn "Новая версия не подошла к твоему Hyprland (сообщение выше)." "The new version does not work with your Hyprland (see above)."; false; }
    hyprctl reload >/dev/null; sleep 0.5
    start_shell || { warn "Новая версия не запустилась (сообщение выше)." "The new version did not start (see above)."; false; }
    trap - ERR INT TERM HUP
    ln -sfn -- "$CUR" "$DATA/previous"; clean "$dir"; trim update- 5
    head_ "Готово: tacto $now" "Done: tacto $now"
    say "Настройки до обновления: $(short "$KEEPDIR")" "Settings before the update: $(short "$KEEPDIR")"
    say "Вернуться: ~/.config/quickshell/tacto/update.sh --back" "Go back: ~/.config/quickshell/tacto/update.sh --back"
}
more() { # поставить недостающее. Не вышло: оболочка всё равно обновится, часть кнопок подождёт
    local s=(sudo) in; if tty_ok; then exec {in}< /dev/tty; else s=(sudo -n); exec {in}< /dev/null; fi
    "${s[@]}" pacman -S --needed ${YES:+--noconfirm} "$@" <&"$in" || warn "Пакеты не поставились, часть кнопок без них не сработает. Поставь потом сам: sudo pacman -Syu $*" "The packages were not installed and some buttons will not work without them. Install them later: sudo pacman -Syu $*"
}
nocopy() { die "Не смог сделать копию настроек в ~/.config/tacto/backups: нет места или прав. Ничего не изменено." "Could not back up your settings to ~/.config/tacto/backups: no space or permission. Nothing was changed."; }
undo() {
    [ "$BASHPID" = "$$" ] || exit 1; trap - ERR; trap '' INT TERM HUP; set +e        # терминал мог закрыться, откат всё равно дойдёт до конца
    warn "Не получилось. Возвращаю $(version_in "$CUR")." "Something failed. Going back to $(version_in "$CUR")."
    stop_shell; point "$CUR"; restore_settings "$KEEPDIR"; [ -z "${KEEPNEW:-}" ] || rm -f -- "$CONF/binds-keep.lua"; hyprctl reload >/dev/null || true; sleep 0.5
    [ -z "${FRESH:-}" ] || rm -rf -- "$FRESH"          # неудачная версия не остаётся лежать
    if start_shell; then say "$(version_in "$CUR") снова работает, настройки на месте." "$(version_in "$CUR") is running again, your settings are intact."; else warn "$(version_in "$CUR") тоже не запустилась. Войди заново или запусти ~/.config/quickshell/tacto/tools/tacto-switch safe" "The previous version did not start either. Log in again or run ~/.config/quickshell/tacto/tools/tacto-switch safe"; fi
    exit 1
}
back() { # на прежнюю версию, работает и из TTY
    local prev; prev="$(readlink -f "$DATA/previous" 2>/dev/null || true)"
    [ -n "$prev" ] && is_tree "$prev" && [ "$prev" != "$CUR" ] || die "Прежней версии нет." "There is no previous version."
    printf '%stacto %s → %s%s\n' "$B" "$(version_in "$CUR")" "$(version_in "$prev")" "$N"
    ask "Вернуться?" "Go back?" 1 || exit 0
    KEEPDIR="$(backup_dir update "$(version_in "$CUR")")"; save_settings "$KEEPDIR" || nocopy
    if one_session; then
        ready; [ -e "$CONF/binds-keep.lua" ] || KEEPNEW=1
        trap undo ERR INT TERM HUP
        stop_shell; point "$prev"; hyprctl reload >/dev/null; sleep 0.5
        start_shell || { warn "Прежняя версия не запустилась (сообщение выше)." "The previous version did not start (see above)."; false; }
        trap - ERR INT TERM HUP
    else point "$prev"; fi
    ln -sfn -- "$CUR" "$DATA/previous"
    head_ "Готово: tacto $(version_in "$prev")" "Done: tacto $(version_in "$prev")"
    say "Настройки остались нынешние. Прежние лежат в ~/.config/tacto/backups, папки update-…" "Your current settings stay. Older ones are in ~/.config/tacto/backups, folders update-…"
}
clean() { # остаются новая и прежняя версии и ещё одна
    local d; { ls -1dt "$VERS"/*/ 2>/dev/null || true; } | sed 's|/$||' | while read -r d; do [ "$d" = "$1" ] || [ "$d" = "$CUR" ] || printf '%s\n' "$d"; done | tail -n +2 | while read -r d; do rm -rf -- "$d"; done
    rm -rf -- "$VERS"/.new-* 2>/dev/null || true
}
main "$@"; exit
