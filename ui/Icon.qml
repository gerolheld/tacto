import QtQuick
import QtQuick.Shapes
import qs.core
import "icons.js" as Icons

// Иконка из своего набора. Красная деталь включается стилем и свойством accent.
Item {
    id: root
    property string name: ""
    property real size: Theme.tL * 1.2
    property color color: Theme.text
    property color accentColor: accent && Theme.iconAccent ? Theme.accent : color
    property bool accent: true
    property real stroke: Theme.iconStroke
    readonly property var def: Icons.get(shown)
    property string shown: name
    implicitWidth: size
    implicitHeight: size

    // Смена иконки: старая сжимается, новая распрямляется
    onNameChanged: if (Motion.on && shown && shown !== name && visible) swap.restart(); else shown = name
    SequentialAnimation {
        id: swap
        NumberAnimation { target: pic; property: "k"; to: 0; duration: Motion.ms(Motion.fastMs * 0.6); easing.type: Easing.InQuad }
        ScriptAction { script: root.shown = root.name }
        NumberAnimation { target: pic; property: "k"; to: 1; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        onStopped: pic.k = 1
    }
    Shape {
        id: pic
        property real k: 1
        width: 24; height: 24
        anchors.centerIn: parent
        scale: root.size / 24 * (0.4 + 0.6 * k)
        opacity: k
        layer.enabled: swap.running && Glitch.lively; layer.textureSize: Qt.size(64, 64); layer.smooth: true
        layer.effect: Fringe { gap: 3.4 * Math.max(0, 1 - Math.abs(pic.k)) + 0.5 }
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: Theme.clear; strokeColor: root.def?.s ? root.color : Theme.clear; strokeWidth: root.stroke; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: root.def?.s ?? "" } }
        ShapePath { fillColor: root.def?.f ? root.color : Theme.clear; strokeColor: Theme.clear; strokeWidth: -1; fillRule: ShapePath.OddEvenFill; PathSvg { path: root.def?.f ?? "" } }
        ShapePath { fillColor: Theme.clear; strokeColor: root.def?.as ? root.accentColor : Theme.clear; strokeWidth: root.stroke; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: root.def?.as ?? "" } }
        ShapePath { fillColor: root.def?.af ? root.accentColor : Theme.clear; strokeColor: Theme.clear; strokeWidth: -1; PathSvg { path: root.def?.af ?? "" } }
    }
}
