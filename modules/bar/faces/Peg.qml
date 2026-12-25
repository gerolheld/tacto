import QtQuick
import qs.core
import qs.services

// Одна метка панели: где стоит вдоль края, как прячется, как её несут мышью в правке. Как выглядит, решает облик.
Item {
    id: it
    required property string modelData
    required property int index
    property var bar
    readonly property string mid: modelData
    readonly property var spec: bar.marks.find(m => m.id === mid) ?? null
    readonly property bool desk: mid[0] !== "@"
    readonly property string part: desk ? "desks" : mid.slice(1)
    readonly property bool vert: bar.vert
    readonly property bool hot: bar.hot === mid && !!spec
    readonly property bool on: desk && Spaces.current === mid
    readonly property int wins: desk ? Spaces.wins(mid).length : 0
    readonly property bool alert: desk ? Spaces.urgent(mid) : part === "status" && bar.news
    readonly property bool lifted: bar.heldPart === part
    property real depth: bar.t / 2       // середина метки вглубь экрана
    property real cw: bar.step           // размер вдоль края
    property real cd: bar.t              // размер вглубь
    property real shift: 0               // отодвинули соседи
    property bool live: false
    property real last: 0
    onSpecChanged: if (spec && !live) { py.jump(spec.pos); live = true; }
    onLiftedChanged: if (!lifted && live) py.start(last)
    Spring { id: py; kind: Motion.snap; to: it.spec?.pos ?? to; eps: 0.05 }
    Spring { id: be; to: it.spec ? 1 : 0; eps: 0.004; Component.onCompleted: start(0) }
    Spring { id: lo; to: it.alert || it.bar.moved && it.desk ? 1 : 0; eps: 0.004 }
    Spring { id: dv; kind: Motion.snap; to: !it.lifted ? 0 : (it.vert ? it.bar.far ? it.bar.width - it.bar.hold.x : it.bar.hold.x : it.bar.far ? it.bar.height - it.bar.hold.y : it.bar.hold.y) - it.depth; eps: 0.05 }
    property var blob: [0, 0, 0, 0]      // для жидкости: вдоль, вглубь, половины размеров
    readonly property real born: lifted ? Math.max(0.55, be.value) : Math.max(0, be.value)
    readonly property real sh: Math.min(1, Math.max(bar.shown(py.value), lo.value))      // 1 виден, 0 спрятан за край
    readonly property real along: lifted ? (vert ? bar.hold.y : bar.hold.x) + (spec ? spec.pos - bar.laid.at[part] - bar.span(part) / 2 : 0) : py.value + shift
    onAlongChanged: if (lifted) last = along
    readonly property real deep: depth + dv.value - (1 - sh) * (depth + cd / 2 + 4)
    visible: be.value > 0.01 || lifted      // пока несут, прятать нельзя: вместе с меткой пропадёт и мышь
    z: lifted ? 5 : hot ? 3 : 0
    width: vert ? cd : cw; height: vert ? cw : cd
    x: vert ? (bar.far ? bar.width - deep : deep) - width / 2 : along - width / 2
    y: vert ? along - height / 2 : (bar.far ? bar.height - deep : deep) - height / 2
    MouseArea {
        z: 9; anchors.fill: parent; enabled: it.bar.edit; visible: enabled; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: e => { const q = mapToItem(it.parent, e.x, e.y); it.bar.editor_.lift(it.part, q.x, q.y); }
        onPositionChanged: e => { if (!pressed) return; const q = mapToItem(it.parent, e.x, e.y); it.bar.editor_.carry(q.x, q.y); }
        onReleased: it.bar.editor_.drop()
        onCanceled: it.bar.editor_.cancel()
    }
}
