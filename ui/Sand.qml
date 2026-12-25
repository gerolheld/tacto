import QtQuick
import qs.core
import qs.services

// Песочные часы из точек, они же таймер. Нажать: перевернуть и пустить. Ещё раз: положить набок, песок замрёт.
// Песок сыплется туда, куда смотрит низ, поэтому в повороте пересыпается сам.
Item {
    id: root
    property bool alive: true
    property color ink: Theme.text
    property color accent: Theme.accent
    property color glass: Theme.alpha(ink, 0.32)
    readonly property int cols: 13
    readonly property int rows: 27
    readonly property int neck: 13
    readonly property real cell: Math.min(width / cols, height / rows)
    readonly property int full: 74            // столько зёрен влезает в половину

    // Полуширина стекла в ряду
    function half(y) { const d = Math.abs(y - neck); return d === 0 ? 0 : d < 2 ? 1 : d > 11 ? 5 : Math.min(5, 1 + Math.floor((d - 1) * 0.62)); }
    function inside(x, y) { return y > 0 && y < rows - 1 && Math.abs(x - 6) <= half(y); }

    property int turns: 0                     // сколько раз перевернули
    readonly property bool lying: !Countdown.running && !Countdown.done && Countdown.left < Countdown.total
    readonly property real goal: turns * 180 + (lying ? 90 : 0)
    Spring { id: rot; kind: Motion.gentle; to: root.goal; eps: 0.05; onRunningChanged: root.wake() }
    readonly property bool flipped: Math.cos(goal * Math.PI / 180) < 0
    property var grains: []                   // [x, y]
    property var busy: ({})
    readonly property int amount: Math.max(4, Math.min(full, Math.round(full * Math.sqrt(Countdown.total / 3600))))
    onAmountChanged: fit()
    Component.onCompleted: { fit(); if (Countdown.running) turns = 1; for (let i = 0; i < 160; i++) if (!step(true)) break; put(); }
    function key(x, y) { return x + y * cols; }
    // Крутят колесо: зёрна сыплются сверху или исчезают с верхушки
    function fit() {
        const g = grains.slice(), up = flipped ? 1 : -1; let n = g.length;
        if (n > amount) { g.sort((a, b) => (a[1] - b[1]) * -up); g.splice(0, n - amount); }
        for (let i = 0; n + i < amount && i < full; i++) { const b = {}; g.forEach(p => b[key(p[0], p[1])] = 1); let ok = false; for (let r = 1; r < 12 && !ok; r++) for (const x of [6, 5, 7, 4, 8, 3, 9]) { const y = neck - r * up * 1; if (inside(x, y) && !b[key(x, y)]) { g.push([x, y]); ok = true; break; } } if (!ok) break; }
        grains = g; busy = {}; g.forEach(p => busy[key(p[0], p[1])] = 1); wake();
    }
    // Один шаг: каждое зерно пробует упасть вниз или вбок. pass: сколько зёрен пропустить через горлышко
    function step(quiet) {
        const a = (quiet ? goal : rot.value) * Math.PI / 180, gx = Math.sin(a), gy = Math.cos(a), dirs = [[0, 1], [1, 1], [1, 0], [1, -1], [0, -1], [-1, -1], [-1, 0], [-1, 1]], k = Math.round(Math.atan2(gx, gy) / (Math.PI / 4)) & 7;
        const d = [dirs[k], dirs[(k + 1) & 7], dirs[(k + 7) & 7]], l = grains, upright = Math.abs(gy) > 0.92, low = gy > 0; let moved = false;
        let above = 0; if (upright) l.forEach(p => { if (low ? p[1] < neck : p[1] > neck) above++; });
        const want = Countdown.running ? Math.round(amount * Countdown.left / Math.max(1, Countdown.total)) : 0; let pass = upright ? above - want : 0;
        l.sort((p, q) => (q[0] * gx + q[1] * gy) - (p[0] * gx + p[1] * gy));
        for (const p of l) {
            const flip = Math.random() < 0.5;
            for (let i = 0; i < 3; i++) {
                const q = d[i === 0 ? 0 : flip ? i : 3 - i], x = p[0] + q[0], y = p[1] + q[1]; if (!inside(x, y) || busy[key(x, y)]) continue;
                if (y === neck && p[1] !== neck && pass <= 0) continue; if (i && Math.abs(p[1] - neck) < 2 && y !== neck && inside(p[0], p[1] + d[0][1]) === false && x !== 6 && Math.abs(x - 6) > Math.abs(p[0] - 6)) continue;
                if (y === neck) pass--; delete busy[key(p[0], p[1])]; p[0] = x; p[1] = y; busy[key(x, y)] = 1; moved = true; break;
            }
        }
        return moved;
    }
    function put() { const w = cell * Theme.dots.size; for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i), p = grains[i]; if (!it) continue; it.visible = !!p; if (p) { it.x = (p[0] + 0.5) * cell - w / 2; it.y = (p[1] + 0.5) * cell - w / 2; } } }
    onCellChanged: put()
    function wake() { if (alive && !run.running) run.start(); }
    onAliveChanged: if (alive) wake()
    Timer { id: run; interval: 32; repeat: true; onTriggered: { const m = root.step(false); root.put(); if (!m && !rot.running) stop(); } }
    Connections {
        target: Countdown
        function onLeftChanged() { root.wake(); }
        function onRunningChanged() { if (Countdown.running && Countdown.left === Countdown.total) root.turns++; root.wake(); }
    }
    Item {
        layer.enabled: Theme.glitch > 0.01; layer.effect: Fringe { gap: root.cell * 0.24 * Math.min(1.5, Glitch.power) }
        width: root.cols * root.cell; height: root.rows * root.cell; anchors.centerIn: parent; rotation: rot.value
        scale: 1 - Math.abs(Math.sin(rot.value * Math.PI / 180)) * Math.max(0, 1 - (root.width - 20) / height)      // набок ложится целиком, не вылезая за края
        Repeater { // стекло
            model: { const o = []; for (let y = 0; y < root.rows; y++) { if (y === 0 || y === root.rows - 1) { for (let x = 1; x < root.cols - 1; x++) o.push([x, y]); continue; } const h = root.half(y) + 1; o.push([6 - h, y], [6 + h, y]); } return o; }
            Rectangle { required property var modelData; readonly property real w: root.cell * Theme.dots.size * 0.62; x: (modelData[0] + 0.5) * root.cell - w / 2; y: (modelData[1] + 0.5) * root.cell - w / 2; width: w; height: w; radius: w / 2 * Theme.dots.round; color: root.glass }
        }
        Repeater { id: rep; model: root.full; onCountChanged: root.put(); Rectangle { width: root.cell * Theme.dots.size; height: width; radius: width / 2 * Theme.dots.round; color: Countdown.done ? root.accent : root.ink; visible: false; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.slowMs) } } } }
    }
}
