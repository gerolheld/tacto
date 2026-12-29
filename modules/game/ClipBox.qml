import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../clip"

// Буфер обмена в оверлее: та же история, что на Super+V. Щелчок копирует, оверлей остаётся.
Item {
    id: root
    readonly property real natural: Clip.items.length ? Math.max(120, Math.min(420, col.implicitHeight)) : 120
    implicitHeight: natural
    property string took: ""           // что скопировали: галочка на пару секунд
    property int ready: 12
    Timer { id: calm; interval: 1600; onTriggered: root.took = "" }
    Scroller {
        id: list
        anchors.fill: parent; contentHeight: col.implicitHeight; aside: 10; bar: maxY > 1
        onPosChanged: if (pos > maxY - 400 && root.ready < Clip.items.length) root.ready += 30
        Column {
            id: col
            width: parent.width; spacing: 3
            move: Transition { NumberAnimation { properties: "y"; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
            Repeater {
                model: ScriptModel { values: Clip.items.slice(0, root.ready); objectProp: "id" }
                ClipRow {
                    id: row
                    width: list.width; closable: false
                    onTapped: { Clip.copy(modelData); root.took = modelData.id; calm.restart(); Sfx.play("release"); }
                    Rectangle { z: -1; anchors.fill: parent; radius: Theme.radiusM; color: Theme.alpha(Theme.text, row.hovered ? 0.08 : 0); Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } } }
                    Rectangle {
                        readonly property bool yes: root.took === row.modelData.id
                        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; radius: Theme.pill(26); color: Theme.accent; scale: yes ? 1 : 0; visible: scale > 0.01
                        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
                        Icon { anchors.centerIn: parent; name: "check"; size: 16; color: Theme.inkAccent; accent: false }
                    }
                }
            }
        }
    }
    Column { visible: Clip.items.length === 0; anchors.centerIn: parent; spacing: Theme.s; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "clipboard"; size: 30 } Txt { text: L.t("Буфер пуст"); dim: true } }
}
