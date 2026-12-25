import QtQuick
import Quickshell.Widgets
import qs.core

// Обложка: скругление обрезает и саму картинку, новая проявляется, без картинки видна нота.
ClippingRectangle {
    id: root
    property real side: 48
    property url source: ""
    property int px: 200
    property bool note: true         // нота, пока картинки нет
    width: side; height: side; color: Theme.control; radius: Theme.radiusS
    Icon { anchors.centerIn: parent; name: "note"; size: root.side * 0.5; visible: root.note && pic.opacity < 1 }
    Image { id: pic; anchors.fill: parent; source: root.source; sourceSize: Qt.size(root.px, root.px); fillMode: Image.PreserveAspectCrop; asynchronous: !String(source).startsWith("image:"); opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
}
