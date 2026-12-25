import QtQuick
import qs.core
import qs.ui
import qs.services

// Меню самой панели: правая кнопка по свободному месту или по модулю без своей карточки.
Column {
    id: root
    property var bar
    property var pop
    width: 300; spacing: Theme.s
    CardHead { width: parent.width; title: L.t("Панель"); page: "bar" }
    Btn { width: parent.width; icon: "edit"; look: "accent"; text: L.t("Править на экране"); onClicked: { root.pop.close(); Ctl.editBar = true; } }
    Txt { text: L.t("Прятать за край"); dim: true; font.pixelSize: Theme.tS; leftPadding: Theme.xs; topPadding: Theme.xs }
    Choice { width: parent.width; fill: true; thick: 34; options: [["never", L.t("Нет")], ["windows", L.t("Под окнами")], ["always", L.t("Всегда")]]; value: Settings.v.bar_hide; onPicked: v => Settings.set("bar.hide", v) }
}
