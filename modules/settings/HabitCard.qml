import QtQuick
import qs.core
import qs.ui
import qs.services

// Привычная раскладка: что куда переехало, и кнопка вернуть как было. Стоит на странице «Горячие клавиши» и в «Что нового».
Card {
    id: root
    readonly property var ids: ["tacto:game", "super+g", "tacto:mini", "super+z", "super+i", "tacto:area", "super+shift+s", "tacto:record", "super+alt+c", "alt+tab"]
    readonly property var rows: ids.map(i => Binds.rows[i]).filter(r => r)
    readonly property bool two: width > 560
    width: parent ? parent.width : 600; implicitHeight: col.implicitHeight + Theme.l * 2; height: implicitHeight; color: Theme.card
    Component.onCompleted: Binds.refresh()
    Column {
        id: col
        x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.m
        Item {
            width: parent.width; height: Math.max(40, words.implicitHeight)
            Column {
                id: words
                width: parent.width - turn.width - Theme.m; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Txt { width: parent.width; text: Binds.old ? L.t("Стоит прежняя раскладка") : L.t("Клавиши как в других конфигах Hyprland"); strong: true }
                Txt { width: parent.width; wrapMode: Text.Wrap; dim: true; font.pixelSize: Theme.tS; text: Binds.old ? L.t("Сочетания такие же, как до версии 0.13. У новых действий, чьи клавиши заняты, клавиш пока нет") : L.t("Твои собственные сочетания остались на месте") }
            }
            Btn { id: turn; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; size: 38; icon: Binds.old ? "keyboard" : "undo"; text: Binds.old ? L.t("Привычная раскладка") : L.t("Прежняя раскладка"); look: Binds.old ? "accent" : "plain"; onClicked: Binds.layout(Binds.old ? "new" : "old") }
        }
        Grid {
            columns: root.two ? 2 : 1; columnSpacing: Theme.l; rowSpacing: 4
            Repeater {
                model: root.rows
                Item {
                    required property var modelData
                    width: root.two ? (col.width - Theme.l) / 2 : col.width; height: 32
                    Txt { width: parent.width - kc.width - Theme.s; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.what; font.pixelSize: Theme.tS }
                    KeyCaps { id: kc; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; caps: parent.modelData.caps; empty: L.t("без клавиш") }
                }
            }
        }
    }
}
