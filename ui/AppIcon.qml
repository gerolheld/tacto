import QtQuick
import qs.core
import qs.services

// Иконка программы по классу окна. Свои окна, неизвестные программы и игры без ярлыка получают иконку из набора.
Item {
    id: root
    property string cls: ""
    property real size: 22
    property color color: Theme.text
    readonly property string src: cls === "tacto" ? "" : Hypr.iconFor(cls)
    implicitWidth: size; implicitHeight: size
    Image { anchors.fill: parent; visible: root.src !== ""; source: root.src; sourceSize: Qt.size(root.size * 2, root.size * 2); asynchronous: !String(source).startsWith("image:"); fillMode: Image.PreserveAspectFit }
    Icon { anchors.centerIn: parent; visible: root.src === "" && root.cls !== ""; name: root.cls === "tacto" ? "settings" : Games.isGame({ class: root.cls }) ? "game" : "window"; size: root.size; color: root.color }
}
