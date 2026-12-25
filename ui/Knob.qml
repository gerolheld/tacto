import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Крутилка: тянуть по кругу или вверх-вниз, крутить колесом. Вокруг шкала из точек.
Item {
    id: root
    property real from: 0
    property real to: 100
    property real step: 2
    property real value: 0
    property real shown: value
    property int marks: 25
    property real sweep: 280
    property string icon: ""
    property color face: Theme.raised
    property color ink: Theme.text
    property color mark: Theme.accent
    property bool knurl: false       // насечка по краю, крутится вместе с ручкой
    signal moved(real v)
    signal committed(real v)
    implicitWidth: 120; implicitHeight: 120
    activeFocusOnTab: enabled && visible
    opacity: enabled || Ui.posing(root) ? 1 : 0.4
    readonly property real ratio: Phys.clamp((shown - from) / (to - from), 0, 1)
    onValueChanged: if (!area.pressed) shown = value
    function put(v, quiet) {
        v = Math.round(Phys.clamp(from + Math.round((v - from) / step) * step, from, to) * 1e6) / 1e6;
        if (v === shown) return false;
        shown = v;
        Sfx.play(v <= from || v >= to ? "stop" : "tick", ratio, root);
        moved(v); return true;
    }
    function nudge(n) { if (put(shown + n * step)) committed(shown); else { turn.kick(n * 260); Sfx.play("stop"); } }
    Spring { id: turn; kind: Motion.snap; to: root.ratio * root.sweep + twist.to; eps: 0.02 }
    QtObject { id: twist; property real to: 0 }
    Spring { id: press; kind: Motion.press; to: area.pressed ? 1 : 0; eps: 0.004 }
    Spring { id: hov; kind: Motion.snap; to: area.containsMouse || area.pressed ? 1 : 0; eps: 0.01 }
    readonly property real d: Math.min(width, height)
    Repeater {
        model: root.marks
        Item {
            required property int index
            readonly property real k: index / (root.marks - 1)
            readonly property bool lit: k <= turn.value / root.sweep + 0.002
            anchors.centerIn: parent
            rotation: -root.sweep / 2 + k * root.sweep
            Rectangle {
                readonly property bool last: parent.lit && (parent.index + 1) / (root.marks - 1) > turn.value / root.sweep + 0.002
                readonly property real s: root.d * 0.036
                width: s; height: s; radius: Theme.pill(s)
                x: -s / 2; y: -root.d / 2 + s * 0.4
                color: last ? root.mark : parent.lit ? root.ink : Theme.alpha(root.ink, 0.18)
                scale: last ? 1.5 : 1
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
            }
        }
    }
    Rectangle {
        id: cap
        readonly property real s: root.d * 0.76
        anchors.centerIn: parent
        width: s; height: s; radius: s / 2
        color: Theme.mix(root.face, root.ink, hov.value * 0.06)
        border.width: Theme.lineW; border.color: Theme.alpha(root.ink, 0.16)
        scale: 1 - press.value * Motion.pressDepth * 0.9 + hov.value * 0.015
        Item {
            anchors.fill: parent
            rotation: -root.sweep / 2 + turn.value
            Repeater { model: root.knurl ? 36 : 0; Item { required property int index; anchors.centerIn: parent; rotation: index * 10; Rectangle { x: -width / 2; y: -cap.s / 2 + 1.5; width: Math.max(1.2, cap.s * 0.018); height: cap.s * 0.055; radius: width / 2; color: Theme.alpha(root.ink, 0.30) } } }
            Rectangle { width: Math.max(3, root.d * 0.032); height: cap.s * 0.2; radius: width / 2; color: root.mark; anchors.horizontalCenter: parent.horizontalCenter; y: cap.s * (root.knurl ? 0.10 : 0.075) }
        }
        Rectangle { anchors.centerIn: parent; width: cap.s * 0.5; height: width; radius: width / 2; color: Theme.mix(root.face, root.ink, 0.07); border.width: Theme.lineW; border.color: Theme.alpha(root.ink, 0.12) }
        Icon { visible: root.icon !== ""; color: root.ink; anchors.centerIn: parent; name: root.icon; size: cap.s * 0.26; accent: false }
        Txt { visible: root.icon === ""; anchors.centerIn: parent; text: Math.round(root.shown); color: root.ink; kind: "mono"; strong: true; font.pixelSize: cap.s * 0.17 }
    }
    Rectangle { visible: root.activeFocus && Ui.keyboard; anchors.centerIn: parent; width: cap.s + 8; height: width; radius: width / 2; color: Theme.clear; border.width: Theme.focusW; border.color: Theme.accent }
    MouseArea {
        id: area
        anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
        property real lastA: 0
        property real acc: 0
        function ang(e) { return Math.atan2(e.x - width / 2, -(e.y - height / 2)) * 180 / Math.PI; }
        onPressed: e => { Ui.keyboard = false; Sfx.play("press", 0, root); lastA = ang(e); acc = root.ratio * root.sweep; }
        onPositionChanged: e => {
            if (!pressed) return;
            const dx = e.x - width / 2, dy = e.y - height / 2; if (dx * dx + dy * dy < 36) return;
            let d = ang(e) - lastA; if (d > 180) d -= 360; if (d < -180) d += 360;
            lastA = ang(e); acc += d;
            root.put(root.from + acc / root.sweep * (root.to - root.from));
            const o = acc < 0 ? acc : acc > root.sweep ? acc - root.sweep : 0;
            twist.to = Motion.on ? Phys.rubber(o, 12) : 0;
        }
        onReleased: { twist.to = 0; Sfx.play("release", 0, root); root.committed(root.shown); Qt.callLater(() => { if (!pressed) root.shown = root.value; }); }
        onCanceled: { twist.to = 0; root.shown = root.value; }
        onWheel: w => Ui.rolling(this, w.x, w.y) ? w.accepted = false : root.nudge(w.angleDelta.y > 0 ? 1 : -1)
    }
    Keys.onPressed: e => { const u = e.key === Qt.Key_Right || e.key === Qt.Key_Up, n = e.key === Qt.Key_Left || e.key === Qt.Key_Down; if (u || n) { e.accepted = true; nudge(u ? 1 : -1); } }
}
