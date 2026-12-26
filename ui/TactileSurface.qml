import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Основа всего нажимаемого. Проминается к точке касания, тянется за курсором, пружинит,
// пускает точечную волну, щёлкает, работает с клавиатуры.
Item {
    id: root
    default property alias content: inner.data
    property alias body: body
    property alias mouse: area
    property real radius: Theme.radiusM
    property color color: Theme.card
    property color hoverColor: Theme.mix(color, Theme.text, 0.08)
    property color downColor: Theme.mix(color, Theme.text, 0.14)
    property color lineColor: Theme.clear
    property color rippleColor: Theme.text
    property bool interactive: true
    property bool ripple: true
    property real depth: 1        // сила проминания
    property real magnet: 1       // сила притяжения к курсору
    property bool focusable: interactive
    property bool holdable: false // долгое нажатие
    property int holdMs: 430
    property bool wheelable: false
    property bool dragging: false // выставляет тот, кто перетаскивает
    property string pressSound: "press"
    property string releaseSound: "release"
    property real tone: 1

    readonly property bool hovered: area.containsMouse
    readonly property bool down: area.pressed || _key
    readonly property bool holding: _held
    readonly property real pressAmount: _x[0]
    readonly property real hoverAmount: _x[1]
    signal clicked(var event)
    signal secondary(var event)
    signal pressedAt(real x, real y)
    signal released()
    signal held()
    signal scrolled(real steps)

    property bool _key: false
    property bool _held: false
    property real _px: 0          // точка касания, -1..1 от центра
    property real _py: 0
    // каналы: нажатие, наведение, наклон x, наклон y, сдвиг x, сдвиг y, толчок соседа x, толчок соседа y
    property var _x: [0, 0, 0, 0, 0, 0, 0, 0]
    property var _v: [0, 0, 0, 0, 0, 0, 0, 0]
    property var _to: [0, 0, 0, 0, 0, 0, 0, 0]
    property real _sx: 0
    property real _sy: 0
    property var _near: []         // кого потеснили
    property var _o: [0, 0]

    activeFocusOnTab: focusable && enabled && visible
    opacity: enabled || Ui.posing(root) ? 1 : 0.4
    Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }

    readonly property real span: Math.max(24, width, height)
    readonly property real _sink: Math.max(Motion.pressDepth * Math.min(1, 170 / span), Motion.pressDepth * Math.min(1.7, 56 / span)) * depth
    readonly property real _tilt: Motion.tilt * Math.min(1, 150 / span) * depth

    function _aim() {
        const dn = down && !dragging ? 1 : 0, hv = (hovered || down || dragging) && interactive ? 1 : 0;
        const px = Phys.clamp(_px, -1, 1), py = Phys.clamp(_py, -1, 1);
        let ox = hv && !dn ? px * Motion.magnet * magnet : 0, oy = hv && !dn ? py * Motion.magnet * magnet : 0;
        if (dn) {  // палец ушёл за край: элемент тянется следом
            if (Math.abs(_px) > 1) ox += Phys.rubber((_px - px) * width / 2, Motion.pull * 2);
            if (Math.abs(_py) > 1) oy += Phys.rubber((_py - py) * height / 2, Motion.pull * 2);
        }
        _to = [dn, hv, dn * px, dn * py, ox, oy, _sx, _sy];
        if (!Motion.on) { _x = _to; _v = [0, 0, 0, 0, 0, 0, 0, 0]; return; }
        clock.start();
    }
    function _point(mx, my) { _px = (mx - width / 2) / Math.max(1, width / 2); _py = (my - height / 2) / Math.max(1, height / 2); }
    // Толчок снаружи: для щелчков колеса и упоров
    function kick(v) { if (!Motion.on) return; _v[0] += v; clock.start(); }

    // Мягкий материал: нажатая вещь расползается и теснит соседей. Ищем их один раз, в миг нажатия, дальше каждый едет на своей пружине
    function shoved(x, y) { _sx = x; _sy = y; _aim(); }
    function _spread() {
        for (const s of _near) if (s) s.shoved(0, 0);
        _near = []; if (!down || Motion.shove <= 0 || dragging) return;
        const reach = 44, me = mapToItem(null, 0, 0, width, height), found = []; let top = root, seen = 0;
        const look = (it, skip) => {
            for (const c of it.children) {
                if (c === skip || !c.visible || c.opacity < 0.05 || ++seen > 900) continue;
                if (typeof c.shoved === "function") {
                    const r = c.mapToItem(null, 0, 0, c.width, c.height), gx = Math.max(r.x - me.x - me.width, me.x - r.x - r.width), gy = Math.max(r.y - me.y - me.height, me.y - r.y - r.height);
                    if (gx < -1 && gy < -1) { if (c.width * c.height > width * height) look(c, null); continue; }
                    const d = Math.hypot(Math.max(0, gx), Math.max(0, gy)); if (d >= reach) continue;
                    let x = r.x + r.width / 2 - me.x - me.width / 2, y = r.y + r.height / 2 - me.y - me.height / 2; if (gx < 0) x *= 0.25; if (gy < 0) y *= 0.25;
                    const l = Math.max(1, Math.hypot(x, y)), p = Motion.shove * (1 - d / reach) * Math.min(1, 34 / Math.max(14, Math.min(width, height)) + 0.4); found.push(c); c.shoved(x / l * p, y / l * p);
                } else look(c, null);
            }
        };
        for (let i = 0; i < 6 && top.parent && found.length < 4 && seen < 900; i++) { look(top.parent, top); top = top.parent; }
        _near = found;
    }
    Component.onDestruction: { for (const s of _near) if (s) s.shoved(0, 0); }
    onDownChanged: { _aim(); if (Motion.shove > 0 || _near.length) _spread(); }
    onDraggingChanged: { _aim(); if (_near.length) _spread(); }

    FrameAnimation {
        id: clock
        onTriggered: {
            const t = Math.min(frameTime, 0.032); if (t <= 0) return;
            const pr = Motion.press, sn = Motion.snap; let rest = true;
            const x = root._x.slice(), v = root._v, to = root._to;
            for (let i = 0; i < 8; i++) {
                const q = i === 0 || i === 2 || i === 3 ? pr : sn;
                Phys.step(x[i], v[i], to[i], q.k, q.z, t, root._o);
                x[i] = root._o[0]; v[i] = root._o[1];
                if (Math.abs(x[i] - to[i]) > 0.002 || Math.abs(v[i]) > 0.02) rest = false;
            }
            if (rest) { stop(); root._v = [0, 0, 0, 0, 0, 0, 0, 0]; root._x = to; } else root._x = x;
        }
    }

    Item {
        id: body
        anchors.fill: parent
        transform: [
            Rotation { origin.x: root.width / 2; origin.y: root.height / 2; axis { x: 0; y: 1; z: 0 } angle: root._x[2] * root._tilt },
            Rotation { origin.x: root.width / 2; origin.y: root.height / 2; axis { x: 1; y: 0; z: 0 } angle: -root._x[3] * root._tilt },
            Scale {
                readonly property real s: 1 - root._sink * root._x[0] + Motion.lift * Math.min(1, 160 / root.span) * root._x[1] * (1 - Math.min(1, Math.max(0, root._x[0]))) * root.depth
                readonly property real q: Motion.squash * Math.min(1, 130 / root.span) * root._x[0] * root.depth
                origin.x: root.width / 2 * (1 + root._px * 0.35); origin.y: root.height / 2 * (1 + root._py * 0.35); 
                // Соседа поджало с той стороны, откуда толкают
                readonly property real jx: Math.abs(root._x[6]) / Math.max(24, root.width); readonly property real jy: Math.abs(root._x[7]) / Math.max(24, root.height)
                xScale: s * (1 + q) * (1 - jx * 0.8 + jy * 0.4); yScale: s * (1 - q) * (1 - jy * 0.8 + jx * 0.4)
            },
            Translate { x: root._x[4] + root._x[6]; y: root._x[5] + root._x[7] }
        ]
        Rectangle {
            anchors.fill: parent
            radius: Math.min(root.radius, width / 2, height / 2)
            color: !root.interactive ? root.color : root.down ? root.downColor : root.hovered ? root.hoverColor : root.color
            border.width: root.lineColor.a > 0 ? Theme.lineW : 0
            border.color: root.lineColor
            Behavior on color { ColorAnimation { duration: Motion.ms(root.down ? Motion.fastMs / 2 : Motion.fastMs) } }
            Glass { press: root._x[0] }
        }
        Loader { id: wave; anchors.fill: parent; active: false; sourceComponent: Ripple { radius: Math.min(root.radius, width / 2, height / 2); tint: root.rippleColor; onDone: wave.active = false } }
        Item { id: inner; anchors.fill: parent }
    }
    // Фокус с клавиатуры
    Loader {
        active: root.activeFocus && Ui.keyboard
        anchors.fill: parent
        sourceComponent: Rectangle {
            id: ring
            property real gap: 9
            anchors.fill: parent; anchors.margins: -gap
            radius: Math.min(root.radius, root.width / 2, root.height / 2) + gap
            color: Theme.clear; border.width: Theme.focusW; border.color: Theme.accent
            opacity: 0
            Component.onCompleted: { gap = 3; opacity = 1; }
            Behavior on gap { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onEntered: { root._point(mouseX, mouseY); root._aim(); Sfx.play("hover"); }
        onExited: root._aim()
        onPositionChanged: e => { root._point(e.x, e.y); root._aim(); }
        onPressed: e => {
            Ui.keyboard = false;
            root._point(e.x, e.y); root._aim();
            if (e.button === Qt.RightButton) return;
            root.touch(e.x, e.y);
            if (root.holdable) hold.restart();
        }
        onReleased: e => {
            hold.stop();
            if (e.button === Qt.LeftButton) { Sfx.play(root.releaseSound, 0, root); root.released(); }
            root._aim();
        }
        onCanceled: { hold.stop(); root._held = false; root.released(); root._aim(); }
        onClicked: e => {
            if (root._held) { root._held = false; return; }
            if (e.button === Qt.RightButton) root.secondary(e); else root.clicked(e);
        }
        onWheel: w => {
            if (!root.wheelable) { w.accepted = false; return; }
            root.scrolled((w.angleDelta.y || -w.angleDelta.x) / 120);
        }
    }
    function touch(x, y) {
        Sfx.play(pressSound, 0, root);
        pressedAt(x, y); Glitch.tap(root.body);
        if (ripple && Motion.ripple) { wave.active = true; (wave.item as Ripple).start(x, y); }
    }
    Timer { id: hold; interval: root.holdMs; onTriggered: { root._held = true; Sfx.play("lift"); root.held(); root._aim(); } }

    Keys.onPressed: e => {
        if (!interactive || e.isAutoRepeat || (e.key !== Qt.Key_Space && e.key !== Qt.Key_Return && e.key !== Qt.Key_Enter)) return;
        e.accepted = true; _px = 0; _py = 0; _key = true; touch(width / 2, height / 2);
    }
    Keys.onReleased: e => {
        if (!_key || e.isAutoRepeat || (e.key !== Qt.Key_Space && e.key !== Qt.Key_Return && e.key !== Qt.Key_Enter)) return;
        e.accepted = true; _key = false; Sfx.play(releaseSound, 0, root); clicked(e);
    }
    onActiveFocusChanged: if (!activeFocus) _key = false
}
