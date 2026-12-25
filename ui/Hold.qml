import QtQuick
import qs.core

// Кнопка для опасных действий: срабатывает, если подержать. Заполняется слева, отпустил раньше: откатывается.
TactileSurface {
    id: root
    property string icon: ""
    property string text: ""
    property real size: 38
    property int ms: 900
    property color fillColor: Theme.accent
    signal done()
    readonly property real k: fill.value
    implicitHeight: size; implicitWidth: r.implicitWidth + size * 0.9; radius: Theme.pill(size); color: Theme.control; clip: false
    Spring { id: fill; kind: Motion.gentle; to: 0; eps: 0.004 }
    NumberAnimation { id: grow; target: fill; property: "to"; from: 0; to: 1; duration: root.ms; onFinished: { root.done(); Sfx.play("release"); back.restart(); } }
    Timer { id: back; interval: 250; onTriggered: fill.to = 0 }
    onDownChanged: { if (down) grow.start(); else if (grow.running) { grow.stop(); fill.to = 0; Sfx.play("stop"); } }
    Item {
        anchors.fill: parent; clip: true
        Rectangle { width: Math.max(0, Math.min(1, fill.value)) * parent.width; height: parent.height; radius: root.radius; color: root.fillColor; opacity: fill.value > 0.01 ? 1 : 0 }
    }
    Row {
        id: r
        anchors.centerIn: parent; spacing: 7
        Icon { visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: root.size * 0.48; color: fill.value > 0.5 ? Theme.inkAccent : Theme.text; accent: false }
        Txt { visible: root.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.text; color: fill.value > 0.5 ? Theme.inkAccent : Theme.text; font.pixelSize: root.size < 36 ? Theme.tS : Theme.tM }
    }
}
