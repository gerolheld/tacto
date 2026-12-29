import QtQuick
import qs.core
import qs.ui

// Микшер оверлея: общая громкость, микрофон и все программы.
Item {
    id: root
    readonly property real natural: mix.implicitHeight
    implicitHeight: natural
    Scroller {
        anchors.fill: parent; contentHeight: mix.implicitHeight; aside: 10; bar: maxY > 1
        Mixer { id: mix; width: parent.width; main: true }
    }
}
