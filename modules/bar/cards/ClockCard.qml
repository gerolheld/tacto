import QtQuick
import Quickshell
import qs.core
import qs.ui

Column {
    property var bar
    property var pop
    width: 264; spacing: Theme.s
    SystemClock { id: clock; precision: SystemClock.Seconds }
    DotText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "HH:mm:ss"); cell: 5.4; redChars: ":" }
    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: L.cap(L.full(clock.date)); dim: true }
    Month { anchors.horizontalCenter: parent.horizontalCenter; cell: 36; today: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate()) }
}
