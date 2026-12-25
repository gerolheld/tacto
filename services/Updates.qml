pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Сколько обновлений ждёт. Только смотрит: базы checkupdates держит отдельно от системных, ставит всё сам человек в терминале.
Singleton {
    id: root
    property int watchers: 0
    property var list: []            // [{ n, a, b, aur }]
    property string state: "wait"    // wait (ещё не смотрели), tool (нечем проверить), net, пусто: всё известно
    property real at: 0
    property bool busy: false
    readonly property int count: list.length
    readonly property int period: ({ six: 6, day: 24 })[Settings.v.updates_every] ?? 0      // часов, 0: только щелчком
    property bool _read: false
    readonly property bool due: _read && watchers > 0 && !busy
    onDueChanged: Qt.callLater(_look)
    onPeriodChanged: _look()
    function _look() { if (due && period > 0 && (at === 0 || Date.now() - at > period * 3600000)) check(true); }
    Timer { interval: 600000; repeat: true; running: root.watchers > 0; onTriggered: root._look() }
    // sync: сходить в сеть за свежими списками. Без него быстрый пересчёт после установки
    function check(sync) {
        if (busy) return; busy = true;
        if (Env.sandbox && !Quickshell.env("TACTO_REAL_UPDATES")) { fake.restart(); return; }
        ask.exec(["sh", "-c", `command -v checkupdates >/dev/null || { echo '!tool'; exit; }
checkupdates --nocolor $1; c=$?; [ $c = 0 ] || [ $c = 2 ] || { echo '!net'; exit; }
for a in paru yay; do command -v $a >/dev/null && { $a -Qua --color never 2>/dev/null | sed 's/^/aur /'; break; }; done; true`, "sh"].concat(sync ? [] : ["--nosync"]));
    }
    Process {
        id: ask
        stdout: StdioCollector {
            onStreamFinished: {
                root.busy = false; if (text.startsWith("!tool")) { root.state = "tool"; return; } if (text.includes("!net")) { root.state = "net"; return; }
                root._take(text.split("\n").map(l => l.match(/^(aur )?(\S+) (\S+) -> (\S+)$/)).filter(m => m).map(m => ({ n: m[2], a: m[3], b: m[4], aur: !!m[1] })));
            }
        }
    }
    function _take(l) { list = l; state = ""; at = Date.now(); file.setText(JSON.stringify({ at: at, list: l })); }
    // Для песочницы: список понарошку
    Timer { id: fake; interval: 900; onTriggered: { root.busy = false; root._take(root.pretend(root.count ? 0 : 24)); } }
    function pretend(n) { const w = ["linux", "mesa", "firefox", "qt6-base", "hyprland", "pipewire", "systemd", "kitty", "ffmpeg", "python", "steam", "zsh"]; return Array.from({ length: n }, (_, i) => ({ n: w[i % 12] + (i < 12 ? "" : "-libs"), a: "1." + i + ".0-1", b: "1." + (i + 1) + ".0-1", aur: i % 8 === 7 })); }
    FileView {
        id: file
        path: Env.stateDir + "/updates.json"; printErrors: false
        onLoadFailed: root._read = true
        onLoaded: { if (root._read) return; try { const j = JSON.parse(text()); if (Array.isArray(j.list)) { root.list = j.list; root.at = +j.at || 0; root.state = ""; } } catch (e) {} root._read = true; }
    }
    // Pacman что-то поставил: пересчитать без сети. Сам журнал большой, его не читаем
    FileView { path: root.watchers > 0 ? "/var/log/pacman.log" : ""; preload: false; watchChanges: true; printErrors: false; onFileChanged: again.restart() }
    Timer { id: again; interval: 6000; onTriggered: if (root.at > 0) root.check(false) }
    // Обновление ставит человек: открываем терминал с обычной командой, пароль и согласие спрашивает она сама
    function install() {
        Env.system(["sh", "-c", `c='if command -v paru >/dev/null; then paru; elif command -v yay >/dev/null; then yay; else sudo pacman -Syu; fi; printf "\\n%s " "$0"; read -r _'
for t in xdg-terminal-exec "$TERMINAL" kitty ghostty alacritty foot wezterm konsole xterm; do [ -n "$t" ] && command -v "$t" >/dev/null || continue
case $t in xdg-terminal-exec|kitty|foot) exec "$t" sh -c "$c" "$0";; wezterm) exec wezterm start -- sh -c "$c" "$0";; *) exec "$t" -e sh -c "$c" "$0";; esac; done`, L.t("Готово, нажми Enter")], "обновление системы");
    }
}
