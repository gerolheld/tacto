import QtQuick
import Quickshell
import qs.core
import qs.ui

// Часы и минуты друг под другом, а у лежачей панели в строку.
Grid {
    id: root
    property bool flat: false
    columns: flat ? 3 : 1; verticalItemAlignment: Grid.AlignVCenter
    property real px: Theme.tS
    property color ink: Theme.text
    property color ink2: ink
    spacing: flat ? 0 : -1
    SystemClock { id: clock; precision: SystemClock.Minutes }
    component Two: Item {
        id: two
        property string text: ""
        property color tint: root.ink
        width: root.px * (root.flat ? 1.24 : 1.5); height: Math.round(root.px * 1.22)
        SwapTxt { anchors.fill: parent; align: Text.AlignHCenter; text: two.text; kind: "mono"; strong: true; pixelSize: root.px; color: two.tint }
    }
    Two { text: Qt.formatTime(clock.date, "HH") }
    Txt { visible: root.flat; text: ":"; kind: "mono"; font.pixelSize: root.px; color: root.ink2 }
    Two { text: Qt.formatTime(clock.date, "mm"); tint: root.ink2 }
}
