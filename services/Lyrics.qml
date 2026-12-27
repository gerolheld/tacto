pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Текст песни с lrclib.net. Выключен, пока не включат: наружу уходят только название, исполнитель и длина песни.
Singleton {
    id: root
    readonly property bool on: Settings.v.lyrics_on
    property int watchers: 0
    property var lines: []           // [{ at, s }], at в секундах, без времени at: -1
    property string state: ""        // wait, none, net, пусто: текст есть
    readonly property bool timed: lines.length > 0 && lines[0].at >= 0
    property real now: 0             // секунда песни, точнее, чем у Players
    property int line: -1            // какая строка звучит
    readonly property string key: Players.has && Players.active?.trackTitle ? _clean(Players.active.trackTitle) + "\n" + _who(Players.active.trackArtist) : ""
    property string _for: ""
    property var _kept: ({})         // последние найденные, чтобы не спрашивать снова
    // Названия из браузера: «Song (Official Video)», исполнитель «Name - Topic»
    function _clean(s) { return String(s ?? "").replace(/\s*[\(\[][^\)\]]*(official|video|audio|lyric|клип|видео|remaster|visuali[sz]er|\bmv\b|\bhd\b|\b4k\b)[^\)\]]*[\)\]]/gi, "").trim(); }
    function _who(s) { return String(s ?? "").replace(/\s+-\s+Topic$/i, "").replace(/VEVO$/, "").trim(); }
    readonly property bool want: on && watchers > 0 && key !== ""
    onWantChanged: _look()
    onKeyChanged: _look()
    function _look() {
        if (on && key === _for && (state !== "net" || !want)) return;
        lines = []; line = -1; _for = ""; later.stop();
        if (!want) { state = ""; return; }
        if (_kept[key]) { _take(_kept[key]); return; }
        state = "wait"; later.restart();
    }
    Timer { id: later; interval: 700; onTriggered: root._ask() }
    function _ask() {
        const p = key.split("\n"); get.key = key;
        get.exec([Env.shellDir + "/scripts/lyrics.sh", Quickshell.env("TACTO_LYRICS_API") || "https://lrclib.net/api", p[0], p[1], String(Math.round(Players.length))]);
    }
    Process {
        id: get
        property string key: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (get.key !== root.key || !root.want) return;
                let j; try { j = JSON.parse(text); } catch (e) { root._for = root.key; root.state = "net"; return; }
                if (Array.isArray(j)) { const len = Players.length, d = x => (x.syncedLyrics ? 0 : 1000) + (len > 0 ? Math.abs(x.duration - len) : 0); j = j.filter(x => x.syncedLyrics || x.plainLyrics).sort((a, b) => d(a) - d(b))[0] ?? {}; if (len > 0 && Math.abs(j.duration - len) > 12) j.syncedLyrics = null; }
                const l = root.parse(j.syncedLyrics, j.plainLyrics), keep = Object.assign({}, root._kept); keep[root.key] = l;
                const ks = Object.keys(keep); if (ks.length > 30) delete keep[ks[0]];
                root._kept = keep; root._take(l);
            }
        }
    }
    function parse(lrc, plain) {
        const out = [];
        if (lrc) lrc.split("\n").forEach(l => { const t = (l.match(/\[\d+:\d+(?:[.:]\d+)?\]/g) || []).map(x => x.match(/(\d+):(\d+(?:[.:]\d+)?)/)), s = l.replace(/\[[^\]]*\]/g, "").replace(/<\d[^>]*>/g, "").trim(); t.forEach(m => out.push({ at: +m[1] * 60 + parseFloat(m[2].replace(":", ".")), s: s })); });
        if (out.length) return out.sort((a, b) => a.at - b.at);
        return (plain || "").split("\n").map(s => ({ at: -1, s: s.trim() }));
    }
    function _take(l) { _for = key; lines = l.length > 1 || l[0]?.s ? l : []; state = lines.length ? "" : "none"; _tick(); }
    function retry() { _for = ""; _look(); }
    Timer { id: again; property int tries: 0; interval: tries ? 60000 : 5000; running: root.want && root.state === "net"; onTriggered: { tries++; root.retry(); } }
    onStateChanged: if (state === "") again.tries = 0
    function _tick() {
        const p = Players.active; now = p?.positionSupported ? p.position : 0; if (!timed) { line = -1; return; }
        let i = line >= 0 && line < lines.length && lines[line].at <= now ? line : -1; while (i + 1 < lines.length && lines[i + 1].at <= now + 0.05) i++; if (i !== line) line = i;
    }
    // Какая доля строки прозвучала. Последние полсекунды строка обычно дотягивается, поэтому чуть быстрее
    readonly property real part: { if (line < 0 || line >= lines.length) return 0; const a = lines[line].at, b = line + 1 < lines.length ? lines[line + 1].at : a + 4; return Math.max(0, Math.min(1, (now - a) / Math.max(0.6, Math.min(b - a, 12) * 0.86))); }
    function jump(i) { if (timed && lines[i] && Players.length > 0) { Players.seek(lines[i].at / Players.length); after.restart(); } }
    Timer { id: after; interval: 60; onTriggered: root._tick() }
    Connections { target: Players; enabled: root.want; function onPositionChanged() { if (!run.running) root._tick(); } }
    Timer { id: run; interval: 70; repeat: true; running: root.want && root.timed && Players.playing; onTriggered: root._tick() }
}
