import QtQuick
import qs.services

// Глаз окна: сообщает, где курсор на экране. Ставится в каждое окно оболочки, которое лежит на столе,
// иначе над доком, островком и панелью живой фон и Точка теряют курсор. parent: это contentItem окна.
HoverHandler {
    id: root
    property point corner: Qt.point(0, 0)      // где на экране левый верхний угол окна
    onPointChanged: if (hovered) Widgets.see(root, corner.x + point.position.x, corner.y + point.position.y)
    onHoveredChanged: if (!hovered) Widgets.lose(root)
    Component.onDestruction: Widgets.lose(root)
}
