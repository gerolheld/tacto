import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import qs.core
import qs.ui

// Трей. Щелчок открывает программу, наведение или правая кнопка показывает её меню.
Part {
    id: root
    readonly property var items: SystemTray.items.values.filter(i => !Settings.v.bar_trayHidden.includes(i.id))
    want: items.length ? box.len : bar.edit ? t : 0      // в правке виден и пустой, иначе его не взять
    Icon { visible: !root.items.length && root.bar.edit; anchors.centerIn: parent; name: "apps"; size: Math.round(root.t * 0.46); color: root.ink }
    ping: items.some(i => i.status === Status.NeedsAttention)
    Sockets {
        part: root
        id: box
        count: root.items.length
        Repeater {
            model: ScriptModel { values: root.items }
            TactileSurface {
                id: t
                required property SystemTrayItem modelData
                // у программы может не быть своей иконки в теме
                readonly property bool known: { const m = String(modelData.icon).match(/^image:\/\/icon\/([^?]+)$/); return !m || Quickshell.hasThemeIcon(m[1]) || m[1].startsWith("/"); }
                readonly property real sz: Math.round(box.cell * (root.slim ? 0.62 : 0.7))
                width: root.vert ? box.cross : box.cell; height: root.vert ? box.cell : box.cross; color: Theme.clear; hoverColor: root.slim ? Theme.clear : Theme.control; radius: root.rad(box.cell)
                scale: 0; Component.onCompleted: scale = 1
                Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutBack } }
                mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("tray", t, modelData) : root.bar.leave(t)
                onClicked: modelData.onlyMenu ? root.bar.press("tray", t, modelData) : modelData.activate()
                onSecondary: root.bar.press("tray", t, modelData)
                wheelable: true; onScrolled: n => modelData.scroll(n * 120, false)
                Image { id: img; anchors.centerIn: parent; width: t.sz; height: t.sz; sourceSize: Qt.size(42, 42); source: t.known ? t.modelData.icon : ""; visible: t.known && !Settings.v.bar_trayMono; asynchronous: !String(source).startsWith("image:") }
                Icon { visible: !t.known; anchors.centerIn: parent; name: "apps"; size: t.sz }
                MultiEffect { anchors.fill: img; source: img; visible: t.known && Settings.v.bar_trayMono; saturation: -1 + t.hoverAmount; brightness: Theme.dark ? 0.1 : -0.1; opacity: 0.6 + 0.4 * t.hoverAmount }
                Rectangle { visible: t.modelData.status === Status.NeedsAttention; width: 5; height: 5; radius: Theme.pill(5); color: Theme.accent; x: (parent.width + t.sz) / 2 - 3; y: (parent.height - t.sz) / 2 - 2 }
            }
        }
    }
}
