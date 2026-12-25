import QtQuick
import qs.core
import "dots.js" as Dots

// Рой: каждая точка это частица со своей пружиной. Расступаются от курсора, от щелчка разлетаются,
// при смене рисунка лишние осыпаются на дно и собираются в новый. Когда всё стоит, кадров нет.
Item {
    id: root
    property var dots: []            // [x, y, красная] в клетках
    property int cols: 1
    property int rows: 1
    property real cell: 10
    property bool alive: true
    property color ink: Theme.text
    property color accent: Theme.accent
    property real reach: 80
    property real force: 46
    property real floor: height      // куда осыпаются
    property bool pour: true
    readonly property bool hovered: hov.hovered
    signal poked()
    width: cols * cell; height: rows * cell

    property var _p: []
    property int cap: 0
    onDotsChanged: _aim()
    onCellChanged: { _p.forEach(p => { p.x = (p.tx + 0.5) * cell; p.y = (p.ty + 0.5) * cell; }); _wake(); }
    Component.onCompleted: _aim()
    function _wake() { if (!clock.running) clock.start(); }
    function _aim() {
        const want = new Map(dots.map(d => [d[0] + "_" + d[1], d])), free = [], first = !_p.length;
        _p.forEach(p => { const d = p.on ? want.get(p.key) : null; if (d) { p.red = d[2]; want.delete(p.key); } else free.push(p); });
        if (alive && !first && Motion.on) { root.pouring = true; Glitch.drift(); }
        [...want.entries()].forEach(([key, d], i) => {
            let b = -1, d0 = 1e9; free.forEach((p, j) => { const q = Math.abs(p.tx - d[0]) + Math.abs(p.ty - d[1]) * 0.3 + (p.on ? 0 : 4); if (q < d0) { d0 = q; b = j; } });
            let p; if (b >= 0) p = free.splice(b, 1)[0]; else { p = { x: (d[0] + 0.5) * cell, y: first ? (d[1] + 0.5) * cell : root.floor, vx: 0, vy: 0, s: first ? 1 : 0, k: 210 + Math.random() * 170 }; _p.push(p); }
            if (!p.on && p.s < 0.02) { p.x = (d[0] + 0.5) * cell; p.y = root.floor; }
            p.on = true; p.key = key; p.tx = d[0]; p.ty = d[1]; p.red = d[2]; _drop(p, first);
        });
        free.forEach(p => { p.on = false; p.key = ""; _drop(p, false); });
        const n = Math.ceil(_p.length / 24) * 24; if (n > cap) cap = n;
        if (!alive || !Motion.on || first) _rest(); else _wake();
    }
    property bool pouring: false
    function _drop(p, still) { p.fall = still || !pour || !alive ? 0 : 0.30 + Math.random() * 0.38; if (p.fall) { p.vx += (Math.random() - 0.5) * 130; p.vy -= Math.random() * 90; } }
    function _rest() { _p.forEach(p => { p.x = (p.tx + 0.5) * cell; p.y = (p.ty + 0.5) * cell; p.vx = p.vy = p.fall = 0; p.s = p.on ? 1 : 0; }); _put(); }
    function _put() {
        const w = cell * Theme.dots.size;
        for (let i = 0; i < _p.length && i < rep.count; i++) { const p = _p[i], it = rep.itemAt(i); if (!it) continue; it.x = p.x - w / 2; it.y = p.y - w / 2; it.scale = p.s; it.red = p.red; }
    }
    // Разлёт от точки: щелчок или встряска
    function burst(x, y, power) { if (!alive) return; _p.forEach(p => { const dx = p.x - x, dy = p.y - y, d = Math.max(12, Math.hypot(dx, dy)), f = power / (1 + d / 70); p.vx += dx / d * f; p.vy += dy / d * f; }); _wake(); }
    onAliveChanged: if (!alive) { clock.stop(); _rest(); }

    HoverHandler { id: hov; enabled: root.alive; onPointChanged: root._wake(); onHoveredChanged: root._wake(); margin: root.reach * 0.4 }
    TapHandler { enabled: root.alive; onTapped: e => { root.burst(e.position.x, e.position.y, 900); root.poked(); } }
    FrameAnimation {
        id: clock
        onTriggered: {
            const t = Math.min(frameTime, 0.03); if (t <= 0) return;
            const hot = hov.hovered, cx = hov.point.position.x, cy = hov.point.position.y, R = root.reach, c = root.cell, fl = root.floor - c * 0.4; let calm = true;
            for (const p of root._p) {
                if (p.fall > 0) {
                    p.fall -= t; p.vy += 2300 * t; p.x += p.vx * t; p.y += p.vy * t; calm = false;
                    if (p.y > fl) { p.y = fl; p.vy *= -0.32; p.vx *= 0.75; }
                    if (!p.on) p.s = Math.max(0, p.s - t * 1.6); continue;
                }
                if (!p.on) { if (p.s > 0) { p.s = Math.max(0, p.s - t * 5); calm = false; } continue; }
                let gx = (p.tx + 0.5) * c, gy = (p.ty + 0.5) * c, gs = 1;
                if (hot) { const dx = gx - cx, dy = gy - cy, d = Math.hypot(dx, dy); if (d < R) { const q = 1 - d / R, f = q * q * root.force / Math.max(d, 4); gx += dx * f; gy += dy * f; gs = 1 - 0.42 * q; } }
                const z = 2 * Math.sqrt(p.k) * 0.52; p.vx += (p.k * (gx - p.x) - z * p.vx) * t; p.vy += (p.k * (gy - p.y) - z * p.vy) * t; p.x += p.vx * t; p.y += p.vy * t; p.s += (gs - p.s) * Math.min(1, t * 14);
                if (Math.abs(gx - p.x) + Math.abs(gy - p.y) > 0.12 || Math.abs(p.vx) + Math.abs(p.vy) > 2.5 || Math.abs(gs - p.s) > 0.01) calm = false;
            }
            root._put(); if (calm) { stop(); root.pouring = false; }
        }
    }
    Item { // слой со следами цвета есть только в «Глитче». Запас нужен точкам, которые разлетелись и осыпались на дно
        id: pile
        readonly property bool split: Theme.glitch > 0.01
        readonly property real edge: split ? root.cell * 3 : 0
        x: -edge; y: -edge; width: root.width + edge * 2; height: Math.max(root.height, root.floor) + edge * 2
        layer.enabled: split; layer.effect: Fringe { gap: root.cell * 0.30 * Math.min(1.5, Glitch.power) * (1 + near.value * 0.8); row: root.cell; edge: pile.edge }
        Spring { id: near; kind: Motion.gentle; to: Glitch.lively && root.hovered ? 1 : 0; eps: 0.01 }      // под курсором цвет расходится шире
        Item {
            x: pile.edge; y: pile.edge
            Repeater {
                id: rep
                model: root.cap
                onCountChanged: if (count === root.cap) root._put()
                Rectangle { property bool red: false; width: root.cell * Theme.dots.size; height: width; radius: width / 2 * Theme.dots.round; color: red ? root.accent : root.ink; scale: 0; visible: scale > 0.01 }
            }
        }
    }
}
