import QtQuick
import qs.core
import qs.ui
import qs.services

Column {
    id: root
    property var bar
    property var pop
    width: 220; spacing: Theme.s
    CardHead { width: parent.width; title: L.t("Раскладка"); sub: L.t("Super + пробел"); page: "input" }
    Repeater {
        model: Hypr.layouts
        ListRow {
            required property string modelData
            required property int index
            width: root.width; thick: 44; active: Hypr.layout === modelData; icon: "keyboard"
            title: ({ us: L.t("Английская"), ru: L.t("Русская"), pl: L.t("Польская"), ua: L.t("Украинская"), de: L.t("Немецкая") })[modelData] || modelData.toUpperCase()
            onClicked: Hypr.setLayout(index)
        }
    }
}
