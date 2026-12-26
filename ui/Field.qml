import QtQuick
import qs.core

// Поле ввода. Подсказка отъезжает, каретка красная.
Item {
    id: root
    property alias text: edit.text
    property alias input: edit
    property string hint: ""
    property string icon: ""
    property bool secret: false
    property bool ownEscape: false   // Esc обрабатывает только onCanceled
    property real thick: 40
    property color color: Theme.control
    property color lineColor: edit.activeFocus ? Theme.text2 : Theme.clear
    signal edited(string text)
    signal accepted(string text)
    signal canceled()
    Component.onCompleted: Glitch.guard(root)
    Component.onDestruction: Glitch.unguard(root)
    implicitWidth: 260; implicitHeight: thick
    function focusInput() { edit.forceActiveFocus(); }
    function shake() { sh.value = 0; sh.kick(900); Sfx.play("error"); }
    Spring { id: sh; to: 0; kind: ({ k: 1400, z: 0.16 }); eps: 0.05 }
    Rectangle {
        anchors.fill: parent
        transform: Translate { x: sh.value }
        radius: Theme.pill(root.thick)
        color: area.containsMouse || edit.activeFocus ? Theme.mix(root.color, Theme.text, 0.05) : root.color
        border.width: Theme.lineW; border.color: root.lineColor
        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        Behavior on border.color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        Coat { sunk: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onPressed: { Ui.keyboard = false; root.focusInput(); Sfx.play("tick"); } }
        Icon { id: ic; visible: root.icon !== ""; name: root.icon; size: root.thick * 0.46; x: root.thick * 0.36; anchors.verticalCenter: parent.verticalCenter; color: edit.activeFocus ? Theme.text : Theme.text2 }
        Item {
            anchors { left: ic.visible ? ic.right : parent.left; leftMargin: ic.visible ? Theme.s + 2 : root.thick * 0.42; right: parent.right; rightMargin: root.thick * 0.42; top: parent.top; bottom: parent.bottom }
            clip: true
            Txt {
                text: root.hint; faint: true; width: parent.width; anchors.verticalCenter: parent.verticalCenter
                opacity: edit.text === "" ? 1 : 0
                transform: Translate { x: edit.text === "" ? 0 : 14; Behavior on x { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
                Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
            }
            TextInput {
                id: edit
                width: parent.width; anchors.verticalCenter: parent.verticalCenter
                color: Theme.text; selectionColor: Theme.accent; selectedTextColor: Theme.inkAccent
                font.family: Theme.fontUi; font.weight: Theme.heft(Theme.fontUi, Theme.thin); font.variableAxes: Theme.axes(Theme.fontUi, Theme.thin); font.pixelSize: Theme.tM
                echoMode: root.secret ? TextInput.Password : TextInput.Normal
                selectByMouse: true; activeFocusOnTab: true
                onTextEdited: root.edited(text)
                onAccepted: root.accepted(text)
                Keys.onEscapePressed: e => { root.canceled(); e.accepted = root.ownEscape; }
                cursorDelegate: Rectangle { width: 2; radius: 1; color: Theme.accent; visible: edit.activeFocus }
            }
        }
    }
}
