pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "beat.js" as Beat

// Звук полосами через cava. Работает, только пока играет музыка и кто-то смотрит.
// Полосы одной песни ходят в узком коридоре, поэтому каждая растягивается на свой недавний размах: движение видно и в тихой музыке.
Singleton {
    id: root
    property int watchers: 0
    readonly property int count: 13
    readonly property int fine: 32
    property var bars: _zero(13)     // островку и Точке хватает тринадцати
    property var wave: _zero(32)     // подробно, для виджетов. Всё в пределах 0..1
    property var tops: _zero(32)     // вершины: взлетают сразу, опускаются не спеша
    property int beats: 0            // растёт на каждом ударе. Счёт ведёт beat.js: он держит темп, поэтому удары ровные
    property real force: 1           // сила последнего удара, 0..1
    signal tick(real dt)             // новый кадр звука, и ещё немного после остановки, пока всё оседает
    readonly property int fps: Perf.visualizer === "visible" ? 15 : 30
    readonly property int rate: fps * 2      // cava слушаем вдвое чаще, чем рисуем: удару нужна точность
    readonly property bool want: watchers > 0 && Players.playing && Perf.visualizer !== "no"
    onWantChanged: if (want) { _tail = 0; _last = ""; _ear = Beat.make(rate); } else _tail = 3.2

    property string _last: ""        // в тишине строки одинаковые, перерисовывать нечего
    property var _lo: _zero(32)
    property var _hi: _zero(32)
    property var _ear: null
    property bool _odd: false
    property real _tail: 0
    function _zero(n) { return new Array(n).fill(0); }
    function _show(w, dt) {
        wave = w; tops = tops.map((t, i) => Math.max(w[i], t - dt * 0.75));
        bars = bars.map((b, i) => { const a = Math.floor(i * fine / count), z = Math.floor((i + 1) * fine / count); let s = 0; for (let j = a; j < z; j++) s += w[j]; return s / (z - a); });
        tick(dt);
    }
    function _hear(l) {
        if (!want || l === _last && !tops.some(t => t > 0)) return;
        const p = l.split(";"); if (p.length <= fine) return; _last = l; p.length = fine; for (let i = 0; i < fine; i++) p[i] = +p[i] / 10;
        if (_ear?.rate !== rate) _ear = Beat.make(rate); const hit = Beat.feed(_ear, p); if (hit) { force = hit; beats++; }
        _odd = !_odd; if (_odd) return;
        const dt = 1 / fps, w = new Array(fine);
        for (let i = 0; i < fine; i++) {
            const x = p[i], hi = _hi[i] = Math.max(x, _hi[i] - 10 * dt), lo = _lo[i] = Math.min(x, _lo[i] + 8 * dt, hi * 0.6);
            w[i] = Math.max(0, Math.min(1, x * 0.002 + 0.85 * Math.min(1, x / 5) * (x - lo) / Math.max(10, hi - lo)));
        }
        _show(w, dt);
    }
    Timer { running: root._tail > 0; repeat: true; interval: 33; onTriggered: { root._tail -= 0.033; root._show(root.wave.map(v => v < 0.01 ? 0 : v * 0.78), 0.033); } }
    // Сама cava просит у PipeWire буфер 512, и весь звук на ходу перестраивается с обычных 1024: на смене стола, когда фон просыпается, это слышно треском
    Process {
        running: root.want
        command: ["sh", "-c", "exec env PIPEWIRE_LATENCY=1024/48000 cava -p /dev/stdin <<'C'\n[general]\nbars=" + root.fine + "\nframerate=" + root.rate + "\nautosens=1\nsleep_timer=2\n[input]\nmethod=pipewire\nsource=auto\n[output]\nmethod=raw\nraw_target=/dev/stdout\ndata_format=ascii\nascii_max_range=1000\nchannels=mono\n[smoothing]\nnoise_reduction=30\nC"]
        stdout: SplitParser { onRead: l => root._hear(l) }
    }
}
