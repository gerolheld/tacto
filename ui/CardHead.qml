import QtQuick
import qs.core

// Шапка карточки: заголовок точками, пояснение и кнопка раздела настроек справа.
Item {
    id: root
    property string title: ""
    property string sub: ""
    property string page: ""
    property string key: ""
    property alias trailing: tail.data
    implicitWidth: 260; implicitHeight: 40
    Column {
        anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: Theme.xs; anchors.right: tail.left; anchors.rightMargin: Theme.s
        Txt { width: parent.width; text: root.title; kind: "head"; font.pixelSize: Theme.tL }
        SwapTxt { width: parent.width; visible: root.sub !== ""; text: root.sub; dim: true; pixelSize: Theme.tS }
    }
    Row {
        id: tail
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.xs
    }
    Btn { parent: tail; visible: root.page !== ""; icon: "settings"; look: "ghost"; size: 34; onClicked: Ctl.openSettings(root.page, root.key) }
}
