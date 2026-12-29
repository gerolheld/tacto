import QtQuick
import qs.core

// Свой сохранённый набор. Щелчок ставит, правая кнопка спрашивает «Удалить?», удаляет второй щелчок. Увели мышь: передумали.
Btn {
    id: root
    property string name: ""
    property bool now: false         // стоит сейчас
    property bool asking: false
    signal use()
    signal forget()
    text: asking ? L.t("Удалить?") : L.t(name); icon: asking ? "close" : ""; look: asking ? "accent" : now ? "solid" : "plain"
    onClicked: if (asking) { asking = false; forget(); } else use()
    onSecondary: { asking = !asking; Sfx.play("tick"); }
    mouse.onContainsMouseChanged: if (!mouse.containsMouse) back.restart(); else back.stop()
    Timer { id: back; interval: 600; onTriggered: root.asking = false }
    Behavior on implicitWidth { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
}
