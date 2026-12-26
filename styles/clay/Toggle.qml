import QtQuick
import qs.core
import qs.ui

// Тумблер «Пластилина»: шарик катится по ямке и мнётся на ходу, за ним остаётся отпечаток.
TactileSurface {
    id: root
    property bool checked: false
    signal toggled(bool on)
    implicitWidth: 54; implicitHeight: 30; radius: height / 2; color: Theme.clear; hoverColor: Theme.clear; downColor: Theme.clear; ripple: false; releaseSound: ""
    onClicked: { Sfx.play(checked ? "off" : "on"); toggled(!checked); }
    Keys.onLeftPressed: if (checked) toggled(false)
    Keys.onRightPressed: if (!checked) toggled(true)
    Spring { id: pos; kind: Motion.spring(150, 0.52); to: root.checked ? 1 : 0; eps: 0.004 }
    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: height / 2; color: Theme.mix(Theme.control, Theme.solid, Math.max(0, Math.min(1, pos.value)) * 0.75); Coat { sunk: true } }
    Rectangle {
        readonly property real sq: Math.min(0.3, Math.abs(pos.velocity) * 0.045)
        width: 26 * (1 + sq + root.pressAmount * 0.14); height: 26 * (1 - sq * 0.7 - root.pressAmount * 0.12); radius: height / 2; y: (root.height - height) / 2 + root.pressAmount; x: 2 + pos.value * (root.width - 30) - (width - 26) / 2
        color: root.checked ? Theme.solid : Theme.card; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
        Coat { press: root.pressAmount }
    }
}
