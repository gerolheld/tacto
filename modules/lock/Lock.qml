import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.core
import qs.ui
import qs.services
import "../wall"

// Экран блокировки. Пароль проверяет PAM, буквы превращаются в точки.
Scope {
    id: root
    property string pass: ""
    property string say: ""
    property bool wrong: false
    property bool leaving: false
    readonly property bool busy: pam.active
    signal nope()
    // Метка на случай падения: перезапущенная оболочка снова закроет экран
    readonly property string mark: Env.stateDir + "/locked"
    readonly property string here: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""
    FileView { id: flag; path: root.mark; printErrors: false; blockLoading: true; onLoaded: if (root.here && text().trim() === root.here) again.running = true }
    // Без этого разрешения Hyprland не отдаст закрытый экран новому процессу
    Process { id: again; command: ["hyprctl", "eval", "hl.config({ misc = { allow_session_lock_restore = true } })"]; onExited: Ctl.locked = true }
    Connections { target: Ctl; function onLockedChanged() { root.pass = ""; root.say = ""; root.wrong = false; root.leaving = false; flag.setText(Ctl.locked ? root.here : ""); if (Ctl.locked) { Ctl.close(); Ctl.editWidgets = false; Sfx.play("close"); } } }
    function key(t) { if (leaving || busy) return; if (wrong) { clear.stop(); pass = ""; } wrong = false; say = ""; pass += t; Sfx.play("tick"); }
    function back(all) { if (busy || !pass) return; pass = all ? "" : pass.slice(0, -1); Sfx.play("tick"); }
    function check() { if (busy || leaving || !pass) return; say = ""; if (!pam.start()) fail(L.t("Проверка пароля не запустилась")); }
    function fail(t) { say = t; wrong = true; Sfx.play("error"); nope(); clear.restart(); }
    Timer { id: clear; interval: 480; onTriggered: root.pass = "" }
    Timer { id: done; interval: Math.max(1, Motion.ms(520)); onTriggered: Ctl.locked = false }
    // Свой файл PAM проверяет пароль из /etc/shadow. Записи systemd-homed и сетевые знает только системный
    property bool local: true
    Process { running: !Env.sandbox; command: ["sh", "-c", "grep -q \"^[^:]*:[^:]*:$(id -u):\" /etc/passwd"]; onExited: code => root.local = code !== 1 }
    PamContext {
        id: pam
        configDirectory: Env.sandbox ? Env.stateDir : root.local ? Env.shellDir + "/assets/pam" : "/etc/pam.d"; config: Env.sandbox || root.local ? "tacto" : "login"
        onPamMessage: if (responseRequired) respond(root.pass)
        onCompleted: r => { if (r === PamResult.Success) { root.leaving = true; Sfx.play("open"); done.start(); } else root.fail(r === PamResult.Failed ? L.t("Пароль не подошёл") : L.t("Проверка пароля сломалась. Выход через TTY: Ctrl+Alt+F3")); }
    }
    WlSessionLock {
        locked: Ctl.locked
        WlSessionLockSurface {
            id: surf
            color: Theme.base
            Item {
                id: page
                anchors.fill: parent
                readonly property real k: in_.value
                Spring { id: in_; kind: Motion.space; to: 0; eps: 0.003; Component.onCompleted: { start(0); to = Qt.binding(() => root.leaving ? 0 : 1); } }
                SystemClock { id: clock; precision: SystemClock.Minutes }
                // Фон: та же картинка, размытая, или поле точек
                DotField { id: dots; anchors.fill: parent; visible: Wall.still === ""; Timer { running: true; interval: 30; onTriggered: dots.wave(dots.width / 2, dots.height * 0.3) } Connections { target: root; function onNope() { dots.wave(dots.width / 2, box.y + 32); } function onLeavingChanged() { if (root.leaving) dots.wave(dots.width / 2, box.y + 32); } } }
                Image { id: pic; anchors.fill: parent; source: Wall.url(Wall.still); sourceSize: Qt.size(480, 270); fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false }
                Loader { id: own; active: Wall.still.startsWith("theme:"); width: 480; height: 270; visible: false; sourceComponent: Scene { width: 480; height: 270; scene: Wall.scene; paint: Wall.paint; mirror: Wall.left; layer.enabled: true } }
                MultiEffect { anchors.fill: parent; source: own.active ? own.item as Item : pic; visible: own.active || pic.status === Image.Ready; blurEnabled: true; blur: 0.9; blurMax: 40; autoPaddingEnabled: false; opacity: page.k * 0.55; scale: 1.12 - 0.08 * page.k }
                TextInput {
                    id: catcher
                    focus: true; opacity: 0; width: 1; height: 1; activeFocusOnTab: false
                    Component.onCompleted: forceActiveFocus()
                    onActiveFocusChanged: if (!activeFocus && Ctl.locked) Qt.callLater(forceActiveFocus)
                    onTextChanged: if (text) { root.key(text); text = ""; }
                    Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.check(); e.accepted = true; } else if (e.key === Qt.Key_Backspace) { root.back(!!(e.modifiers & Qt.ControlModifier)); e.accepted = true; } else if (e.key === Qt.Key_Escape) { root.back(true); e.accepted = true; } }
                }
                MouseArea { anchors.fill: parent; onPressed: catcher.forceActiveFocus() }
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.2 - (1 - page.k) * 80; spacing: Theme.xl; opacity: Math.max(0, Math.min(1, page.k * 1.4)); scale: 0.8 + 0.2 * page.k
                    DotText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "HH:mm"); redChars: ":"; cell: Math.min(17, page.width / 60) }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: L.cap(L.full(clock.date)); dim: true; font.pixelSize: Theme.tL }
                }
                Item { // поле пароля
                    id: box
                    anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.62 + (1 - page.k) * 120; width: ww.value; height: 64
                    opacity: Math.max(0, Math.min(1, page.k * 1.4))
                    transform: Translate { x: shake.value }
                    Spring { id: ww; to: Math.max(250, Math.min(24, root.pass.length) * 22 + 90); eps: 0.1; Component.onCompleted: jump(250) }
                    Spring { id: shake; kind: Motion.snap; to: 0; eps: 0.1 }
                    Connections { target: root; function onNope() { shake.jump(0); shake.kick(2200); } }
                    Rectangle { anchors.fill: parent; radius: Theme.pill(64); color: Theme.card; Coat { sunk: true } border.width: Theme.focusW; border.color: root.wrong ? Theme.warn : Theme.line; Behavior on border.color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
                    Txt { anchors.centerIn: parent; text: L.t("Введи пароль"); dim: true; opacity: root.pass ? 0 : 1; scale: root.pass ? 0.8 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
                    Row {
                        anchors.centerIn: parent; spacing: 10
                        Repeater {
                            model: Math.min(24, root.pass.length)
                            Rectangle {
                                id: dot
                                required property int index
                                width: 12; height: 12; radius: Theme.pill(12); color: root.wrong ? Theme.warn : Theme.text; scale: p.value
                                Spring { id: p; kind: Motion.space; to: 1; eps: 0.01; Component.onCompleted: { start(0); kick(9); } }
                                SequentialAnimation on y { running: root.busy; loops: Animation.Infinite; alwaysRunToEnd: true; PauseAnimation { duration: dot.index * 45 } NumberAnimation { to: -8; duration: 150; easing.type: Easing.OutQuad } NumberAnimation { to: 0; duration: 190; easing.type: Easing.InQuad } PauseAnimation { duration: 460 - Math.min(440, dot.index * 45) } } // тема:ok ритм волны, пока пароль проверяется
                            }
                        }
                    }
                }
                SwapTxt { anchors.horizontalCenter: parent.horizontalCenter; y: box.y + 78; width: 560; height: 22; align: Text.AlignHCenter; opacity: page.k; text: root.say || (Hypr.caps ? L.t("Включён Caps Lock") : ""); color: Theme.text }
                Row { // низ: раскладка, уведомления, плеер, питание
                    anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 96 + (1 - page.k) * 90; spacing: Theme.m; opacity: page.k
                    Rectangle { width: 56; height: 56; radius: Theme.pill(56); color: Theme.card; Coat {} SwapTxt { anchors.centerIn: parent; width: 40; height: 20; align: Text.AlignHCenter; text: Hypr.layout.toUpperCase().replace("US", "EN"); strong: true } }
                    Rectangle { visible: Settings.v.lock_notifs && Notifs.count > 0; width: nr.width + 36; height: 56; radius: Theme.pill(56); color: Theme.card; Coat {} Row { id: nr; anchors.centerIn: parent; spacing: 8; Icon { name: "bellDot"; size: 20; anchors.verticalCenter: parent.verticalCenter } Txt { text: String(Notifs.count); kind: "mono"; anchors.verticalCenter: parent.verticalCenter } } }
                    Rectangle {
                        visible: Settings.v.lock_media && Players.has; width: 330; height: 56; radius: Theme.pill(56); color: Theme.card; Coat {}
                        Btn { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 40; icon: Players.playing ? "pause" : "play"; look: Players.playing ? "accent" : "solid"; focusable: false; onClicked: Players.toggle() }
                        Column { x: 60; width: 200; anchors.verticalCenter: parent.verticalCenter; SwapTxt { width: 200; height: 19; text: Players.title; strong: true } SwapTxt { width: 200; height: 16; text: Players.artist; dim: true; pixelSize: Theme.tS } }
                        Btn { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: "next"; look: "ghost"; focusable: false; onClicked: Players.next() }
                    }
                    Btn { size: 56; icon: "moon"; focusable: false; onClicked: Session.run("sleep") }
                    Hold { size: 56; icon: "power"; focusable: false; onDone: Session.run("off") }
                }
            }
        }
    }
}
