import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Горячий угол: мышь доехала до угла и постояла, открылся обзор. Отъехала и вернулась: закрылся. Дуга растёт, пока ждём.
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
            WlrLayershell.namespace: "tacto-corner"; WlrLayershell.layer: low_ ? WlrLayer.Top : WlrLayer.Overlay
            // Угол всегда выше панели: на одном слое сверху тот, кто открылся позже, и после пересборки панели мышь доставалась ей, а угол молчал.
            // Под окном на весь экран он внизу. В обзоре панель, док и островок сами поднимаются на этот слой: угол ныряет и встаёт поверх них
            property bool dip: false
            readonly property bool mute: Hypr.filled(Hyprland.monitorFor(screen)?.activeWorkspace ?? null) && !Survey.open      // Hyprland отдаёт мышь слою и под полным экраном: угол тогда сжимается в ничто
            readonly property bool low_: dip || mute
            Connections { target: Survey; function onOpenChanged() { if (Survey.open) { win.dip = true; rise.restart(); } } }
            Timer { id: rise; interval: 80; onTriggered: win.dip = false }
            exclusionMode: ExclusionMode.Ignore; color: Theme.clear
            anchors { left: !win.right; right: win.right; top: !win.low; bottom: win.low }
            implicitWidth: 64; implicitHeight: 64
            mask: Region { item: spot }
            Item { id: spot; width: win.mute ? 0 : 3; height: width; x: win.right ? win.width - width : 0; y: win.low ? win.height - height : 0; HoverHandler { id: hh; onHoveredChanged: win.touch(hovered) } }
            property real gone: 0        // когда мышь ушла из угла
            function touch(on) {
                const now = Date.now(); wait.stop(); if (!on) { gone = now; return; }
                // Закрыли, а мышь осталась в углу; или окно угла сменило слой прямо под ней: это не заход
                if (win.mute || Perf.paused || now - (Survey.open ? gone : Survey.shut) < (Survey.open ? 150 : 700) || Survey.open && now - Survey.born < 500) return;
                wait.restart();
            }
            Timer { id: wait; interval: Math.max(1, Settings.v.over_delay); onTriggered: if (Survey.open) Survey.hide(); else Survey.show() }
            Spring { id: grow; to: wait.running ? 1 : 0; kind: Motion.snap; eps: 0.01; Component.onCompleted: jump(0) }
            Rectangle { width: 2 * r; height: width; radius: width / 2; readonly property real r: 34 * Math.max(0, grow.value); visible: r > 0.5; x: (win.right ? win.width : 0) - r; y: (win.low ? win.height : 0) - r; color: Theme.accent; opacity: 0.9 }
            Eye { parent: win.contentItem; corner: Qt.point(win.right ? win.screen.width - win.width : 0, win.low ? win.screen.height - win.height : 0) }
        }
    }
}
