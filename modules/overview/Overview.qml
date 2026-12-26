import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services

// Обзор окон на одном экране. Закрытый не держит ничего: окно и все копии выгружены.
Scope {
    id: root
    required property var modelData
    property bool up: false
    property bool chief: false           // с этого экрана начали: он и сообщает, что обзор закрылся
    property bool high: false            // под обзором окно на весь экран: обычный слой лёг бы под него
    readonly property var monitor: Hyprland.monitorFor(modelData)
    Connections { target: Survey; function onOpenChanged() { if (Survey.open) { root.high = Hypr.filled(root.monitor?.activeWorkspace); if (Hyprland.focusedMonitor === root.monitor) { root.chief = root.up = true; } else { root.chief = false; later.restart(); } } } }
    Timer { id: later; interval: 60; onTriggered: if (Survey.open) root.up = true }      // сначала экран, на который смотрят
    LazyLoader {
        active: root.up
        PanelWindow {
            id: win
            screen: root.modelData
            WlrLayershell.namespace: "tacto-overview"; WlrLayershell.layer: root.high ? WlrLayer.Overlay : WlrLayer.Top
            WlrLayershell.keyboardFocus: Survey.open && page.main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore; color: Theme.clear
            anchors { left: true; right: true; top: true; bottom: true }
            mask: Region { width: Survey.open ? win.width : 0; height: Survey.open ? win.height : 0 }
            Page {
                id: page
                anchors.fill: parent; screen: root.modelData; monitor: root.monitor
                Component.onCompleted: { focusKeys(); if (main) Survey.page = page; }
                Component.onDestruction: if (Survey.page === page) Survey.page = null
                onGoneChanged: if (gone) bye.restart()
                Timer { id: bye; interval: 1; onTriggered: if (page.gone) { root.up = false; if (root.chief) Survey.closed(); } }
            }
        }
    }
}
