import QtQuick
import qs.core
import qs.ui

// Ползунок «Пластилина»: колбаска в ямке. Тянут быстро: становится тоньше, на конце шарик под пальцем.
Item {
    id: root
    required property var host
    readonly property bool up: host.vertical
    readonly property real len: up ? height : width
    readonly property real k: Math.max(0, Math.min(1, host.at))
    readonly property real size: host.thick + k * (len - host.thick)
    readonly property real thin: Math.min(0.34, Math.abs(host.speed) * 0.09)
    readonly property real t: host.thick
    Rectangle { anchors.centerIn: parent; width: root.up ? root.t * 0.74 : parent.width; height: root.up ? parent.height : root.t * 0.74; radius: root.t / 2; color: root.host.track; Coat { sunk: true } }
    Rectangle { // колбаска
        readonly property real w: root.t * (0.74 - root.thin * 0.5)
        radius: w / 2; color: root.host.fill; width: root.up ? w : root.size; height: root.up ? root.size : w; x: root.up ? (root.width - w) / 2 : 0; y: root.up ? root.height - height : (root.height - w) / 2
        Coat {}
    }
    Rectangle { // шарик на конце
        readonly property real d: root.t * (1 + root.host.pressed * 0.08)
        width: root.up ? d * (1 + root.host.pressed * 0.08) : d * (1 + root.thin); height: root.up ? d * (1 + root.thin) : d * (1 + root.host.pressed * 0.04); radius: d / 2; color: root.host.fill
        x: root.up ? (root.width - width) / 2 : root.size - root.t / 2 - width / 2; y: root.up ? root.height - root.size + root.t / 2 - height / 2 : (root.height - height) / 2
        Coat { press: root.host.pressed }
        Rectangle { anchors.centerIn: parent; width: root.t * 0.2; height: width; radius: width / 2; color: root.host.active ? Theme.accent : Theme.alpha(root.host.ink, 0.3); visible: root.host.icon === "" || root.size > root.t * 1.6 }
    }
    Icon { visible: root.host.icon !== ""; name: root.host.icon; size: root.t * 0.46; color: root.host.ink; accent: false; x: root.up ? (root.width - width) / 2 : (root.t - width) / 2; y: root.up ? root.height - root.t / 2 - height / 2 : (root.height - height) / 2 }
}
