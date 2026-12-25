import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.ui
import qs.services
import "../../services/keys.js" as K

// Ловит новое сочетание. Пока ждёт, Hyprland отдаёт сюда все клавиши, даже занятые.
Item {
    id: root
    property string rid: ""
    readonly property var b: Binds.rows[rid] ?? null
    readonly property bool catching: box.activeFocus && box.Window.active
    property int held: 0            // какие из Super, Ctrl, Alt, Shift нажаты
    property var trial: null        // { mask, code }: нажато, но занято или с оговоркой
    property var found: null
    signal done()
    implicitHeight: col.height + Theme.m
    Component.onCompleted: box.forceActiveFocus()
    onCatchingChanged: if (!catching) held = 0
    function tryKey(mask, code) {
        const c = Binds.check(rid, mask, code); trial = { mask: mask, code: code }; found = c;
        if (c.same) done();
        else if (c.why) { sh.value = 0; sh.kick(900); Sfx.play("error"); }
        else if (c.busy.length || c.soft) Sfx.play("tick");
        else put(false);
    }
    function put(swap) { if (Binds.assign(rid, trial.mask, trial.code, swap)) { Sfx.play("release"); done(); } }

    ShortcutInhibitor { window: root.QsWindow.window; enabled: root.catching }
    Column {
        id: col
        width: parent.width; spacing: Theme.s
        Rectangle {
            id: box
            width: parent.width; height: 60; radius: Theme.radiusM; color: Theme.control
            border.width: Theme.focusW; border.color: root.catching ? Theme.accent : Theme.clear
            Behavior on border.color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            transform: Translate { x: sh.value }
            Spring { id: sh; to: 0; kind: ({ k: 1400, z: 0.16 }); eps: 0.05 }
            Keys.onPressed: e => {
                e.accepted = true; if (e.isAutoRepeat) return;
                const m = K.modOf(e.nativeScanCode);
                if (m) { root.held |= m; root.trial = null; root.found = null; return; }
                const mask = K.fromQt(e.modifiers);
                if (e.key === Qt.Key_Escape && !mask) root.done(); else root.tryKey(mask, e.nativeScanCode);
            }
            Keys.onReleased: e => { e.accepted = true; root.held &= ~K.modOf(e.nativeScanCode); }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: box.forceActiveFocus() }
            KeyCaps { id: shown; live: true; big: true; x: Theme.m; anchors.verticalCenter: parent.verticalCenter; caps: root.trial ? K.caps(K.make(root.trial.mask, "code:" + root.trial.code), root.b?.series && !root.found?.why) : K.modCaps(root.held) }
            Txt {
                x: Theme.m + (shown.caps.length ? shown.width + Theme.m : 0); anchors.verticalCenter: parent.verticalCenter; dim: true
                Behavior on x { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutCubic } }
                visible: !root.trial
                text: !root.catching ? L.t("Щёлкни сюда и нажми новое сочетание") : root.held ? "…" : root.b?.series ? L.t("Нажми Super, Ctrl или Alt вместе с любой цифрой") : L.t("Нажми новое сочетание")
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
                Btn { visible: (root.b?.caps.length ?? 0) > 0; size: 34; look: "ghost"; icon: "trash"; text: L.t("Убрать"); onClicked: { Binds.clear(root.rid); root.done(); } }
                Btn { size: 34; look: "ghost"; icon: "close"; onClicked: root.done() }
            }
        }
        // Почему нельзя или кто уже занял
        Row {
            width: parent.width; spacing: Theme.s; visible: note.text !== ""
            Txt {
                id: note
                width: parent.width - acts.width - Theme.s; height: Math.max(34, implicitHeight); leftPadding: Theme.s; wrapMode: Text.Wrap; color: Theme.warn; font.pixelSize: Theme.tS
                text: !root.found ? "" : root.found.why || [root.found.busy.length ? L.t("Уже занято: ") + Binds.names(root.found.busy) : "", root.found.soft].filter(s => s).join(". ")
            }
            Row {
                id: acts
                spacing: Theme.s; visible: !!root.found && !root.found.why
                Btn { visible: root.found?.swap ?? false; size: 34; text: L.t("Поменять местами"); onClicked: root.put(true) }
                Btn { size: 34; look: "solid"; text: root.found?.busy.length ? L.t("Забрать") : L.t("Всё равно назначить"); onClicked: root.put(false) }
            }
        }
        Txt { visible: text !== ""; width: parent.width; leftPadding: Theme.s; text: root.b?.cmd ? L.t("Команда: ") + root.b.cmd : ""; faint: true; font.pixelSize: Theme.tS }
    }
}
