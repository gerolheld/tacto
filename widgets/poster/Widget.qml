import QtQuick
import Quickshell.Widgets
import qs.core
import qs.ui
import qs.services

// Афиша: большой «Сейчас играет». Обложка полутоном, под курсором видна настоящая картинка. Внизу волна, по ней перематывают.
Widget {
    id: root
    readonly property bool airy: mat === "air"
    readonly property bool sample: demo && !Players.has
    readonly property bool wide: width > 380
    readonly property real pad: airy ? Theme.s : Theme.l
    readonly property real played: sample ? 0.42 : Players.progress
    property real pulse: 1
    property point at: Qt.point(width / 2, height / 2)
    Watch { target: Players; active: root.live }
    Watch { target: Cava; active: root.ambient }
    Connections { target: Cava; enabled: root.ambient; function onBeatsChanged() { if (root.pulse > 0.6) beat.restart(); } }
    NumberAnimation { id: beat; target: root; property: "pulse"; from: 0; to: 1; duration: Motion.ms(620); easing.type: Easing.OutQuad } // тема:ok
    Spring { id: open; kind: Motion.gentle; to: root.alive && over.hovered && !wave.over ? 1 : 0; eps: 0.004 }
    HoverHandler { id: over; onPointChanged: if (hovered) root.at = point.position }
    ClippingRectangle {
        anchors.fill: parent; radius: root.airy ? 0 : root.corner; color: Theme.clear
        Image { id: pic; visible: false; width: 512; height: 512; source: Players.art; sourceSize.width: 640; asynchronous: !String(source).startsWith("image:") }
        ShaderEffect {
            id: sheet
            anchors.fill: parent
            layer.enabled: Theme.glitch > 0.01; layer.effect: Fringe { gap: sheet.pitch * 0.2 * Math.min(1.5, Glitch.power); row: sheet.pitch }
            property var cover: pic
            property real pitch: [6, 8.5, 12][Number(root.o.grain ?? 1)] ?? 8.5
            property real square: 1 - Theme.dots.round
            property real big: Math.min(0.92, Theme.dots.size * 1.05)
            property real art: pic.status === Image.Ready ? 1 : 0
            property real aspect: pic.sourceSize.height > 0 ? pic.implicitWidth / Math.max(1, pic.implicitHeight) : 1
            property real push: open.value
            property real reach: Math.min(width, height) * 0.36
            property real pulse: root.pulse
            property real edge: root.airy ? 34 : 0
            property real low: foot.height + root.pad
            property vector2d px: Qt.vector2d(width, height)
            property vector2d cursor: Qt.vector2d(root.at.x, root.at.y)
            property color ink: root.ink
            Behavior on art { NumberAnimation { duration: Motion.ms(Motion.slowMs * 1.5) } }
            fragmentShader: Qt.resolvedUrl("../../ui/shaders/poster.frag.qsb")
        }
        TactileSurface { anchors.fill: parent; radius: root.corner; color: Theme.clear; hoverColor: Theme.clear; downColor: Theme.clear; depth: 0.35; magnet: 0; rippleColor: root.ink; onClicked: Players.toggle() }
        Item {
            id: foot
            x: root.pad; width: parent.width - root.pad * 2; height: 40 + Theme.s + wave.height; anchors.bottom: parent.bottom; anchors.bottomMargin: root.pad
            SwapTxt { id: name_; width: parent.width - (keys.opacity > 0 ? keys.width + Theme.s : 0); height: 22; strong: true; pixelSize: root.wide ? Theme.tL : Theme.tM; color: root.ink; text: root.sample ? L.t("Ночной поезд") : Players.title }
            SwapTxt { y: 22; width: name_.width; height: 18; pixelSize: Theme.tS; color: root.ink2; text: root.sample ? L.t("Город точек") : Players.artist || L.t("Включи что-нибудь") }
            Row {
                id: keys
                anchors.right: parent.right; y: 0; spacing: 2; enabled: opacity > 0.5; opacity: Players.has && (over.hovered || root.width > 520) ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                Btn { icon: "prev"; size: 38; look: "ghost"; ink: root.ink; onClicked: Players.prev() }
                Btn { icon: Players.playing ? "pause" : "play"; size: 38; look: Players.playing ? "accent" : "solid"; onClicked: Players.toggle() }
                Btn { icon: "next"; size: 38; look: "ghost"; ink: root.ink; onClicked: Players.next() }
            }
            Item {
                id: wave
                readonly property bool over: hand.containsMouse || hand.pressed
                property real drag: -1
                y: 40 + Theme.s; width: parent.width; height: grid.height
                DotGrid {
                    id: grid
                    readonly property int head: Math.round((wave.drag >= 0 ? wave.drag : root.played) * (cols - 1))
                    readonly property real seed: { let h = 7; for (const c of root.sample ? "tacto" : Players.title) h = (h * 31 + c.charCodeAt(0)) % 9973; return h; }
                    cols: Math.max(12, Math.floor(parent.width / 5.4)); rows: 7; cell: parent.width / cols; duration: wave.drag >= 0 ? Motion.fastMs : Motion.normalMs; sweep: 0.6; showOff: false
                    onColor: root.ink; offColor: root.off; accentColor: root.mark
                    frame: { const o = new Array(cols * 7).fill(0); for (let x = 0; x < cols; x++) { const h = 0.4 + 3 * Math.abs(Math.sin(x * 0.53 + seed) * Math.sin(x * 0.19 + seed * 1.7)) + 0.6 * Math.abs(Math.sin(x * 1.9 + seed)); for (let y = 0; y < 7; y++) if (Math.abs(y - 3) <= (x === head ? 3 : h)) o[y * cols + x] = x === head ? 3 : x < head ? 1 : 0.5; } return o; }
                }
                Txt { visible: opacity > 0.01; opacity: wave.over && Players.length > 0 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } kind: "mono"; strong: true; color: root.ink; font.pixelSize: Theme.tS; y: -height - 1; x: Math.max(0, Math.min(parent.width - width, hand.mouseX - width / 2)); text: Players.time(Players.length * hand.k) }
                MouseArea {
                    id: hand
                    readonly property real k: Math.max(0, Math.min(1, mouseX / Math.max(1, width)))
                    anchors.fill: parent; anchors.topMargin: -6; anchors.bottomMargin: -8; hoverEnabled: true; preventStealing: true; enabled: Players.length > 0; cursorShape: Qt.PointingHandCursor
                    onPressed: { wave.drag = k; Sfx.play("press"); }
                    onPositionChanged: if (pressed) { const was = grid.head; wave.drag = k; if (grid.head !== was) Sfx.play("tick"); }
                    onReleased: { Players.seek(wave.drag); wave.drag = -1; Sfx.play("release"); }
                    onCanceled: wave.drag = -1
                }
            }
        }
    }
}
