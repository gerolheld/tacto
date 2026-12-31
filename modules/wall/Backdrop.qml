import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Фон. Рисует кто-то один: когда живые обои показали первые кадры, это окно убирается.
Scope {
    id: root
    required property var modelData
    PanelWindow {
        id: win
        screen: root.modelData
        WlrLayershell.namespace: "tacto-wall"
        WlrLayershell.layer: WlrLayer.Background
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: Theme.base
        mask: Region {}
        property bool away: false
        visible: !away
        Timer { running: Engine.showing; interval: 1200; onTriggered: win.away = true }
        Connections { target: Engine; function onShowingChanged() { if (!Engine.showing) win.away = false; } }

        readonly property var ws: Hyprland.monitorFor(root.modelData)?.activeWorkspace ?? null
        readonly property bool calm: !Ctl.overview && !Hypr.tiled(ws) && !Ctl.locked && !Perf.paused && Perf.woken >= 3 && Perf.wall !== "still" && Perf.wall !== "stop"
        readonly property string goal: Wall.still      // пусто: поле из точек
        property string _a: ""
        property string _b: ""
        property bool _onA: true
        property bool _busy: false
        property real t: 1
        readonly property point from: Wall.origin.x >= 0 ? Wall.origin : Qt.point(width / 2, height / 2)
        Component.onCompleted: { _a = goal; }
        onGoalChanged: change()
        function change() {
            if (_busy || goal === (_onA ? _a : _b)) return;
            if (_onA) _b = goal; else _a = goal;
            _busy = true; go();
        }
        function go() { const p = _onA ? b : a; if (!_busy || turn.running || !p.ready) return; turn.start(); sa.scheduleUpdate(); sb.scheduleUpdate(); }     // снимки каждый раз новые: когда переходы идут подряд, прежний остаётся в памяти
        NumberAnimation {
            id: turn
            target: win; property: "t"; from: 0; to: 1; duration: Math.max(1, Motion.ms(1100)); easing.type: Easing.InOutSine
            onFinished: { win._onA = !win._onA; if (win._onA) win._b = win._a; else win._a = win._b; win._busy = false; win.change(); }
        }
        component Slot: Item {
            id: slot
            property string path: ""
            readonly property bool own: path.startsWith("theme:")
            readonly property bool ready: path === "" || own || pic.status === Image.Ready || pic.status === Image.Error
            anchors.fill: parent
            onReadyChanged: if (ready) win.go()
            Rectangle { anchors.fill: parent; color: Theme.base }
            Loader { active: slot.own; anchors.fill: parent; sourceComponent: Scene { id: sc; Component.onCompleted: if (slot.visible) Wall.live = Object.assign({}, Wall.live, { [win.screen.name]: sc }); scene: slot.path.split(":")[1]; paint: slot.path.split(":")[2] ?? "style"; mirror: slot.path.endsWith(":left"); run: win.calm && slot.visible; keep: true; ws: win.ws } }
            Loader { active: slot.path === "" || !slot.own && pic.status === Image.Error; anchors.fill: parent; sourceComponent: Dots {} }
            Image {
                id: pic
                anchors.fill: parent; asynchronous: true; cache: true; source: Wall.url(slot.path); sourceSize: Qt.size(win.width, win.height); smooth: true
                fillMode: Settings.v.wall_fill === "fit" ? Image.PreserveAspectFit : Settings.v.wall_fill === "stretch" ? Image.Stretch : Image.PreserveAspectCrop
            }
        }
        Slot { id: a; path: win._a; visible: win._onA || turn.running }
        Slot { id: b; path: win._b; visible: !win._onA || turn.running }
        ShaderEffectSource { id: sa; sourceItem: turn.running ? (win._onA ? a : b) : null; live: false; hideSource: turn.running; visible: false }
        ShaderEffectSource { id: sb; sourceItem: turn.running ? (win._onA ? b : a) : null; live: false; hideSource: turn.running; visible: false }
        ShaderEffect {
            visible: turn.running; anchors.fill: parent
            property var from: sa
            property var to: sb
            property real progress: win.t
            property real cell: 26
            property real square: 1 - Theme.dots.round
            property vector2d px: Qt.vector2d(width, height)
            property vector2d origin: Qt.vector2d(win.from.x, win.from.y)
            fragmentShader: Qt.resolvedUrl("../../ui/shaders/reveal.frag.qsb")
        }
        Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: Wall.kind === "dots" ? 0 : Settings.v.wall_dim; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
    }
    // Затемнение поверх живых обоев
    LazyLoader {
        active: Engine.showing && Settings.v.wall_dim > 0
        PanelWindow {
            screen: root.modelData
            WlrLayershell.namespace: "tacto-wall-dim"
            WlrLayershell.layer: WlrLayer.Background
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.clear; mask: Region {}
            Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: Settings.v.wall_dim }
        }
    }
    component Dots: DotField {
        id: field
        readonly property var ws: Hyprland.monitorFor(root.modelData)?.activeWorkspace ?? null
        property int last: 0
        onWsChanged: { if (!ws) return; const x = ws.id > last ? 0 : width; last = ws.id; if (!Hypr.tiled(ws)) wave(x, height * 0.5); }
    }
}
