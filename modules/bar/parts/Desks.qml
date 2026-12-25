import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Рабочие столы. «Точки»: мелкие точки, активная вытягивается в капсулу и перетекает к новому месту,
// точка под курсором раскрывается в цифру. «Линза»: светлый круг с номером катится от стола к столу.
Part {
    id: root
    readonly property var all: Hyprland.workspaces.values
    readonly property var keys: {
        const ids = all.filter(x => x.id > 0).map(x => x.id), top = Math.max(Settings.v.bar_wsCount, ...ids), out = [];
        for (let i = 1; i <= top; i++) if (i <= Settings.v.bar_wsCount || ids.includes(i)) out.push(String(i));
        all.filter(x => x.id < 0 && !x.name.startsWith("special") && (x.toplevels.values.length || x.focused)).forEach(x => out.push(x.name));
        return out;
    }
    readonly property string current: { const f = Hyprland.focusedWorkspace; return !f ? "" : f.id > 0 ? String(f.id) : f.name; }
    function ws(key) { return all.find(x => (x.id > 0 ? String(x.id) : x.name) === key) ?? null; }
    function go(key) { Hypr.goto(/^\d+$/.test(key) ? Number(key) : "name:" + key); }
    // Колесо идёт по показанным столам и упирается в края
    function wheel(n) {
        if (!Settings.v.bar_wsScroll) return false; const i = keys.indexOf(current) + (n > 0 ? -1 : 1);
        if (i < 0 || i >= keys.length) { Sfx.play("stop"); return true; } Sfx.play("tick"); go(keys[i]); return true;
    }
    readonly property bool dots: Settings.v.bar_wsLook === "dots"
    readonly property real dot: Math.max(4, Math.round(t * 0.13))          // точка, шаг и длина капсулы
    readonly property real pitch: Math.max(13, Math.round(t * 0.41))
    readonly property real pill: dot * 4
    readonly property real ball: Math.round(t * 0.68)                      // линза
    property string near: ""                                               // точка под курсором
    // Место вдоль панели не зависит от наведения, иначе цель убегала бы из-под курсора
    function size(k) { return dots ? (k === current ? pill + pitch - dot : pitch) : k === current ? ball + 8 : Math.round(t * 0.46); }
    readonly property var at: { const o = {}; let p = 0; keys.forEach(k => { const d = size(k); o[k] = p + d / 2; p += d; }); o.sum = p; return o; }
    want: at.sum
    readonly property var here: ws(current)
    readonly property real spot: at[current] ?? 0
    readonly property bool known: keys.includes(current)

    Rectangle { // капсула или линза: передний край летит первым, задний догоняет
        id: lens
        property bool fwd: true
        property real was: 0
        readonly property real half: root.dots ? root.pill / 2 : root.ball / 2
        function aim() { fwd = root.spot >= was; was = root.spot; a.to = root.spot - half; b.to = root.spot + half; }
        Spring { id: a; kind: lens.fwd && root.dots ? Motion.space : Motion.snap; eps: 0.05 }
        Spring { id: b; kind: lens.fwd || !root.dots ? Motion.snap : Motion.space; eps: 0.05 }
        Connections { target: root; function onSpotChanged() { lens.aim(); } }
        onHalfChanged: aim()
        Component.onCompleted: { was = root.spot; aim(); a.jump(a.to); b.jump(b.to); }
        readonly property real len: Math.max(root.dots ? root.dot : 8, b.value - a.value)
        readonly property real fat: root.dots ? root.dot * Math.max(0.6, Math.min(1, half * 2 / len)) : root.ball
        readonly property real mid: (a.value + b.value) / 2
        visible: root.known
        x: root.vert ? (root.t - width) / 2 : mid - width / 2; y: root.vert ? mid - height / 2 : (root.t - height) / 2
        width: root.vert ? fat : len; height: root.vert ? len : fat; radius: root.rad(Math.min(width, height)); color: Theme.solid
        Loader { // точки по краю линзы: сколько на столе окон
            active: !root.dots && Settings.v.bar_wsWindows; anchors.fill: parent
            sourceComponent: Item {
                Repeater {
                    model: Math.min(8, root.here?.toplevels.values.length ?? 0)
                    Rectangle {
                        required property int index
                        readonly property real a: index * Math.PI / 4
                        readonly property real r: root.ball / 2 - 4.5
                        width: 2.6; height: 2.6; radius: Theme.pill(2.6); color: Theme.inkSolid; x: root.ball / 2 + Math.sin(a) * r - 1.3; y: root.ball / 2 - Math.cos(a) * r - 1.3
                        scale: 0; Component.onCompleted: scale = 1
                        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
                    }
                }
            }
        }
    }
    Repeater {
        model: ScriptModel { values: root.keys }
        TactileSurface {
            id: cell
            required property string modelData
            readonly property var ws: root.ws(modelData)
            readonly property bool on: root.current === modelData
            readonly property int wins: ws?.toplevels.values.length ?? 0
            readonly property bool urgent: ws?.urgent ?? false
            readonly property bool aimed: hovered && !on
            readonly property real slotLen: root.size(modelData)
            x: root.vert ? 0 : c.value - width / 2; y: root.vert ? c.value - height / 2 : 0; width: root.vert ? root.t : slotLen; height: root.vert ? slotLen : root.t
            Spring { id: c; kind: Motion.snap; to: root.at[cell.modelData] ?? 0; eps: 0.05; Component.onCompleted: jump(to) }
            color: Theme.clear; hoverColor: Theme.clear; downColor: Theme.clear; ripple: false; depth: 2; magnet: 0.6
            mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("desks", cell, modelData) : root.bar.leave(cell)
            onClicked: on ? kick(6) : root.go(modelData)
            onSecondary: root.bar.press("desks", cell, modelData)
            onHoveredChanged: { if (hovered) root.near = modelData; else if (root.near === modelData) root.near = ""; }
            readonly property bool beside: { const i = root.keys.indexOf(root.near); return root.near !== "" && Math.abs(i - root.keys.indexOf(modelData)) === 1; }
            Rectangle {
                id: bead
                Spring { id: d; kind: Motion.snap; to: cell.on ? 2 : cell.aimed ? root.dots ? root.t * 0.52 : root.t * 0.46 : root.dots ? root.dot * (cell.beside ? 1.3 : 1) : root.hot ? root.t * 0.4 : root.t * 0.13; eps: 0.03; Component.onCompleted: start(0) }
                anchors.centerIn: parent; width: Math.max(1, d.value); height: width; radius: root.rad(width)
                opacity: cell.on ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                color: cell.urgent ? Theme.warn : cell.aimed ? Theme.control : !root.dots && root.hot ? root.bar.face : cell.wins ? Theme.text2 : Theme.mix(Theme.dotOff, Theme.text3, 0.45)
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
            }
            Loader { // номер: у линзы всегда, у остальных под курсором
                active: cell.aimed || cell.on && !root.dots || !root.dots && root.hot; anchors.centerIn: parent
                sourceComponent: Txt {
                    text: /^\d+$/.test(cell.modelData) ? cell.modelData : cell.modelData.slice(0, 1).toUpperCase(); kind: "mono"; strong: true; font.pixelSize: Math.round(root.t * (cell.on ? 0.34 : root.dots ? 0.3 : 0.25))
                    color: cell.on ? Theme.inkSolid : cell.urgent ? Theme.inkWarn : cell.aimed || cell.wins ? Theme.text : Theme.text3
                    opacity: 0; Component.onCompleted: opacity = 1
                    Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
                }
            }
        }
    }
    // Открыт особый стол
    Rectangle { visible: scale > 0.01; readonly property real s: root.dots ? 5 : 8; x: root.vert ? root.t / 2 + (root.dots ? root.dot : root.ball * 0.36) : lens.mid - s / 2; y: root.vert ? lens.mid - s / 2 : root.t / 2 - (root.dots ? root.dot : root.ball * 0.36) - s; width: s; height: s; radius: Theme.pill(s); color: Theme.accent; scale: Hypr.special !== "" ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
}
