import QtQuick
import qs.core
import qs.ui
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Style.rescan()
    Txt { text: L.t("Язык"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Choice { width: parent.width; fill: true; options: [["auto", L.t("Как в системе")]].concat(L.all); value: Settings.v.look_lang; onPicked: v => Settings.set("look.lang", v) }
    Txt { text: L.t("Пресеты"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    PresetShelf { width: parent.width }
    Txt { text: L.t("Стиль"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Flow {
        width: parent.width; spacing: Theme.m
        Repeater {
            model: Style.styles
            Appear {
                id: ap
                required property var modelData
                required property int index
                order: index; width: 252; height: 178
                StyleCard { info: ap.modelData; on: Settings.v.look_style === ap.modelData.id; onClicked: Settings.set("look.style", ap.modelData.id) }
            }
        }
    }
    Repeater {
        model: Style.problems
        ListRow { required property var modelData; width: root.width; icon: "info"; title: L.t("Ошибка в стиле: ") + modelData.k; sub: L.why(modelData.why) + L.t(". Взято значение по умолчанию"); interactive: false }
    }
    Txt { visible: !!Theme.glassTint; text: L.t("Стекло"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Loader { active: !!Theme.glassTint; visible: active; width: parent.width; sourceComponent: TintEditor { width: root.width } }
    AutoPage { page: "look"; skip: ["Стекло", "Пресеты", "Язык"]; base: 2 }
}
