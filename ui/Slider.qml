import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Ползунок-капсула с делениями. Прилипает к шагу, щёлкает, на краях упирается и тянется.
Item {
    id: root
    property real from: 0
    property real to: 1
    property real step: 0.05
    property real value: 0
    property real wheelStep: step
    property bool vertical: false
    property string icon: ""
    property string label: ""       // подпись внутри, если нужна
    property real thick: 38
    property bool ticks: true
    property color fill: Theme.solid
    property color ink: Theme.inkSolid
    property color track: Theme.control
    readonly property bool active: area.pressed
    readonly property bool hovered: area.containsMouse
    readonly property real ratio: to > from ? Phys.clamp((shown - from) / (to - from), 0, 1) : 0
    property real shown: value      // то, что под пальцем, пока тянут
    signal moved(real v)            // во время движения, по шагам
    signal committed(real v)        // когда отпустили

    implicitWidth: vertical ? thick : 220
    implicitHeight: vertical ? 160 : thick
    activeFocusOnTab: enabled && visible
    opacity: enabled || Ui.posing(root) ? 1 : 0.4

    readonly property real _len: vertical ? height : width
    readonly property int _count: Math.round((to - from) / step)
    // Делений рисуем столько, чтобы они не слипались
    readonly property int _marks: { const room = Math.max(1, Math.floor((_len - thick) / 13)); let n = Math.max(1, _count), d = 1; while (n / d > room || n % d) d++; return Math.round(n / d); }
    property real _raw: 0           // положение пальца 0..1 и дальше
    property real _start: 0
    property bool _slid: false
    property int _edge: 0
    onValueChanged: if (!area.pressed) shown = value

    function _snap(v) { return Phys.clamp(from + Math.round((v - from) / step) * step, from, to); }
    function _round(v) { return Math.round(v * 1e6) / 1e6; }
    function put(v, quiet) {
        v = _round(_snap(v));
        const edge = v <= from ? -1 : v >= to ? 1 : 0;
        if (v === shown) return false;
        shown = v;
        if (!quiet) Sfx.play(edge ? "stop" : "tick", (v - from) / (to - from), root);
        press.kick(edge ? 5 : 1.2);
        moved(v);
        return true;
    }
    function nudge(n) {
        if (!put(shown + n * wheelStep)) { bump.velocity = 0; bump.kick(n * 160); Sfx.play("stop"); }
        else committed(shown);
    }
    // Для своего вида из стиля
    readonly property real at: fillPos.value
    readonly property real pressed: press.value
    readonly property real hot: hov.value
    readonly property real speed: fillPos.velocity
    Spring { id: fillPos; kind: root.active && root._slid ? Motion.snap : Motion.space; to: root.ratio }
    Spring { id: press; kind: Motion.press; to: root.active ? 1 : 0; eps: 0.004 }
    Spring { id: over; kind: Motion.press; to: 0; eps: 0.05 }   // резиновый упор, px
    Spring { id: bump; kind: Motion.press; to: 0; eps: 0.05 }
    Spring { id: hov; kind: Motion.snap; to: root.hovered || root.active ? 1 : 0; eps: 0.01 }

    Item {
        id: bodyItem
        anchors.fill: parent
        readonly property real pull: over.value + bump.value
        transform: Scale {
            readonly property real a: 1 + Math.abs(bodyItem.pull) / Math.max(40, root._len)
            readonly property real b: 1 - Math.abs(bodyItem.pull) / Math.max(40, root._len) * 0.9 - press.value * 0.045 * Math.min(1, Motion.pressDepth * 18) + hov.value * 0.015
            origin.x: root.vertical ? root.width / 2 : bodyItem.pull > 0 ? 0 : root.width
            origin.y: root.vertical ? (bodyItem.pull > 0 ? root.height : 0) : root.height / 2
            xScale: root.vertical ? b : a
            yScale: root.vertical ? a : b
        }
        Guise { id: face; anchors.fill: parent; part: "Slider"; host: root }
        Rectangle {
            id: groove
            visible: !face.ok
            anchors.fill: parent
            radius: Theme.pill(root.thick)
            color: root.hovered ? Theme.mix(root.track, Theme.text, 0.06) : root.track
            Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        }
        // деления
        Repeater {
            model: !face.ok && root.ticks && root._count > 1 && root._count <= 40 ? Math.max(0, root._marks - 1) : 0
            Rectangle {
                required property int index
                readonly property int n: root._marks
                readonly property real k: (index + 1) / n
                readonly property real p: root.thick / 2 + k * (root._len - root.thick)
                readonly property bool under: k <= fillPos.value + 0.001
                width: 4; height: 4; radius: Theme.pill(4)
                x: root.vertical ? (root.width - 4) / 2 : p - 2
                y: root.vertical ? root._len - p - 2 : (root.height - 4) / 2
                z: 2
                color: under ? Theme.alpha(root.ink, 0.28) : Theme.text3
                opacity: root.icon !== "" && p < root.thick || Math.abs(p - bar.size + root.thick * 0.36) < 7 ? 0 : 1
                scale: 1 + Math.max(0, 1 - Math.abs(k - fillPos.value) * n * 0.7) * 0.9 * hov.value
            }
        }
        Rectangle {
            id: bar
            visible: !face.ok
            readonly property real k: Phys.clamp(fillPos.value, -0.02, 1.02)
            readonly property real size: root.thick + k * (root._len - root.thick)
            radius: Theme.pill(root.thick)
            color: root.fill
            width: root.vertical ? parent.width : size
            height: root.vertical ? size : parent.height
            y: root.vertical ? parent.height - height : 0
            Trail { // след впереди конца, но не дальше края
                readonly property real run: Math.min(8, Math.abs(fillPos.velocity) * 5, Math.max(0, root._len - bar.size) / 1.8)
                upright: root.vertical; by: root.vertical ? run : -run
            }
            Rectangle { // риска на конце
                visible: root.icon === "" || bar.size > root.thick * 1.6
                readonly property real l: root.thick * (0.34 + 0.12 * press.value)
                width: root.vertical ? l : 3; height: root.vertical ? 3 : l; radius: Theme.pill(3)
                color: root.active ? Theme.accent : Theme.alpha(root.ink, 0.35)
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                x: root.vertical ? (parent.width - width) / 2 : parent.width - root.thick * 0.36
                y: root.vertical ? root.thick * 0.36 - 3 : (parent.height - height) / 2
            }
        }
        Icon {
            visible: root.icon !== "" && !face.ok
            name: root.icon; size: root.thick * 0.5; color: root.ink; accent: false; z: 3
            x: root.vertical ? (root.width - width) / 2 : (root.thick - width) / 2
            y: root.vertical ? root.height - root.thick / 2 - height / 2 : (root.height - height) / 2
        }
    }
    Rectangle {
        visible: root.activeFocus && Ui.keyboard
        anchors.fill: parent; anchors.margins: -3; radius: Theme.pill(root.thick) + 3
        color: Theme.clear; border.width: Theme.focusW; border.color: Theme.accent
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function ratioAt(e) { const p = root.vertical ? root._len - e.y : e.x; return (p - root.thick / 2) / Math.max(1, root._len - root.thick); }
        onPressed: e => {
            Ui.keyboard = false; Sfx.play("press", 0, root); root._slid = false; root._edge = 0;
            root._start = root.vertical ? e.y : e.x;
            const r = ratioAt(e);
            root.put(root.from + r * (root.to - root.from), true);
        }
        onPositionChanged: e => {
            if (!pressed) return;
            if (Math.abs((root.vertical ? e.y : e.x) - root._start) > 3) root._slid = true;
            const r = ratioAt(e), px = (root._len - root.thick);
            root.put(root.from + r * (root.to - root.from));
            const o = r > 1 ? (r - 1) * px : r < 0 ? r * px : 0;
            over.to = Motion.on ? Phys.rubber(o, 12) : 0;
        }
        onReleased: { over.to = 0; Sfx.play("release", 0, root); root.committed(root.shown); Qt.callLater(() => { if (!pressed) root.shown = root.value; }); }
        onCanceled: { over.to = 0; root.shown = root.value; }
        onWheel: w => Ui.rolling(this, w.x, w.y) ? w.accepted = false : root.nudge((w.angleDelta.y || -w.angleDelta.x) > 0 ? 1 : -1)
    }
    Keys.onPressed: e => {
        const up = e.key === Qt.Key_Right || e.key === Qt.Key_Up, dn = e.key === Qt.Key_Left || e.key === Qt.Key_Down;
        if (up || dn) { e.accepted = true; nudge(up ? 1 : -1); }
        else if (e.key === Qt.Key_Home) { e.accepted = true; put(from); committed(shown); }
        else if (e.key === Qt.Key_End) { e.accepted = true; put(to); committed(shown); }
    }
}
