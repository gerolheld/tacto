import QtQuick
import qs.core
import qs.ui
import qs.services

// Один блок своего виджета: место, оживление от числа, щелчок и сам рисунок.
Item {
    id: root
    property var w                    // сам виджет
    property var l: null
    readonly property bool held: root.w.demo && Craft.hand === l?.id
    readonly property bool even: ["ring", "dial", "icon"].includes(l?.k) || l?.square === true        // стороны ровные
    readonly property real bw: ww.value * root.w.width
    readonly property real bh: hh.value * root.w.height
    readonly property color c1: root.w.paint(l?.c ?? "ink")
    readonly property color c2: l?.c2 ? root.w.paint(l.c2) : c1
    readonly property var how: l?.by ? l.how : []
    // Живое число. Звук движется вместе с кадрами звука (Craft.pulse), датчики досчитывают за полсекунды и замирают
    function rides(k) { return !!k && Craft.sources[k]?.need === "cava" && !(root.w.demo && !Cava.want && !Craft.rehearse); }
    readonly property bool ears: root.w.live && (rides(l?.src) || rides(l?.by))
    property real _s: 0
    property real _m: 0
    Connections {
        target: Craft; enabled: root.ears
        function onPulse(dt) { const go = (v, k, r) => { const to = Craft.num(k, root.w.demo), n = v + (to - v) * (1 - Math.exp(-dt * r)); return Math.abs(n - to) < 0.002 ? to : n; }; if (root.rides(root.l.src)) root._s = go(root._s, root.l.src, 14); if (root.rides(root.l.by)) root._m = go(root._m, root.l.by, [40, 14, 4][root.l.soft]); }
    }
    readonly property real shown: rides(l?.src) ? _s : src.value
    Spring { id: src; paced: true; kind: Motion.gentle; to: root.l?.src && !root.rides(root.l.src) ? Craft.num(root.l.src, root.w.demo) : 0; eps: 0.002 }
    Spring { id: mod; paced: true; kind: [({ k: 900, z: 0.7 }), ({ k: 260, z: 0.8 }), ({ k: 50, z: 1 })][root.l?.soft ?? 1]; to: !root.l?.by || root.rides(root.l.by) ? 0 : root.w.alive ? Craft.num(root.l.by, root.w.demo) : 0.5; eps: 0.002 }
    readonly property real m: Math.max(0, !rides(l?.by) ? mod.value : root.w.alive ? _m : 0.5)
    readonly property real amt: l?.amt ?? 0
    Spring { id: xx; to: root.l?.x ?? 0.5; animate: !root.held; eps: 0.0005 }
    Spring { id: yy; to: root.l?.y ?? 0.5; animate: !root.held; eps: 0.0005 }
    Spring { id: ww; to: root.l?.w ?? 0.5; animate: !root.held; eps: 0.0005 }
    Spring { id: hh; to: root.l?.h ?? 0.5; animate: !root.held; eps: 0.0005 }
    Spring { id: rr; to: root.l?.rot ?? 0; eps: 0.05 }
    Spring { id: born; to: root.l && !root.l.hide ? 1 : 0; eps: 0.003; Component.onCompleted: start(root.w.demo ? 0 : 1) }
    width: even ? Math.min(bw, bh) : bw; height: even ? Math.min(bw, bh) : bh
    x: xx.value * root.w.width - width / 2; y: yy.value * root.w.height - height / 2 - (how.includes("up") ? m * amt * height * 0.4 : 0)
    visible: born.value > 0.01
    rotation: rr.value + (l?.roll ? root.w.angle : 0) + (how.includes("spin") ? m * amt * 180 : 0)
    scale: (0.6 + 0.4 * born.value) * (how.includes("size") ? 1 - amt * (1 - Math.min(1, m)) : 1) * (1 - 0.06 * push.value)
    opacity: Math.max(0, Math.min(1, born.value)) * Math.max(0.04, (l?.op ?? 1) * (how.includes("op") ? 1 - amt * (1 - Math.min(1, m)) : 1))
    readonly property color ink: how.includes("color") ? Theme.mix(c1, l?.c2 ? c2 : root.w.mark, Math.min(1, m)) : c1
    Spring { id: push; kind: Motion.press; to: tap.pressed ? 1 : 0; eps: 0.004 }
    MouseArea { id: tap; anchors.fill: parent; enabled: !!root.l?.tap && !root.w.demo; visible: enabled; cursorShape: Qt.PointingHandCursor; onClicked: Craft.act(root.l) }
    Loader { anchors.fill: parent; sourceComponent: ({ wave: sound, ring: sound, dial: scale_, bar: scale_, text: words, cover: art, pic: art, shape: figure, icon: sign })[root.l?.k] ?? null }

    Component {
        id: sound
        Item {
            WaveTex { id: tex; on: root.w.live && Motion.on; demo: root.w.demo; moving: root.w.demo && Craft.rehearse; mute: root.w.demo && Craft.faking }
            ShaderEffect {
                anchors.fill: parent
                property var wave: tex
                property real form: root.l.form
                property real skin: root.l.skin
                property real count: num_.value
                property real gap: gap_.value
                property real bend: bend_.value
                property real hole: hole_.value
                property real twin: root.l.twin ? 1 : 0
                property real peak: root.l.peak ? 1 : 0
                property real rest: root.l.rest ? 1 : 0
                property real bold: bold_.value
                property real way: root.l.way
                property vector2d px: Qt.vector2d(width, height)
                property color c1: root.ink
                property color c2: root.l.c2 && !root.how.includes("color") ? root.c2 : root.ink
                property color crown: root.w.mark
                property color off: root.w.off
                Behavior on c1 { enabled: !root.how.includes("color"); ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                Behavior on c2 { enabled: !root.how.includes("color"); ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                fragmentShader: Qt.resolvedUrl("../../ui/shaders/own_wave.frag.qsb")
            }
            Spring { id: num_; to: root.l.count; eps: 0.05; onSettled: value = Math.round(value) }
            Spring { id: gap_; to: root.l.gap }
            Spring { id: bend_; to: root.l.bend }
            Spring { id: hole_; to: root.l.hole ?? 0 }
            Spring { id: bold_; to: root.l.bold; eps: 0.02 }
        }
    }
    Component {
        id: scale_
        ShaderEffect {
            property real form: root.l.k === "dial" ? 0 : root.l.up ? 2 : 1
            property real skin: root.l.skin
            property real v: root.shown
            property real sweep: sweep_.value
            property real thick: thick_.value * (root.l.k === "dial" ? Math.min(width, height) / 2 : root.l.up ? width : height)
            property real count: root.l.count
            property real gap: root.l.gap
            property real bend: root.l.bend
            property real rest: root.l.rest ? 1 : 0
            property vector2d px: Qt.vector2d(width, height)
            property color c1: root.ink
            property color c2: root.l.c2 && !root.how.includes("color") ? root.c2 : root.ink
            property color off: root.w.off
            Behavior on c1 { enabled: !root.how.includes("color"); ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            Behavior on c2 { enabled: !root.how.includes("color"); ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            property Spring _s: Spring { id: sweep_; to: root.l.sweep ?? 270; eps: 0.1 }
            property Spring _t: Spring { id: thick_; to: root.l.thick; eps: 0.002 }
            fragmentShader: Qt.resolvedUrl("../../ui/shaders/own_dial.frag.qsb")
        }
    }
    Component {
        id: words
        Item {
            id: box
            readonly property string text: Craft.text(root.l, root.shown, root.w.demo)
            readonly property bool dots: root.l.font === "dot"
            readonly property bool still: !["title", "artist", "date", "week", "wname", "own"].includes(root.l.src)       // числа не переезжают, а меняются на месте
            property string old: ""
            property string cur: text
            onTextChanged: { if (still || !Motion.on || !root.visible) { cur = text; return; } old = cur; cur = text; turn.start(0); }
            Spring { id: turn; to: 1; eps: 0.004 }
            component Line: Txt {
                width: box.width; height: box.height; kind: ({ num: "mono", head: "head", ui: "ui", mono: "mono" })[root.l.font] ?? "ui"; font.family: root.l.font === "num" ? Theme.fontNum : _f; strong: root.l.heavy
                font.pixelSize: Math.max(6, box.height * 0.82); minimumPixelSize: Math.max(5, box.height * (box.still ? 0.2 : 0.5)); fontSizeMode: Text.Fit; elide: Text.ElideRight
                horizontalAlignment: [Text.AlignLeft, Text.AlignHCenter, Text.AlignRight][root.l.align]; color: root.ink
                Behavior on color { enabled: !root.how.includes("color"); ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            }
            Line { visible: !box.dots && turn.running; text: box.old; opacity: Math.max(0, 1 - turn.value * 1.6); y: -turn.value * box.height * 0.6 }
            Line { visible: !box.dots; text: box.cur; opacity: Math.min(1, Math.max(0, turn.value * 1.4 - 0.2)); y: (1 - turn.value) * box.height * 0.6 }
            Loader {
                active: box.dots; anchors.fill: parent
                sourceComponent: Item {
                    DotText {
                        text: box.text.slice(0, 24); onColor: root.ink; accentColor: root.w.mark; redChars: ":"; duration: Motion.normalMs
                        cell: Math.min(box.width / cols, box.height / rows); y: (box.height - height) / 2; x: [0, (box.width - width) / 2, box.width - width][root.l.align]
                    }
                }
            }
        }
    }
    Component {
        id: art
        Cover {
            readonly property string file: root.l.k === "pic" && root.l.path ? "file://" + encodeURI(Env.expand(root.l.path)).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
            width: root.width; height: root.height; side: Math.min(width, height); px: Math.max(200, Math.ceil(Math.max(width, height) / 200) * 200)
            radius: root.l.w > 0.97 && root.l.h > 0.97 && root.l.r < 0.99 ? root.w.corner : root.l.r * side / 2
            source: root.l.k === "pic" ? file : Players.art
        }
    }
    Component {
        id: figure
        Rectangle {
            radius: root.l.w > 0.97 && root.l.h > 0.97 && root.l.r < 0.99 && !root.l.square ? root.w.corner : root.l.r * Math.min(width, height) / 2
            readonly property bool blend: !!root.l.c2 && !root.how.includes("color") && !root.l.line
            color: root.l.line ? Theme.clear : root.ink; border.width: root.l.line; border.color: root.ink
            gradient: blend ? grad : null
            Gradient { id: grad; GradientStop { position: 0; color: root.c2 } GradientStop { position: 1; color: root.c1 } }
        }
    }
    Component { id: sign; Icon { name: root.l.icon; size: root.width; color: root.ink; accentColor: root.l.c2 ? root.c2 : accent && Theme.iconAccent && root.l.c === "ink" ? root.w.mark : color } }
}
