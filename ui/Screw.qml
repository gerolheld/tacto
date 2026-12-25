import QtQuick
import qs.core

Rectangle {
    id: root
    property real turn: 20
    property real size: 9
    width: size; height: size; radius: size / 2
    color: Theme.clear; border.width: Theme.lineW; border.color: Theme.text3
    Rectangle { anchors.centerIn: parent; width: root.size * 0.55; height: Theme.lineW; color: Theme.text3; rotation: root.turn }
}
