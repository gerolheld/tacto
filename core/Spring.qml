import QtQuick
import "phys.js" as Phys

// Пружина с точным решением: не зависит от частоты кадров, при смене цели продолжает
// с текущего места и скорости. Когда дошла, кадры больше не запрашивает.
QtObject {
    id: root
    property real to: 0
    property real value: 0
    property real velocity: 0
    property var kind: Motion.space
    property real eps: 0.001
    property bool animate: true
    property bool paced: false       // движет музыка, а не рука: хватает шестидесяти кадров в секунду, см. Pace
    property real _sum: 0
    property int _n: 0
    property bool _ready: false
    property var _r: [0, 0]
    readonly property bool running: _clock.running
    signal settled()

    onToChanged: _go()
    function _go() {
        if (!_ready) return;
        if (!Motion.on || !animate) { jump(to); settled(); return; }
        if (value !== to || velocity !== 0) _clock.start();
    }
    function jump(x) { _clock.stop(); velocity = 0; value = x; }
    // Начать заново с заданного места
    function start(from) { _ready = true; velocity = 0; value = from; _go(); }
    function kick(vel) { if (!Motion.on || !_ready) return; velocity += vel; _clock.start(); }

    property FrameAnimation _clock: FrameAnimation {
        onRunningChanged: { root._sum = 0; root._n = 0; running ? Phys.busy.add(root) : Phys.busy.delete(root); }
        onTriggered: {
            let t = Math.min(frameTime, 0.032);
            if (t <= 0) return;
            if (root.paced) { root._sum += t; if (++root._n < Math.max(1, Math.round(0.0167 / Math.max(0.004, smoothFrameTime)))) return; t = Math.min(root._sum, 0.032); root._sum = 0; root._n = 0; }
            const r = Phys.step(root.value, root.velocity, root.to, root.kind.k, root.kind.z, t, root._r);
            if (Math.abs(r[0] - root.to) < root.eps && Math.abs(r[1]) < root.eps * 12) {
                stop(); root.velocity = 0; root.value = root.to; root.settled();
            } else { root.velocity = r[1]; root.value = r[0]; }
        }
    }
    Component.onDestruction: Phys.busy.delete(root)
    Component.onCompleted: if (!_ready) { value = to; _ready = true; }
}
