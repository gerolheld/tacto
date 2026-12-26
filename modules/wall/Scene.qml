import QtQuick
import qs.core
import qs.ui
import qs.services

// Живой фон темы: slice (Срез), eclipse (Затмение), balls (Шары), clay (Комки). Цвета берёт из темы или свои родные (paint: own).
// Тридцать кадров в секунду, пока ничего не происходит. Пока играет музыка или фон отвечает на мышь, идёт в ногу с экраном,
// 50-60 кадров: от таймера кадры ложатся неровно, и движение дрожит. Остановка плавная.
Item {
    id: root
    property string scene: "eclipse"
    property string paint: "style"
    readonly property var pal: Wall.colors(scene, paint)
    property bool small: false        // образец в настройках: без запаса по краям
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

    property real aside: Wall.aside && !small ? 1 : 0
    Behavior on aside { NumberAnimation { duration: Motion.ms(900); easing.type: Easing.InOutCubic } }
    readonly property vector2d shift: (scene === "balls" ? Qt.vector2d(0.17, 0.05) : scene === "slice" ? Qt.vector2d(0.33, 0.19) : scene === "clay" ? Qt.vector2d(0.22, 0.02) : Qt.vector2d(0.27, 0.17)).times(aside)

    property real t: 0
    property real pace: 0
    property real kick: 0
    property real _kv: 0
    property real near_: 0
    property vector2d cur: Qt.vector2d(0.3, 0)
    property real beat: 0             // удар: сразу 1, потом гаснет. По нему бегут кольца
    property real pump: 0             // тот же удар, но с разгоном: им толкают размер и место, иначе видно скачок
    property real sway: 0             // качание из стороны в сторону, доля влево, доля вправо
    property real _sv: 0
    property real heat: 0             // насколько музыка громкая, медленно: от неё сцена течёт быстрее
    property var lumps: [0, 0, 0, 0, 0, 0, 0].map((v, i) => ({ x: 0, v: 0, on: false, band: [1, 4, 2, 8, 12, 17, 23][i] }))      // комки: у каждого своя пружина и свой голос
    property vector4d m0: Qt.vector4d(0, 0, 0, 0)
    property vector4d m1: Qt.vector4d(0, 0, 0, 0)
    readonly property bool music: hears && Cava.want
    property real snap: 0
    property real seed: 1
    property real _snapIn: 9
    readonly property bool lively: near_ > 0.004 || Math.abs(kick) + Math.abs(_kv) > 0.004 || beat > 0.01 || snap > 0 || music || heat > 0.01 || Math.abs(sway) + Math.abs(_sv) > 0.01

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
        t += dt * pace * (1 + heat * 1.6);
        _kv += (-46 * kick - 6.2 * _kv) * dt; kick += _kv * dt; if (Math.abs(kick) + Math.abs(_kv) < 0.004) { kick = 0; _kv = 0; }
        const near = over ? 1 : 0; near_ += (near - near_) * Math.min(1, dt * (near ? 5 : 2.2)); if (!near && near_ < 0.004) near_ = 0;
        if (over) { const k = near_ < 0.08 ? 1 : Math.min(1, dt * 8); cur = Qt.vector2d(cur.x + ((Widgets.cursor.x - width / 2) / height * hand - shift.x - cur.x) * k, cur.y + ((Widgets.cursor.y - height / 2) / height - shift.y - cur.y) * k); }
        beat = beat < 0.01 ? 0 : beat * Math.exp(-dt * 3.4); pump += (beat * _force - pump) * Math.min(1, dt * 24); if (!beat && pump < 0.002) pump = 0;
        const w = Cava.wave; let loud = 0; if (music) for (let i = 0; i < w.length; i++) loud += w[i] / w.length;
        heat += (Math.min(1, loud * 1.8) - heat) * Math.min(1, dt * 1.2); if (!music && heat < 0.01) heat = 0;
        if (scene === "clay") _dance(dt, w);
        if (scene === "slice") {      // сбой сам по себе: коротко и нечасто
            if (snap > 0) { _tick += dt; if (_tick > 0.055) { _tick = 0; seed = 1 + Math.random() * 90; } snap = snap - dt * 2.6 < 0.02 ? 0 : snap - dt * 2.6; }
            else if (want && Settings.v.look_glitchRate !== "off") { _snapIn -= dt; if (_snapIn <= 0) { _snapIn = (Settings.v.look_glitchRate === "often" ? 5 : Settings.v.look_glitchRate === "normal" ? 10 : 18) * (0.7 + Math.random() * 0.8); snap = 0.55 + Math.random() * 0.35; _tick = 1; } }
        }
        if (scene === "balls") _roll(dt);
    }
    // Комки под музыку: каждый дышит своей полосой, на удар толкаются через одного, и вся связка качается в такт. Всё через пружины: скачков нет
    function _dance(dt, w) {
        for (let n = 0; n < 2; n++) { const h = dt / 2;
            for (const l of lumps) { const to = music ? Math.min(1, ((w[l.band] ?? 0) + (w[l.band + 1] ?? 0)) * 0.5) * 0.5 + pump * (l.on ? 1.25 : 0.4) : 0; l.v += (150 * (to - l.x) - 17 * l.v) * h; l.x += l.v * h; }
            _sv += (30 * ((music ? _side : 0) - sway) - 8.5 * _sv) * h; sway += _sv * h; }
        if (!music && Math.abs(sway) + Math.abs(_sv) < 0.01) { sway = 0; _sv = 0; }
        const x = lumps.map(l => l.x); m0 = Qt.vector4d(x[0], x[1], x[2], x[3]); m1 = Qt.vector4d(x[4], x[5], x[6], sway);
    }
    property real _side: 0
    property real _force: 1
    function _hit() {
        beat = 1; _force = 0.55 + 0.45 * Cava.force; _side = _side > 0 ? -1 : 1;
        lumps.forEach((l, i) => l.on = i % 2 === (_side > 0 ? 0 : 1));
    }
    property real _tick: 0
    property real _at: 0
    // Что двигает: спокойную сцену редкий таймер, живую кадры самого экрана, каждый или через один
    readonly property bool going: run && visible && (want || pace > 0 || lively || over && near_ < 0.98 || rolling && scene === "balls")
    readonly property bool quick: lively || rolling
    property real _sum: 0
    property int _n: 0
    FrameAnimation {
        running: root.going && root.quick
        onRunningChanged: { root._sum = 0; root._n = 0; }
        onTriggered: { root._sum += frameTime; if (++root._n < Math.max(1, Math.round(0.0167 / Math.max(0.004, smoothFrameTime)))) return; const dt = Math.min(0.05, root._sum); root._sum = 0; root._n = 0; if (dt > 0) root.step(dt); }
    }
    Timer {
        interval: 33; repeat: true; running: root.going && !root.quick
        onRunningChanged: root._at = Date.now()
        onTriggered: { const now = Date.now(), dt = Math.min(0.05, (now - root._at) / 1000); root._at = now; if (dt > 0) root.step(dt); }
    }
    // Музыка: полосы нужны только короне, остальным хватает ударов
    readonly property bool hears: run && Motion.on && Settings.v.scene_music && way !== "still"
    Watch { target: Cava; active: root.hears }
    Connections { target: Cava; enabled: root.hears; function onBeatsChanged() { root._hit(); } }
    WaveTex { id: tex; on: root.hears && root.scene === "eclipse" }

    // Фон едет вслед за столом, но медленнее его: у каждого стола своё место в пределах запаса по краям
    readonly property bool drift: Settings.v.desks_drift && react
    readonly property real spare: Settings.v.desks_drift && !small ? 36 : 0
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
        property real square: root.pal?.square ?? 1 - Theme.dots.round
        property color base: root.pal?.base ?? Theme.base
        property color ink: root.pal?.text ?? Theme.text
        property color accent: root.pal?.accent ?? Theme.accent
        property color solid: root.pal?.solid ?? Theme.solid
        property color paper: root.pal?.card ?? Theme.card
        // Вторая пара цветов есть не у каждого стиля: тогда акцент и приглушённые чернила
        readonly property bool pair: Qt.color((root.pal ?? Theme.pal).splitA || "transparent").a > 0.5
        property color splitA: pair ? root.pal?.splitA ?? Theme.splitA : accent
        property color splitB: pair ? root.pal?.splitB ?? Theme.splitB : Theme.mix(ink, base, lamp ? 0.5 : 0.2)
        property real kick: root.from.kick
        property vector2d cur: root.from.cur
        property real near_: root.from.near_
        property real beat: root.from.beat
        property real pump: root.from.pump
        property vector4d m0: root.from.m0
        property vector4d m1: root.from.m1
        property real snap: root.from.snap
        property real seed: root.from.seed
        property real lamp: root.pal?.dark ?? Theme.dark ? 0 : 1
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
