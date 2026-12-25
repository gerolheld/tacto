import QtQuick
import qs.core

// Кнопка-капсула с иконкой и подписью. look: solid, plain, ghost, accent.
TactileSurface {
    id: root
    property string text: ""
    property string icon: ""
    property string look: "plain"
    property real size: 38
    property real iconSize: size * 0.48
    property color ink: look === "solid" ? Theme.inkSolid : look === "accent" ? Theme.inkAccent : Theme.text
    implicitHeight: size
    implicitWidth: text ? row.implicitWidth + size * (icon ? 0.72 : 0.9) : size
    radius: Theme.pill(height)
    color: look === "solid" ? Theme.solid : look === "accent" ? Theme.accent : look === "ghost" ? Theme.clear : Theme.control
    rippleColor: ink
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.s
        Icon { visible: root.icon !== ""; name: root.icon; size: root.iconSize; color: root.ink; accent: root.look === "plain" || root.look === "ghost"; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: root.text !== ""; text: root.text; color: root.ink; strong: true; anchors.verticalCenter: parent.verticalCenter }
    }
}
