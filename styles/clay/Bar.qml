import QtQuick
import qs.core
import qs.ui

// Полоса «Пластилина»: колбаска в ямке
Item {
    id: root
    required property var host
    readonly property real t: Math.max(7, height * 1.2)
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: root.t * 0.7; radius: height / 2; color: Theme.alpha(root.host.onColor, 0.18) }
    Spring { id: k; to: Math.max(0, Math.min(1, root.host.value)); kind: Motion.gentle; eps: 0.002 }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(root.t, parent.width * k.value); height: root.t; radius: height / 2; color: root.host.accentColor; Coat {} }
}
