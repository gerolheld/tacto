import QtQuick
import qs.core
import qs.services

// Образцы стекла в один ряд: базовые, свои и «свой цвет».
Flow {
    id: root
    property real side: 40
    property bool edit: false        // раскрыт ли свой выбор
    signal more()
    spacing: Theme.s
    Repeater {
        model: Tints.bases.map(b => b.id).concat(Tints.saved).concat(Tints.own && !Tints.saved.includes(Tints.now) ? [Tints.now] : [])
        TactileSurface {
            id: sw
            required property string modelData
            readonly property bool on: Tints.now === modelData
            readonly property var t: Tints.spec(modelData)
            width: root.side; height: root.side; radius: Theme.pill(root.side)
            color: Tints.fromHsl(t.h, Math.min(1, 0.6 * t.k), 0.14); lineColor: on ? Theme.text : Theme.line
            onClicked: Tints.set(modelData)
            Rectangle {
                anchors.centerIn: parent; width: root.side * (sw.on ? 0.62 : 0.42); height: width; radius: Theme.pill(width); color: Theme.dark ? sw.t.accent : sw.t.light
                Behavior on width { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
            }
        }
    }
    TactileSurface {
        width: root.side; height: root.side; radius: Theme.pill(root.side); color: root.edit ? Theme.solid : Theme.raised
        onClicked: root.more()
        Icon { anchors.centerIn: parent; name: "plus"; size: root.side * 0.45; color: root.edit ? Theme.inkSolid : Theme.text; accent: false }
    }
}
