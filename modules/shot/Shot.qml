import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Снимок экрана. Экран замирает, рамка прилипает к окнам, готовый снимок улетает в угол.
Scope {
    id: root
    property string stage: ""          // pick: выбираем, done: миниатюра в углу
    property string kind: ""
    property var screen: null
    property rect cut: Qt.rect(0, 0, 0, 0)
    property string file: ""
    property int turn: 0
    property bool saved: false
    readonly property string raw: Quickshell.env("XDG_RUNTIME_DIR") + "/tacto-shot" + (Env.sandbox ? "-box" : "") + ".ppm"
    readonly property string dir: Env.sandbox ? Env.stateDir + "/shots" : Env.expand(Settings.v.shot_dir)
    // О размере окна, который меняли мышью, Hyprland не сообщает: перед выбором спрашиваем заново
    Connections { target: Ctl; function onShot(k) { Hyprland.refreshToplevels(); root.kind = k; const wait = Ctl.panel !== ""; Ctl.close(); delay.interval = wait ? Motion.ms(420) : 1; root.stage = ""; delay.restart(); } }
    Timer { id: delay; onTriggered: { root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]; grim.exec(["grim", "-t", "ppm", "-o", root.screen.name, root.raw]); } }
    Process { id: grim; onExited: code => { if (code !== 0) { Env.run(["notify-send", "-a", L.t("Снимок"), L.t("Снимок не получился"), L.t("Программа grim не ответила")]); return; } root.turn++; root.saved = false; root.stage = "pick"; if (root.kind === "screen") all.start(); } }
    Timer { id: all; interval: 60; onTriggered: root.take(Qt.rect(0, 0, root.screen.width, root.screen.height)) }
    function take(r) {
        if (r.width < 3 || r.height < 3) return;
        cut = r; file = dir + "/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".png"; stage = "done"; Sfx.play("shutter");
        const s = screen.devicePixelRatio, g = [r.width, r.height, r.x, r.y].map(v => Math.round(v * s));
        save.exec(["sh", "-c", "mkdir -p \"$1\" && magick \"$2\" -crop \"$3\" +repage \"$4\" && { [ \"$5\" = 1 ] && wl-copy --type image/png < \"$4\"; true; }", "sh", dir, raw, g[0] + "x" + g[1] + "+" + g[2] + "+" + g[3], file, Settings.v.shot_copy ? "1" : "0"]);
    }
    Process { id: save; onExited: code => { root.saved = code === 0; if (code !== 0) { root.stage = ""; Env.run(["notify-send", "-a", L.t("Снимок"), L.t("Снимок не сохранился"), L.t("Проверь папку ") + root.dir]); } } }
    LazyLoader {
        active: root.stage !== ""
        PanelWindow {
            id: win
            screen: root.screen
            WlrLayershell.namespace: "tacto-shot"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: win.pick ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.clear
            readonly property bool pick: root.stage === "pick"
            mask: Region { x: win.pick ? 0 : thumb.x; y: win.pick ? 0 : thumb.y; width: win.pick ? win.width : thumb.width; height: win.pick ? win.height : thumb.height }
            readonly property var windows: (Hyprland.monitorFor(screen)?.activeWorkspace ? Hyprland.toplevels.values.filter(t => t.workspace === Hyprland.monitorFor(screen).activeWorkspace && t.lastIpcObject?.at) : []).map(t => { const o = t.lastIpcObject, m = Hyprland.monitorFor(screen); return { r: Qt.rect(o.at[0] - m.x, o.at[1] - m.y, o.size[0], o.size[1]), top: o.floating ? 1 : 0, n: o.focusHistoryID }; }).sort((a, b) => b.top - a.top || a.n - b.n)
            property rect goal: Qt.rect(0, 0, width, height)
            property bool drawn: false
            property point a: Qt.point(0, 0)
            function under(x, y) { const w = windows.find(w => x >= w.r.x && y >= w.r.y && x < w.r.x + w.r.width && y < w.r.y + w.r.height); return w ? w.r : Qt.rect(0, 0, width, height); }
            Image { visible: win.pick; anchors.fill: parent; source: "file://" + root.raw + "?" + root.turn; cache: false; asynchronous: false }
            Item {
                id: frame
                visible: win.pick
                readonly property real l: win.drawn ? win.goal.x : fx.value
                readonly property real t: win.drawn ? win.goal.y : fy.value
                readonly property real r: win.drawn ? win.goal.x + win.goal.width : fr.value
                readonly property real b: win.drawn ? win.goal.y + win.goal.height : fb.value
                anchors.fill: parent
                Spring { id: fx; kind: Motion.snap; to: win.goal.x; eps: 0.2 }
                Spring { id: fy; kind: Motion.snap; to: win.goal.y; eps: 0.2 }
                Spring { id: fr; kind: Motion.snap; to: win.goal.x + win.goal.width; eps: 0.2 }
                Spring { id: fb; kind: Motion.snap; to: win.goal.y + win.goal.height; eps: 0.2 }
                Spring { id: sh; to: 0; eps: 0.005; Component.onCompleted: { start(0); to = 1; } }
                component Shade: Rectangle { color: Theme.scrim; opacity: sh.value * 0.9 }
                Shade { width: parent.width; height: Math.max(0, frame.t) }
                Shade { y: frame.b; width: parent.width; height: Math.max(0, parent.height - y) }
                Shade { y: Math.max(0, frame.t); width: Math.max(0, frame.l); height: Math.max(0, frame.b - frame.t) }
                Shade { x: frame.r; y: Math.max(0, frame.t); width: Math.max(0, parent.width - x); height: Math.max(0, frame.b - frame.t) }
                Rectangle { x: frame.l; y: frame.t; width: frame.r - frame.l; height: frame.b - frame.t; color: Theme.clear; border.width: Theme.focusW; border.color: Theme.text }
                Repeater { model: 4; Rectangle { required property int index; width: 12; height: 12; radius: Theme.pill(12); color: Theme.accent; x: (index % 2 ? frame.r : frame.l) - 6; y: (index > 1 ? frame.b : frame.t) - 6 } }
                Rectangle {
                    width: size.implicitWidth + 24; height: 34; radius: Theme.pill(34); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                    x: Math.max(8, Math.min(win.width - width - 8, (frame.l + frame.r - width) / 2)); y: frame.b + 12 + height < win.height ? frame.b + 12 : frame.b - height - 12
                    Glass {}
                    Txt { id: size; anchors.centerIn: parent; kind: "mono"; text: Math.round(frame.r - frame.l) + " × " + Math.round(frame.b - frame.t) }
                }
            }
            MouseArea {
                anchors.fill: parent; enabled: win.pick; hoverEnabled: true; cursorShape: win.pick ? Qt.CrossCursor : Qt.ArrowCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                onPressed: e => { if (e.button === Qt.RightButton) { root.stage = ""; return; } win.a = Qt.point(e.x, e.y); }
                onPositionChanged: e => {
                    if (pressed && (win.drawn || Math.abs(e.x - win.a.x) + Math.abs(e.y - win.a.y) > 6)) { win.drawn = true; win.goal = Qt.rect(Math.min(win.a.x, e.x), Math.min(win.a.y, e.y), Math.abs(e.x - win.a.x), Math.abs(e.y - win.a.y)); }
                    else if (!pressed) { const u = win.under(e.x, e.y); if (u !== win.goal) win.goal = u; }
                }
                onReleased: e => { if (e.button === Qt.LeftButton && win.pick) root.take(win.goal); }
            }
            Item {
                focus: win.pick
                Keys.onEscapePressed: root.stage = ""
                Keys.onReturnPressed: root.take(win.goal)
                Keys.onSpacePressed: root.take(Qt.rect(0, 0, win.width, win.height))
            }
            // Вспышка и миниатюра
            Rectangle { id: flash; anchors.fill: parent; color: Theme.solid; opacity: 0; visible: opacity > 0; NumberAnimation on opacity { running: !win.pick; from: 0.55; to: 0; duration: Motion.ms(Motion.slowMs) } }
            Swipe {
                id: thumb
                readonly property real big: Math.min(300 / Math.max(1, root.cut.width), 220 / Math.max(1, root.cut.height), 1)
                readonly property real tw: Math.max(190, root.cut.width * big)
                readonly property real th: Math.max(80, root.cut.height * big)
                visible: !win.pick; side: 1; both: false
                x: mx.value; y: my.value; width: mw.value; height: mh.value
                onSwiped: root.stage = ""
                Spring { id: mx; to: win.width - thumb.tw - 24; eps: 0.2 }
                Spring { id: my; to: win.height - thumb.th - 72; eps: 0.2 }
                Spring { id: mw; to: thumb.tw; eps: 0.2 }
                Spring { id: mh; to: thumb.th + 48; eps: 0.2 }
                Connections { target: root; function onStageChanged() { if (root.stage !== "done") return; mx.start(root.cut.x); my.start(root.cut.y); mw.start(root.cut.width); mh.start(root.cut.height); life.left = 6000; } }
                Timer { id: life; property int left: 6000; interval: 100; repeat: true; running: !win.pick && !thumb.hovered && !thumb.gone; onTriggered: { left -= 100; if (left <= 0) thumb.leave(1); } }
                Card {
                    width: thumb.width; height: thumb.height; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                    Item {
                        x: 6; y: 6; width: parent.width - 12; height: parent.height - 54 * Math.min(1, thumb.width < root.cut.width * 0.98 || mw.settled() ? 1 : 0) - 6; clip: true
                        Image { anchors.fill: parent; source: root.stage === "done" ? "file://" + root.raw + "?" + root.turn : ""; sourceClipRect: { const s = root.screen?.devicePixelRatio ?? 1; return Qt.rect(root.cut.x * s, root.cut.y * s, root.cut.width * s, root.cut.height * s); } fillMode: Image.PreserveAspectFit; cache: false }
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 45; spacing: 6; enabled: root.saved; opacity: root.saved ? 1 : 0.4
                        Btn { icon: "copy"; size: 36; look: "ghost"; onClicked: { Env.run(["sh", "-c", "wl-copy --type image/png < \"$0\"", root.file]); thumb.leave(1); } }
                        Btn { icon: "edit"; size: 36; look: "ghost"; onClicked: { Env.run(["swappy", "-f", root.file, "-o", root.file]); thumb.leave(1); } }
                        Btn { icon: "folder"; size: 36; look: "ghost"; onClicked: { Env.run(["xdg-open", root.dir]); thumb.leave(1); } }
                        Btn { icon: "trash"; size: 36; look: "ghost"; onClicked: { Env.run(["rm", "--", root.file]); thumb.leave(1); } }
                    }
                }
            }
        }
    }
}
