import QtQuick
import qs.core
import qs.ui

// Набор звуков: фигурка вздрагивает, пока он звучит. Щелчок выбирает, кнопка в углу только даёт послушать
TactileSurface {
    id: root
    property string set: "dot"
    property string name: ""
    property string about: ""
    property bool on: false
    readonly property bool mute: set === ""
    signal listen()
    height: 132; radius: Theme.radiusL; color: on ? Theme.raised : Theme.card; lineColor: on ? Theme.text : Theme.line
    pressSound: ""; releaseSound: ""
    Spring { id: k; kind: Motion.press; to: 0; eps: 0.004 }
    Spring { id: ring; kind: Motion.gentle; to: 0; eps: 0.01 }
    Connections { target: Sfx; function onBeat(s) { if (s === root.set) { k.kick(9); ring.start(1); } } }
    Item {
        id: art
        x: Theme.l; y: Theme.m; width: 56; height: 56
        readonly property color ink: Theme.text
        Loader {
            anchors.fill: parent
            sourceComponent: root.mute ? hush : root.set === "glass" ? glass : root.set === "water" ? water : root.set === "ceramic" ? cup : root.set === "mech" ? key : root.set === "clay" ? ball : dots
        }
        Component { id: dots; Grid { anchors.centerIn: parent; columns: 5; spacing: 5; Repeater { model: 25; Rectangle { required property int index; readonly property real d: Math.hypot(index % 5 - 2, Math.floor(index / 5) - 2); width: 6; height: 6; radius: Theme.pill(6); color: d < 0.5 ? Theme.accent : art.ink; opacity: d > 2.5 ? 0.15 : 1; scale: 0.7 + Math.max(0, k.value) * 0.9 * Math.max(0, 1 - Math.abs(d - (1 - ring.value) * 3) * 0.6) } } } }
        Component { id: glass; Item { Repeater { model: 3; Rectangle { required property int index; anchors.centerIn: parent; width: 22 + index * 15 * (1.1 - ring.value * 0.5); height: width; radius: width / 2; color: index ? Theme.clear : Theme.alpha(art.ink, 0.16); border.width: index ? 1 : 2; border.color: Theme.alpha(art.ink, index ? 0.5 - index * 0.14 + ring.value * 0.3 : 0.95) } } Rectangle { width: 5; height: 5; radius: Theme.pill(5); color: Theme.accent; x: 20; y: 19 } } } // тема:ok
        Component { id: water; Drops { readonly property real q: Math.max(0, Math.min(1, 1 - ring.value)); fill: art.ink; line: Theme.clear; glass: 0; shapes: [[8, 34, 40, 14, 7, 0, 0], [22, 6 + 18 * (ring.running ? q : 0), 13, 13, 6.5, 0, 26 * (ring.running ? q : 0)]] } }
        Component { id: cup; Item { Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 12 + k.value * 5; width: 34; height: 26; topLeftRadius: 5; topRightRadius: 5; bottomLeftRadius: 13; bottomRightRadius: 13; color: art.ink } Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 44; width: 48; height: 5; radius: Theme.pill(5); color: Theme.alpha(art.ink, 0.5) } } } // тема:ok
        Component { id: key; Item { Rectangle { anchors.centerIn: parent; width: 46; height: 46; radius: Theme.radiusS; color: Theme.alpha(art.ink, 0.22) } Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 5 + Math.max(0, k.value) * 12; width: 40; height: 36; radius: Theme.radiusS * 0.8; color: art.ink; Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: Theme.pill(6); color: Theme.accent } } } }
        Component { id: ball; Item { Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 48; width: 40; height: 4; radius: height / 2; color: Theme.alpha(art.ink, 0.3) } Rectangle { readonly property real q: Math.max(-0.3, Math.min(0.5, k.value)); anchors.horizontalCenter: parent.horizontalCenter; width: 38 * (1 + q * 0.4); height: 38 * (1 - q * 0.5); y: 47 - height; radius: Math.min(width, height) / 2; color: art.ink; Rectangle { x: parent.width * 0.2; y: parent.height * 0.18; width: 9; height: 6; radius: height / 2; color: Theme.accent } } } }
        Component { id: hush; Item { Row { anchors.centerIn: parent; spacing: 7; Repeater { model: 5; Rectangle { width: 5; height: 5; radius: Theme.pill(5); color: Theme.alpha(art.ink, 0.5) } } } } }
    }
    Btn { parent: root; z: 2; visible: !root.mute; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Theme.s; size: 34; icon: "play"; onClicked: root.listen() }
    Column {
        x: Theme.l; width: parent.width - Theme.l - Theme.s; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.m; spacing: 1
        Txt { width: parent.width; text: root.name; strong: true; elide: Text.ElideRight }
        Txt { width: parent.width; text: root.about; dim: true; font.pixelSize: Theme.tS; elide: Text.ElideRight }
    }
}
