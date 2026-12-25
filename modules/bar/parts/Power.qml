import QtQuick
import qs.core
import qs.ui

// Маленький тихий квадратик. Краснеет и вырастает в круглую кнопку, только когда курсор на нём.
Part {
    id: root
    readonly property bool big: hot || Ctl.panel === "power"
    ping: Ctl.panel === "power"
    want: slim ? Math.round(t * 0.86) : big ? t : Math.round(t * 0.4)
    Spring { id: k; kind: Motion.snap; to: root.big ? 1 : 0; eps: 0.004 }
    TactileSurface {
        id: b
        readonly property real d: root.t * (0.2 + (root.slim ? 0.6 : 0.8) * k.value)
        readonly property real q: Math.max(0, Math.min(1, k.value))
        anchors.centerIn: parent; width: d; height: d; radius: Theme.radiusS * 0.25 + (root.rad(d) - Theme.radiusS * 0.25) * q
        color: Theme.mix(Theme.text3, Theme.accent, q); hoverColor: color
        onClicked: root.tap(() => Ctl.toggle("power"))
        onSecondary: Ctl.locked = true
        Icon { anchors.centerIn: parent; name: "power"; size: root.t * 0.4; color: Theme.inkAccent; accent: false; opacity: Math.max(0, k.value * 2 - 1); scale: 0.4 + 0.6 * k.value }
    }
}
