import QtQuick
import qs.core
import qs.ui
import qs.services

// Живой фон темы: slice (Срез), eclipse (Затмение), balls (Шары), clay (Комки). Цвета берёт из темы.
// Тридцать кадров в секунду, пока ничего не происходит, шестьдесят, пока отвечает на мышь или смену стола. Остановка плавная.
Item {
    id: root
    property string scene: "eclipse"
    property bool mirror: false       // зеркально: сцена слева
    readonly property int hand: mirror ? -1 : 1
    property Scene twin: null        // копия: повторяет кадр этой сцены, сама не считает
    readonly property Scene from: twin ?? root
    property bool run: false          // можно двигаться: стол виден, игры нет
    property var ws: null             // стол: смена толкает сцену
    readonly property string way: Settings.v.scene_move
    readonly property bool want: run && Motion.on && way !== "still" && (way === "always" || Widgets.awake)
    readonly property bool react: run && Motion.on && Settings.v.scene_react
    readonly property bool over: react && Widgets.cursor.x >= 0

    property real aside: Wall.aside ? 1 : 0
    Behavior on aside { NumberAnimation { duration: Motion.ms(900); easing.type: Easing.InOutCubic } }
    readonly property vector2d shift: (scene === "balls" ? Qt.vector2d(0.17, 0.05) : scene === "slice" ? Qt.vector2d(0.33, 0.19) : scene === "clay" ? Qt.vector2d(0.22, 0.02) : Qt.vector2d(0.27, 0.17)).times(aside)

    property real t: 0
    property real pace: 0
    property real kick: 0
    property real _kv: 0
    property real near_: 0
    property vector2d cur: Qt.vector2d(0.3, 0)
    property real beat: 0
    property real snap: 0
    property real seed: 1
    property real _snapIn: 9
    readonly property bool lively: near_ > 0.004 || Math.abs(kick) + Math.abs(_kv) > 0.004 || beat > 0.01 || snap > 0

    property int _last: 0
    onWsChanged: { if (!ws) return; const d = Math.sign(ws.id - _last) * hand, first = _last === 0; _last = ws.id; if (first || !react || !d) return; _kv += d * 7.5; for (const b of balls) { b.vx -= d * (2.1 / (0.55 + b.r * 2.4)); b.vz += (b.r - 0.3) * 0.5; } if (scene === "slice") { snap = 0.35; seed = 1 + Math.random() * 90; } }

    // Шары: у каждого своё место, он к нему тянется, катится от курсора и толкает соседей. Тяжёлый почти не двигается
    property var balls: [[1.75, 0.3, 0.62], [0.72, -0.55, 0.27], [1.02, -1.05, 0.14], [2.75, -0.65, 0.33], [-0.75, 1.1, 0.18]].map(b => ({ hx: b[0], hz: b[1], x: b[0], z: b[1], r: b[2], vx: 0, vz: 0 }))
    property var spot: [-0.50, 0.42, -0.757]
    property bool rolling: false
    function _b(i) { const b = balls[i]; return Qt.vector4d(b.x, b.r, b.z, b.r); }
    property vector4d p0: _b(0)
    property vector4d p1: _b(1)
    property vector4d p2: _b(2)
    property vector4d p3: _b(3)
    property vector4d p4: _b(4)
    property vector4d mark: Qt.vector4d(spot[0], spot[1], spot[2], 0)
    // Точка бумаги под курсором, та же камера, что в шейдере
    function _floor(u, v) {
        const f = [0.0395, -0.2766, 0.9602], r = [0.99915, 0, -0.0411], up = [0.0114, 0.961, 0.2764];
        const d = [0, 1, 2].map(i => u * r[i] - v * up[i] + 2.5 * f[i]), k = -2.5 / d[1]; return [d[0] * k, -6.2 + d[2] * k];
    }
    function _roll(dt) {
        const l = balls, c = near_ > 0.05 ? _floor(cur.x, cur.y) : null; let e = 0;
        l.forEach((b, i) => {
            const a = t * (0.16 + i * 0.03) + i * 2.1, w = 0.10 * (0.4 - b.r * 0.5 > 0 ? 1 : 0.25), tx = b.hx + Math.sin(a) * w, tz = b.hz + Math.cos(a * 0.8) * w, m = 0.4 + b.r * 2.2;
            let ax = (tx - b.x) * 5, az = (tz - b.z) * 5;
            if (c) { const dx = b.x - c[0], dz = b.z - c[1], d = Math.hypot(dx, dz) || 0.01, q = b.r + 0.42 - d; if (q > 0) { ax += dx / d * q * 26 * near_; az += dz / d * q * 26 * near_; } }
            const k = Math.exp(-dt * 1.7); b.vx = (b.vx + ax / m * dt) * k; b.vz = (b.vz + az / m * dt) * k; b.x += b.vx * dt; b.z += b.vz * dt; e = Math.max(e, Math.abs(b.vx) + Math.abs(b.vz));
        });
        for (let i = 0; i < l.length; i++) for (let j = i + 1; j < l.length; j++) {
            const a = l[i], b = l[j], dx = b.x - a.x, dz = b.z - a.z, dy = b.r - a.r, d = Math.hypot(dx, dz) || 0.01, need = Math.sqrt(Math.max(0, (a.r + b.r) * (a.r + b.r) - dy * dy)); if (d >= need) continue;
            const ma = a.r * a.r * a.r, mb = b.r * b.r * b.r, ka = mb / (ma + mb), kb = ma / (ma + mb), nx = dx / d, nz = dz / d, q = need - d, v = (b.vx - a.vx) * nx + (b.vz - a.vz) * nz;
            a.x -= nx * q * ka; a.z -= nz * q * ka; b.x += nx * q * kb; b.z += nz * q * kb; if (v < 0) { const s = -v * 1.55; a.vx -= nx * s * ka; a.vz -= nz * s * ka; b.vx += nx * s * kb; b.vz += nz * s * kb; }
        }
        const o = l[1], v = Math.hypot(o.vx, o.vz);      // пятнышко показывает, что красный шар катится
        if (v > 0.0005) { const g = v * dt / o.r, kx = o.vz / v, kz = -o.vx / v, s = spot, cs = Math.cos(g), sn = Math.sin(g), dt_ = (kx * s[0] + kz * s[2]) * (1 - cs); spot = [s[0] * cs - kz * s[1] * sn + kx * dt_, s[1] * cs + (kz * s[0] - kx * s[2]) * sn, s[2] * cs + kx * s[1] * sn + kz * dt_]; }
        rolling = e > 0.012; p0 = _b(0); p1 = _b(1); p2 = _b(2); p3 = _b(3); p4 = _b(4);
    }

    function step(dt) {
        pace += ((want ? 1 : 0) - pace) * Math.min(1, dt * 2.4); if (!want && pace < 0.01) pace = 0;
        t += dt * pace;
        _kv += (-46 * kick - 6.2 * _kv) * dt; kick += _kv * dt; if (Math.abs(kick) + Math.abs(_kv) < 0.004) { kick = 0; _kv = 0; }
        const near = over ? 1 : 0; near_ += (near - near_) * Math.min(1, dt * (near ? 5 : 2.2)); if (!near && near_ < 0.004) near_ = 0;
        if (over) { const k = near_ < 0.08 ? 1 : Math.min(1, dt * 8); cur = Qt.vector2d(cur.x + ((Widgets.cursor.x - width / 2) / height * hand - shift.x - cur.x) * k, cur.y + ((Widgets.cursor.y - height / 2) / height - shift.y - cur.y) * k); }
        beat = beat < 0.01 ? 0 : beat * Math.exp(-dt * 3.4);
        if (scene === "slice") {      // сбой сам по себе: коротко и нечасто
            if (snap > 0) { _tick += dt; if (_tick > 0.055) { _tick = 0; seed = 1 + Math.random() * 90; } snap = snap - dt * 2.6 < 0.02 ? 0 : snap - dt * 2.6; }
            else if (want && Settings.v.look_glitchRate !== "off") { _snapIn -= dt; if (_snapIn <= 0) { _snapIn = (Settings.v.look_glitchRate === "often" ? 5 : Settings.v.look_glitchRate === "normal" ? 10 : 18) * (0.7 + Math.random() * 0.8); snap = 0.55 + Math.random() * 0.35; _tick = 1; } }
        }
        if (scene === "balls") _roll(dt);
    }
    property real _tick: 0
    property real _at: 0
    Timer {
        interval: root.lively || root.rolling ? 16 : 33; repeat: true
        running: root.run && root.visible && (root.want || root.pace > 0 || root.lively || root.over && root.near_ < 0.98 || root.rolling && root.scene === "balls")
        onRunningChanged: root._at = Date.now()
        onTriggered: { const now = Date.now(), dt = Math.min(0.05, (now - root._at) / 1000); root._at = now; if (dt > 0) root.step(dt); }
    }
    // Музыка: полосы нужны только короне, остальным хватает ударов
    readonly property bool hears: run && Motion.on && Settings.v.scene_music && way !== "still"
    Watch { target: Cava; active: root.hears }
    Connections { target: Cava; enabled: root.hears; function onBeatsChanged() { root.beat = 1; } }
    WaveTex { id: tex; on: root.hears && root.scene === "eclipse" }

    // Фон едет вслед за столом, но медленнее его: у каждого стола своё место в пределах запаса по краям
    readonly property bool drift: Settings.v.desks_drift && react
    readonly property real spare: Settings.v.desks_drift ? 36 : 0
    readonly property real slid: slide.value
    readonly property int count: Math.max(2, Settings.v.bar_wsCount)
    Spring { id: slide; kind: Motion.gentle; eps: 0.05; to: root.drift && root.ws?.id > 0 ? -(Math.min(root.count, root.ws.id) - 1 - (root.count - 1) / 2) / (root.count - 1) * 2 * root.spare : root.drift ? value : 0; Component.onCompleted: jump(to) }

    ShaderEffect {
        id: fx
        anchors.fill: parent; anchors.margins: -root.spare
        transform: [Scale { origin.x: fx.width / 2; xScale: root.hand }, Translate { x: HyprConf.deskVert ? 0 : root.from.slid; y: HyprConf.deskVert ? root.from.slid : 0 }]
        property var wave: tex
        property vector2d res: Qt.vector2d(width * (root.Window.window?.devicePixelRatio ?? 1), height * (root.Window.window?.devicePixelRatio ?? 1))
        property real t: root.from.t
        property real square: 1 - Theme.dots.round
        property color base: Theme.base
        property color ink: Theme.text
        property color accent: Theme.accent
        property color solid: Theme.solid
        property color paper: Theme.card
        property color splitA: Theme.splitA
        property color splitB: Theme.splitB
        property real kick: root.from.kick
        property vector2d cur: root.from.cur
        property real near_: root.from.near_
        property real beat: root.from.beat
        property real snap: root.from.snap
        property real seed: root.from.seed
        property real lamp: Theme.dark ? 0 : 1
        property vector4d b0: root.from.p0
        property vector4d b1: root.from.p1
        property vector4d b2: root.from.p2
        property vector4d b3: root.from.p3
        property vector4d b4: root.from.p4
        property vector4d spot: root.from.mark
        property real aa: root.scene === "eclipse" ? 1 : 2      // края короны и так мягкие
        property vector2d shift: root.shift
        fragmentShader: Qt.resolvedUrl("../../ui/shaders/scene_" + root.scene + ".frag.qsb")
    }
}
