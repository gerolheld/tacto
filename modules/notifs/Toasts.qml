import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Всплывающие уведомления. Наведение ставит таймер на паузу, бросок вбок закрывает.
LazyLoader {
    id: root
    property bool busy: false
    active: (Notifs.popups.length > 0 || busy) && !Isle.takes("notif") && !Isle.gaming
    PanelWindow {
        id: win
        component Toast: Swipe { property real want: 0; property real h: 0; property bool leaving: false }
        readonly property string place: Settings.v.notif_place
        readonly property bool up: place[0] === "t"
        readonly property bool toRight: place[1] === "r"
        property var shown: []
        property real total: 0
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        WlrLayershell.namespace: "tacto-notifs"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Normal; exclusiveZone: 0
        anchors { top: win.up; bottom: !win.up; left: !win.toRight; right: win.toRight }
        implicitWidth: 420; implicitHeight: Math.min(900, Math.max(200, total + 80))
        color: Theme.clear
        mask: Region { item: area }
        function layout() { let y = 0; for (let i = 0; i < rep.count; i++) { const t = rep.itemAt(win.up ? i : rep.count - 1 - i) as Toast; if (!t) continue; t.want = y; y += t.leaving ? 0 : t.h + Theme.s; } total = y; }
        Component.onCompleted: { root.busy = true; Probe.add("notifs", win.contentItem); }
        Item { id: area; x: win.toRight ? 420 - width : 0; y: win.up ? 0 : win.height - height; width: win.total > 0 ? 420 : 0; height: win.total + Theme.s }
        Timer { id: idle; interval: 700; running: Notifs.popups.length === 0; onTriggered: root.busy = false }
        Repeater {
            id: rep
            model: ScriptModel { values: win.shown }
            onItemAdded: Qt.callLater(win.layout)
            onItemRemoved: Qt.callLater(win.layout)
            Toast {
                id: t
                required property var modelData
                leaving: !modelData.popup; h: card.height
                side: win.toRight ? 1 : -1; both: false
                width: 384; height: h
                x: 18 + (1 - enter.value) * side * 120; y: win.up ? Theme.m + yy.value : win.height - Theme.m - yy.value - h
                opacity: Math.max(0, Math.min(1, enter.value * 1.3)); scale: 0.86 + 0.14 * enter.value; transformOrigin: win.toRight ? Item.Right : Item.Left
                z: -want
                onHChanged: Qt.callLater(win.layout)
                onLeavingChanged: { Qt.callLater(win.layout); if (leaving && !gone) leave(side); }
                onSwiped: { const e = modelData; if (e) { if (e.popup) Notifs.remove(e); } win.shown = win.shown.filter(x => x !== e); }
                onTapped: Notifs.open(modelData)
                Spring { id: enter; kind: Motion.space; to: 0; eps: 0.003; Component.onCompleted: { start(0); to = 1; } }
                Spring { id: yy; to: t.want; eps: 0.1 }
                property real remain: modelData.life
                Connections { target: t.modelData; function onTurnChanged() { t.remain = t.modelData.life; } }
                Timer { interval: 100; repeat: true; running: t.modelData.life > 0 && !t.hovered && !t.gone; onTriggered: { t.remain -= 100; if (t.remain <= 0) Notifs.hide(t.modelData); } }
                Card {
                    id: card
                    width: parent.width; height: b.implicitHeight + Theme.m * 2 + (t.modelData.life > 0 ? 8 : 0); color: Theme.panel; border.width: Theme.lineW; border.color: t.modelData.urgent ? Theme.warn : Theme.line
                    NotifBody { id: b; n: t.modelData; x: Theme.m; y: Theme.m; width: parent.width - Theme.m * 2 }
                    // Остаток времени точками
                    Row {
                        visible: t.modelData.life > 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 9; x: Theme.m + 38 + Theme.m; spacing: 5
                        Repeater { model: 20; Rectangle { required property int index; readonly property bool on: index < Math.ceil(t.remain / t.modelData.life * 20); width: 4; height: 4; radius: Theme.pill(4); color: on ? Theme.text2 : Theme.control; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } } }
                    }
                    Btn { icon: "close"; look: "plain"; size: 26; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: -7; scale: t.hovered ? 1 : 0; visible: scale > 0.01; onClicked: Notifs.remove(t.modelData); Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } } }
                }
            }
        }
        function sync() { const add = Notifs.popups.filter(n => !shown.includes(n)); if (add.length) shown = add.concat(shown); Qt.callLater(layout); }
        Connections { target: Notifs; function onPopupsChanged() { win.sync(); } }
        Timer { running: true; interval: 1; onTriggered: win.sync() }
    }
}
