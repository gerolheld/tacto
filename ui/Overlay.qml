import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core

// Общее окно для панелей: лаунчер, быстрые настройки, буфер и остальные. Щелчок мимо и Esc закрывают.
// Содержимое живёт, пока панель видна, и выгружается после анимации ухода.
Scope {
    id: root
    required property string name
    property Component content
    property real shade: 0.6          // затемнение позади
    property bool open: Ctl.panel === name
    readonly property real k: grow.value
    property var screen: null
    onOpenChanged: if (open) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    Spring { id: grow; to: root.open ? 1 : 0; eps: 0.003 }
    LazyLoader {
        active: root.open || grow.value > 0.004
        PanelWindow {
            id: win
            screen: root.screen
            WlrLayershell.namespace: "tacto-" + root.name
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.clear
            mask: Region { width: root.open ? win.width : 0; height: root.open ? win.height : 0 }
            Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: Math.max(0, Math.min(1, root.k)) * root.shade }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Ctl.close(root.name) }
            FocusScope {
                anchors.fill: parent; focus: true
                Keys.onEscapePressed: Ctl.close(root.name)
                Keys.onPressed: e => { if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) Ui.keyboard = true; }
                Loader { anchors.fill: parent; focus: true; sourceComponent: root.content; onLoaded: (item as Item).forceActiveFocus() }
            }
        }
    }
}
