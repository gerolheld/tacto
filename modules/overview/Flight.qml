import QtQuick
import qs.core
import "../../core/phys.js" as Phys

// Полёт прямоугольника с постоянными пропорциями: место и масштаб на одной пружине. Цель можно менять на лету.
QtObject {
    id: root
    property var to: [0, 0, 1]
    property var at: [0, 0, 1]
    property var _v: [0, 0, 0]
    property var kind: Motion.space
    property bool ready: false
    readonly property bool running: clock.running
    signal landed()
    function jump(p) { clock.stop(); _v = [0, 0, 0]; at = p; ready = true; }
    onToChanged: go()
    function go() {
        if (!ready) return;
        if (!Motion.on) { jump(to); landed(); return; }
        if (at[0] !== to[0] || at[1] !== to[1] || at[2] !== to[2]) clock.start();
    }
    property var _o: [0, 0]
    property FrameAnimation clock: FrameAnimation {
        onRunningChanged: running ? Phys.busy.add(root) : Phys.busy.delete(root)
        onTriggered: {
            const t = Math.min(frameTime, 0.032); if (t <= 0) return;
            const x = root.at.slice(), v = root._v; let rest = true;
            for (let i = 0; i < 3; i++) {
                const e = i === 2 ? 0.0006 : 0.3; Phys.step(x[i], v[i], root.to[i], root.kind.k, root.kind.z, t, root._o); x[i] = root._o[0]; v[i] = root._o[1];
                if (Math.abs(x[i] - root.to[i]) > e || Math.abs(v[i]) > e * 14) rest = false;
            }
            if (rest) { stop(); root._v = [0, 0, 0]; root.at = root.to; root.landed(); } else root.at = x;
        }
    }
    Component.onDestruction: Phys.busy.delete(root)
    // для ipc tacto busy
    readonly property real value: at[0]
    readonly property real velocity: _v[0]
}
