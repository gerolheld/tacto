#!/bin/sh
# Текст песни с lrclib.net. lyrics.sh АДРЕС НАЗВАНИЕ ИСПОЛНИТЕЛЬ СЕКУНД
# Печатает ответ сайта, [] если там нет такой песни, net если нет связи.
api=$1 title=$2 who=$3 len=$4
ask() {
    path=$1; shift
    r=$(curl -sm 12 -G "$api/$path" --data-urlencode "track_name=$title" --data-urlencode "artist_name=$who" "$@" -w '\n%{http_code}') || { echo net; exit; }
    code=$(printf %s "$r" | tail -n 1); body=$(printf %s "$r" | sed '$d')
}
# Сначала точный вопрос: ответ в сто раз легче поиска
if [ "$len" -gt 0 ]; then
    ask get -d "duration=$len"
    [ "$code" = 200 ] && { printf %s "$body"; exit; }
fi
ask search
case $code in 200) printf %s "$body";; 404) echo '[]';; *) echo net;; esac
