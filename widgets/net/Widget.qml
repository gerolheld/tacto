import QtQuick
import qs.core
import qs.ui
import qs.services

// Скорость сети потоком точек. Течёт, пока на стол смотрят и что-то качается, иначе стоит.
Widget {
    id: root
    readonly property real pad: mat === "air" ? 0 : Theme.l
    readonly property bool small: gw === 1
    readonly property bool tall: gh > 1
    readonly property bool sample: demo && Net.down + Net.up < 4096
    readonly property real down: sample ? 8.4e6 : Net.down
    readonly property real up: sample ? 1.1e6 : Net.up
    Watch { target: Net; active: root.live }
    // Густота растёт по степеням: и 50 КБ/с, и 50 МБ/с видны и отличаются
    function dense(b) { return b < 1500 ? 0 : Math.min(1, 0.12 + 0.88 * Math.log(b / 1500) / Math.log(60e6 / 1500)); }
    function num(b) { return b < 1048576 * 0.1 ? String(Math.round(b / 1024)) : b < 10485760 ? (b / 1048576).toFixed(1) : String(Math.round(b / 1048576)); }
    function unit(b) { return b < 1048576 * 0.1 ? L.t("КБ/с") : L.t("МБ/с"); }
    component Speed: Item {
        id: sp
        property real v: 0
        property string icon: "down"
        property bool main: true
        property real cell: 4.6
        implicitWidth: Math.max(d.width, cap.width + 20); implicitHeight: d.height + 22
        DotText { id: d; text: root.num(sp.v); cell: sp.cell; onColor: sp.main ? root.ink : root.mark; duration: Motion.normalMs }
        Icon { id: ar; name: sp.icon; size: 14; y: d.height + 6; color: sp.main ? root.ink2 : root.mark; accent: false }
        Txt { id: cap; x: 18; y: d.height + 4; text: root.unit(sp.v); color: root.ink2; font.pixelSize: Theme.tS }
    }
    ShaderEffect {
        id: flow
        x: root.small || root.tall ? root.pad * (root.small ? 0.7 : 1) : root.pad + side.width + Theme.l; y: root.pad * (root.small ? 0.7 : 1)
        width: root.width - x - root.pad * (root.small ? 0.7 : 1); height: root.height - y * 2 - (root.tall ? nums.height + Theme.m : 0)
        property real pitch: root.small ? 7 : 8.5
        property real square: 1 - Theme.dots.round
        property real big: Theme.dots.size
        property real down: root.dense(root.down)
        property real up: root.dense(root.up)
        Behavior on down { NumberAnimation { duration: Motion.ms(Motion.slowMs) } }
        Behavior on up { NumberAnimation { duration: Motion.ms(Motion.slowMs) } }
        property real runDown: 0
        property real runUp: 0
        property real push: soft.value
        property vector2d px: Qt.vector2d(width, height)
        property vector2d cursor: Qt.vector2d(over.point.position.x, over.point.position.y)
        property color ink: root.ink
        property color accent: root.mark
        property color off: root.off
        fragmentShader: Qt.resolvedUrl("../../ui/shaders/stream.frag.qsb")
        HoverHandler { id: over; enabled: root.alive }
        Spring { id: soft; kind: Motion.gentle; to: over.hovered ? 1 : 0; eps: 0.004 }
        FrameAnimation { running: root.ambient && root.awake && flow.down + flow.up > 0.01; onTriggered: { const t = Math.min(frameTime, 0.05); flow.runDown = (flow.runDown + t * (3 + 15 * flow.down)) % 512; flow.runUp = (flow.runUp + t * (3 + 15 * flow.up)) % 512; } }
    }
    Column { id: side; visible: !root.small && !root.tall; x: root.pad; anchors.verticalCenter: parent.verticalCenter; width: Math.max(72, a.implicitWidth, b.implicitWidth); spacing: 6; Speed { id: a; v: root.down; cell: 4.2 } Speed { id: b; v: root.up; main: false; icon: "up"; cell: 2.6 } }
    Row { id: nums; visible: root.tall && !root.small; x: root.pad; y: root.height - root.pad - height; spacing: Theme.xl; height: big_.implicitHeight; Speed { id: big_; v: root.down; cell: 5 } Speed { v: root.up; main: false; icon: "up"; cell: 5 } }
    DotText { id: one; visible: root.small; anchors.centerIn: parent; anchors.verticalCenterOffset: -9; text: root.num(root.down); cell: 5; onColor: root.ink; Rectangle { z: -1; anchors.horizontalCenter: parent.horizontalCenter; y: -5; width: Math.max(parent.width, one_.width) + 12; height: one_.y + one_.height + 8; radius: Theme.radiusS; color: root.mat === "white" ? Theme.solid : root.mat === "red" ? Theme.accent : Theme.card; opacity: root.mat === "air" ? 0 : 0.92 } Txt { id: one_; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height + 3; text: root.unit(root.down); color: root.ink2; font.pixelSize: Theme.tS } }
    Txt { visible: !Net.online && !root.demo; anchors.centerIn: flow; text: L.t("Нет сети"); color: root.ink2 }
}
