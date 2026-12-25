import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

Widget {
    id: root
    readonly property string what: o.what || "volume"
    readonly property real val: Math.round((what === "mic" ? Audio.micVolume : what === "brightness" ? Bright.value : Audio.volume) * 100)
    readonly property string icon: what === "mic" ? (Audio.micMuted ? "micOff" : "mic") : what === "brightness" ? "sun" : Audio.icon
    function put(v) { if (what === "mic") Audio.setMic(v / 100); else if (what === "brightness") Bright.set(v / 100); else Audio.setVolume(v / 100); }
    readonly property bool fill: o.face === "fill" || gh > gw
    round: gw === gh && !fill
    Knob { knurl: true; ink: root.ink; mark: root.mark; face: root.mat === "white" ? Theme.mix(Theme.solid, Theme.base, 0.13) : root.mat === "red" ? Theme.mix(Theme.accent, Theme.inkAccent, 0.10) : Theme.raised; visible: root.gw === root.gh && !root.fill; anchors.fill: parent; anchors.margins: root.gw > 1 ? 14 : 6; from: 0; to: 100; step: 5; value: root.val; icon: root.icon; onMoved: v => root.put(v) }
    Column {
        visible: root.gw > root.gh && !root.fill; anchors.centerIn: parent; width: parent.width - Theme.l * 2; spacing: Theme.s
        Item { width: parent.width; height: 20; Txt { text: ({ mic: L.t("Микрофон"), brightness: L.t("Яркость"), volume: L.t("Громкость") })[root.what]; strong: true } Txt { anchors.right: parent.right; kind: "mono"; dim: true; text: root.val } }
        Slider { width: parent.width; thick: 48; from: 0; to: 100; step: 5; icon: root.icon; value: root.val; onMoved: v => root.put(v) }
    }
    // Весь блок это ползунок: тяни вверх и вниз, точки доливаются
    DotGrid {
        id: tank
        visible: root.fill; anchors.centerIn: parent; cols: Math.round((root.width - 22) / 11); rows: Math.round((root.height - 22) / 11); cell: 11; touch: root.alive; duration: Motion.fastMs; stagger: 0.8
        onColor: root.ink; offColor: root.off; accentColor: root.mark
        frame: { const g = Dots.grid(cols, rows); if (!root.fill) return g; const n = root.val / 100 * cols * rows; for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) { const i = (rows - 1 - y) * cols + x; if (x < num.cols * num.cell / 11 + 0.6 && y < num.rows * num.cell / 11 + 0.6) { g[y * cols + x] = -1; continue; } if (i < n) g[y * cols + x] = n - i <= cols ? 1 : 0.62; } return g; }
        DotText { id: num; x: 1; y: 1; text: String(root.val); cell: root.gw > 1 ? 7 : 4; onColor: root.ink; duration: Motion.fastMs }
        MouseArea {
            anchors.fill: parent; enabled: root.fill; preventStealing: true; cursorShape: Qt.SizeVerCursor
            function put(y) { const v = Math.max(0, Math.min(100, Math.round((1 - y / height) * 20) * 5)); if (v !== root.val) { root.put(v); Sfx.play(v === 0 || v === 100 ? "stop" : "tick"); } }
            onPressed: e => put(e.y); onPositionChanged: e => put(e.y); onWheel: w => { root.put(Math.max(0, Math.min(100, root.val + (w.angleDelta.y > 0 ? 5 : -5)))); Sfx.play("tick"); }
        }
    }
}
