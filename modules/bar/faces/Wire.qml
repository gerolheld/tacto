import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// «Струна»: одна натянутая линия, модули на ней узлы. Курсор её оттягивает, щелчок и смена стола щиплют, под музыку она звучит.
Item {
    id: root
    property var bar
    readonly property real t: bar.t
    readonly property real level: t * 0.52
    readonly property bool loud: Players.playing && !Perf.paused && Motion.on && bar.out_ > 0.05
    anchors.fill: parent
    Watch { target: Cava; active: root.loud }
    WaveTex { id: tex; on: root.loud; round: true }
    Slip { id: slip; bar: root.bar; grow: root.t * 0.42; deep: root.level + root.sag(at) }
    // Щипок: пружина сама качается около нуля
    Spring { id: pl; kind: Motion.spring(900, 0.18); to: 0; eps: 0.05 }
    property real pluckAt: 0
    function pluck(a, n) { pluckAt = a; pl.kick(n); }
    Connections { target: Spaces; function onCurrentChanged() { root.pluck(slip.at, 260); } }
    Connections { target: root.bar; function onPress_Changed() { if (root.bar.press_ > 0.98) root.pluck(root.bar.my, 180); } }
    Spring { id: pu; kind: Motion.space; to: root.bar.open ? 7 : 0; eps: 0.02 }
    Spring { id: pa; kind: Motion.snap; to: root.bar.my; eps: 0.1 }
    onLevelChanged: pa.jump(root.bar.my)
    function sag(a) { const g = (a - pa.value) / 64; return pu.value * Math.exp(-g * g); }
    Stream {
        bar: root.bar; wave: tex; wire: 1; neck: 9; lw: 1.5; level: root.level - (1 - Math.min(1, root.bar.out_)) * (root.level + 8); reach: Math.max(root.t + 26, plug.grown > 0.01 ? plug.drop.y + plug.drop.w + 14 : 0, root.bar.heldPart ? 480 : 0)
        gain: root.loud || tex.heard ? 11 : 8; pull: pu.value; pullAt: pa.value; pluck: pl.value; pluckAt: root.pluckAt
        fill: Theme.bar; edge: Theme.mix(Theme.text2, Theme.text, 0.35); lit: Theme.solid; litBox: slip.box
        drops: { const l = [plug.grown > 0.01 ? [plug.drop.x, plug.drop.y, plug.drop.z, plug.drop.w] : [0, 0, 0, 0]]; for (let i = 0; i < pegs.count; i++) { const p = pegs.itemAt(i) as Peg; if (p) l.push(p.blob); } return l; }
    }
    Plug { id: plug; bar: root.bar; near: 1; lead: root.t + 10; z: 0 }
    Repeater {
        id: pegs
        model: ScriptModel { values: root.bar.ids }
        Peg {
            id: p
            bar: root.bar; depth: root.level + root.sag(along)
            Spring { id: r; kind: Motion.space; to: p.desk ? p.hot ? root.t * 0.4 : p.on ? root.t * 0.3 : p.wins ? 5 : 3 : root.t * 0.46; eps: 0.03; Component.onCompleted: start(0) }
            readonly property real half: part === "clock" ? Math.max(r.value, root.bar.vert ? 25 : 30) : r.value
            blob: [along, deep, half * born, Math.max(0.1, r.value * born) * (desk && !hot && !on ? -1 : 1)]
            Sign { anchors.fill: parent; bar: root.bar; part: p.part; mid: p.mid; hot: p.hot; alert: p.alert; px: 15; ink: p.alert ? Theme.warn : p.on ? Theme.inkSolid : Theme.text; opacity: !p.desk || p.on ? p.born : Math.max(0, Math.min(1, (r.value - root.t * 0.3) / 3)) }
        }
    }
}
