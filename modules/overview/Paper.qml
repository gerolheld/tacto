import QtQuick
import qs.core
import qs.ui
import qs.services
import "../wall"

// Точная копия фона этого экрана. Сама не движется: живую сцену повторяет кадр в кадр.
// Живые обои Wallpaper Engine рисует другая программа, вместо них их картинка.
Item {
    id: root
    property string screenName: ""
    readonly property string path: Wall.still
    Rectangle { anchors.fill: parent; color: Theme.base }
    Loader { active: root.path.startsWith("theme:"); anchors.fill: parent; sourceComponent: Scene { scene: root.path.split(":")[1]; paint: root.path.split(":")[2] ?? "style"; mirror: root.path.endsWith(":left"); twin: Wall.live[root.screenName] ?? null } }
    Loader { active: root.path === "" || pic.status === Image.Error; anchors.fill: parent; sourceComponent: DotField {} }
    Image {
        id: pic
        anchors.fill: parent; asynchronous: true; cache: true; source: Wall.url(root.path); sourceSize: Qt.size(root.width, root.height); smooth: true
        fillMode: Settings.v.wall_fill === "fit" ? Image.PreserveAspectFit : Settings.v.wall_fill === "stretch" ? Image.Stretch : Image.PreserveAspectCrop
    }
    Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: Wall.kind === "dots" ? 0 : Settings.v.wall_dim; visible: opacity > 0 }
}
