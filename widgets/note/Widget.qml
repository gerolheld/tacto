import QtQuick
import qs.core
import qs.ui
import qs.services

Widget {
    id: root
    readonly property bool keys: ed.activeFocus
    onKeysChanged: Widgets.typing += keys ? 1 : -1
    Component.onDestruction: if (keys) Widgets.typing--
    Flickable {
        id: fl
        anchors.fill: parent; anchors.margins: Theme.l; contentHeight: ed.height; clip: true; boundsBehavior: Flickable.DragOverBounds
        TextEdit {
            id: ed
            Component.onCompleted: Glitch.guard(ed)
            Component.onDestruction: Glitch.unguard(ed)
            width: fl.width; height: Math.max(implicitHeight, fl.height); text: root.o.text || ""; color: root.ink; selectionColor: root.mark; selectedTextColor: root.mat === "red" ? Theme.accent : Theme.inkAccent
            font.family: Theme.fontUi; font.weight: Theme.heft(Theme.fontUi, Theme.thin); font.variableAxes: Theme.axes(Theme.fontUi, Theme.thin); font.pixelSize: Theme.tL; wrapMode: TextEdit.Wrap; selectByMouse: true
            onTextChanged: if (activeFocus) keep.restart()
            onActiveFocusChanged: if (!activeFocus && text !== (root.o.text || "")) root.save("text", text)
            Keys.onEscapePressed: focus = false
            readonly property bool front: Window.active
            onFrontChanged: if (!front) focus = false      // поле с фокусом роняет Quickshell при выходе
            cursorDelegate: Rectangle { width: 2; color: root.mark; visible: ed.activeFocus }
            Timer { id: keep; interval: 700; onTriggered: root.save("text", ed.text) }
        }
    }
    Txt { anchors.fill: fl; verticalAlignment: Text.AlignTop; text: L.t("Запиши что-нибудь"); color: Theme.alpha(root.ink, 0.4); font.pixelSize: Theme.tL; opacity: ed.text === "" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
}
