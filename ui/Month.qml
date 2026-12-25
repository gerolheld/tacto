import QtQuick
import qs.core

// Календарь на месяц. Листается колесом и стрелками, сегодня красный кружок.
Item {
    id: root
    property date today: new Date()
    property int shift: 0
    property real cell: 34
    property bool head: true
    property color ink: Theme.text
    property color ink2: Theme.text2
    property color ink3: Theme.text3
    property color mark: Theme.accent
    property color inkMark: Theme.inkAccent
    property bool opens: false       // день раскрывается по щелчку
    signal picked(date day, real x, real y)
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    property int _dir: 1
    implicitWidth: cell * 7
    implicitHeight: (head ? cell * 1.15 : 0) + cell * 0.75 + cell * 6
    function go(d) { _dir = d; shift += d; Sfx.play("tick"); slide.start(0); }
    function reset() { if (shift) { _dir = shift > 0 ? -1 : 1; shift = 0; slide.start(0); } }
    Spring { id: slide; to: 1; eps: 0.004 }
    Item {
        id: head_
        visible: root.head; width: parent.width; height: root.head ? root.cell * 1.15 : 0
        SwapTxt { x: root.cell * 0.28; width: root.width - root.cell * 2.6; height: parent.height; text: L.cap(L.months[root.first.getMonth()]) + (root.first.getFullYear() !== root.today.getFullYear() ? " " + root.first.getFullYear() : ""); strong: true; color: root.ink; pixelSize: Theme.tL }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Btn { icon: "left"; look: "ghost"; ink: root.ink; size: 30; onClicked: root.go(-1) }
            Btn { icon: "right"; look: "ghost"; ink: root.ink; size: 30; onClicked: root.go(1) }
        }
    }
    Row {
        id: names; y: head_.height
        Repeater { model: [L.t("пн"), L.t("вт"), L.t("ср"), L.t("чт"), L.t("пт"), L.t("сб"), L.t("вс")]; Txt { required property string modelData; width: root.cell; height: root.cell * 0.75; horizontalAlignment: Text.AlignHCenter; text: modelData; color: root.ink3; font.pixelSize: Theme.tXs } }
    }
    Item {
        y: names.y + names.height; width: parent.width; height: root.cell * 6; clip: slide.running
        Grid {
            columns: 7; x: (1 - slide.value) * root._dir * root.cell * 1.6; opacity: Math.min(1, slide.value * 1.2)
            Repeater {
                model: 42
                Item {
                    id: d
                    required property int index
                    readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), index - root.lead + 1)
                    readonly property bool now: day.toDateString() === root.today.toDateString()
                    readonly property bool mine: day.getMonth() === root.first.getMonth()
                    width: root.cell; height: root.cell
                    Rectangle { anchors.centerIn: parent; width: root.cell * 0.88; height: width; radius: Theme.pill(height); color: d.now ? root.mark : hov.hovered && d.mine ? Theme.alpha(root.ink, 0.12) : Theme.clear; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } } }
                    Txt { anchors.centerIn: parent; text: d.day.getDate(); font.pixelSize: Theme.tS; strong: d.now; color: d.now ? root.inkMark : d.mine ? (d.index % 7 > 4 ? root.ink2 : root.ink) : Theme.alpha(root.ink3, 0.55) }
                    HoverHandler { id: hov }
                    TapHandler { enabled: root.opens && d.mine; onTapped: { const p = d.mapToItem(root, d.width / 2, d.height / 2); root.picked(d.day, p.x, p.y); } }
                }
            }
        }
    }
    WheelHandler { onWheel: e => root.go(e.angleDelta.y > 0 ? -1 : 1) }
}
