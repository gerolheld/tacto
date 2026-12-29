import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services

// Прицел поверх всего: маленькое окно без якорей, Hyprland сам держит его ровно по центру. Мышь и клавиши не берёт,
// в игру не встраивается. Стоит на том экране, где сейчас человек.
Scope {
    id: root
    Spring { id: k; kind: Motion.snap; to: Gamebar.cross ? 1 : 0; eps: 0.01 }
    LazyLoader {
        active: Gamebar.cross || k.value > 0.01
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "tacto-cross"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: mark.box; implicitHeight: mark.box
            color: Theme.clear
            surfaceFormat.opaque: false
            mask: Region {}
            CrossMark { id: mark; anchors.centerIn: parent; opacity: Math.max(0, Math.min(1, k.value)); scale: 0.5 + 0.5 * k.value }
            Component.onCompleted: Probe.add("cross", mark)
        }
    }
}
