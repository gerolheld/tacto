import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Дела. Список лежит в настройках, а не в виджете: смена раскладки его не сотрёт.
Widget {
    id: root
    readonly property bool sample: demo && Settings.v.todo_list.length === 0
    readonly property var list: sample ? [{ id: 1, t: L.t("Купить лампу") }, { id: 2, t: L.t("Ответить Максу") }, { id: 3, t: L.t("Полить цветы") }] : Settings.v.todo_list
    readonly property string day: Qt.formatDate(new Date(), "yyyy-MM-dd")
    readonly property var done: Settings.v.todo_done.d === day ? Settings.v.todo_done.l : []
    readonly property real pad: mat === "air" ? 0 : Theme.l
    property int fresh: -1
    property bool ready: false
    Component.onCompleted: ready = true
    function add(t) { t = t.trim(); if (!t) return; const id = Date.now(); fresh = id; Settings.set("todo.list", Settings.v.todo_list.concat([{ id: id, t: t }])); Sfx.play("drop"); toEnd.start(); }
    function finish(id) { const it = Settings.v.todo_list.find(x => x.id === id); if (!it) return; Settings.set("todo.list", Settings.v.todo_list.filter(x => x.id !== id)); Settings.set("todo.done", { d: Qt.formatDate(new Date(), "yyyy-MM-dd"), l: done.concat([it]).slice(-50) }); }
    function back() { const it = done[done.length - 1]; if (!it) return; fresh = it.id; Settings.set("todo.done", { d: day, l: done.slice(0, -1) }); Settings.set("todo.list", Settings.v.todo_list.concat([it])); Sfx.play("release"); toEnd.start(); }
    Timer { id: toEnd; interval: 60; onTriggered: fl.contentY = Math.max(0, fl.contentHeight - fl.height) }
    // Строка привязана к своему делу, а не к номеру: иначе уходящее дело пересоздаёт соседей, и второй щелчок подряд теряется
    readonly property var ids: list.map(x => x.id)
    Flickable {
        id: fl
        x: root.pad; y: root.pad; width: parent.width - root.pad * 2; height: parent.height - root.pad * 2 - foot.height - 4; contentHeight: col.height; clip: true; boundsBehavior: Flickable.DragOverBounds; interactive: contentHeight > height
        Behavior on contentY { enabled: !fl.moving; NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
        Column {
            id: col
            width: parent.width
            Repeater {
                model: ScriptModel { values: root.ids }
                Item {
                    id: row
                    required property var modelData
                    readonly property var it: root.list.find(x => x.id === modelData) ?? ({ id: 0, t: "" })
                    property bool gone: false
                    property real open: 1
                    // Строка переходит к другому делу, когда соседнее ушло: она снова целая
                    readonly property var key: it.id
                    onKeyChanged: { gone = false; strike.jump(0); open = 1; if (root.ready && key === root.fresh) born.restart(); }
                    Component.onCompleted: if (root.ready && key === root.fresh) born.restart()
                    NumberAnimation { id: born; target: row; property: "open"; from: 0; to: 1; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack }
                    width: col.width; height: (Math.max(32, txt.implicitHeight + 12)) * Math.max(0, open); opacity: Math.min(1, open * 1.4)
                    function hit() { if (gone || root.sample) return; gone = true; Sfx.play("on"); strike.to = 1; go.restart(); }
                    Spring { id: strike; kind: Motion.snap; eps: 0.004 }
                    SequentialAnimation {
                        id: go
                        PauseAnimation { duration: Motion.ms(230) } // тема:ok
                        ScriptAction { script: dust.fly() }
                        NumberAnimation { target: txt; property: "opacity"; to: 0; duration: Motion.ms(Motion.fastMs) }
                        PauseAnimation { duration: Motion.ms(260) } // тема:ok
                        NumberAnimation { target: row; property: "open"; to: 0; duration: Motion.ms(Motion.normalMs); easing.type: Easing.InOutCubic }
                        ScriptAction { script: { const id = row.it.id; strike.to = 0; txt.opacity = 1; row.gone = false; row.open = 1; root.finish(id); } }
                    }
                    Rectangle {
                        id: box
                        width: 18; height: 18; radius: width * (0.16 + 0.34 * Theme.dots.round); y: 7; color: Theme.clear; border.width: 1.5; border.color: Theme.alpha(root.ink, area.containsMouse || row.gone ? 0.9 : 0.45); scale: area.pressed ? 0.82 : 1
                        Behavior on border.color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
                        Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: width * (0.1 + 0.4 * Theme.dots.round); color: root.mark; scale: row.gone ? 1 : area.containsMouse ? 0.45 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                    }
                    Txt { id: txt; x: 28; y: 6; width: parent.width - x; text: row.it.t; color: root.ink; wrapMode: Text.Wrap; verticalAlignment: Text.AlignTop; font.pixelSize: Theme.tM; maximumLineCount: 4; elide: Text.ElideRight }
                    Rectangle { x: 28; y: 15; height: 1.5; width: Math.min(txt.implicitWidth, txt.width) * strike.value; color: root.mark; opacity: txt.opacity; visible: strike.value > 0.01 }
                    Dust { id: dust; x: 28; y: 4; width: Math.min(txt.implicitWidth, txt.width); height: 20; color: root.ink; amount: Math.max(14, Math.min(60, Math.round(width / 5))) }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.hit() }
                }
            }
        }
    }
    Txt { x: root.pad; y: root.pad + 5; visible: opacity > 0.01; opacity: root.list.length ? 0 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } color: root.ink2; text: root.done.length ? L.t("Всё сделано") : L.t("Дел нет") }
    Item {
        id: foot
        x: root.pad; width: parent.width - root.pad * 2; height: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: root.pad
        Icon { id: plus; name: "plus"; size: 16; x: 1; color: ed.activeFocus ? root.mark : root.ink2; accent: false; anchors.verticalCenter: parent.verticalCenter; rotation: ed.activeFocus ? 90 : 0; Behavior on rotation { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
        TextInput {
            id: ed
            readonly property bool front: Window.active
            x: 28; width: parent.width - x - (undo.opacity > 0 ? undo.width + Theme.s : 0); height: parent.height; verticalAlignment: TextInput.AlignVCenter; clip: true; enabled: !root.sample
            color: root.ink; selectionColor: root.mark; selectedTextColor: root.mat === "red" ? Theme.accent : Theme.inkAccent; font.family: Theme.fontUi; font.weight: Theme.heft(Theme.fontUi, Theme.thin); font.variableAxes: Theme.axes(Theme.fontUi, Theme.thin); font.pixelSize: Theme.tM; selectByMouse: true; maximumLength: 300
            Component.onCompleted: Glitch.guard(foot)
            Component.onDestruction: { Glitch.unguard(foot); if (activeFocus) Widgets.typing--; }
            onActiveFocusChanged: Widgets.typing += activeFocus ? 1 : -1
            onFrontChanged: if (!front) focus = false      // поле с фокусом роняет Quickshell при выходе
            onAccepted: { root.add(text); text = ""; }
            Keys.onEscapePressed: { text = ""; focus = false; }
            cursorDelegate: Rectangle { width: 2; color: root.mark; visible: ed.activeFocus }
            Txt { anchors.fill: parent; text: L.t("Новое дело"); color: root.ink3; opacity: ed.text === "" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
        }
        Rectangle { y: parent.height - 1; height: Theme.lineW; color: root.mark; x: 28; width: (parent.width - 28) * line.value; Spring { id: line; kind: Motion.snap; to: ed.activeFocus ? 1 : 0; eps: 0.004 } }
        TactileSurface {
            id: undo
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; height: 26; width: n.implicitWidth + 30; radius: Theme.pill(26); color: Theme.clear; rippleColor: root.ink; visible: opacity > 0.01; opacity: root.done.length && !ed.activeFocus ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
            onClicked: root.back()
            Icon { x: 6; anchors.verticalCenter: parent.verticalCenter; size: 14; name: undo.hovered ? "undo" : "check"; color: root.ink2; accent: false }
            Txt { id: n; x: 23; anchors.verticalCenter: parent.verticalCenter; kind: "mono"; color: root.ink2; font.pixelSize: Theme.tS; text: root.done.length }
        }
    }
}
