import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.ui
import qs.services

// Окно: живое превью и действия.
Column {
    id: root
    property var bar
    property var pop
    readonly property var win: Hypr.active
    width: 320; spacing: Theme.s
    Item {
        id: frame
        readonly property real k: Math.min(width / Math.max(1, view.sourceSize.width), 220 / Math.max(1, view.sourceSize.height))
        width: parent.width; height: view.hasContent ? view.sourceSize.height * k : 0
        visible: height > 1
        Rectangle { anchors.fill: view_; radius: Theme.radiusS; color: Theme.base }
        Item {
            id: view_
            width: view.sourceSize.width * frame.k; height: view.sourceSize.height * frame.k; anchors.horizontalCenter: parent.horizontalCenter
            ScreencopyView {
                id: view
                width: sourceSize.width; height: sourceSize.height; transformOrigin: Item.TopLeft; scale: frame.k
                captureSource: Gamebar.hushed(root.win) ? null : root.win?.wayland ?? null; live: true; paintCursor: false
                layer.enabled: true; layer.smooth: true; layer.mipmap: true
            }
        }
    }
    Txt { width: parent.width; text: Hypr.activeTitle || L.t("Нет окна"); strong: true; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
    Txt { width: parent.width; text: Hypr.nameFor(Hypr.activeClass) + (root.win?.workspace ? " · " + Spaces.title(root.win.workspace.name) : ""); dim: true; font.pixelSize: Theme.tS }
    Row {
        spacing: Theme.s
        Btn { icon: "resize"; text: L.t("Весь экран"); onClicked: Hypr.fullWindow(root.win) }
        Btn { icon: "window"; onClicked: Hypr.floatWindow(root.win) }
        Btn { icon: "close"; look: "accent"; onClicked: { Hypr.closeWindow(root.win); root.pop.close(); } }
    }
}
