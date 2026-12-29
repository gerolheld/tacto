import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/schema.js" as Schema

// Прицел: формы, цвет, размер, толщина. Настоящий прицел в это время стоит по центру экрана и меняется на глазах.
Item {
    id: root
    readonly property real natural: col.implicitHeight
    implicitHeight: natural
    readonly property bool on: Settings.v.cross_on
    function set(k, v) { Settings.set("cross." + k, v); if (!on && k !== "on") Settings.set("cross.on", true); }
    Scroller {
        anchors.fill: parent; contentHeight: col.implicitHeight; aside: 10; bar: maxY > 1
        Column {
            id: col
            width: parent.width; spacing: Theme.s
            opacity: root.on ? 1 : 0.55; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
            Row {
                spacing: 6
                Repeater {
                    model: Schema.get("cross.shape").o
                    TactileSurface {
                        id: b
                        required property var modelData
                        readonly property bool mine: root.on && Settings.v.cross_shape === modelData[0]
                        width: Math.min(52, (col.width - 24) / 5); height: 46; radius: Theme.radiusM; color: mine ? Theme.solid : Theme.control; onClicked: root.set("shape", modelData[0])
                        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                        CrossMark { anchors.centerIn: parent; shape: b.modelData[0]; size: 22; thick: 2; rim: false; color: b.mine ? Theme.inkSolid : Theme.text }
                    }
                }
            }
            ColorPick { room: col.width; presets: Gamebar.colors; value: Settings.v.cross_color; onPicked: c => root.set("color", c) }
            component Line: Item {
                property string key: ""
                readonly property var it: Schema.get("cross." + key)
                width: col.width; height: 32
                Txt { width: 74; anchors.verticalCenter: parent.verticalCenter; text: L.t(parent.it.n); font.pixelSize: Theme.tS; dim: true }
                Slider { x: 78; width: parent.width - x - 34; thick: 30; ticks: false; anchors.verticalCenter: parent.verticalCenter; from: parent.it.min; to: parent.it.max; step: parent.it.step; value: Settings.value(parent.it.k); onMoved: v => root.set(parent.key, v) }
                Txt { anchors.right: parent.right; width: 28; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: { const _ = Settings.revision; return Settings.value(parent.it.k); } kind: "mono"; font.pixelSize: Theme.tS }
            }
            Line { key: "size" }
            Line { key: "thick" }
        }
    }
}
