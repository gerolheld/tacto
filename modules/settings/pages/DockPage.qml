import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    // Название, размер значка, увеличение
    readonly property var sizes: [["s", L.t("Маленький"), 28, 1.15], ["m", L.t("Средний"), 34, 1.2], ["l", L.t("Большой"), 44, 1.2]]
    readonly property string size: sizes.find(s => s[2] === Settings.v.dock_size && Math.abs(s[3] - Settings.v.dock_zoom) < 0.01)?.[0] ?? ""
    Row { // три дока в натуральную величину
        id: row
        width: parent.width; spacing: Theme.m
        Repeater {
            model: root.sizes
            Appear {
                id: ap
                required property var modelData
                required property int index
                readonly property bool on: root.size === modelData[0]
                order: index; width: (row.width - Theme.m * 2) / 3; height: 150
                TactileSurface {
                    id: b
                    width: parent.width; height: 150; radius: Theme.radiusL; color: ap.on ? Theme.solid : Theme.card; rippleColor: ap.on ? Theme.inkSolid : Theme.text
                    onClicked: { Settings.set("dock.size", ap.modelData[2]); Settings.set("dock.zoom", ap.modelData[3]); }
                    Txt { x: Theme.l; y: Theme.l; text: ap.modelData[1]; strong: true; color: ap.on ? Theme.inkSolid : Theme.text }
                    Txt { x: Theme.l; y: Theme.l + 22; text: L.t("Значки ") + ap.modelData[2] + " px"; font.pixelSize: Theme.tS; color: ap.on ? Theme.inkSolid : Theme.text2; opacity: 0.75 }
                    Item {
                        width: parent.width; height: parent.height; clip: true
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; spacing: 4
                            Repeater {
                                model: Settings.v.dock_pins.slice(0, 3)
                                Rectangle {
                                    id: k
                                    required property string modelData
                                    required property int index
                                    readonly property real s: ap.modelData[2]
                                    width: s + 6; height: s + 20 + (b.hovered && index === 1 ? 8 : 0); anchors.bottom: parent.bottom; anchors.bottomMargin: -6; radius: Theme.radiusM * 0.7; color: Theme.bar; border.width: Theme.lineW; border.color: Theme.line
                                    Behavior on height { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
                                    AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 6; size: k.s; cls: k.modelData }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    AutoPage { page: "dock"; skip: ["Дополнительно"]; base: 3 }
    Fold { note: root.size === "" ? L.t("Сейчас свой размер: ") + Settings.v.dock_size + " px" : L.t("Точный размер, увеличение, задержка"); keys: ["dock.size", "dock.zoom", "dock.delay"]; AutoPage { page: "dock"; only: ["Дополнительно"] } }
}
