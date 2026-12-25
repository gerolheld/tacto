pragma Singleton
import QtQuick
import Quickshell

// Сбои стиля «Глитч». Сбой это рисованный эффект: на 80–200 мс поверхность уходит в слой, и шейдер сдвигает в нём полоски.
// Нажатия и анимации при этом идут как обычно. Между сбоями слоя нет и кадры не запрашиваются.
Singleton {
    id: root
    readonly property var st: Style.data.glitch
    readonly property bool on: st.on && Settings.v.look_glitch
    readonly property real power: st.power * Settings.v.look_glitchPower
    // В игре, в экономном профиле, при уменьшенном движении и на экране блокировки сбоев нет
    readonly property bool live: on && Motion.on && !Motion.brief && !Perf.paused && Perf.active !== "eco" && !Ctl.locked
    // Мелкие движения: разрезы переезжают, за бегунками след, заголовок пробегает волной. Можно выключить отдельно
    readonly property bool lively: live && Settings.v.look_glitchLife
    property real phase: 0           // целое в покое. Плавно растёт на единицу, и часть разрезов меняет место
    function drift() { if (!lively || slide.running) return; if (phase > 900) phase = 0; slide.from = phase; slide.to = phase + 1; slide.start(); }
    NumberAnimation { id: slide; target: root; property: "phase"; duration: Motion.ms(900); easing.type: Easing.InOutCubic }
    onLivelyChanged: if (!lively && slide.running) slide.complete()
    property real seed: 0            // меняется несколько раз за сбой, от него зависит рисунок
    property bool big: false         // идёт заметный сбой: крупные заголовки показывают битые знаки
    property var _hits: []           // { item, until, force, calm }
    property var _hosts: []          // { item, tag }
    property var _fields: []         // поля ввода: их сбой обходит
    property real _tapAt: 0

    function join(item, tag) { _hosts.push({ item: item, tag: tag }); }
    function leave(item) { _hosts = _hosts.filter(h => h.item !== item); }
    function guard(field) { _fields.push(field); }
    function unguard(field) { _fields = _fields.filter(f => f !== field); }
    function _inside(it, host) { for (let p = it; p; p = p.parent) if (p === host) return true; return false; }
    // Прямоугольники полей ввода внутри поверхности, не больше четырёх. Поверхность может ещё ехать, поэтому считаются заново
    // на каждом шаге сбоя и с запасом на путь до следующего
    function _calm(host) {
        const l = [];
        for (const f of _fields) if (l.length < 4 && f && f.visible && _inside(f, host)) { const r = f.mapToItem(host, 0, 0, f.width, f.height); l.push(Qt.vector4d(r.x - 16, r.y - 16, r.x + r.width + 16, r.y + r.height + 16)); }
        while (l.length < 4) l.push(Qt.vector4d(-9, -9, -9, -9));
        return l;
    }
    // Сбой на поверхности: сила от 0 до 1 и длительность
    function hit(item, k, ms) {
        if (!live || !item || !item.visible || item.width < 8 || item.height < 3 || item.layer.enabled) return;
        _hits.push({ item: item, until: Date.now() + Math.max(80, Math.min(200, ms)), force: k * power, calm: _calm(item) });
        if (k >= 0.8) big = true;
        seed = Math.random() * 100; item.layer.effect = tear; item.layer.enabled = true;
        if (!beat.running) beat.start();
    }
    // Нажатие. Частые нажатия не превращаются в мигание
    function tap(item) { const now = Date.now(); if (!live || now - _tapAt < 420) return; _tapAt = now; hit(item, 0.55, 90); }
    function hitTag(tag, k, ms) { _hosts.filter(h => h.tag === tag).forEach(h => hit(h.item, k, ms)); }
    function hitAny(k, ms) { const l = _hosts.filter(h => h.item && h.item.visible && h.item.opacity > 0.5 && h.item.width > 8); if (l.length) hit(l[Math.floor(Math.random() * l.length)].item, k, ms); }
    function find(item) { return _hits.find(h => h.item === item) ?? null; }
    function _off(h) { try { h.item.layer.enabled = false; h.item.layer.effect = null; } catch (e) {} }      // поверхность могла исчезнуть раньше
    function stop() { const l = _hits; _hits = []; big = false; beat.stop(); l.forEach(_off); }
    onLiveChanged: if (!live) stop()
    Timer {
        id: beat
        interval: 40; repeat: true
        onTriggered: {
            const now = Date.now(), gone = root._hits.filter(h => h.until <= now);
            root._hits = root._hits.filter(h => h.until > now && h.item).map(h => Object.assign({}, h, { calm: root._calm(h.item) })); gone.forEach(root._off);
            if (!root._hits.length) { stop(); root.big = false; } else root.seed = Math.random() * 100;
        }
    }
    // Часть букв на миг ломается. Длина строки прежняя
    function broken(s, n) {
        const bad = "#%/\\<>=+*:;|¦§¤"; let out = "";
        for (let i = 0; i < s.length; i++) { const r = Math.abs(Math.sin((i + 1) * 12.9898 + n * 7.13) * 43758.5453) % 1; out += s[i] !== " " && r < 0.24 * Math.min(1.4, power) ? bad[Math.floor(r * 997) % bad.length] : s[i]; }
        return out;
    }
    // Волна по заголовку: ломаются только три буквы у её края, остальное читается. k от 0 до 1
    function wave(s, k) {
        const bad = "#%/\\<>=+*:;|", at = Math.floor(k * (s.length + 3)) - 3; let out = "";
        for (let i = 0; i < s.length; i++) out += i >= at && i < at + 3 && s[i] !== " " ? bad[(i * 7 + at * 5 + 40) % bad.length] : s[i];
        return out;
    }
    Component {
        id: tear
        ShaderEffect {
            property var source
            property var rec: root.find(source?.sourceItem)
            property real seed: root.seed
            property real force: rec?.force ?? 0
            property real way: Theme.dark ? 1 : -1
            property vector2d px: Qt.vector2d(width, height)
            property vector4d calm0: rec?.calm[0] ?? Qt.vector4d(-9, -9, -9, -9)
            property vector4d calm1: rec?.calm[1] ?? Qt.vector4d(-9, -9, -9, -9)
            property vector4d calm2: rec?.calm[2] ?? Qt.vector4d(-9, -9, -9, -9)
            property vector4d calm3: rec?.calm[3] ?? Qt.vector4d(-9, -9, -9, -9)
            property color splitA: Theme.splitA
            property color splitB: Theme.splitB
            fragmentShader: Qt.resolvedUrl("../ui/shaders/tear.frag.qsb")
        }
    }
}
