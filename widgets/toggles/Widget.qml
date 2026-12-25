import QtQuick
import qs.core
import qs.ui
import qs.services

Widget {
    id: root
    readonly property var t: Quick.get(o.what || "dnd")
    readonly property bool on: t?.on ?? false
    readonly property color key: !on ? ink : mat === "white" ? Theme.inkAccent : mat === "red" ? Theme.accent : Theme.inkSolid
    TactileSurface {
        anchors.fill: parent; radius: root.corner; color: !root.on ? Theme.clear : root.mat === "white" ? Theme.accent : Theme.solid; rippleColor: root.key; enabled: root.t?.ok ?? false
        onClicked: Quick.press(root.o.what || "dnd"); onSecondary: Quick.more(root.o.what || "dnd")
        Icon { name: root.t?.icon ?? ""; size: root.gw > 1 ? 34 : 40; color: root.key; anchors.verticalCenter: parent.verticalCenter; x: root.gw > 1 ? 34 : (parent.width - width) / 2 }
        Column { visible: root.gw > 1; x: 88; width: parent.width - x - Theme.xl; anchors.verticalCenter: parent.verticalCenter; Txt { width: parent.width; text: root.t?.name ?? ""; strong: true; color: root.key } Txt { width: parent.width; text: root.t?.sub ?? ""; font.pixelSize: Theme.tS; color: Theme.alpha(root.key, 0.65) } }
    }
}
