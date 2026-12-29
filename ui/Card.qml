import QtQuick
import qs.core

// Карточка. screws: винты по углам, если стиль это разрешает.
Rectangle {
    id: root
    property bool screws: false
    property real inset: Theme.m
    radius: Theme.radiusL
    color: Theme.card
    Finish {}
    Repeater {
        model: root.screws && Theme.hardware ? 4 : 0
        Screw { required property int index; x: index % 2 ? root.width - width - root.inset : root.inset; y: index > 1 ? root.height - height - root.inset : root.inset; turn: index * 37 + 20 }
    }
}
