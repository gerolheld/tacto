import QtQuick
import qs.core
import qs.ui

// Сочетание клавишами. Новая клавиша выпрыгивает, если смена произошла на глазах.
Row {
    id: root
    property var caps: []
    property bool hot: false       // занято ещё кем-то
    property bool big: false
    property bool live: false      // первое появление без прыжка
    property string empty: ""
    spacing: big ? 7 : 5
    Component.onCompleted: live = true
    Txt { visible: root.caps.length === 0 && root.empty !== ""; height: root.big ? 36 : 26; text: root.empty; faint: true; font.pixelSize: Theme.tS }
    Repeater {
        model: root.caps
        Rectangle {
            id: cap
            required property string modelData
            required property int index
            height: root.big ? 36 : 26; width: Math.max(height + 2, t.implicitWidth + (root.big ? 24 : 16)); radius: Theme.radiusS * 0.8
            color: root.big ? Theme.raised : Theme.control
            border.width: root.hot ? Theme.lineW : 0; border.color: Theme.warn
            scale: 0.6 + 0.4 * pop.value; opacity: Math.min(1, Math.max(0, pop.value))
            Txt { id: t; anchors.centerIn: parent; text: L.t(cap.modelData); kind: "mono"; font.pixelSize: root.big ? Theme.tM : Theme.tS }
            Spring { id: pop; to: 1; kind: Motion.press; eps: 0.004; Component.onCompleted: if (root.live && Motion.on) start(0); else jump(1); }
        }
    }
}
