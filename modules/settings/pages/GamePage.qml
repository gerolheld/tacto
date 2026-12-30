import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Group {
        pad: Theme.m; note: L.t("Оверлей это обычное окно поверх игры: в саму игру он не встраивается")
        Flow {
            width: parent.width; spacing: Theme.m
            Btn { icon: "game"; text: L.t("Открыть оверлей"); look: "accent"; onClicked: Gamebar.toggle() }
            KeyCaps { caps: Binds.rows["tacto:game"]?.caps ?? []; empty: L.t("без клавиш") }
        }
    }
    AutoPage { page: "game"; base: 1 }
    Component.onCompleted: Binds.refresh()
}
