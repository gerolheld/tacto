import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// «Ртуть»: плёнка у края, модули это капли. Текущий стол перетекает от капли к капле, подробности отрываются каплей.
Item {
    id: root
    property var bar
    readonly property real t: bar.t
    anchors.fill: parent
    Slip { id: slip; bar: root.bar; grow: root.t * 0.48; deep: root.t * 0.5 }
    WaveTex { id: tex; on: false }
    Stream {
        bar: root.bar; wave: tex; neck: 15; lw: Theme.lineW; level: 2.5 * Math.min(1, root.bar.out_) - 4 * (1 - Math.min(1, root.bar.out_)); reach: Math.max(root.t + 26, plug.grown > 0.01 ? plug.drop.y + plug.drop.w + 14 : 0, root.bar.heldPart ? 480 : 0)
        fill: Theme.bar; edge: Theme.mix(Theme.bar, Theme.text, 0.45); lit: Theme.solid; litBox: slip.box
        drops: { const l = [plug.grown > 0.01 ? [plug.drop.x, plug.drop.y, plug.drop.z, plug.drop.w] : [0, 0, 0, 0]]; for (let i = 0; i < pegs.count; i++) { const p = pegs.itemAt(i) as Peg; if (p) l.push(p.blob); } return l; }
    }
    Repeater {
        id: pegs
        model: ScriptModel { values: root.bar.ids }
        Peg {
            id: p
            bar: root.bar
            readonly property real near: { const d = root.bar.open && root.bar.spot && spec ? Math.abs(spec.pos - root.bar.spot.pos) : 999; return d < 1 ? 1 : Math.exp(-d * d / 1600) * 0.5; }
            Spring { id: r; kind: Motion.space; to: p.desk ? (p.on ? root.t * 0.3 : p.wins || root.bar.edit ? root.t * 0.27 : root.t * 0.13) + p.near * root.t * (p.wins ? 0.22 : 0.3) : root.t * (p.part === "clock" ? 0.52 : 0.44) + (p.hot ? 3 : 0) - root.bar.press_ * (p.hot ? 4 : 0); eps: 0.03; Component.onCompleted: start(0) }
            readonly property real half: part === "clock" ? Math.max(r.value, root.bar.vert ? 26 : 30) : r.value
            depth: on ? root.t * 0.5 : desk ? Math.max(3, r.value * 0.85) : root.t * 0.5
            blob: [along, deep, half * born, Math.max(0.1, r.value * born)]
            Sign { anchors.fill: parent; bar: root.bar; part: p.part; mid: p.mid; hot: p.hot; alert: p.alert; px: 16; ink: p.alert ? Theme.warn : p.on ? Theme.inkSolid : Theme.text; opacity: !p.desk || p.on ? p.born : Math.max(0, Math.min(1, (r.value - root.t * 0.33) / 3)); scale: p.hot ? 1.08 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
        }
    }
    Plug { id: plug; bar: root.bar; near: root.t + 10 }
}
