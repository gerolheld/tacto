import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Уведомление поверх игры. Обычный островок в игре спрятан, а это маленькое окно появляется только на время показа:
// пока его нет, игре никто не мешает. Мышь и клавиатуру не берёт совсем, прочитать целиком можно в оверлее.
LazyLoader {
    id: root
    property bool busy: false
    readonly property bool due: Isle.gaming && Notifs.popups.length > 0
    active: due || busy
    PanelWindow {
        id: win
        property var n: null             // что показываем, помним и пока уходит
        readonly property var first: root.due ? Notifs.popups[0] : null
        readonly property int more: Notifs.popups.length - 1
        property int extra: 0
        property bool secret: false
        readonly property bool open: Settings.v.notif_gameText
        readonly property string side: Settings.v.notif_gamePlace
        readonly property string title: !n ? "" : open ? n.title : n.app
        readonly property string body: !n ? "" : open ? Notifs.plain(n.body).replace(/\s+/g, " ") : L.t("Новое уведомление")
        // Важное в обычной жизни висит, пока не уберут. В игре мыши у нас нет, поэтому и оно уходит, но дольше
        function take() { if (!first) return; n = first; extra = more; gone.interval = first.urgent ? 12000 : Math.max(3000, Math.min(12000, first.life || 6000)); gone.restart(); }
        onFirstChanged: take()
        onMoreChanged: if (root.due) extra = more
        Connections { target: win.n; function onTurnChanged() { gone.restart(); } }
        Timer { id: gone; onTriggered: Notifs.popups.slice().forEach(e => Notifs.hide(e)) }
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        WlrLayershell.namespace: secret ? "tacto-secret" : "tacto-gamenote"     // на второе имя в hypr/mini.lua стоит запрет показа
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: win.side === "left"; right: win.side === "right" }
        // Чёрным у зрителей становится всё окно, а не сама капсула, поэтому тогда окно по её размеру
        implicitWidth: secret ? Math.min(470, w_.to + cap.edge * 2) : 470; implicitHeight: secret ? h_.to + Theme.s * 2 : 104
        color: Theme.clear
        mask: Region {}
        Component.onCompleted: { secret = Settings.v.notif_gameHush; root.busy = true; Perf.visit = true; Probe.add("gamenote", win.contentItem); take(); }
        Component.onDestruction: Perf.visit = false
        Spring { id: come; to: root.due ? 1 : 0; eps: 0.003; Component.onCompleted: { start(0); } onSettled: if (!root.due) root.busy = false }
        // Анимаций нет вовсе: пружина прыгает сразу и о конце может не сказать
        Timer { interval: 1500; running: !root.due; onTriggered: root.busy = false }
        Connections { target: win; function onNChanged() { hop.kick(3); } }
        Spring { id: hop; kind: Motion.snap; to: 0; eps: 0.002 }
        Rectangle {
            id: cap
            readonly property real edge: Theme.m
            Spring { id: w_; to: Math.min(442, 38 + Theme.s * 2 + Theme.m + words.width + (win.extra > 0 ? plus.width + Theme.m : 0) + Theme.l); eps: 0.1 }
            Spring { id: h_; to: Math.max(54, words.height + Theme.s * 2); eps: 0.1 }
            width: w_.value; height: h_.value; radius: Math.min(Theme.radiusXl, height / 2); clip: true
            x: win.side === "left" ? edge : win.side === "right" ? win.width - width - edge : (win.width - width) / 2
            y: Theme.s - (1 - come.value) * (height + Theme.l); opacity: Math.max(0, Math.min(1, come.value * 2)); scale: 0.86 + 0.14 * come.value + 0.04 * hop.value
            color: Theme.dark ? Theme.base : Theme.panel; border.width: Theme.lineW; border.color: win.n?.urgent ? Theme.warn : Theme.line
            Finish {}
            Item {
                id: pic
                x: Theme.s; width: 38; height: 38; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: Theme.pill(38); color: win.n?.urgent ? Theme.warn : Theme.control }
                Image { id: im; anchors.centerIn: parent; width: 22; height: 22; source: win.n?.icon ?? ""; sourceSize: Qt.size(44, 44); visible: status === Image.Ready }
                Icon { anchors.centerIn: parent; visible: !im.visible; name: win.n?.urgent ? "info" : "bell"; size: 20; color: win.n?.urgent ? Theme.inkWarn : Theme.text; accent: !win.n?.urgent }
            }
            Column {
                id: words
                x: pic.x + pic.width + Theme.m; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(318, Math.max(t.implicitWidth, b.visible ? b.implicitWidth : 0))
                Txt { id: t; width: parent.width; text: win.title; strong: true }
                Txt { id: b; visible: text !== ""; width: parent.width; text: win.body; dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            }
            Txt { id: plus; visible: win.extra > 0; anchors.right: parent.right; anchors.rightMargin: Theme.l; anchors.verticalCenter: parent.verticalCenter; text: "+" + win.extra; kind: "mono"; dim: true }
        }
    }
}
