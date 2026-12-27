import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Source {
    id: root
    sid: "timer"; icon: "timer"; holds: true; wideMs: 6000; strip: Countdown.progress
    on: Countdown.running || Countdown.done || Countdown.held || Countdown.left < Countdown.total
    alert: Countdown.done
    Connections { target: Countdown; function onDoneChanged() { if (Countdown.done) root.poke(); } }
    function middle() { Countdown.toggle(); }
    function turned(n) { if (!Countdown.running) { Countdown.setTotal(Countdown.total + n * 60); Sfx.play("tick"); } }
    small: Component { Row { spacing: Theme.s; leftPadding: Theme.xs; rightPadding: Theme.s; Icon { name: "timer"; size: 18; anchors.verticalCenter: parent.verticalCenter } Txt { anchors.verticalCenter: parent.verticalCenter; text: Countdown.done ? L.t("Время вышло") : Countdown.text; kind: "mono"; strong: true; dim: !Countdown.running && !Countdown.done } } }
    wide: Component { Row { spacing: Theme.m; Icon { name: "timer"; size: 26; anchors.verticalCenter: parent.verticalCenter } Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Время вышло"); strong: true; font.pixelSize: Theme.tL } Btn { text: L.t("Хватит"); look: "accent"; onClicked: Countdown.reset() } } }
    card: Component {
        Item {
            implicitWidth: 330; implicitHeight: 134
            DotText { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: Countdown.text; cell: 6.4; redChars: Countdown.running ? ":" : "" }
            DotBar { y: 64; width: parent.width; pitch: 8; value: Countdown.progress }
            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 88; spacing: Theme.s; Btn { icon: Countdown.running ? "pause" : "play"; look: "accent"; size: 42; text: Countdown.done ? L.t("Ещё раз") : Countdown.running ? L.t("Пауза") : L.t("Пуск"); onClicked: Countdown.done ? Countdown.again() : Countdown.toggle() } Btn { size: 42; icon: "refresh"; onClicked: Countdown.reset() } Btn { size: 42; text: L.t("+1 мин"); enabled: !Countdown.done; onClicked: Countdown.more(60) } }
        }
    }
}
