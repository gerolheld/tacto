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
    readonly property real _pad: size * (icon ? 0.72 : 0.9) + (icon ? iconSize + Theme.s : 0)
    implicitWidth: text ? label.implicitWidth + _pad : size
    radius: Theme.pill(height)
    color: look === "solid" ? Theme.solid : look === "accent" ? Theme.accent : look === "ghost" ? Theme.clear : Theme.control
    rippleColor: ink
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.s
        Icon { visible: root.icon !== ""; name: root.icon; size: root.iconSize; color: root.ink; accent: root.look === "plain" || root.look === "ghost"; anchors.verticalCenter: parent.verticalCenter }
        Txt { id: label; visible: root.text !== ""; width: root.width < root.implicitWidth - 1 ? Math.max(0, root.width - root._pad) : implicitWidth; text: root.text; color: root.ink; strong: true; anchors.verticalCenter: parent.verticalCenter }
    }
}
