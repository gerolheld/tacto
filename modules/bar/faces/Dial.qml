import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../drawers"

// «Дуга»: четверть циферблата в углу. В покое середина (обычно время) и тонкое кольцо столов, под курсором кольца раскрываются с поворотом.
// Что в каком кольце стоит, решает layDial в Drawers.qml.
Item {
    id: root
    property var bar
    anchors.fill: parent
    readonly property real sx: bar.cornerX > 0 ? -1 : 1
    readonly property real sy: bar.cornerY > 0 ? -1 : 1
    readonly property real sh: Math.max(0, Math.min(1.1, Math.max(bar.out_, bar.moved ? 1 : 0)))
    readonly property real zoom: Math.max(0.01, sh)
    Spring { id: bl; kind: Motion.space; to: root.bar.wide_ ? 1 : 0; eps: 0.002 }
    readonly property real bloom: bl.value
    readonly property real core: 50 + 4 * bloom
    readonly property real wDesk: 5 + 17 * bloom
    readonly property var rings: [25, 60 + 20 * bloom, 76 + 34 * bloom]
    property real full: bar.dialR
    Behavior on full { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
    function at(ang, r) { return Qt.point(bar.cornerX + sx * Math.cos(ang) * r * zoom, bar.cornerY + sy * Math.sin(ang) * r * zoom); }
    component Arc: Shape { // отрезок кольца
        id: arc
        property real from: 0
        property real to: 1
        property real r: 60
        property real w: 6
        property color tint: Theme.control
        property bool butt: false
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.clear; strokeColor: arc.tint; strokeWidth: Math.max(0.1, arc.w * root.zoom); capStyle: arc.butt ? ShapePath.FlatCap : ShapePath.RoundCap
            PathAngleArc { centerX: root.bar.cornerX; centerY: root.bar.cornerY; radiusX: arc.r * root.zoom; radiusY: radiusX; startAngle: (root.sx > 0 ? root.sy > 0 ? arc.from : -arc.from : root.sy > 0 ? Math.PI - arc.from : Math.PI + arc.from) * 180 / Math.PI; sweepAngle: (arc.to - arc.from) * 180 / Math.PI * (root.sx * root.sy) }
        }
    }
    Rectangle { // подложка: круг с центром в углу
        readonly property real r: (68 + (root.full - 68) * root.bloom) * root.zoom
        x: root.bar.cornerX - r; y: root.bar.cornerY - r; width: r * 2; height: r * 2; radius: Theme.pill(r * 2) > r ? r : r; color: Theme.bar; border.width: Theme.lineW; border.color: Theme.line
    }
    Rectangle {
        readonly property real r: root.core * root.zoom
        x: root.bar.cornerX - r; y: root.bar.cornerY - r; width: r * 2; height: r * 2; radius: r; color: root.bar.marks.some(m => m.ring === 0 && m.id === root.bar.hot) ? Theme.mix(Theme.control, Theme.text, 0.1) : Theme.control
        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
    }
    Repeater {
        model: ScriptModel { values: root.bar.ids }
        Item {
            id: p
            required property string modelData
            required property int index
            readonly property var spec: root.bar.marks.find(m => m.id === modelData) ?? null
            readonly property bool desk: modelData[0] !== "@"
            readonly property string part: desk ? "desks" : modelData.slice(1)
            readonly property int ring: spec?.ring ?? 2
            readonly property bool mid: ring === 0
            readonly property bool hot: root.bar.hot === modelData && !!spec
            readonly property bool on: desk && Spaces.current === modelData
            readonly property int wins: desk ? Spaces.wins(modelData).length : 0
            readonly property bool alert: desk ? Spaces.urgent(modelData) : part === "status" && root.bar.news
            readonly property bool lifted: root.bar.heldPart === part
            property bool live: false
            onSpecChanged: if (spec?.ang !== undefined && !live) { an.jump(spec.ang); live = true; }
            Spring { id: an; kind: Motion.space; to: p.spec?.ang ?? to; eps: 0.0005 }
            Spring { id: rr; kind: Motion.space; to: p.desk ? 60 + (root.bar.radii[p.ring] - 60) * root.bloom : root.rings[p.ring]; eps: 0.05; animate: p.live && root.bar.edit; Component.onCompleted: jump(to) }
            // Столы несут целым кольцом: оно идёт за курсором по радиусу
            Spring { id: dr; kind: Motion.snap; to: p.lifted && p.desk ? Math.max(40, Math.hypot(root.bar.hold.x - root.bar.cornerX, root.bar.hold.y - root.bar.cornerY)) - root.bar.radii[p.ring] : 0; eps: 0.1 }
            Spring { id: be; to: p.spec ? 1 : 0; eps: 0.004; Component.onCompleted: start(0) }
            Spring { id: li; kind: Motion.space; to: p.hot ? 1 : 0; eps: 0.004 }
            Spring { id: cu; kind: Motion.space; to: p.on ? 1 : 0; eps: 0.004; Component.onCompleted: jump(to) }
            // Кольцо модулей раскрывается веером: дальние доезжают позже
            readonly property real open_: Math.max(0, Math.min(1.1, root.bloom * 1.6 - (p.spec?.ang ?? 0) * 0.35))
            readonly property real ang: an.value - (1 - root.bloom) * (desk || mid ? 0 : 0.7)
            readonly property real r: rr.value + li.value * 3 + (lifted ? dr.value : 0)
            readonly property point c: lifted && !desk ? Qt.point(root.bar.hold.x, root.bar.hold.y) : mid ? Qt.point(root.bar.cornerX + root.sx * 24 * root.zoom, root.bar.cornerY + root.sy * 25 * root.zoom) : root.at(ang, r)
            anchors.fill: parent; visible: be.value > 0.01 || lifted; opacity: lifted ? Math.max(0.55, be.value) : Math.min(1, be.value)
            Loader {
                active: p.desk; anchors.fill: parent
                sourceComponent: Arc { // стол: отрезок кольца, текущий длиннее
                    readonly property real half: (p.spec?.half ?? 0) - (2.4 - cu.value * 1.2) / p.r
                    from: p.ang - half; to: p.ang + half; r: p.r; w: root.wDesk + li.value * 4; butt: true
                    tint: p.alert ? Theme.warn : p.on ? Theme.solid : p.hot ? Theme.mix(Theme.control, Theme.text, 0.35) : p.wins ? Theme.mix(Theme.control, Theme.text, root.bloom > 0.5 ? 0.2 : 0.42) : Theme.control
                    Behavior on tint { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                }
            }
            Rectangle { visible: !p.desk && !p.mid; width: 30; height: 30; radius: Theme.pill(30); x: p.c.x - 15; y: p.c.y - 15; color: Theme.mix(Theme.control, Theme.text, 0.12); scale: Math.max(0, li.value) * p.open_ }
            Sign { width: 30; height: 30; x: p.c.x - 15; y: p.c.y - 15; bar: root.bar; part: p.part; mid: p.modelData; hot: p.hot; alert: p.alert; px: 17; ink: p.alert ? p.desk ? Theme.inkWarn : Theme.warn : p.on ? Theme.inkSolid : p.desk && !p.wins && !p.hot ? Theme.text3 : Theme.text; scale: p.mid ? root.zoom : p.lifted ? 1 : p.desk ? Math.max(0, root.bloom) : p.open_; opacity: scale }
            MouseArea {
                enabled: root.bar.edit; visible: enabled; x: p.c.x - 17; y: p.c.y - 17; width: 34; height: 34; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: e => { const q = mapToItem(root, e.x, e.y); root.bar.editor_.lift(p.part, q.x, q.y); }
                onPositionChanged: e => { if (!pressed) return; const q = mapToItem(root, e.x, e.y); root.bar.editor_.carry(q.x, q.y); }
                onReleased: root.bar.editor_.drop()
                onCanceled: root.bar.editor_.cancel()
            }
        }
    }
    // Капсула подробностей висит снаружи дуги напротив метки
    Rectangle {
        id: cap
        readonly property var s: root.bar.spot
        readonly property bool open: root.bar.told
        readonly property point p: s ? root.at(s.ring === 0 ? 0.6 : s.ang ?? 0.8, root.full + 14) : Qt.point(0, 0)
        Spring { id: g; to: cap.open ? 1 : 0; eps: 0.004 }
        Spring { id: px; kind: Motion.snap; to: cap.p.x; eps: 0.05 }
        Spring { id: py; kind: Motion.snap; to: cap.p.y; eps: 0.05 }
        Spring { id: wd; kind: Motion.space; to: read.implicitWidth + Theme.m * 2; eps: 0.05 }
        onOpenChanged: if (open && g.value < 0.05) { px.jump(p.x); py.jump(p.y); wd.jump(40); }
        width: Math.max(40, wd.value); height: 40; radius: Theme.pill(40); color: Theme.bar; border.width: Theme.lineW; border.color: Theme.line; clip: true
        x: root.sx > 0 ? px.value : px.value - width; y: Math.max(8, Math.min(root.height - 48, py.value - 20)); visible: g.value > 0.01; opacity: Math.min(1, g.value * 1.4); scale: 0.6 + 0.4 * g.value; transformOrigin: root.sx > 0 ? Item.Left : Item.Right
        Component.onCompleted: Qt.callLater(() => root.bar.slab = cap)
        HoverHandler { enabled: cap.open; onHoveredChanged: root.bar.over = hovered ? 1 : 0 }
        Finish {}
        Catch { bar: root.bar; enabled: cap.open && !root.bar.edit; anchors.fill: parent }
        Readout { id: read; bar: root.bar; kind: g.value > 0.01 || cap.open ? cap.s?.part ?? "" : ""; key: cap.s?.id ?? ""; h: 40; x: (parent.width - width) / 2 }
    }
}
