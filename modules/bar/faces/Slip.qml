import QtQuick
import qs.core
import qs.services

// Метка текущего стола: передний край уходит первым, задний догоняет, посередине пути она тоньше.
QtObject {
    id: root
    property var bar
    property real grow: 12               // половина размера
    property real deep: 13
    readonly property var spec: bar.marks.find(m => m.id === Spaces.current) ?? null
    readonly property real at: spec?.pos ?? 0
    property bool fwd: true
    property real was: 0
    property bool born: false
    onAtChanged: { if (!spec) return; fwd = at >= was; was = at; if (!born) { born = true; a.jump(at); b.jump(at); } }
    property Spring a: Spring { kind: root.fwd ? Motion.space : Motion.snap; to: root.at; eps: 0.05 }       // дальний край
    property Spring b: Spring { kind: root.fwd ? Motion.snap : Motion.space; to: root.at; eps: 0.05 }
    readonly property real gap: Math.abs(b.value - a.value)
    readonly property real thin: grow * Math.max(0.45, 1 - gap / 160)
    readonly property bool carried: bar.heldPart === "desks"
    readonly property real sh: Math.min(1, Math.max(bar.shown(at), bar.moved ? 1 : 0))
    readonly property vector4d box: !spec || carried || !born ? Qt.vector4d(-99, -99, 0.01, 0.01) : Qt.vector4d((a.value + b.value) / 2, deep - (1 - sh) * (deep + grow + 6), gap / 2 + thin, thin)
}
