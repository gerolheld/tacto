import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Окна поверх: щелчок делает окно маленьким и держит его над игрой, второй возвращает на место.
Item {
    id: root
    readonly property real natural: Gamebar.windows.length ? Math.max(110, Math.min(420, col.implicitHeight)) : 110
    implicitHeight: natural
    Scroller {
        id: list
        anchors.fill: parent; contentHeight: col.implicitHeight; aside: 10; bar: maxY > 1
        Column {
            id: col
            width: parent.width; spacing: 5
            move: Transition { NumberAnimation { properties: "y"; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
            Repeater {
                model: ScriptModel { values: Gamebar.windows }
                TactileSurface {
                    id: row
                    required property var modelData
                    readonly property bool on: Gamebar.mini(modelData)
                    readonly property color ink: on ? Theme.inkSolid : Theme.text
                    width: list.width; height: 48; radius: Theme.radiusM; color: on ? Theme.solid : Theme.raised; rippleColor: ink; onClicked: Gamebar.pin(modelData)
                    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                    AppIcon { x: Theme.m; anchors.verticalCenter: parent.verticalCenter; cls: row.modelData?.lastIpcObject?.class ?? ""; size: 24; color: row.ink }
                    Column {
                        x: Theme.m + 34; width: parent.width - x - 40; anchors.verticalCenter: parent.verticalCenter
                        Txt { width: parent.width; text: row.modelData?.title || Hypr.nameFor(row.modelData?.lastIpcObject?.class ?? ""); strong: true; color: row.ink }
                        Txt { width: parent.width; text: row.on ? L.t("Поверх всего") : Survey.deskName(Survey.keyOf(row.modelData?.workspace)); font.pixelSize: Theme.tS; color: Theme.alpha(row.ink, 0.65) }
                    }
                    Icon { anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; name: row.on ? "close" : "mini"; size: 18; color: row.ink; accent: !row.on; opacity: row.on || row.hovered ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
                }
            }
        }
    }
    Txt { visible: Gamebar.windows.length === 0; anchors.centerIn: parent; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: L.t("Других окон нет"); dim: true }
}
