import QtQuick
import qs.core
import qs.ui

Part {
    id: root
    want: slim ? Math.round(t * 0.86) : t
    readonly property bool open: Ctl.panel === "launcher"
    ping: open
    TactileSurface {
        id: b
        anchors.centerIn: parent; width: root.slim ? root.want : root.t; height: width; radius: root.rad(width)
        color: root.open ? Theme.control : root.bar.face; lineColor: root.bar.faceLine
        onClicked: root.tap(() => { turn.to += 90; Ctl.toggle("launcher"); })
        onSecondary: Ctl.openSettings()
        Spring { id: turn; to: 0; eps: 0.05 }
        Icon { anchors.centerIn: parent; name: "logo"; size: Math.round(root.t * 0.42); rotation: turn.value + b.hoverAmount * 45; color: Theme.mix(root.ink, Theme.text, b.hoverAmount) }
    }
}
