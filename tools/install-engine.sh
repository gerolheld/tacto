#!/usr/bin/env bash
# Живые обои: ставит движок waywallen и плагин Wallpaper Engine в ~/.config/tacto/engine. Без sudo и без пакетов.
#   tools/install-engine.sh              скачать с GitHub (217 МБ) и распаковать (560 МБ на диске)
#   tools/install-engine.sh --from ПАПКА взять уже скачанные файлы
#   --yes не спрашивать,  --to ПАПКА поставить в другое место,  --remove удалить движок
# Это чужие программы: github.com/waywallen/waywallen и github.com/waywallen/open-wallpaper-engine. Версии ниже проверены с tacto.
set -euo pipefail
app=waywallen-0.7.2-x86_64.AppImage; app_url=https://github.com/waywallen/waywallen/releases/download/v0.7.2/$app
app_sum=576984f081dec9b990110c6f577ab4a6b0e2835ed4058cc7cd25f474f8c37338
zip=open-wallpaper-engine-0.4.3-linux-x86_64.zip; zip_url=https://github.com/waywallen/open-wallpaper-engine/releases/download/v0.4.3/$zip
zip_sum=ff6e85cca59acd1780b4e1bfeccd945e25f7ea4488f8518fb6201c89cd1a4ec9
id=org.waywallen.open-wallpaper-engine; to="$HOME/.config/tacto/engine"; from=""; yes=""; rm=""
case "${TACTO_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}" in ru*|uk*|be*) RU=1;; *) RU="";; esac
say() { if [ -n "$RU" ]; then echo "$1"; else echo "$2"; fi; }
die() { echo "✗ $(say "$1" "$2")" >&2; exit 1; }
ask() { [ -n "$yes" ] && return 0; local a; read -r -p "$(say "$1 [да/нет]" "$2 [yes/no]") " a < /dev/tty || return 1; case "${a,,}" in д|да|y|yes) return 0;; esac; return 1; }
while [ $# -gt 0 ]; do case "$1" in --from) from="$(cd "${2:-/nonexistent}" 2>/dev/null && pwd)" || { sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 1; }; shift;; --to) to="${2:-}"; [ -n "$to" ] || exit 1; shift;; --yes) yes=1;; --remove) rm=1;; *) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 1;; esac; shift; done
[ "$(id -u)" != 0 ] || die "от root не запускать" "do not run this as root"
if [ -n "$rm" ]; then [ -d "$to/app" ] || [ -d "$to/plugins/$id" ] || die "движка в $to нет" "there is no engine in $to"; ask "Удалить движок из $to?" "Remove the engine from $to?" || exit 0; rm -rf -- "$to/app" "$to/plugins/$id"; say "Удалено. Настройки движка остались в $to/home" "Removed. Engine settings stay in $to/home"; exit 0; fi
[ "$(uname -m)" = x86_64 ] || die "движок собран только для x86_64" "the engine is only built for x86_64"
for c in bsdtar sha256sum; do command -v $c >/dev/null || die "нужна программа $c (в Arch пакет libarchive или coreutils)" "$c is needed (libarchive or coreutils on Arch)"; done
mkdir -p "$to/plugins"; tmp=$(mktemp -d "$to/.new-XXXX"); trap 'rm -rf -- "$tmp"' EXIT
[ "$(df --output=avail -BM "$to" | tail -1 | tr -dc 0-9)" -gt 1100 ] || die "на диске меньше 1,1 ГБ свободного места, на время установки нужно столько" "1.1 GB of free disk space is needed during the install"
if [ -z "$from" ]; then
    command -v curl >/dev/null || die "нужна программа curl" "curl is needed"
    say "Будет скачано 217 МБ:" "217 MB will be downloaded:"; echo "  $app_url (48 MB)"; echo "  $zip_url (169 MB)"; say "После распаковки займёт 560 МБ в $to" "Unpacked it takes 560 MB in $to"
    ask "Качать?" "Download?" || exit 0
    from="$tmp"; curl -fL --retry 2 -o "$tmp/$app" "$app_url"; curl -fL --retry 2 -o "$tmp/$zip" "$zip_url"
fi
[ -f "$from/$app" ] && [ -f "$from/$zip" ] || die "в $from нет файлов $app и $zip" "$app and $zip are not in $from"
echo "$app_sum  $from/$app" | sha256sum -c --status || die "$app повреждён или подменён: контрольная сумма не та" "$app is damaged or replaced: wrong checksum"
echo "$zip_sum  $from/$zip" | sha256sum -c --status || die "$zip повреждён или подменён: контрольная сумма не та" "$zip is damaged or replaced: wrong checksum"
say "Распаковываю движок" "Unpacking the engine"; cp "$from/$app" "$tmp/a.AppImage"; chmod +x "$tmp/a.AppImage"; (cd "$tmp" && ./a.AppImage --appimage-extract >/dev/null)
say "Распаковываю плагин" "Unpacking the plugin"; mkdir "$tmp/p"; bsdtar -xf "$from/$zip" -C "$tmp/p"; m=$(find "$tmp/p" -maxdepth 2 \( -name 'plugin*.toml' -o -name 'manifest*' \) | head -1); src=$(dirname "${m:-$tmp/p/$id/x}")
[ -x "$tmp/squashfs-root/usr/bin/waywallen" ] && [ -d "$src" ] || die "в архивах не то, что ожидалось" "the archives do not contain what was expected"
rm -rf -- "$to/app" "$to/plugins/$id"; mv "$tmp/squashfs-root" "$to/app"; mv "$src" "$to/plugins/$id"
say "Готово: $to ($(du -sh "$to" | cut -f1)). В настройках tacto открой «Внешний вид» → «Обои» и нажми «Ещё раз»." "Done: $to ($(du -sh "$to" | cut -f1)). In tacto settings open Appearance, Wallpaper, and press Retry."
