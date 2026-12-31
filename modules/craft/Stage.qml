import QtQuick
import qs.core
import qs.ui
import qs.services
import "../widgets"
import "../../services/craft.js" as C

// Живой виджет крупно. Блоки двигают и тянут мышью, они липнут к середине, краям и друг к другу.
Item {
    id: root
    property var page
    readonly property real cell: Settings.v.widgets_cell
    readonly property real gap: Settings.v.widgets_gap
    readonly property real low: 58 + tray.value * 142
    Spring { id: tray; to: root.page.tries.length ? 1 : 0; eps: 0.003 }
    Spring { id: ww; to: root.page.size[0] * (root.cell + root.gap) - root.gap; eps: 0.1; Component.onCompleted: jump(to) }
    Spring { id: hh; to: root.page.size[1] * (root.cell + root.gap) - root.gap; eps: 0.1; Component.onCompleted: jump(to) }
    function frame() { const b = canvas.box(page.now), p = canvas.mapToItem(null, b.x, b.y); return { x: p.x, y: p.y, w: b.w, h: b.h, W: canvas.width, H: canvas.height, z: canvas.z_ }; }      // для проверок
    function nudge(dx, dy, big) {
        const l = page.now, s = 0.01; if (big) { page.put(l.id, { w: Math.max(0.03, Math.min(1, l.w + dx * s * 2)), h: Math.max(0.03, Math.min(1, l.h - dy * s * 2)) }, "grow" + l.id); return; }
        page.put(l.id, { x: Math.max(0, Math.min(1, l.x + dx * s)), y: Math.max(0, Math.min(1, l.y + dy * s)) }, "move" + l.id);
    }
    Rectangle { anchors.fill: area; radius: Theme.radiusXl; color: Theme.base; border.width: Theme.lineW; border.color: Theme.line }
    Item {
        id: area
        width: parent.width; height: parent.height - root.low
        MouseArea { anchors.fill: parent; onPressed: { root.page.forceActiveFocus(); root.page.sel = ""; } }
        Item {
            id: canvas
            readonly property real z_: Math.min(2.6, (area.width - 90) / ww.value, (area.height - 90) / hh.value)
            width: ww.value * z_; height: hh.value * z_; anchors.centerIn: parent
            Face {
                enabled: false; width: ww.value; height: hh.value; scale: canvas.z_; transformOrigin: Item.TopLeft
                type: "own"; w: ({ type: "own", w: root.page.size[0], h: root.page.size[1], o: root.page.o }); cell: root.cell; gap: root.gap; live: root.page.open; awake: true; show_: true
            }
            // Направляющие: видно, к чему прилипло
            component Guide: Rectangle { property bool on: false; color: Theme.accent; opacity: on ? 0.9 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
            Guide { on: hand.gx >= 0; x: Math.max(0, hand.gx) * canvas.width; y: -24; width: 1; height: canvas.height + 48; Behavior on x { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
            Guide { on: hand.gy >= 0; y: Math.max(0, hand.gy) * canvas.height; x: -24; height: 1; width: canvas.width + 48; Behavior on y { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
            // Прямоугольник блока на холсте. У круглых и ровных стороны равны, как и на самом виджете
            function box(l) { let w = l.w * width, h = l.h * height; if (["ring", "dial", "icon"].includes(l.k) || l.square) w = h = Math.min(w, h); return { x: l.x * width, y: l.y * height, w: w, h: h }; }
            function inside(l, px, py) { const b = box(l), a = -l.rot * Math.PI / 180, dx = px - b.x, dy = py - b.y, x = dx * Math.cos(a) - dy * Math.sin(a), y = dx * Math.sin(a) + dy * Math.cos(a), m = 6; return Math.abs(x) <= b.w / 2 + m && Math.abs(y) <= b.h / 2 + m; }
            function under(px, py) { return root.page.d.l.filter(l => !l.hide && inside(l, px, py)).reverse(); }      // верхний первым
            MouseArea {
                id: hand
                property string at: ""       // кто под курсором
                property real gx: -1
                property real gy: -1
                property var from: null
                property bool moved: false
                property bool fresh: false   // выбран этим же нажатием
                anchors.fill: parent; anchors.margins: -30; hoverEnabled: true; preventStealing: true
                cursorShape: from && moved ? Qt.ClosedHandCursor : at ? Qt.OpenHandCursor : Qt.ArrowCursor
                function spot(e) { return Qt.point(e.x - 30, e.y - 30); }
                onExited: if (!pressed) at = ""
                onPressed: e => {
                    root.page.forceActiveFocus(); const p = spot(e), l = canvas.under(p.x, p.y); moved = false; if (!l.length) { root.page.sel = ""; from = null; return; }
                    const t = l.find(x => x.id === root.page.sel) ?? l[0]; fresh = t.id !== root.page.sel; root.page.sel = t.id; from = { px: p.x, py: p.y, id: t.id, x: t.x, y: t.y, under: l.map(x => x.id) }; Sfx.play("press");
                }
                // Липнет к середине и краям виджета и к середине соседей
                function stick(v, half, others, size) {
                    let best = 7 / size, to = v, line = -1; const tryIt = (c, g) => { const s = Math.abs(v - c); if (s < best) { best = s; to = c; line = g; } };
                    tryIt(0.5, 0.5); tryIt(half, 0); tryIt(1 - half, 1); others.forEach(o => { tryIt(o, o); }); return [to, line];
                }
                onPositionChanged: e => {
                    const p = spot(e); if (!from || !pressed) { at = canvas.under(p.x, p.y)[0]?.id ?? ""; return; }
                    const dx = p.x - from.px, dy = p.y - from.py; if (!moved && Math.hypot(dx, dy) < 4) return; const l = root.page.d.l.find(x => x.id === from.id); if (!l) return; if (!moved) { moved = true; Craft.hand = l.id; root.page.keep(); }
                    const b = canvas.box(l), rest = root.page.d.l.filter(x => x.id !== l.id && !x.hide), free = e.modifiers & Qt.AltModifier;
                    const x = free ? [from.x + dx / canvas.width, -1] : stick(from.x + dx / canvas.width, b.w / 2 / canvas.width, rest.map(r => r.x), canvas.width), y = free ? [from.y + dy / canvas.height, -1] : stick(from.y + dy / canvas.height, b.h / 2 / canvas.height, rest.map(r => r.y), canvas.height);
                    if (x[1] >= 0 && gx !== x[1] || y[1] >= 0 && gy !== y[1]) Sfx.play("tick"); gx = x[1]; gy = y[1];
                    root.page.layers(root.page.d.l.map(q => q.id === l.id ? Object.assign({}, q, { x: Math.max(0, Math.min(1, x[0])), y: Math.max(0, Math.min(1, y[0])) }) : q));
                }
                function end() { Craft.hand = ""; gx = gy = -1; from = null; }
                onReleased: { if (from && !moved && !fresh && from.under.length > 1) root.page.sel = from.under[(from.under.indexOf(root.page.sel) + 1) % from.under.length]; if (moved) Sfx.play("drop"); end(); }      // второй щелчок на том же месте: следующий под ним
                onCanceled: end()
                onWheel: e => { const l = root.page.now; if (!l) return; const s = e.angleDelta.y > 0 ? 1.05 : 1 / 1.05; root.page.put(l.id, { w: Math.max(0.03, Math.min(1, l.w * s)), h: Math.max(0.03, Math.min(1, l.h * s)) }, "wheel" + l.id); }
            }
            Repeater {
                model: 2       // рамка выбранного и того, что под курсором
                Item {
                    id: fr
                    required property int index
                    readonly property bool main: index === 0
                    readonly property var l: root.page.d.l.find(x => x.id === (fr.main ? root.page.sel : hand.at)) ?? null
                    property var last: null
                    onLChanged: if (l) last = l
                    readonly property var b: last ? canvas.box(last) : ({ x: 0, y: 0, w: 0, h: 0 })
                    readonly property bool quick: !fr.main || Craft.hand !== ""
                    Spring { id: fx; to: fr.b.x; animate: !fr.quick; eps: 0.1 }
                    Spring { id: fy; to: fr.b.y; animate: !fr.quick; eps: 0.1 }
                    Spring { id: fw; to: fr.b.w; animate: !fr.quick; eps: 0.1 }
                    Spring { id: fh; to: fr.b.h; animate: !fr.quick; eps: 0.1 }
                    Spring { id: vis; kind: Motion.snap; to: fr.l && (fr.main || hand.at !== root.page.sel && !hand.pressed) ? 1 : 0; eps: 0.004 }
                    x: fx.value - fw.value / 2; y: fy.value - fh.value / 2; width: fw.value; height: fh.value; rotation: last?.rot ?? 0; visible: vis.value > 0.01; opacity: vis.value * (main ? 1 : 0.5)
                    Rectangle { anchors.fill: parent; anchors.margins: -3 * vis.value; color: Theme.clear; radius: Theme.radiusS; border.width: Theme.focusW; border.color: fr.main ? Theme.accent : Theme.text2 }
                    Repeater {
                        model: fr.main ? [[-1, -1], [1, -1], [1, 1], [-1, 1], [1, 0], [-1, 0], [0, 1], [0, -1]] : []
                        Rectangle {
                            id: grip
                            required property var modelData
                            readonly property bool even: !!fr.last && (["ring", "dial", "icon"].includes(fr.last.k) || !!fr.last.square)
                            readonly property bool corner: modelData[0] !== 0 && modelData[1] !== 0
                            visible: corner || !even
                            width: corner ? 12 : modelData[0] ? 6 : 20; height: corner ? 12 : modelData[0] ? 20 : 6; radius: Theme.pill(Math.min(width, height)); color: Theme.accent; scale: vis.value * (ga.containsMouse || ga.pressed ? 1.35 : 1)
                            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
                            x: fr.width / 2 + modelData[0] * (fr.width / 2 + 3) - width / 2; y: fr.height / 2 + modelData[1] * (fr.height / 2 + 3) - height / 2
                            MouseArea {
                                id: ga
                                property var s: null
                                anchors.fill: parent; anchors.margins: -7; hoverEnabled: true; preventStealing: true
                                cursorShape: !grip.corner ? grip.modelData[0] ? Qt.SizeHorCursor : Qt.SizeVerCursor : grip.modelData[0] * grip.modelData[1] > 0 ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                                onPressed: e => { const p = mapToItem(canvas, e.x, e.y), b = canvas.box(fr.l); s = { p: p, b: b, a: fr.l.rot * Math.PI / 180, id: fr.l.id }; root.page.keep(); Craft.hand = s.id; Sfx.play("press"); }
                                // Противоположная сторона стоит на месте, с Alt растёт от середины
                                onPositionChanged: e => {
                                    if (!s || !pressed) return; const p = mapToItem(canvas, e.x, e.y), mid = e.modifiers & Qt.AltModifier, dx = p.x - s.p.x, dy = p.y - s.p.y, c = Math.cos(s.a), n = Math.sin(s.a), qx = (dx * c + dy * n) * grip.modelData[0], qy = (dy * c - dx * n) * grip.modelData[1], t = mid ? 2 : 1, min = 8;
                                    let w = Math.max(min, Math.min(canvas.width, s.b.w + qx * t)), h = Math.max(min, Math.min(canvas.height, s.b.h + qy * t)); if (grip.even) w = h = Math.max(min, Math.min(canvas.width, canvas.height, s.b.w + (qx + qy) / 2 * t));
                                    const mx = mid ? 0 : (w - s.b.w) / 2 * grip.modelData[0], my = mid ? 0 : (h - s.b.h) / 2 * grip.modelData[1], o = { w: w / canvas.width, h: h / canvas.height, x: Math.max(0, Math.min(1, (s.b.x + mx * c - my * n) / canvas.width)), y: Math.max(0, Math.min(1, (s.b.y + mx * n + my * c) / canvas.height)) };
                                    root.page.layers(root.page.d.l.map(q => q.id === s.id ? Object.assign({}, q, o) : q));
                                }
                                onReleased: { s = null; Craft.hand = ""; Sfx.play("drop"); }
                                onCanceled: { s = null; Craft.hand = ""; }
                            }
                        }
                    }
                }
            }
        }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 30; dim: true; font.pixelSize: Theme.tXs; text: root.page.now ? L.t("Стрелки двигают, Shift и стрелки меняют размер, Ctrl+D копия, Delete убирает") : L.t("Щёлкни блок, чтобы двигать и настраивать. Второй щелчок берёт тот, что под ним") }
    }
    // Шесть вариантов
    Item {
        y: area.height + Theme.s; width: parent.width; height: 136; visible: tray.value > 0.01; opacity: Math.max(0, Math.min(1, tray.value * 1.5 - 0.3))
        readonly property real cw: (width - Theme.s * 5) / 6
        id: strip
        Repeater {
            model: 6
            TactileSurface {
                id: v
                required property int index
                readonly property var t: root.page.tries[index] ?? null
                property var last: null
                onTChanged: if (t) { last = t; pop.start(0.7); }
                Spring { id: pop; kind: Motion.space; to: 1; eps: 0.004 }
                x: index * (strip.cw + Theme.s); width: strip.cw; height: strip.height; radius: Theme.radiusM; color: Theme.panel; scale: pop.value
                onClicked: { root.page.keep(); root.page.d = Object.assign({}, v.t, { n: root.page.d.n }); Sfx.play("drop"); }
                Look { anchors.fill: parent; anchors.margins: Theme.s; type: "own"; size: root.page.size; o: ({ d: v.last ?? root.page.d, mat: root.page.mat, shape: root.page.shape }); lively: v.hovered }
            }
        }
    }
    Item {
        anchors.bottom: parent.bottom; width: parent.width; height: 42
        Row {
            anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
            Repeater {
                model: { const l = [[1, 1], [2, 1], [2, 2], [4, 1], [4, 2]], o = root.page.own; return (o && !l.some(s => s[0] === o[0] && s[1] === o[1]) ? [o] : []).concat(l); }
                Btn { required property var modelData; text: String(modelData[0]).replace(".", ",") + "×" + String(modelData[1]).replace(".", ","); look: root.page.size[0] === modelData[0] && root.page.size[1] === modelData[1] ? "solid" : "plain"; onClicked: { root.page.size = modelData; root.page.dirty = true; } }
            }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; spacing: Theme.m
            Row {
                id: load
                readonly property real n: Craft.weight(root.page.d)
                readonly property int step: n > 9 ? 3 : n > 4 ? 2 : 1
                anchors.verticalCenter: parent.verticalCenter; spacing: 5
                Repeater { model: 3; Rectangle { required property int index; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: Theme.pill(8); color: index < load.step ? load.step === 3 ? Theme.warn : Theme.text : Theme.dotOff; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } } }
                Txt { leftPadding: 5; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.tS; dim: true; text: [L.t("Лёгкий"), L.t("Средний"), L.t("Тяжёлый")][load.step - 1] }
            }
            Btn { visible: root.page.tries.length > 0; icon: "close"; onClicked: root.page.tries = [] }
            Btn { icon: "shuffle"; text: L.t("Перемешать"); look: "solid"; onClicked: root.page.roll() }
        }
    }
}
