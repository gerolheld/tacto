import QtQuick
import qs.core

// Полоса выбора: градиент и бегунок. value 0..1.
Item {
    id: root
    property real value: 0
    property var colors: []          // краски по порядку вдоль полосы
    property color knob: Theme.clear
    signal moved(real v)
    height: 30
    Rectangle {
        anchors.fill: parent; radius: Theme.pill(height); border.width: Theme.lineW; border.color: Theme.line
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: root.colors[0] ?? Theme.clear }
            GradientStop { position: 1 / 6; color: root.colors[1] ?? Theme.clear }
            GradientStop { position: 2 / 6; color: root.colors[2] ?? Theme.clear }
            GradientStop { position: 3 / 6; color: root.colors[3] ?? Theme.clear }
            GradientStop { position: 4 / 6; color: root.colors[4] ?? Theme.clear }
            GradientStop { position: 5 / 6; color: root.colors[5] ?? Theme.clear }
            GradientStop { position: 1; color: root.colors[6] ?? Theme.clear }
        }
    }
    Rectangle {
        width: root.height + 4; height: width; y: -2; x: root.value * (root.width - width); radius: Theme.pill(width)
        color: root.knob; border.width: Theme.focusW; border.color: Theme.text
        scale: area.pressed ? 1.18 : 1
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
    }
    MouseArea {
        id: area
        anchors.fill: parent; anchors.margins: -4; preventStealing: true; cursorShape: Qt.PointingHandCursor
        function at(e) { root.moved(Math.max(0, Math.min(1, (e.x - 4 - root.height / 2) / Math.max(1, root.width - root.height)))); }
        onPressed: e => { Theme.dragging = true; Sfx.play("press"); at(e); }
        onPositionChanged: e => at(e)
        onReleased: { Theme.dragging = false; Sfx.play("release"); }
        onCanceled: Theme.dragging = false
    }
}
