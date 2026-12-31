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
                    readonly property bool hush: Gamebar.hushed(modelData)
                    readonly property color ink: on ? Theme.inkSolid : Theme.text
                    width: list.width; height: 48; radius: Theme.radiusM; color: on ? Theme.solid : Theme.raised; rippleColor: ink; onClicked: Gamebar.pin(modelData)
                    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                    AppIcon { x: Theme.m; anchors.verticalCenter: parent.verticalCenter; cls: row.modelData?.lastIpcObject?.class ?? ""; size: 24; color: row.ink }
                    Column {
                        x: Theme.m + 34; width: parent.width - x - 40 - 38 * Math.min(1, veil.k); anchors.verticalCenter: parent.verticalCenter
                        Txt { width: parent.width; text: row.modelData?.title || Hypr.nameFor(row.modelData?.lastIpcObject?.class ?? ""); strong: true; color: row.ink }
                        Txt { width: parent.width; text: row.on ? row.hush ? L.t("Скрыто от показа") : L.t("Поверх всего") : Survey.deskName(Survey.keyOf(row.modelData?.workspace)); font.pixelSize: Theme.tS; color: Theme.alpha(row.ink, 0.65) }
                    }
                    TactileSurface { // глаз: видно ли это окно зрителям
                        id: veil
                        parent: row; z: 2                  // иначе щелчок забирает сама строка
                        readonly property alias k: come.value
                        objectName: "veil"
                        Spring { id: come; to: row.on ? 1 : 0; eps: 0.004 }
                        anchors.right: parent.right; anchors.rightMargin: Theme.m + 26; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: Theme.pill(34)
                        visible: k > 0.02; enabled: row.on; opacity: Math.max(0, Math.min(1, k)); scale: 0.5 + 0.5 * k
                        color: row.hush ? Theme.accent : Theme.alpha(row.ink, 0.1); rippleColor: eye.color; onClicked: Gamebar.veil(row.modelData)
                        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                        Icon { id: eye; anchors.centerIn: parent; name: row.hush ? "eyeOff" : "eye"; size: 18; color: row.hush ? Theme.inkAccent : row.ink; accent: false }
                    }
                    Icon { anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; name: row.on ? "close" : "mini"; size: 18; color: row.ink; accent: !row.on; opacity: row.on || row.hovered ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
                }
            }
            Item { // честно: след у зрителей остаётся
                id: trace
                readonly property bool on: Gamebar.minis.some(t => Gamebar.hushed(t))
                width: list.width; height: (tip.implicitHeight + Theme.s) * Math.max(0, tipK.value); clip: true; visible: height > 0.5
                Spring { id: tipK; to: trace.on ? 1 : 0; eps: 0.004 }
                Txt { id: tip; x: Theme.s; y: Theme.xs; width: parent.width - Theme.s * 2; opacity: Math.max(0, Math.min(1, tipK.value)); text: L.t("Зрители увидят на его месте чёрный прямоугольник. Чтобы не осталось и следа, показывай только окно игры, а не весь экран"); dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
            }
        }
    }
    Txt { visible: Gamebar.windows.length === 0; anchors.centerIn: parent; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: L.t("Других окон нет"); dim: true }
}
