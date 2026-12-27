import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Уведомления одной программы. Свёрнуто видно последнее, остальные выглядывают снизу.
Item {
    id: root
    required property string app
    property real now: Date.now()
    property bool wide: false
    property int most: 20              // раскрытую пачку строим по частям
    onWideChanged: if (!wide) most = 20
    property bool sweeping: false      // очистка: карточки улетают по очереди
    property int order: 0
    readonly property var group: Notifs.groups.find(g => g.app === app) ?? null
    readonly property var items: group ? group.items : []
    readonly property int more: items.length - 1
    readonly property var shown: wide ? items.slice(0, most) : items.slice(0, 1)
    implicitHeight: hh.value
    readonly property int hidden: wide ? Math.max(0, items.length - most) : 0
    readonly property real peek: !wide && more > 0 ? (more > 1 ? 14 : 8) : 0
    Spring { id: hh; to: list.height + root.peek + (root.hidden ? 32 + Theme.s : 0); eps: 0.1 }
    Repeater { model: Math.min(2, root.more); Rectangle { required property int index; readonly property real k: root.wide ? 0 : 1; x: (index + 1) * 12; width: root.width - x * 2; height: 30; y: list.height - 30 + (index + 1) * 7 * k; z: -index - 1; radius: Theme.radiusL; color: Theme.mix(Theme.panel, Theme.raised, 0.7 - index * 0.35); opacity: k; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } } }
    Column {
        id: list
        width: root.width; spacing: Theme.xs
        move: Transition { NumberAnimation { properties: "y"; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
        Repeater {
            model: ScriptModel { values: root.shown }
            Swipe {
                id: s
                required property var modelData
                required property int index
                width: root.width; height: card.height
                Timer { running: root.sweeping; interval: Math.max(1, Math.min(9, root.order + s.index) * Motion.ms(Motion.staggerMs * 1.6)); onTriggered: s.leave(1) }
                onSwiped: if (!root.sweeping) Notifs.remove(modelData); onTapped: if (root.more > 0 && !root.wide) root.wide = true; else { Notifs.open(modelData); }
                Card {
                    id: card
                    width: parent.width; height: b.implicitHeight + Theme.m * 2; color: s.hovered ? Theme.mix(Theme.raised, Theme.text, 0.05) : Theme.raised
                    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                    NotifBody { id: b; reserve: cnt.visible ? cnt.width + Theme.s : 0; n: s.modelData; now: root.now; x: Theme.m; y: Theme.m; width: parent.width - Theme.m * 2; lines: root.wide ? 6 : 2 }
                    Btn { id: cnt; visible: s.index === 0 && root.more > 0; text: root.wide ? L.t("Свернуть") : L.t("ещё ") + root.more; size: 24; anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.s; onClicked: root.wide = !root.wide }
                }
            }
        }
    }
    Btn {
        anchors.horizontalCenter: parent.horizontalCenter; y: list.height + Theme.s; size: 32; icon: "down"; text: L.t("ещё ") + root.hidden
        opacity: root.hidden ? 1 : 0; visible: opacity > 0.01; onClicked: root.most += 20
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
    }
}
