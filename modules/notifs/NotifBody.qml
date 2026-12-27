import QtQuick
import qs.core
import qs.ui
import qs.services

// Содержимое уведомления: иконка, заголовок, текст, картинка, действия.
Item {
    id: root
    property var n
    property real now: Date.now()
    property bool showApp: true
    property int lines: 3
    property real reserve: 0      // место справа внизу под кнопку
    implicitHeight: col.implicitHeight
    Item {
        id: pic
        width: 38; height: 38
        Rectangle { anchors.fill: parent; radius: Theme.pill(38); color: root.n.urgent ? Theme.warn : Theme.control }
        Image { id: im; anchors.centerIn: parent; width: 22; height: 22; source: root.n.icon; sourceSize: Qt.size(44, 44); visible: status === Image.Ready }
        Icon { anchors.centerIn: parent; visible: !im.visible; name: root.n.urgent ? "info" : "bell"; size: 20; color: root.n.urgent ? Theme.inkWarn : Theme.text; accent: !root.n.urgent }
    }
    Column {
        id: col
        anchors { left: pic.right; leftMargin: Theme.m; right: parent.right }
        spacing: 3
        Item {
            width: parent.width; height: 18
            Txt { width: parent.width - when.width - Theme.s; text: root.showApp ? root.n.app : root.n.title; dim: root.showApp; strong: !root.showApp; font.pixelSize: root.showApp ? Theme.tS : Theme.tM; anchors.verticalCenter: parent.verticalCenter }
            Txt { id: when; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: L.ago(root.n.time, Math.max(root.now, root.n.time)); faint: true; font.pixelSize: Theme.tS }
        }
        Txt { visible: root.showApp; width: parent.width; text: root.n.title; strong: true }
        Txt { visible: text !== ""; width: parent.width - root.reserve; text: Notifs.plain(root.n.body); dim: true; wrapMode: Text.Wrap; maximumLineCount: root.lines; elide: Text.ElideRight }
        Item {
            visible: root.n.image !== ""; width: parent.width; height: visible ? 116 : 0
            Rectangle { anchors.fill: parent; anchors.topMargin: Theme.xs; radius: Theme.radiusS; color: Theme.control; clip: true; Image { anchors.fill: parent; source: root.n.image; fillMode: Image.PreserveAspectCrop; sourceSize.width: 640; asynchronous: !String(source).startsWith("image:") } }
        }
        Flow {
            id: acts
            visible: root.n.actions.length > 0; width: parent.width; spacing: Theme.s; topPadding: Theme.xs
            Repeater { model: root.n.actions; Btn { required property var modelData; required property int index; text: modelData.text; width: Math.min(implicitWidth, acts.width); size: 32; look: index ? "plain" : "solid"; onClicked: Notifs.act(root.n, modelData) } }
        }
    }
}
