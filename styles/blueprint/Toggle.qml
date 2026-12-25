import QtQuick
import qs.core
import qs.ui

// Свой тумблер стиля «Чертёж»: рычаг на размерной линейке.
TactileSurface {
    id: root
    property bool checked: false
    signal toggled(bool on)
    implicitWidth: 54; implicitHeight: 30; radius: Theme.radiusS; color: Theme.clear; lineColor: checked ? Theme.accent : Theme.line; ripple: false
    onClicked: { Sfx.play(checked ? "off" : "on"); toggled(!checked); }
    Keys.onLeftPressed: if (checked) toggled(false)
    Keys.onRightPressed: if (!checked) toggled(true)
    Repeater { model: 7; Rectangle { required property int index; x: 8 + index * 6.2; width: 1; height: index % 3 ? 4 : 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 4; color: Theme.line } }
    Spring { id: pos; kind: Motion.snap; to: root.checked ? 1 : 0 }
    Rectangle { width: 16 - root.pressAmount * 4; height: parent.height - 8; y: 4; x: 4 + pos.value * (root.width - 8 - width); radius: Theme.radiusS / 2; color: root.checked ? Theme.accent : Theme.text2; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
}
