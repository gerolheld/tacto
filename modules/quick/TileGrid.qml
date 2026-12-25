import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/phys.js" as Phys

// Сетка плиток на 4 столбца. Размеры: 1 (1×1), 2 (2×1), 4 (2×2). Долгое нажатие включает правку,
// в ней плитки переставляются и растягиваются за уголок.
Item {
    id: root
    property var items: []            // [[ключ, размер]]
    property bool edit: false
    property real gap: 10
    readonly property real cw: (width - gap * 3) / 4
    readonly property real ch: Math.min(76, cw)
    signal changed(var items)
    signal editing()
    property string held: ""
    property int at: -1
    property string sizing: ""
    property int sizeNow: 1
    readonly property var keys: items.map(i => i[0]).slice().sort()
    readonly property var live: {
        const o = items.map(i => i[0] === sizing ? [i[0], sizeNow] : i);
        if (held && at >= 0) { const k = o.findIndex(i => i[0] === held), h = o.splice(k, 1)[0]; o.splice(at, 0, h); }
        return o;
    }
    readonly property var plan: pack(live)
    implicitHeight: hh.value
    Spring { id: hh; to: root.plan.rows * (root.ch + root.gap) - root.gap; eps: 0.1 }
    function pack(list) {             // каждая плитка встаёт в первое свободное место
        const busy = [], pos = {}; let rows = 0;
        const free = (c, r, w, h) => { for (let y = r; y < r + h; y++) for (let x = c; x < c + w; x++) if (busy[y * 4 + x]) return false; return true; };
        list.forEach(it => {
            const w = it[1] > 1 ? 2 : 1, h = it[1] > 2 ? 2 : 1;
            for (let i = 0; ; i++) { const c = i % 4, r = Math.floor(i / 4); if (c + w <= 4 && free(c, r, w, h)) { for (let y = r; y < r + h; y++) for (let x = c; x < c + w; x++) busy[y * 4 + x] = 1; pos[it[0]] = { c: c, r: r, w: w, h: h }; rows = Math.max(rows, r + h); break; } }
        });
        pos.rows = rows; return pos;
    }
    function bestIndex(cx, cy) {      // куда вставить, чтобы плитка оказалась ближе всего к курсору
        const rest = items.filter(i => i[0] !== held), me = items.find(i => i[0] === held); let best = 0, d0 = 1e9;
        for (let i = 0; i <= rest.length; i++) {
            const l = rest.slice(); l.splice(i, 0, me); const p = pack(l)[held];
            const x = p.c * (cw + gap) + (p.w * (cw + gap) - gap) / 2, y = p.r * (ch + gap) + (p.h * (ch + gap) - gap) / 2, d = (x - cx) * (x - cx) + (y - cy) * (y - cy);
            if (d < d0 - 0.5) { d0 = d; best = i; }
        }
        return best;
    }
    function drop() { const o = live; held = ""; at = -1; sizing = ""; Sfx.play("drop"); if (JSON.stringify(o) !== JSON.stringify(items)) changed(o); }

    Repeater {
        model: root.keys
        Item {
            id: cell
            required property string modelData
            required property int index
            readonly property var t: Quick.get(modelData)
            readonly property var p: root.plan[modelData] ?? { c: 0, r: 0, w: 1, h: 1 }
            readonly property bool mine: root.held === modelData
            readonly property int size: p.w * p.h
            readonly property bool on: t?.on ?? false
            readonly property color ink: on ? Theme.inkSolid : Theme.text
            visible: !!t
            x: mine ? dragger.gx : xx.value; y: mine ? dragger.gy : yy.value; width: ww.value; height: vv.value
            z: mine ? 3 : xx.running || yy.running ? 1 : 0
            Spring { id: xx; to: cell.mine ? dragger.gx : cell.p.c * (root.cw + root.gap); animate: !cell.mine; eps: 0.1 }
            Spring { id: yy; to: cell.mine ? dragger.gy : cell.p.r * (root.ch + root.gap); animate: !cell.mine; eps: 0.1 }
            Spring { id: ww; to: cell.p.w * (root.cw + root.gap) - root.gap; eps: 0.1 }
            Spring { id: vv; to: cell.p.h * (root.ch + root.gap) - root.gap; eps: 0.1 }
            Spring { id: born; kind: Motion.space; to: 0; eps: 0.003; Component.onCompleted: { start(0.0001); go.start(); } }
            Timer { id: go; interval: Math.max(1, Math.min(10, cell.p.r * 2 + cell.p.c) * Motion.ms(Motion.staggerMs)); onTriggered: born.to = 1 }
            Spring { id: lift; kind: Motion.press; to: cell.mine ? 1 : 0; eps: 0.004 }
            Spring { id: em; kind: Motion.snap; to: root.edit ? 1 : 0; eps: 0.004 }
            TactileSurface {
                id: tile
                anchors.fill: parent
                scale: (0.7 + 0.3 * born.value) * (1 - 0.05 * em.value + 0.1 * lift.value); opacity: Math.min(1, born.value * 1.4) * (cell.t?.ok ? 1 : 0.45)
                radius: cell.size > 2 ? Theme.radiusL : Theme.pill(root.ch); color: cell.on ? Theme.solid : Theme.raised; rippleColor: cell.ink
                interactive: !root.edit; holdable: true; magnet: 0.6
                onClicked: Quick.press(cell.modelData); onSecondary: Quick.more(cell.modelData); onHeld: root.editing()
                Icon {
                    id: ic
                    readonly property real s: cell.size > 2 ? 34 : 25
                    name: cell.t?.icon ?? ""; size: s; color: cell.ink
                    x: cell.size === 1 ? (parent.width - width) / 2 : 20; y: cell.size > 2 ? 20 : (parent.height - height) / 2
                    Behavior on x { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
                }
                Column {
                    x: cell.size > 2 ? 20 : 58; width: parent.width - x - 14; y: cell.size > 2 ? parent.height - height - 18 : (parent.height - height) / 2
                    opacity: cell.size > 1 ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                    Txt { width: parent.width; text: cell.t?.name ?? ""; strong: true; color: cell.ink }
                    Txt { width: parent.width; text: cell.t?.sub ?? ""; visible: text !== ""; font.pixelSize: Theme.tS; color: cell.on ? Theme.alpha(Theme.inkSolid, 0.65) : Theme.text2 }
                }
            }
            // Правка: перетаскивание, уголок размера, крестик
            MouseArea {
                id: dragger
                property real gx: 0
                property real gy: 0
                property real ox: 0
                property real oy: 0
                anchors.fill: parent; visible: root.edit; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: e => { ox = e.x; oy = e.y; gx = xx.value; gy = yy.value; root.at = root.live.findIndex(i => i[0] === cell.modelData); root.held = cell.modelData; Sfx.play("lift"); }
                onPositionChanged: e => { if (!cell.mine) return; const q = mapToItem(root, e.x, e.y); gx = Phys.clamp(q.x - ox, -20, root.width - cell.width + 20); gy = Phys.clamp(q.y - oy, -20, root.height - cell.height + 20); const n = root.bestIndex(gx + cell.width / 2, gy + cell.height / 2); if (n !== root.at) { root.at = n; Sfx.play("tick"); } }
                onReleased: { xx.jump(gx); yy.jump(gy); root.drop(); }
                onCanceled: { root.held = ""; root.at = -1; }
            }
            Rectangle {
                visible: em.value > 0.01; scale: em.value; anchors { right: parent.right; bottom: parent.bottom; margins: 2 }
                width: 20; height: 20; radius: Theme.pill(20); color: Theme.accent
                Icon { anchors.centerIn: parent; name: "resize"; size: 13; color: Theme.inkAccent; accent: false }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -8; preventStealing: true; cursorShape: Qt.SizeFDiagCursor
                    onPressed: { root.sizeNow = cell.size; root.sizing = cell.modelData; Sfx.play("lift"); }
                    onPositionChanged: e => { const q = mapToItem(cell, e.x, e.y), w = q.x > root.cw * 1.45 ? 2 : 1, n = w === 1 ? 1 : q.y > root.ch * 1.45 ? 4 : 2; if (n !== root.sizeNow) { root.sizeNow = n; Sfx.play("tick"); } }
                    onReleased: root.drop()
                }
            }
            Btn { visible: em.value > 0.01; scale: em.value; x: -5; y: -5; size: 22; icon: "minus"; look: "solid"; onClicked: root.changed(root.items.filter(i => i[0] !== cell.modelData)) }
        }
    }
}
