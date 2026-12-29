import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import qs.modules.game

// Подпись, пока Super+Esc ждёт щелчка по зависшему окну. Сам режим живёт в hypr/kill.lua, мышь и клавиши подпись не берёт.
Scope {
    id: root
    property bool on: false
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name !== "custom") return; if (e.data === "tacto-kill-on") root.on = true; else if (e.data === "tacto-kill-off") root.on = false; } }
    Timer { running: root.on; interval: 11000; onTriggered: root.on = false }
    Spring { id: k; to: root.on ? 1 : 0; eps: 0.004 }
    LazyLoader {
        active: root.on || k.value > 0.004
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "tacto-kill"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors.bottom: true
            implicitWidth: cap.width + 60; implicitHeight: 200
            color: Theme.clear; surfaceFormat.opaque: false
            mask: Region {}
            Card {
                id: cap
                anchors.horizontalCenter: parent.horizontalCenter; y: 40 + (1 - k.value) * 110; opacity: Math.max(0, Math.min(1, k.value * 1.4))
                width: row.implicitWidth + Theme.l * 2; height: 54; radius: Theme.pill(54); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                Row {
                    id: row
                    x: Theme.l; height: parent.height; spacing: Theme.m
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "aim"; size: 22 }
                    Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Щёлкни окно, которое зависло") }
                    KeyHint { anchors.verticalCenter: parent.verticalCenter; caps: ["Esc"] }
                    Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Отмена"); dim: true }
                }
                Component.onCompleted: Probe.add("kill", cap)
            }
        }
    }
}
