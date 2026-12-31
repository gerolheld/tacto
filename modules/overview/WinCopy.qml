import QtQuick
import QtQuick.Effects
import qs.core
import qs.ui
import qs.services

// Окно в обзоре. Вылетает с настоящего места, показывает живую копию, значок с подписью и крестик.
// Выбранное выходит вперёд: крупнее, со свечением, подпись раскрыта, остальные приглушены. Рамок нет.
Item {
    id: root
    required property var host            // Page.qml
    required property var win            // окно Hyprland
    property var goal: null              // куда лечь: { x, y, w, h }
    property bool out: false             // окно не подходит под поиск или стол ушёл
    readonly property var ipc: win?.lastIpcObject ?? ({})
    readonly property var real: host.realOf(win)
    readonly property bool sel: Survey.sel === (win?.address ?? "") && host.k > 0.5
    readonly property bool held: Survey.carry === win
    readonly property var pic: host.view(win)
    readonly property real k: host.k
    function target(r) { return [r.x + r.w / 2, r.y + r.h / 2, r.w / Math.max(1, real.w)]; }
    // Начать полёт отсюда. Без места окно сразу там, где должно лежать
    function begin(r) { fly.jump(target(r ?? goal ?? real)); }
    function go_() { fly.go(); }
    function realOf_() { return real; }

    Flight { id: fly; kind: Survey.open ? Motion.spring(230, 0.84) : Motion.spring(330, 1); to: root.target(root.goal ?? root.real); onRunningChanged: root.host.flying += running ? 1 : -1; Component.onDestruction: if (running) root.host.flying-- }
    readonly property bool moving: fly.running
    width: real.w * fly.at[2]; height: real.h * fly.at[2]; x: fly.at[0] - width / 2; y: fly.at[1] - height / 2
    opacity: held ? 0 : out ? 0 : 1
    Behavior on opacity { enabled: !root.held; NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
    visible: held || opacity > 0.01        // спрятанный элемент теряет мышь, и перенос обрывается

    Item {
        id: body
        anchors.fill: parent
        scale: 1 + lift.value * 0.05 - (area.pressed ? 0.02 : 0)
        Behavior on scale { enabled: area.pressed; NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        Spring { id: lift; to: root.sel ? 1 : area.containsMouse ? 0.4 : 0; kind: Motion.snap; eps: 0.004 }
        Spring { id: dusk; to: root.host.k > 0.5 && !root.sel && !area.containsMouse && Survey.sel !== "" ? 0.38 : 0; kind: Motion.snap; eps: 0.004 }
        RectangularShadow { // тень у всех, у выбранного свечение цветом темы
            anchors.fill: parent; radius: root.round; blur: 26 + 26 * lift.value; spread: 3 * lift.value; offset.y: 8 * (1 - lift.value)
            color: Theme.mix(Theme.alpha(Survey.shade, 0.45), Theme.alpha(Survey.glow, 0.75), Math.max(0, Math.min(1, lift.value))); opacity: root.k; visible: opacity > 0.01
        }
        Rectangle { // пока картинки нет: значок программы
            anchors.fill: parent; visible: !(root.pic?.hasContent ?? false); radius: root.round; color: Theme.card; border.width: Theme.lineW; border.color: Theme.line; opacity: root.k
            AppIcon { anchors.centerIn: parent; cls: root.ipc.class ?? ""; size: Math.min(72, root.height * 0.4) }
            Row {
                visible: Gamebar.hushed(root.win) && root.width > 190; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + Math.min(72, root.height * 0.4) / 2 + Theme.s; spacing: 6
                Icon { name: "eyeOff"; size: 15; color: Theme.text2; accent: false; anchors.verticalCenter: parent.verticalCenter }
                Txt { text: L.t("Скрыто от показа"); dim: true; font.pixelSize: Theme.tS }
            }
        }
        WinPic {
            anchors.fill: parent; visible: root.pic?.hasContent ?? false; of: root.pic; radius: root.round; fade: Math.max(0, dusk.value) * root.k; rim: root.rimReal * (1 - root.k) + Theme.lineW * root.k
            line: Theme.mix(Hypr.active === root.win ? HyprConf.rimOn : HyprConf.rimOff, Theme.line, root.k)
            opacity: root.k + (1 - root.k) * ((root.ipc.fullscreen ?? 0) >= 2 ? 1 : Hypr.active === root.win ? Settings.v.win_activeOpacity : Settings.v.win_inactiveOpacity)
        }
    }
    readonly property bool bare: (ipc.fullscreen ?? 0) >= 2
    readonly property real rimReal: bare ? 0 : Settings.v.win_border
    // Скругление перетекает от настоящего к мелкому
    readonly property real round: (bare ? 0 : Settings.v.win_rounding) * (1 - k) + Math.min(Theme.radiusM, 16) * k

    Rectangle { // значок на нижнем крае. У выбранного, под мышью и в поиске раскрывается в подпись
        id: tag
        readonly property bool wide: root.sel || Survey.seeking || area.containsMouse
        readonly property real full: ai.width + 8 + name.width + 24
        Spring { id: open_; to: tag.wide ? 1 : 0; kind: Motion.snap; eps: 0.004; Component.onCompleted: jump(to) }
        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * (1 + lift.value * 0.025) - height / 2; clip: true
        height: 36 + 4 * lift.value; width: Math.max(height, height + (full - height) * open_.value); radius: Theme.pill(height); color: root.sel ? Theme.solid : Theme.panel; opacity: Math.max(0, root.k * 2 - 1) * (root.goal ? 1 : 0); visible: opacity > 0.01
        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        AppIcon { id: ai; cls: root.ipc.class ?? ""; size: 22; color: name.color; anchors.verticalCenter: parent.verticalCenter; x: (tag.height - width) / 2 + (12 - (tag.height - width) / 2) * Math.min(1, open_.value) }
        Txt { id: name; x: ai.x + ai.width + 8; text: root.win ? Survey.title(root.win) : ""; width: Math.min(implicitWidth, Math.max(root.sel ? 190 : 90, root.width - 70)); font.pixelSize: Theme.tM; color: root.sel ? Theme.inkSolid : Theme.text; opacity: Math.max(0, Math.min(1, open_.value * 1.6 - 0.6)); anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
        id: area
        anchors.fill: parent; enabled: Survey.open && !root.out; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor; preventStealing: true
        property point a: Qt.point(0, 0)
        onContainsMouseChanged: root.host.hover(root.win, containsMouse)
        onPositionChanged: e => { if (pressed && pressedButtons & Qt.LeftButton) { if (!root.held && Math.hypot(e.x - a.x, e.y - a.y) > 9) root.host.lift(root.win, Qt.rect(root.x, root.y, root.width, root.height)); if (root.held) root.host.lead(mapToItem(root.host, e.x, e.y)); } else if (root.host.awake) Survey.sel = root.win.address; }
        onPressed: e => { a = Qt.point(e.x, e.y); Ui.keyboard = false; if (e.button === Qt.LeftButton) Sfx.play("press", 0, root); }
        onReleased: if (root.held) root.host.release()
        onCanceled: if (root.held) root.host.release()
        onClicked: e => { if (root.host.justDropped) return; if (e.button === Qt.MiddleButton) Survey.shutWindow(root.win); else Survey.pick(root.win); }
        onWheel: w => root.host.wheel(w)
    }
    Btn {
        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: -10; size: 30; icon: "close"; look: "solid"; focusable: false
        readonly property bool on: Survey.open && root.k > 0.8 && !root.out && (area.containsMouse || hovered)
        scale: on ? 1 : 0; visible: scale > 0.01; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
        onClicked: Survey.shutWindow(root.win)
    }
}
