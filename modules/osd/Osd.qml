import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

// Индикатор громкости и яркости: круглый точечный экран или полоса.
Scope {
    id: root
    property string kind: ""
    property bool on: false
    readonly property real value: kind === "brightness" ? Bright.value : kind === "mic" ? Audio.micVolume : Audio.volume
    readonly property bool off: kind === "mic" ? Audio.micMuted : kind === "volume" && Audio.muted
    readonly property string icon: kind === "brightness" ? "sun" : kind === "mic" ? (off ? "micOff" : "mic") : Audio.icon
    readonly property string label: kind === "brightness" ? L.t("Яркость") : kind === "mic" ? (off ? L.t("Микрофон выключен") : L.t("Микрофон")) : off ? L.t("Без звука") : L.t("Громкость")
    // Когда ползунок и так перед глазами, индикатор не нужен
    readonly property bool allowed: Settings.v.osd_on && !Isle.takes("osd") && Ctl.panel !== "quick" && !(Ctl.settings && (Ctl.settingsPage === "audio" || Ctl.settingsPage === "display"))
    property var screen: null
    Connections {
        target: Ctl
        function onOsd(k) { if (!root.allowed) return; if (!root.on) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]; root.kind = k; root.on = true; hide.restart(); }
    }
    Timer { id: hide; interval: 1500; onTriggered: root.on = false }
    Spring { id: k; to: root.on ? 1 : 0; eps: 0.004 }
    LazyLoader {
        active: root.on || k.running || k.value > 0.005
        PanelWindow {
            id: win
            screen: root.screen
            WlrLayershell.namespace: "tacto-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors.bottom: true
            margins.bottom: 40
            implicitWidth: 340; implicitHeight: 230
            color: Theme.clear
            mask: Region {}
            readonly property bool glyph: Settings.v.osd_look === "glyph"
            Item {
                anchors.fill: parent
                opacity: Math.max(0, Math.min(1, k.value * 1.5)); scale: 0.6 + 0.4 * k.value; transformOrigin: Item.Bottom
                transform: Translate { y: (1 - k.value) * 50 }
                Rectangle {
                    visible: win.glyph; anchors.horizontalCenter: parent.horizontalCenter; y: 14; width: 176; height: 176; radius: Theme.pill(176); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                    Finish {}
                    DotGrid {
                        anchors.centerIn: parent; circle: true; cols: 25; rows: 25; cell: 6; duration: Motion.normalMs * 0.6
                        frame: { const g = Dots.grid(25, 25); Dots.ring(g, 25, 11, 2, root.off ? 0 : root.value, 1, 0.14); Dots.centered(g, 25, 25, root.off ? "--" : String(Math.round(root.value * 100)), 9, root.off || root.value > 0.995 ? 3 : 1); return g; }
                    }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 118; name: root.icon; size: 20 }
                }
                Rectangle {
                    visible: !win.glyph; anchors.horizontalCenter: parent.horizontalCenter; y: 130; width: 320; height: 60; radius: Theme.pill(60); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                    Finish {}
                    Icon { x: 20; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 22 }
                    DotBar { x: 56; width: 194; anchors.verticalCenter: parent.verticalCenter; value: root.off ? 0 : root.value }
                    Txt { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter; kind: "mono"; text: root.off ? L.t("нет") : Math.round(root.value * 100); strong: true }
                }
                Txt { visible: win.glyph && root.off; anchors.horizontalCenter: parent.horizontalCenter; y: 200; text: root.label }
            }
        }
    }
}
