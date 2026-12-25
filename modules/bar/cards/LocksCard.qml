import QtQuick
import qs.core
import qs.ui
import qs.services

Column {
    property var bar
    property var pop
    width: 220; spacing: Theme.s
    CardHead { width: parent.width; title: L.t("Клавиши") }
    ListRow { width: parent.width; thick: 44; interactive: false; icon: "caps"; title: "Caps Lock"; sub: Hypr.caps ? L.t("Включён") : L.t("Выключен"); active: Hypr.caps }
    ListRow { width: parent.width; thick: 44; interactive: false; icon: "num"; title: "Num Lock"; sub: Hypr.num ? L.t("Включён") : L.t("Выключен"); active: Hypr.num }
}
