import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    property string query: ""
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Apps.refresh()
    Group {
        title: L.t("Запускается вместе с сеансом"); pad: Theme.s
        note: L.t("Команды из ~/.config/hypr/config/autostart.lua сюда не входят, они остаются в своём файле.")
        Column {
            width: parent.width; spacing: 4
            Txt { visible: Apps.auto_.length === 0; text: L.t("Пока пусто"); dim: true; height: 40; leftPadding: Theme.s }
            Repeater {
                model: Apps.auto_
                ListRow { id: r; required property var modelData; width: parent.width; interactive: false; image: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""; icon: "rocket"; title: modelData.name; sub: modelData.sys ? L.t("Системное") : L.t("Добавлено тобой")
                    trailing: Row { height: parent.height; spacing: Theme.s; Btn { visible: !r.modelData.sys; icon: "trash"; look: "ghost"; size: 34; anchors.verticalCenter: parent.verticalCenter; onClicked: Apps.removeAuto(r.modelData) } Toggle { anchors.verticalCenter: parent.verticalCenter; checked: r.modelData.on; onToggled: on => Apps.setAuto(r.modelData, on) } } }
            }
        }
    }
    Group {
        title: L.t("Добавить"); order: 1; pad: Theme.s
        Column {
            width: parent.width; spacing: 4
            Field { width: parent.width; icon: "search"; hint: L.t("Название программы"); onEdited: t => root.query = t }
            Repeater {
                model: root.query.length > 1 ? DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(root.query.toLowerCase())).slice(0, 6) : []
                ListRow { required property var modelData; width: parent.width; thick: 44; image: Quickshell.iconPath(modelData.icon, true); title: modelData.name; onClicked: Apps.addAuto(modelData); trailing: Icon { name: "plus"; size: 18; anchors.verticalCenter: parent.verticalCenter } }
            }
        }
    }
}
