import QtQuick
import qs.core
import "../core/phys.js" as Phys
import "../core/tint.js" as Tint

// Выбор цвета: готовые кружки, полоса оттенков и поле с кодом.
Flow {
    id: root
    property real room: 0
    readonly property real need: presets.length * 34 + 104
    width: room > 0 ? Math.min(room, need) : need
    property string value: ""
    property var presets: ["#D71921", "#FF5A1F", "#F2B705", "#2FA84F", "#1F7AE0", "#7A4DE0", "#E0408A"]  // тема:ok это сами цвета на выбор
    signal picked(string c)
    spacing: 6
    Repeater {
        model: root.presets
        TactileSurface {
            id: sw
            required property string modelData
            readonly property bool on: root.value.toUpperCase() === modelData
            width: 28; height: 28; radius: Theme.pill(28); color: modelData; hoverColor: modelData; downColor: modelData
            onClicked: root.picked(modelData)
            Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: Theme.pill(10); color: Tint.ink(sw.modelData); scale: sw.on ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
        }
    }
    Field { width: 104; thick: 34; text: root.value; hint: "#RRGGBB"; onAccepted: t => /^#?[0-9a-fA-F]{6}$/.test(t) ? root.picked("#" + t.replace("#", "").toUpperCase()) : shake() }
}
