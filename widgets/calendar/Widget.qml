import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.ui

Widget {
    id: root
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date now: clock.date
    readonly property bool leaf: gw === 1 || gh === 2 && o.face === "leaf"
    Loader {
        active: root.leaf; anchors.fill: parent
        sourceComponent: Leaf { today: root.now; small: root.gw === 1; alive: root.alive; ink: root.ink; ink2: root.ink2; accent: root.mark; corner: root.corner; paper: root.mat === "white" ? Theme.mix(Theme.solid, Theme.base, 0.04) : root.mat === "red" ? Theme.accent : root.mat === "dark" ? Theme.bar : Theme.card }
    }
    Column {
        visible: root.gw === 2 && root.gh === 1; anchors.centerIn: parent; spacing: Theme.s; width: parent.width - Theme.l * 2
        Txt { text: L.cap(L.months[root.now.getMonth()]); strong: true; color: root.ink }
        Row {
            Repeater {
                model: 7
                Item {
                    id: d
                    required property int index
                    readonly property date day: { const t = new Date(root.now); t.setDate(t.getDate() - (t.getDay() + 6) % 7 + index); return t; }
                    readonly property bool on: day.toDateString() === root.now.toDateString()
                    width: (root.width - Theme.l * 2) / 7; height: 54
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: L.days[d.day.getDay()]; color: root.ink3; font.pixelSize: Theme.tXs }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 20; width: 30; height: 30; radius: Theme.pill(30); color: d.on ? root.mark : Theme.clear; Txt { anchors.centerIn: parent; text: d.day.getDate(); strong: d.on; color: d.on ? (root.mat === "red" ? Theme.accent : Theme.inkAccent) : root.ink } }
                }
            }
        }
    }
    Loader { active: root.gw === 2 && root.gh === 2 && !root.leaf; anchors.centerIn: parent; sourceComponent: Month { ink: root.ink; ink2: root.ink2; ink3: root.ink3; mark: root.mark; inkMark: root.mat === "red" ? Theme.accent : Theme.inkAccent; opens: true; onPicked: (d, x, y) => { const p = mapToItem(root, x, y); root.at = p; root.day = d; root.open = true; Sfx.play("open"); } cell: Math.min((root.width - Theme.l * 2) / 7, (root.height - Theme.m * 2) / 7.9); today: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()) } }
    // Раскрытый день: круг растёт из числа и заливает карточку
    property bool open: false
    property date day: now
    property point at: Qt.point(0, 0)
    Spring { id: grow; kind: Motion.gentle; to: root.open ? 1 : 0; eps: 0.003 }
    ClippingRectangle {
        anchors.fill: parent; radius: root.corner; color: Theme.clear; visible: grow.value > 0.005
        Rectangle { readonly property real r: Math.hypot(root.width, root.height) * Math.max(0, grow.value) + 14 * Math.min(1, grow.value * 8); x: root.at.x - r; y: root.at.y - r; width: r * 2; height: width; radius: r; color: root.mat === "red" ? Theme.solid : Theme.accent }
        Column {
            readonly property int n: Math.round((new Date(root.day.getFullYear(), root.day.getMonth(), root.day.getDate()) - new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())) / 86400000)
            readonly property color ink: root.mat === "red" ? Theme.inkSolid : Theme.inkAccent
            anchors.centerIn: parent; spacing: Theme.s; opacity: Math.max(0, grow.value * 2 - 1); scale: 0.8 + 0.2 * grow.value
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: L.cap(L.daysLong[root.day.getDay()]); color: parent.ink; strong: true; font.pixelSize: Theme.tL }
            DotText { anchors.horizontalCenter: parent.horizontalCenter; text: String(root.day.getDate()); cell: root.width / 21; onColor: parent.ink }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.n === 0 ? L.t("Сегодня") : parent.n > 0 ? L.t("Через ") + L.count(parent.n, L.t("день"), L.t("дня"), L.t("дней")) : L.count(-parent.n, L.t("день"), L.t("дня"), L.t("дней")) + L.t(" назад"); color: Theme.alpha(parent.ink, 0.8) }
        }
        MouseArea { anchors.fill: parent; enabled: root.open; onClicked: { root.open = false; Sfx.play("release"); } }
    }
}
