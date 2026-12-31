import QtQuick
import qs.core
import qs.ui
import qs.services

// Живой фон темы: slice (Срез), eclipse (Затмение), balls (Шары), clay (Комки), pins (Иглы). Цвета берёт из темы или свои родные (paint: own).
// Тридцать кадров в секунду, пока ничего не происходит. Пока играет музыка или фон отвечает на мышь, идёт в ногу с экраном,
// 50-60 кадров: от таймера кадры ложатся неровно, и движение дрожит. Остановка плавная.
Item {
    id: root
    property string scene: "eclipse"
    property string paint: "style"
    readonly property var pal: Wall.colors(scene, paint)
    readonly property bool frozen: Wall.stills.includes(scene)      // стоит всегда: ни кадров, ни мыши, ни музыки
    property bool small: false        // образец в настройках: без запаса по краям
    property bool keep: false         // держать статичный кадр готовым. Только на самом столе: в обзоре и на блокировке сцену уже снимают целиком, а слой внутри невидимого слоя пуст
    property bool mirror: false       // зеркально: сцена слева
    readonly property int hand: mirror ? -1 : 1
    property Scene twin: null        // копия: повторяет кадр этой сцены, сама не считает
    readonly property Scene from: twin ?? root
    property bool run: false          // можно двигаться: стол виден, игры нет
    property var ws: null             // стол: смена толкает сцену
    readonly property string way: Settings.v.scene_move
    readonly property bool want: run && !frozen && Motion.on && way !== "still" && (way === "always" || Widgets.awake)
    readonly property bool react: run && !frozen && Motion.on && Settings.v.scene_react
    readonly property bool over: react && Widgets.cursor.x >= 0

    property real aside: Wall.aside && !small ? 1 : 0
    Behavior on aside { NumberAnimation { duration: Motion.ms(900); easing.type: Easing.InOutCubic } }
    readonly property vector2d shift: (scene === "balls" ? Qt.vector2d(0.17, 0.05) : scene === "slice" ? Qt.vector2d(0.33, 0.19) : scene === "clay" ? Qt.vector2d(0.22, 0.02) : scene === "pins" ? Qt.vector2d(0.10, 0.05) : frozen ? Qt.vector2d(0.12, 0.05) : Qt.vector2d(0.27, 0.17)).times(aside)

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
    readonly property bool lively: stirred || Math.abs(kick) + Math.abs(_kv) > 0.004 || _lean !== 0 || Math.abs(lean) > 0.002 || beat > 0.01 || snap > 0 || music || heat > 0.01 || Math.abs(sway) + Math.abs(_sv) > 0.01

    // Фон ещё догоняет мышь. Догнал: кадры за ней больше не нужны, дальше идёт спокойный таймер или вовсе ничего
    property bool stirred: false
    onOverChanged: stirred = true
    onShiftChanged: stirred = true
    Connections { target: Widgets; enabled: root.over; function onCursorChanged() { root.stirred = true; } }

    // Наклон игл, качание комков и сбой среза гаснут только в своей сцене. Не сбросить их, и другой фон считал бы шаги вечно
    onSceneChanged: { _lean = 0; lean = 0; _lv = 0; sway = 0; _sv = 0; snap = 0; rolling = false; rushing = false; stirred = true; _lay(); }

    property int _last: 0
    onWsChanged: { if (!ws) return; const d = Math.sign(ws.id - _last) * hand, first = _last === 0; _last = ws.id; if (first || !react || !d) return; if (scene === "pins") { _lean = d; return; } _kv += d * 7.5; for (const b of balls) { b.vx -= d * (2.1 / (0.55 + b.r * 2.4)); b.vz += (b.r - 0.3) * 0.5; } if (scene === "slice") { snap = 0.35; seed = 1 + Math.random() * 90; } }

    // Шары: у каждого своё место, он к нему тянется, катится от курсора и толкает соседей. Тяжёлый почти не двигается
    property var balls: [[1.75, 0.3, 0.62], [0.72, -0.55, 0.27], [1.02, -1.05, 0.14], [2.75, -0.65, 0.33], [-0.75, 1.1, 0.18]].map(b => ({ hx: b[0], hz: b[1], x: b[0], z: b[1], r: b[2], vx: 0, vz: 0 }))
    property var spot: [-0.50, 0.42, -0.757]
    property bool rolling: false     // шары ещё не встали
    property bool rushing: false     // их толкнули: медленный дрейф плавен и на спокойном таймере, ему кадры экрана не нужны
    function _b(i) { const b = balls[i]; return Qt.vector4d(b.x, b.r, b.z, b.r); }
    property vector4d p0
    property vector4d p1
    property vector4d p2
    property vector4d p3
    property vector4d p4
    // Пять мест общие: у «Шаров» это шары, у «Игл» след мыши
    function _lay() { if (scene === "pins") _trail(0); else { p0 = _b(0); p1 = _b(1); p2 = _b(2); p3 = _b(3); p4 = _b(4); } }
    Component.onCompleted: _lay()
    // След: каждое звено тянется за прошлым, поэтому за мышью остаётся тающая полоса
    property var tail: [0, 1, 2, 3, 4].map(() => ({ x: 0, y: 0 }))
    property real _rush: 0           // как быстро едет мышь, сглажено
    property vector2d _was: cur
    function _trail(dt) {
        if (dt > 0) { _rush += (Math.hypot(cur.x - _was.x, cur.y - _was.y) / dt - _rush) * Math.min(1, dt * 6); _was = cur; }
        const out = tail.map((q, i) => {
            const a = i ? tail[i - 1] : cur, k = near_ < 0.08 ? 1 : Math.min(1, dt * [9, 4.5, 4, 3.5, 3][i]); q.x += (a.x - q.x) * k; q.y += (a.y - q.y) * k; const s = near_ * [1, 0.85, 0.6, 0.3, 0][i] / (1 + 1.2 * _rush);      // на скорости ложбинка мельче, остановились: углубляется
            const p = _pin(q.x, q.y); return Qt.vector4d(p[0], p[1], s, 0);
        });
        still = near_ > 0.97 && _rush < 0.01 && Math.hypot(tail[4].x - cur.x, tail[4].y - cur.y) < 0.002; if (still) stirred = false;
        p0 = out[0]; p1 = out[1]; p2 = out[2]; p3 = out[3]; p4 = out[4];
    }
    property bool still: false       // мышь лежит на месте, след догнал: чаще рисовать незачем
    // Место на поле игл под курсором, та же камера, что в шейдере
    function _pin(u, v) {
        const o = [-1.15, 3.55, -3.0], n = Math.hypot(1.70, 3.35, 3.62), f = [1.70 / n, -3.35 / n, 3.62 / n], m = Math.hypot(f[0], f[2]), r = [f[2] / m, 0, -f[0] / m], up = [f[1] * r[2], f[2] * r[0] - f[0] * r[2], -f[1] * r[0]];
        const d = [0, 1, 2].map(i => u * r[i] - v * up[i] + 1.72 * f[i]), k = (0.4 - o[1]) / d[1]; return [o[0] + d[0] * k, o[2] + d[2] * k];
    }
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
        rolling = e > 0.012; rushing = e > 0.1; p0 = _b(0); p1 = _b(1); p2 = _b(2); p3 = _b(3); p4 = _b(4);
    }

    function step(dt) {
        pace += ((want ? 1 : 0) - pace) * Math.min(1, dt * 2.4); if (!want && pace < 0.01) pace = 0;
        t += dt * pace * (1 + heat * (scene === "pins" ? 0.5 : 1.6));
        _kv += (-46 * kick - 6.2 * _kv) * dt; kick += _kv * dt; if (Math.abs(kick) + Math.abs(_kv) < 0.004) { kick = 0; _kv = 0; }
        const near = over ? 1 : 0; near_ += (near - near_) * Math.min(1, dt * (near ? 5 : 2.2)); if (!near && near_ < 0.004) near_ = 0; else if (near && near_ > 0.996) near_ = 1;
        if (over) { const k = near_ < 0.08 ? 1 : Math.min(1, dt * (scene === "pins" ? 4.5 : 8)); const gx = (Widgets.cursor.x - width / 2) / height * hand - shift.x, gy = (Widgets.cursor.y - height / 2) / height - shift.y, there = Math.abs(gx - cur.x) + Math.abs(gy - cur.y) < 0.0004;
            cur = there ? Qt.vector2d(gx, gy) : Qt.vector2d(cur.x + (gx - cur.x) * k, cur.y + (gy - cur.y) * k); if (scene !== "pins" && there && near_ === 1) stirred = false; }
        else if (!near_) stirred = false;
        beat = beat < 0.01 ? 0 : beat * Math.exp(-dt * 3.4); pump += (beat * _force - pump) * Math.min(1, dt * 24); if (!beat && pump < 0.002) pump = 0;
        const w = Cava.wave; let loud = 0; if (music) for (let i = 0; i < w.length; i++) loud += w[i] / w.length;
        heat += (Math.min(1, loud * 1.8) - heat) * Math.min(1, dt * 1.2); if (!music && heat < 0.01) heat = 0;
        if (scene === "clay") _dance(dt, w);
        if (scene === "slice") {      // сбой сам по себе: коротко и нечасто
            if (snap > 0) { _tick += dt; if (_tick > 0.055) { _tick = 0; seed = 1 + Math.random() * 90; } snap = snap - dt * 2.6 < 0.02 ? 0 : snap - dt * 2.6; }
            else if (want) { _snapIn -= dt; if (_snapIn <= 0) { _snapIn = 18 * (0.7 + Math.random() * 0.8); snap = 0.55 + Math.random() * 0.35; _tick = 1; } }
        }
        if (scene === "balls") _roll(dt); else if (scene === "pins") { _trail(dt); _swell(dt, w); }
    }
    // Иглы под музыку: низ, середина и верх поднимают свои волны. Пружины без отскока, полсекунды на разгон, волна едет с одной скоростью
    property var swells: [0, 1, 2].map(() => ({ x: 0, v: 0 }))
    property real _run: 0
    // Смена стола: иглы не бьёт, а мягко кренит. Цель тает сама, наклон идёт за ней без рывка
    property real _lean: 0
    property real lean: 0
    property real _lv: 0
    // Стол только что открылся из-под окон: cava ещё подбирает громкость, поэтому музыка входит постепенно
    property real _wake: 0
    onRunChanged: if (run) _wake = 0
    function _swell(dt, w) {
        const to = [[0, 5, 1.5], [5, 15, 1.9], [15, 32, 2.6]].map((b, i) => { let s = 0; if (music) for (let k = b[0]; k < b[1]; k++) s += (w[k] ?? 0) / (b[1] - b[0]); s = Math.min(1, s * b[2] + (i ? 0 : beat * 0.32)); return swells[i].x + (s - swells[i].x) * _wake; });
        _wake = Math.min(1, _wake + dt * 0.4); _lean = Math.abs(_lean) < 0.004 ? 0 : _lean * Math.exp(-dt * 1.5);
        for (let n = 0; n < 2; n++) { _lv += (9 * (_lean - lean) - 6 * _lv) * dt / 2; lean += _lv * dt / 2; } if (!_lean && Math.abs(lean) + Math.abs(_lv) < 0.002) { lean = 0; _lv = 0; }
        swells.forEach((s, i) => { const o = 4.2; for (let n = 0; n < 2; n++) { s.v += (o * o * (to[i] - s.x) - 2 * o * s.v) * dt / 2; s.x += s.v * dt / 2; } if (!music && s.x < 0.002) { s.x = 0; s.v = 0; } });
        _run = (_run + dt * 1.6) % 6.28318; m0 = Qt.vector4d(Math.max(0, swells[0].x), Math.max(0, swells[1].x), Math.max(0, swells[2].x), _run);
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
    readonly property bool going: run && !frozen && visible && (want || pace > 0 || lively || rolling && scene === "balls")
    readonly property bool quick: lively || rushing && scene === "balls"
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
    readonly property bool hears: run && !frozen && Motion.on && Settings.v.scene_music && way !== "still"
    Watch { target: Cava; active: root.hears }
    Connections { target: Cava; enabled: root.hears; function onBeatsChanged() { root._hit(); } }
    WaveTex { id: tex; on: root.hears && root.scene === "eclipse" }

    // Фон едет вслед за столом, но медленнее его: у каждого стола своё место в пределах запаса по краям
    readonly property bool drift: Settings.v.desks_drift && run && Motion.on && (frozen || Settings.v.scene_react)
    readonly property real spare: Settings.v.desks_drift && !small ? 36 : 0
    readonly property real slid: slide.value
    readonly property int count: Math.max(2, Settings.v.bar_wsCount)
    Spring { id: slide; kind: Motion.gentle; eps: 0.05; to: root.drift && root.ws?.id > 0 ? -(Math.min(root.count, root.ws.id) - 1 - (root.count - 1) / 2) / (root.count - 1) * 2 * root.spare : root.drift ? value : 0; Component.onCompleted: jump(to) }

    // Всё, что шейдерам нужно знать о сцене
    component Look: ShaderEffect {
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
        property real kick: root.scene === "pins" ? root.from.lean : root.from.kick
        property vector2d cur: root.from.cur
        property real near_: root.from.near_
        property real beat: root.from.beat
        property real pump: root.from.pump
        property real heat: root.from.heat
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
        property real rich: pair ? 1 : 0
        property real aa: root.frozen ? 3 : root.scene === "eclipse" ? 1 : 2      // края короны и так мягкие
        property vector2d shift: root.shift
    }
    // Высоты игл считаются раз в кадр в крошечную картинку, а не заново в каждой точке экрана
    Loader {
        id: map
        active: root.scene === "pins"; width: 64; height: 64
        sourceComponent: Item {
            property alias tex: heights
            Look { id: tops; anchors.fill: parent; res: fx.res; fragmentShader: Qt.resolvedUrl("../../ui/shaders/scene_pinmap.frag.qsb") }
            ShaderEffectSource { id: heights; sourceItem: tops; visible: false; hideSource: true; smooth: false; textureSize: Qt.size(64, 64) }
        }
    }
    Look {
        id: fx
        layer.enabled: root.frozen && root.keep      // статичный кадр лежит готовым: на смене стола он едет, а заново не считается
        anchors.fill: parent; anchors.margins: -root.spare
        transform: [Scale { origin.x: fx.width / 2; xScale: root.hand }, Translate { x: HyprConf.deskVert ? 0 : root.from.slid; y: HyprConf.deskVert ? root.from.slid : 0 }]
        property var wave: tex
        property var pinmap: map.item?.tex ?? null
        // Места ломтей одни на весь кадр: их считает вершинный шейдер, а не каждая точка экрана. Лишний такой шейдер стоит 5 МБ памяти, поэтому только тут
        vertexShader: root.scene === "slice" ? Qt.resolvedUrl("../../ui/shaders/scene_slice.vert.qsb") : ""
        fragmentShader: Qt.resolvedUrl("../../ui/shaders/scene_" + root.scene + ".frag.qsb")
    }
}
