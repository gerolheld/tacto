import QtQuick
import qs.core
import qs.ui
import "../drawers"

// Подробности: одна капсула на всю панель. Растёт из метки под курсором и перетекает к следующей. Подложку рисует облик.
Item {
    id: root
    property var bar
    property real near: bar.t + 8        // откуда начинается вглубь
    property real lead: Theme.m          // отступ до содержимого со стороны края
    readonly property bool vert: bar.vert
    readonly property string kind: bar.spot?.part ?? ""
    readonly property bool open: bar.told
    readonly property bool two: vert && kind === "clock"
    readonly property real tall: two ? 48 : 38
    readonly property real long: read.implicitWidth + Theme.m + (vert ? lead : Theme.m)
    readonly property real deepSize: vert ? long : tall + lead - Theme.m
    readonly property real wideSize: vert ? tall : long
    readonly property real room: vert ? bar.height : bar.width
    readonly property real spot: Math.max(wideSize / 2 + 8, Math.min(room - wideSize / 2 - 8, bar.spot?.pos ?? 0))
    onOpenChanged: if (open && g.value < 0.05) a.jump(bar.spot?.pos ?? 0)
    Spring { id: g; to: root.open ? 1 : 0; eps: 0.004 }
    Spring { id: a; kind: Motion.space; to: root.open ? root.spot : root.bar.spot?.pos ?? 0; eps: 0.05 }
    Spring { id: ha; kind: Motion.space; to: root.open ? root.wideSize / 2 : root.bar.t * 0.3; eps: 0.05 }
    Spring { id: hd; kind: Motion.space; to: root.open ? root.deepSize / 2 : root.bar.t * 0.3; eps: 0.05 }
    Spring { id: d; kind: Motion.space; to: root.open ? root.near + root.deepSize / 2 + root.bar.tug * 0.35 : root.bar.t * 0.3; eps: 0.05 }
    readonly property real grown: Math.max(0, g.value)
    readonly property vector4d drop: Qt.vector4d(a.value, d.value, Math.max(1, ha.value), Math.max(1, hd.value))
    width: vert ? drop.w * 2 : drop.z * 2; height: vert ? drop.z * 2 : drop.w * 2
    x: vert ? (bar.far ? bar.width - drop.y : drop.y) - width / 2 : drop.x - width / 2
    y: vert ? drop.x - height / 2 : (bar.far ? bar.height - drop.y : drop.y) - height / 2
    visible: g.value > 0.01; clip: true; z: 4
    Component.onCompleted: Qt.callLater(() => bar.slab = root)       // после того как панель забыла прежний облик
    GlitchHost { host: root; tag: "bar" }
    HoverHandler { enabled: root.open; onHoveredChanged: root.bar.over = hovered ? 1 : 0 }
    Connections { target: root.bar; function onHotChanged() { if (root.bar.hot === "") root.bar.over = 0; else if (dip.opacity > 0.9) blink.restart(); } }
    Item {
        id: dip
        anchors.fill: parent
        NumberAnimation { id: blink; target: dip; property: "opacity"; from: 0; to: 1; duration: Motion.ms(Motion.slowMs) }
        Catch { // у самого края ловит полоса панели
            readonly property real skip: Math.max(0, root.bar.t + 6 - root.drop.y + root.drop.w)
            bar: root.bar; enabled: root.open && !root.bar.edit; anchors.fill: parent
            anchors.leftMargin: root.vert && !root.bar.far ? skip : 0; anchors.rightMargin: root.vert && root.bar.far ? skip : 0; anchors.topMargin: !root.vert && !root.bar.far ? skip : 0; anchors.bottomMargin: !root.vert && root.bar.far ? skip : 0
        }
        Readout {
            id: read
            bar: root.bar; kind: root.open || root.grown > 0.02 ? root.kind : ""; key: root.bar.spot?.id ?? ""; h: root.tall; two: root.two
            opacity: Math.max(0, Math.min(1, root.grown * 1.8 - 0.8))
            x: !root.vert ? (parent.width - width) / 2 : root.bar.far ? Theme.m : root.lead
            y: root.vert ? (parent.height - height) / 2 : root.bar.far ? 0 : parent.height - height
        }
    }
}
