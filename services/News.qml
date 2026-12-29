pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "../core/news.js" as N

// «Что нового»: один раз после обновления, когда человек на обычном столе. Какую версию он уже видел, лежит в состоянии,
// а не в настройках: файл настроек обновление не меняет.
Singleton {
    id: root
    readonly property string version: ver.text().split("\n")[0].trim()          // что стоит сейчас
    property string seen: ""             // до какой версии человек уже читал
    property string from: ""             // с какой показывать
    property bool known: false           // файл состояния прочитан
    property bool due: false             // есть что показать само
    readonly property string lang: L.lang === "ru" ? "ru" : "en"
    readonly property var parts: { const t = file.text(); return version && t ? N.pick(t, from, version, lang) : []; }
    readonly property bool keys: parts.some(p => p.v === "0.13.0")      // в 0.13 переехали клавиши: сверху таблица и кнопка «Прежняя раскладка»

    FileView { id: ver; path: Env.shellDir + "/VERSION"; blockLoading: true; printErrors: false }
    FileView { id: file; path: Env.shellDir + "/CHANGELOG.md"; blockLoading: true; printErrors: false }
    FileView { id: mark; path: Env.stateDir + "/news.json"; atomicWrites: true; printErrors: false; onLoaded: { try { root.seen = String(JSON.parse(text()).seen || ""); } catch (e) {} root._start(); } onLoadFailed: root._start() }
    onVersionChanged: if (version && mark.loaded) Qt.callLater(_start)
    // Первое обновление, после которого это окно вообще есть: откуда пришли, знает ссылка на прежнюю версию
    Process { id: ask; command: ["sh", "-c", "head -1 \"$0/previous/VERSION\" 2>/dev/null", Quickshell.env("TACTO_NEWS_DATA") || (Quickshell.env("XDG_DATA_HOME") || Env.home + "/.local/share") + "/tacto"]; stdout: StdioCollector { onStreamFinished: { const p = text.trim(); root._plan(/^\d+\.\d+/.test(p) && N.cmp(p, root.version) < 0 ? p : ""); } } }
    function _start() {
        if (known || !version) return; known = true;
        if (Env.sandbox && !Quickshell.env("TACTO_NEWS_DATA")) return;       // в песочнице само не выскакивает: мешало бы остальным проверкам
        if (seen) { if (N.cmp(seen, version) < 0) _plan(seen); else from = ""; return; }
        if (Settings.fresh) { read(); return; }        // первая установка: рассказывать не о чем
        ask.running = true;
    }
    function _plan(f) { from = f; due = parts.length > 0; if (!due) read(); }
    // Прочитано. Вернулись на прежнюю версию и обновились снова: второй раз не показываем
    function read() { due = false; if (seen && N.cmp(seen, version) >= 0) return; seen = version; mark.setText(JSON.stringify({ seen: version })); }
    function show() { Ctl.open("news"); }

    // Обычный стол: не замок, не игра, ничего не открыто и не пишется. Ждём, пока так побудет пару секунд
    readonly property bool calm: due && !Ctl.locked && Ctl.panel === "" && !Ctl.overview && !Ctl.settings && !Perf.paused && !Isle.full && !Recorder.on && !Hypr.special && !!Hyprland.focusedMonitor
    onCalmChanged: if (calm) wait.restart(); else wait.stop()
    Timer { id: wait; interval: 2600; onTriggered: if (root.calm) root.show() }
}
