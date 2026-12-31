import QtQuick
import qs.core
import qs.ui
import qs.services

// Откуда берётся значение. Закрыт: одна кнопка с нынешним. Раскрыт: все источники по группам.
Item {
    id: root
    property string type: "num"      // num или text
    property string value: ""
    property bool none: false
    property bool open: false
    signal picked(string v)
    readonly property var all: Craft.choices(type)
    implicitHeight: 48 + Math.max(0, g.value) * list.implicitHeight; clip: g.running
    Spring { id: g; to: root.open ? 1 : 0; eps: 0.003 }
    TactileSurface {
        y: 4; width: parent.width; height: 38; radius: Theme.pill(38); color: Theme.control; onClicked: { root.open = !root.open; Sfx.play(root.open ? "open" : "close"); }
        SwapTxt { x: 16; width: parent.width - 60; height: parent.height; text: root.value ? Craft.named(root.value) : L.t("Ни от чего"); strong: true }
        Icon { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 16; accent: false; rotation: 180 * Math.min(1, g.value) }
    }
    Column {
        id: list
        y: 48; width: parent.width; spacing: 6; bottomPadding: 6; visible: g.value > 0.004; opacity: Math.max(0, Math.min(1, g.value))
        Btn { visible: root.none; size: 32; text: L.t("Ни от чего"); look: root.value === "" ? "solid" : "plain"; onClicked: { root.picked(""); root.open = false; } }
        Repeater {
            model: Craft.groups
            Column {
                id: gr
                required property var modelData
                readonly property var mine: root.all.filter(k => Craft.sources[k].g === modelData[0])
                visible: mine.length > 0; width: list.width; spacing: 4
                Txt { text: gr.modelData[1]; dim: true; font.pixelSize: Theme.tXs }
                Flow { width: parent.width; spacing: 5; Repeater { model: gr.mine; Btn { required property string modelData; size: 30; text: Craft.named(modelData); look: root.value === modelData ? "solid" : "plain"; onClicked: { root.picked(modelData); root.open = false; Sfx.play("tick"); } } } }
            }
        }
    }
}
