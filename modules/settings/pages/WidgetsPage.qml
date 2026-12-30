import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    property string sub: "all"
    width: parent ? parent.width : 600; spacing: Theme.l
    Group {
        visible: root.sub === "all"; objectName: "row:widgets.layout"; title: L.t("Меню виджетов"); pad: Theme.m; note: L.t("Щёлкни виджет, чтобы посмотреть его крупно, поменять размер и вид.")
        WidgetMenu {}
    }
    Group {
        visible: root.sub === "desk"; title: L.t("Расположение"); pad: Theme.m
        note: L.t("Ещё правка включается долгим нажатием на любой виджет. Свои виджеты клади папкой в ~/.config/tacto/widgets.")
        Flow {
            width: parent.width; spacing: Theme.s
            Btn { text: L.t("Расставить виджеты"); icon: "edit"; look: "solid"; onClicked: { Ctl.settings = false; Ctl.editWidgets = true; } }
            Btn { text: L.t("Вернуть как было"); icon: "undo"; onClicked: Widgets.fresh() }
        }
    }
    Group {
        visible: root.sub === "desk"; objectName: "row:widgets.sets"; title: L.t("Готовые раскладки"); order: 1; pad: Theme.m; note: L.t("Меняют вид, размер и расстановку сразу. Вернуть прежнюю: правка стола, Ctrl+Z.")
        Flow { width: parent.width; spacing: Theme.s; Repeater { model: Widgets.ready; Btn { required property var modelData; text: L.t(modelData.n); look: Widgets.worn === modelData.n ? "solid" : "plain"; onClicked: Widgets.apply(modelData.n) } } }
    }
    AutoPage { page: "widgets"; sub: root.sub; base: 2 }
    Txt { visible: root.sub === "misc" && Settings.v.weather_on && Weather.state !== ""; text: L.t("Погода: ") + Weather.state; dim: true; leftPadding: Theme.s }
}
