import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.ui
import qs.services

// Горячий угол: мышь доехала до угла и постояла, открылся обзор. Дуга растёт, пока ждём.
// Окно стоит только пока угол выбран. Под окном на весь экран молчит: слой ниже него.
Scope {
    id: root
    required property var modelData
    readonly property string at: Settings.v.over_corner
    LazyLoader {
        active: root.at !== "off"
        PanelWindow {
            id: win
            readonly property bool right: root.at[1] === "r"
            readonly property bool low: root.at[0] === "b"
            screen: root.modelData
            WlrLayershell.namespace: "tacto-corner"; WlrLayershell.layer: WlrLayer.Top
            exclusionMode: ExclusionMode.Ignore; color: Theme.clear
            anchors { left: !win.right; right: win.right; top: !win.low; bottom: win.low }
            implicitWidth: 64; implicitHeight: 64
            mask: Region { item: spot }
            Item { id: spot; width: 3; height: 3; x: win.right ? win.width - width : 0; y: win.low ? win.height - height : 0; HoverHandler { id: hh; onHoveredChanged: if (hovered && !Survey.open && !Perf.paused) wait.restart(); else wait.stop() } }
            Timer { id: wait; interval: Math.max(1, Settings.v.over_delay); onTriggered: Survey.show() }
            Spring { id: grow; to: hh.hovered && !Survey.open ? 1 : 0; kind: Motion.snap; eps: 0.01; Component.onCompleted: jump(0) }
            Rectangle { width: 2 * r; height: width; radius: width / 2; readonly property real r: 34 * Math.max(0, grow.value); visible: r > 0.5; x: (win.right ? win.width : 0) - r; y: (win.low ? win.height : 0) - r; color: Theme.accent; opacity: 0.9 }
            Eye { parent: win.contentItem; corner: Qt.point(win.right ? win.screen.width - win.width : 0, win.low ? win.screen.height - win.height : 0) }
        }
    }
}
