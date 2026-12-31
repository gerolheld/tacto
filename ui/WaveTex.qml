import QtQuick
import qs.core
import qs.services

// Звук маленькой картинкой 32×rows для шейдеров. Строка head это «сейчас», остальные прошлые мгновения по кругу.
// Красный канал: полосы, зелёный: их вершины. Одинаковую строку второй раз не рисует.
// Звук пропал по любой причине (пауза, плеер закрыт, виджет ушёл под окна, cava уснула): картинка сама плавно
// опускается до ровной и только потом замирает.
Canvas {
    id: root
    property bool on: true           // слушать музыку
    property bool keep: false        // рисунок ещё не доиграл, хотя звук уже ровный
    property bool demo: false        // показ в меню: без музыки рисуется придуманная
    property bool moving: false      // и она движется
    property bool mute: false        // плеер играет, а звука нет: для показа всё равно придуманная
    property int rows: 1
    property real speed: 0           // сколько прошлых строк уходит за секунду
    property bool round: false       // сгладить соседние полосы: горам нужны склоны, а не ступени
    property int head: 0
    property real shift: 0
    signal stepped(real dt)
    property var _rows: []
    property var _dirty: []
    property var _w: new Array(32).fill(0)
    property var _t: new Array(32).fill(0)
    property real _p: 2.4
    width: 32; height: rows; canvasSize: Qt.size(32, rows); opacity: 0
    renderStrategy: Canvas.Immediate; renderTarget: Canvas.Image
    function _soft(w) { return w.map((v, i) => v * 0.4 + ((w[i - 1] ?? v) + (w[i + 1] ?? v)) * 0.22 + ((w[i - 2] ?? v) + (w[i + 2] ?? v)) * 0.08); }
    function _put(i, w, t) { const o = _rows[i]; if (o && o[0].every((v, k) => v === w[k]) && o[1].every((v, k) => v === t[k])) return; _rows[i] = [w, t]; if (!_dirty.includes(i)) _dirty.push(i); requestPaint(); }
    function _step(dt, w, t) {
        _w = w; _t = t;
        if (speed > 0) { let s = shift + dt * speed; while (s >= 1) { s -= 1; head = (head + 1) % rows; } shift = s; }
        _put(head, round ? _soft(w) : w, t); stepped(dt);
    }
    function _flat() { return !_rows.some(r => r && (r[0].some(v => v > 0) || r[1].some(v => v > 0))); }
    readonly property bool heard: on && Cava.want && !mute
    Connections { target: Cava; function onTick(dt) { if (!root.on || root.mute) return; fall.stop(); root._step(dt, Cava.wave, Cava.tops); hush.restart(); } }
    onOnChanged: if (!on && !demo) fall.start()
    onDemoChanged: if (demo) fall.stop()
    Timer { id: hush; interval: 180; onTriggered: if (!root.demo) fall.start() }
    Timer {
        id: fall
        interval: 33; repeat: true
        onTriggered: { const w = root._w.map(v => v < 0.01 ? 0 : v * 0.82); root._step(0.033, w, root._t.map((t, i) => Math.max(w[i], t - 0.028))); if (!root.keep && root._flat()) stop(); }
    }
    // Придуманная музыка для показа
    function _dream(dt) {
        _p += dt; const p = _p, w = []; for (let i = 0; i < 32; i++) w.push(Math.max(0.03, Math.min(1, (0.82 - i * 0.014) * (0.5 + 0.5 * Math.sin(i * 0.9 + p * 2.1) * Math.sin(i * 0.37 - p * 1.3)) + 0.45 * Math.pow(Math.max(0, Math.sin(p * 6.5)), 3) * Math.exp(-i / 5))));
        _step(dt, w, _t.map((t, i) => Math.max(w[i], t - dt * 0.75)));
    }
    // Для показа сразу готовый рисунок, а не ровная линия
    readonly property bool posed: demo && !heard && available
    onPosedChanged: if (posed) for (let i = 0; i < Math.max(12, rows * 3); i++) _dream(speed > 0 ? 0.34 / speed : 0.04)
    Timer { running: root.demo && root.moving && !root.heard && Motion.on; interval: 33; repeat: true; onTriggered: root._dream(0.033) }
    onAvailableChanged: { _dirty = [...Array(rows).keys()]; requestPaint(); }
    onPaint: {
        const c = getContext("2d"), list = _dirty; _dirty = [];
        for (const y of list) { const r = _rows[y]; for (let x = 0; x < 32; x++) { c.fillStyle = Qt.rgba(r ? r[0][x] : 0, r ? r[1][x] : 0, 0, 1); c.fillRect(x, y, 1, 1); } }
    }
}
