import QtQuick
import qs.core
import qs.ui
import ".."

Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    AutoPage { page: "quick"; note: L.t("Плитки переставляются и растягиваются прямо в панели: открой её и нажми карандаш.") }
    Btn { text: L.t("Открыть быстрые настройки"); icon: "tiles"; onClicked: Ctl.open("quick") }
}
