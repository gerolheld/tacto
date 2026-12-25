import QtQuick
import Quickshell.Services.Pipewire
import qs.core
import qs.ui
import qs.services

// Микшер: первый столбик общий, дальше программы, которые сейчас звучат. Внутри столбика дышит живая громкость.
Widget {
    id: root
    readonly property real pad: mat === "air" ? 0 : Theme.l
    readonly property real wide: Math.max(48, Math.min(92, (width - pad * 2 + 10) / ids.length - 10))
    readonly property int fits: Math.max(1, Math.floor((width - pad * 2 + 10) / 58))
    readonly property var apps: { const o = []; Audio.programs.forEach(n => { const a = Audio.appName(n); if (!o.includes(a)) o.push(a); }); return o; }
    readonly property var ids: demo && !apps.length ? ["@", "~0", "~1"] : ["@"].concat(apps).slice(0, fits)
    readonly property bool hears: ambient && awake       // живую громкость слушаем, только пока на стол смотрят
    Row {
        id: row
        x: root.pad; y: root.pad; height: parent.height - root.pad * 2; spacing: 10
        move: Transition { NumberAnimation { property: "x"; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
        Repeater {
            model: root.ids.length
            Item {
                id: st
                required property int index
                readonly property string app: root.ids[index] ?? "@"
                readonly property bool main: app === "@"
                readonly property bool fake: app[0] === "~"
                readonly property var nodes: main ? [Audio.sink].filter(n => n) : Audio.programs.filter(n => Audio.appName(n) === app)
                readonly property PwNode node: nodes[0] ?? null
                readonly property bool muted: node?.audio?.muted ?? false
                readonly property real vol: fake ? [0.7, 0.4][+app[1]] : Math.min(1, node?.audio?.volume ?? 0)
                property real level: 0
                width: root.wide; height: row.height; Behavior on width { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } } opacity: 0; scale: 0.8
                Component.onCompleted: { opacity = 1; scale = 1; }
                Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
                function put(v) { v = Math.max(0, Math.min(1, v)); if (main) { Audio.setVolume(v); return; } nodes.forEach(n => { if (n.audio) { n.audio.muted = false; n.audio.volume = v; } }); }
                function mute() { if (main) Audio.toggleMute(); else { const m = !muted; nodes.forEach(n => { if (n.audio) n.audio.muted = m; }); } }
                PwNodePeakMonitor { id: ear; node: st.node; enabled: root.hears && Levels.stereo(st.node) && Audio.programs.length > 0 }
                Timer { interval: 100; repeat: true; running: ear.enabled; onRunningChanged: if (!running) st.level = 0; onTriggered: { const l = Levels.scale(ear.peak) * (st.main ? 1 : st.vol); st.level = Math.max(l, st.level - 0.09); } }
                DotGrid {
                    id: tank
                    cols: Math.round(root.wide / 9.6); rows: Math.max(4, Math.floor((st.height - 46) / cell)); cell: st.width / cols; touch: root.alive; duration: Motion.fastMs; stagger: 0.4; onColor: root.ink; offColor: root.off; accentColor: root.mark
                    frame: { const o = new Array(cols * rows).fill(0), v = st.muted ? 0 : Math.round(st.vol * rows), l = Math.round(Math.min(st.level, st.vol) * rows); for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) { const k = rows - 1 - y; if (k < v) o[y * cols + x] = k === v - 1 ? 3 : k < l ? 1 : 0.5; } return o; }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.SizeVerCursor; id: hand
                        function put(y) { const v = Math.round((1 - y / height) * 20) / 20; if (Math.abs(v - st.vol) > 0.02) { st.put(v); Sfx.play(v <= 0 || v >= 1 ? "stop" : "tick"); } }
                        onPressed: e => put(e.y); onPositionChanged: e => { if (pressed) put(e.y); }
                        onWheel: w => { st.put(st.vol + (w.angleDelta.y > 0 ? 0.05 : -0.05)); Sfx.play("tick"); }
                    }
                }
                Txt { visible: opacity > 0.01; opacity: hand.containsMouse || hand.pressed ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } anchors.horizontalCenter: parent.horizontalCenter; y: 3; kind: "mono"; strong: true; color: root.ink; font.pixelSize: Theme.tS; text: Math.round(st.vol * 100); style: Text.Outline; styleColor: Theme.alpha(Theme.base, 0.7) }
                TactileSurface {
                    id: face
                    y: parent.height - 40; anchors.horizontalCenter: parent.horizontalCenter; width: 38; height: 38; radius: Theme.pill(38); color: Theme.clear; rippleColor: root.ink; onClicked: st.mute()
                    readonly property string pic: st.main || st.fake ? "" : Audio.appIcon(st.node)
                    Image { anchors.centerIn: parent; width: 24; height: 24; sourceSize: Qt.size(48, 48); source: face.pic; visible: face.pic !== ""; opacity: st.muted ? 0.3 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
                    Icon { anchors.centerIn: parent; visible: face.pic === ""; size: 21; color: root.ink; name: st.main ? Audio.icon : st.muted ? "volumeMute" : "note"; accent: false }
                }
            }
        }
    }
    Txt { visible: !root.demo && root.apps.length === 0 && root.width - x > 110; x: root.pad + root.wide + Theme.l; width: parent.width - x - root.pad; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap; color: root.ink2; text: L.t("Сейчас никто не играет") }
}
