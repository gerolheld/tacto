import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Ползунок из отдельных капсул для малого числа ступеней.
Item {
    id: root
    property int count: 4
    property int value: 0           // сколько горит, 0..count
    property bool zero: true        // можно ли погасить все
    property real thick: 38
    signal moved(int v)
    implicitWidth: 240
    implicitHeight: thick
    activeFocusOnTab: enabled && visible
    opacity: enabled || Ui.posing(root) ? 1 : 0.4
    function put(v) {
        v = Phys.clamp(v, zero ? 0 : 1, count);
        if (v === value) return;
        const edge = v === count || v === (zero ? 0 : 1);
        Sfx.play(edge ? "stop" : "tick", v / Math.max(1, count), root);
        moved(v);
    }
    Row {
        id: row
        anchors.fill: parent
        spacing: Theme.xs
        Repeater {
            model: root.count
            Item {
                id: seg
                required property int index
                readonly property bool lit: index < root.value
                readonly property bool near: area.containsMouse && Math.floor(area.mouseX / root.width * root.count) === index
                width: (row.width - row.spacing * (root.count - 1)) / root.count
                height: row.height
                Spring { id: s; kind: Motion.press; to: area.pressed && seg.near ? 0.86 : seg.near ? 1.05 : 1; eps: 0.002 }
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.pill(height)
                    color: Theme.control
                    scale: s.value
                    Coat { sunk: true }
                    Rectangle {
                        height: parent.height; radius: parent.radius
                        color: Theme.solid
                        Coat {}
                        width: Math.max(0, parent.width * k)
                        opacity: k > 0.01 ? 1 : 0
                        readonly property real k: Phys.clamp(f.value, 0, 1)
                        Spring { id: f; kind: Motion.snap; to: seg.lit ? 1 : 0 }
                    }
                    Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: Theme.pill(5); color: seg.lit ? (seg.index === root.value - 1 ? Theme.accent : Theme.alpha(Theme.inkSolid, 0.3)) : Theme.text3; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
                }
            }
        }
    }
    Rectangle { visible: root.activeFocus && Ui.keyboard; anchors.fill: parent; anchors.margins: -3; radius: Theme.pill(root.thick) + 3; color: Theme.clear; border.width: Theme.focusW; border.color: Theme.accent }
    MouseArea {
        id: area
        anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
        property int startV: 0
        function at(x) { return Phys.clamp(Math.floor(x / root.width * root.count) + 1, root.zero ? 0 : 1, root.count); }
        onPressed: e => { Ui.keyboard = false; Sfx.play("press", undefined, root); startV = root.value; const v = at(e.x); root.put(root.zero && v === 1 && root.value === 1 ? 0 : v); }
        onPositionChanged: e => { if (pressed) root.put(e.x < 6 && root.zero ? 0 : at(e.x)); }
        onReleased: Sfx.play("release", undefined, root)
        onWheel: w => Ui.rolling(this, w.x, w.y) ? w.accepted = false : root.put(root.value + (w.angleDelta.y > 0 ? 1 : -1))
    }
    Keys.onLeftPressed: put(value - 1)
    Keys.onRightPressed: put(value + 1)
}
