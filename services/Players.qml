pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.core

// Плеер: выбирается играющий, иначе последний использованный. Из нескольких играющих сначала тот,
// что уже показан, потом настоящий плеер, и только потом браузер. Веб-обои в список не попадают.
Singleton {
    id: root
    readonly property var list: Mpris.players.values.filter(p => !wallPids.includes(pid(p)))
    // Веб-обои рисует встроенный Chromium, и он объявляет себя обычным плеером. Узнаём по процессу
    property var wallPids: []
    function pid(p) { return (String(p?.dbusName ?? "").match(/\.instance_?(\d+)/) ?? [])[1] ?? ""; }
    function browser(p) { return /chromium|chrome|firefox|brave|vivaldi|opera|edge|zen/i.test(p.dbusName + " " + p.identity); }
    readonly property string pids: Mpris.players.values.map(p => pid(p)).filter(i => i).join(" ")
    onPidsChanged: if (pids) check.restart()
    Timer { id: check; interval: 50; onTriggered: { probe.running = false; probe.running = true; } }
    Process {
        id: probe
        command: ["sh", "-c", "for p in $0; do tr '\\0' ' ' < /proc/$p/cmdline 2>/dev/null | grep -qiE 'waywallen|weweb|linux-wallpaperengine' && echo $p; done", root.pids]
        stdout: StdioCollector { onStreamFinished: root.wallPids = text.split("\n").filter(l => l) }
    }
    property var manual: null
    property var last: null
    // Играющий, иначе последний игравший
    readonly property var _now: {
        if (manual && list.includes(manual)) return manual;
        const on = list.filter(p => p.isPlaying);
        const was = shown.p;
        return on.find(p => p === was && !browser(p)) ?? on.find(p => !browser(p)) ?? on.find(p => p === was) ?? on[0] ?? null;
    }
    readonly property var shown: ({ p: null })    // кто показан сейчас; без сигнала, иначе _now зависит сам от себя
    on_NowChanged: if (_now) { last = _now; shown.p = _now; }
    readonly property MprisPlayer active: _now ?? (last && list.includes(last) ? last : list.find(p => !browser(p)) ?? list[0] ?? null)
    readonly property bool has: !!active
    readonly property bool playing: active?.isPlaying ?? false
    readonly property string title: active?.trackTitle || L.t("Ничего не играет")
    readonly property string artist: active?.trackArtist || (has ? active.identity : "")
    readonly property string art: active?.trackArtUrl ?? ""
    readonly property real length: active?.lengthSupported ? active.length : 0
    property real position: 0
    readonly property real progress: length > 0 ? Math.min(1, position / length) : 0
    property int watchers: 0   // сколько мест показывают время

    function toggle() { if (active?.canTogglePlaying) active.togglePlaying(); }
    function next() { if (active?.canGoNext) active.next(); }
    function prev() { if (active?.canGoPrevious) active.previous(); }
    function seek(k) { if (active?.canSeek && length > 0) { active.position = k * length; position = k * length; } }
    function pick(p) { manual = p; }
    function time(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
    function _sync() { const p = active?.positionSupported ? active.position : 0; position = length > 0 ? Math.min(length, p) : p; }
    onTitleChanged: _sync()
    onPlayingChanged: _sync()
    onWatchersChanged: _sync()
    Timer { interval: 1000; repeat: true; running: root.playing && root.watchers > 0; triggeredOnStart: true; onTriggered: root._sync() }
}
