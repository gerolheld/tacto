import QtQuick
import qs.core

// Строка списка: иконка или картинка, название, пояснение и место справа.
TactileSurface {
    id: root
    property string icon: ""
    property string image: ""
    property string title: ""
    property string sub: ""
    property bool active: false
    property real thick: 52
    property alias trailing: tail.data
    property color ink: active ? Theme.inkSolid : Theme.text
    implicitHeight: thick
    implicitWidth: 280
    radius: Theme.radiusM
    color: active ? Theme.solid : Theme.raised
    rippleColor: ink
    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
    Item {
        id: pic
        visible: root.icon !== "" || root.image !== ""
        width: visible ? 24 : 0; height: 24; x: Theme.m; anchors.verticalCenter: parent.verticalCenter
        Icon { anchors.centerIn: parent; visible: root.image === ""; name: root.icon; size: 22; color: root.ink; accent: true }
        Image { anchors.fill: parent; visible: root.image !== ""; source: root.image; sourceSize: Qt.size(48, 48); asynchronous: !String(source).startsWith("image:"); fillMode: Image.PreserveAspectFit }
    }
    Column {
        anchors { left: pic.right; leftMargin: pic.visible ? Theme.m : 0; right: tail.left; rightMargin: Theme.s; verticalCenter: parent.verticalCenter }
        Txt { width: parent.width; text: root.title; strong: true; color: root.ink }
        Txt { width: parent.width; visible: root.sub !== ""; text: root.sub; font.pixelSize: Theme.tS; color: root.active ? Theme.alpha(Theme.inkSolid, 0.65) : Theme.text2 }
    }
    Item { id: tail; width: childrenRect.width; height: parent.height; anchors.right: parent.right; anchors.rightMargin: Theme.m }
}
