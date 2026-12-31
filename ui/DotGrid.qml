import QtQuick
import qs.core

// Точечный экран. frame: массив cols*rows, 0 погашена, 0..1 яркость, 2..3 то же красным.
// Новый кадр можно дать на середине перехода: точки продолжат с того, что на экране.
Item {
    id: root
    property int cols: 25
    property int rows: 25
    property bool circle: false
    property var frame: []
    property real cell: 5
    property int duration: Motion.slowMs
    property real stagger: 0.55
    property real sweep: 0
    property color onColor: Theme.text
    property color offColor: Theme.dotOff
    property color accentColor: Theme.accent
    property bool showOff: true
    property bool drawn: true        // рисовать точки
    property bool paced: false       // кадры гонит музыка: переход идёт в её ритме, см. Pace
    property bool touch: false       // точки расступаются от курсора
    readonly property alias pointer: hov
    implicitWidth: cols * cell
    implicitHeight: rows * cell

    property var _prev: []
    property var _next: []
    property var _order: []
    property real progress: 1

    function _orders() {
        const n = cols * rows, o = new Array(n);
        let seed = 7;
        for (let i = 0; i < n; i++) {
            seed = (seed * 1103515245 + 12345) % 2147483648;
            o[i] = Math.round((seed / 2147483648 * (1 - sweep) + (i % cols) / Math.max(1, cols - 1) * sweep) * 255) / 255;
        }
        _order = o;
    }
    function _now(i) {
        const a = _prev[i], b = _next[i];
        let p = Math.max(0, Math.min(1, progress * (1 + stagger) - stagger * _order[i])); p = p * p * (3 - 2 * p);
        const ra = a >= 2 ? 1 : 0, rb = b >= 2 ? 1 : 0, v = (a - 2 * ra) * (1 - p) + (b - 2 * rb) * p;
        return v + (ra * (1 - p) + rb * p > 0.5 ? 2 : 0);
    }
    function push(f) {
        const n = cols * rows;
        if (!f || f.length !== n) return;
        if (!drawn) { _prev = f; _next = f; progress = 1; return; }
        if (_order.length !== n) { _orders(); _prev = f; _next = f; progress = 1; a.requestPaint(); b.requestPaint(); return; }
        // Тот же кадр: анимировать нечего
        if (_next.length === n) { let i = 0; while (i < n && f[i] === _next[i]) i++; if (i === n) return; }
        const ms = Motion.ms(duration);
        if (_next.length !== n || ms <= 0) { _prev = f; _next = f; progress = 1; beat.stop(); b.requestPaint(); return; }
        const p = new Array(n);
        for (let i = 0; i < n; i++) p[i] = progress < 1 ? _now(i) : _next[i];
        _prev = p; _next = f; progress = 0;
        a.requestPaint(); b.requestPaint();
        if (paced) { run.stop(); _way = 0; beat.start(); } else { beat.stop(); run.restart(); }
    }
    onFrameChanged: push(frame)
    onColsChanged: _order = []
    onRowsChanged: _order = []
    NumberAnimation { id: run; target: root; property: "progress"; from: 0; to: 1; duration: Motion.ms(root.duration) }

    property real _way: 1
    Pace { id: beat; onStep: dt => { root._way = Math.min(1, root._way + dt * 1000 / Math.max(1, Motion.ms(root.duration))); root.progress = root._way; if (root._way >= 1) stop(); } }

    // При дробном масштабе экрана клетка в одну точку попадает между пикселями, и часть точек гаснет. Тогда клетки крупнее, шейдер берёт их середину
    readonly property int _lump: Screen.devicePixelRatio === 1 ? 1 : 3
    component Cells: Canvas {
        property var values: []
        property var _was: []         // что уже нарисовано: перекрашиваем только разницу
        property var _by: null
        width: root.cols * root._lump; height: root.rows * root._lump
        canvasSize: Qt.size(width, height)
        renderStrategy: Canvas.Immediate
        renderTarget: Canvas.Image
        smooth: false
        opacity: 0
        onValuesChanged: requestPaint()
        onAvailableChanged: { _was = []; requestPaint(); }
        onCanvasSizeChanged: { _was = []; requestPaint(); }
        onPaint: {
            const n = root.cols * root.rows;
            if (values.length !== n || root._order.length !== n) return;
            // putImageData в Qt 6.12 пишет пустоту, поэтому клетки красятся прямоугольниками
            const c = getContext("2d"), w = root.cols, z = root._lump, was = _was.length === n && _by === root._order ? _was : null;
            for (let i = 0; i < n; i++) {
                const v = values[i], r = v >= 2; if (was && was[i] === v) continue;
                c.fillStyle = Qt.rgba(Math.max(0, Math.min(1, r ? v - 2 : v)), r ? 1 : 0, root._order[i], 1);
                c.fillRect(i % w * z, Math.floor(i / w) * z, z, z);
            }
            _was = values; _by = root._order;
        }
    }
    property point _at: Qt.point(-99, -99)
    HoverHandler { id: hov; enabled: root.touch; onPointChanged: if (hovered) root._at = point.position }
    Spring { id: soft; kind: Motion.snap; to: root.touch && hov.hovered ? 1 : 0; eps: 0.004 }
    Cells { id: a; values: root._prev }
    Cells { id: b; values: root._next }
    ShaderEffect {
        anchors.fill: parent; visible: root.drawn
        property var prevTex: a
        property var nextTex: b
        property real progress: root.progress
        property real dotSize: Theme.dots.size
        property real offSize: root.showOff ? Theme.dots.off : 0
        property real roundness: Theme.dots.round
        property real stagger: root.stagger
        property real circle: root.circle ? 1 : 0
        property vector2d grid: Qt.vector2d(root.cols, root.rows)
        property vector2d px: Qt.vector2d(width, height)
        property vector2d cursor: Qt.vector2d(root._at.x / Math.max(1, width) * root.cols, root._at.y / Math.max(1, height) * root.rows)
        property real push: soft.value * 0.85
        property real reach: Math.max(2.2, 34 / root.cell)
        property color onColor: root.onColor
        property color offColor: root.showOff ? root.offColor : Theme.alpha(root.offColor, 0)
        property color accentColor: root.accentColor
        fragmentShader: Qt.resolvedUrl("shaders/dots.frag.qsb")
    }
}
