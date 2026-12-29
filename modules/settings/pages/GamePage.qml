import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."
import "../../game"

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Group {
        title: L.t("Как выглядит"); pad: Theme.m
        note: L.t("Оверлей это обычное окно поверх игры: в саму игру он не встраивается")
        Item {
            width: parent ? parent.width : 0; height: 132
            Card { width: parent.width - side.width - Theme.m; height: parent.height; color: Theme.base; radius: Theme.radiusM; CrossMark { anchors.centerIn: parent; opacity: Settings.v.cross_on ? 1 : 0.35; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } } }
            Column {
                id: side
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
                Btn { icon: "game"; text: L.t("Открыть оверлей"); look: "accent"; onClicked: Gamebar.toggle() }
                KeyCaps { caps: Binds.rows["tacto:game"]?.caps ?? []; empty: L.t("без клавиш") }
            }
        }
    }
    AutoPage { page: "game"; base: 1 }
    Component.onCompleted: Binds.refresh()
}
