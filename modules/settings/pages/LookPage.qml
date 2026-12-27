import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Style.rescan()
    StyleShelf { id: shelf; width: parent.width; mini: true }
    Txt { width: parent.width; text: shelf.tip; dim: true; font.pixelSize: Theme.tS; leftPadding: Theme.s }
    Flow {
        width: parent.width; spacing: Theme.s
        Btn { size: 34; icon: "undo"; text: L.t("Вернуть прежний вид"); enabled: Presets.canBack; onClicked: Presets.back() }
        Btn { size: 34; icon: "image"; text: L.t("Сменить обои"); onClicked: Ctl.openSettings("wall") }
    }
    Txt { text: L.t("Язык"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Choice { width: parent.width; fill: true; options: [["auto", L.t("Как в системе")]].concat(L.all); value: Settings.v.look_lang; onPicked: v => Settings.set("look.lang", v) }
    Repeater {
        model: Style.problems
        ListRow { required property var modelData; width: root.width; icon: "info"; title: L.t("Ошибка в стиле: ") + modelData.k; sub: L.why(modelData.why) + L.t(". Взято значение по умолчанию"); interactive: false }
    }
    Txt { visible: !!Theme.glassTint; text: L.t("Стекло"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Loader { active: !!Theme.glassTint; visible: active; width: parent.width; sourceComponent: TintEditor { width: root.width } }
    Txt { visible: !!Theme.glitchTint; text: L.t("Цвета глитча"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Loader { active: !!Theme.glitchTint; visible: active; width: parent.width; sourceComponent: SplitEditor { width: root.width } }
    Fold { objectName: "row:@presets"; keys: ["@presets"]; title: L.t("Свои пресеты"); note: L.t("Сохранить облик, поделиться, добавить из файла"); PresetShelf { width: parent.width } }
    AutoPage { page: "look"; skip: ["Стекло", "Пресеты", "Язык"]; base: 3 }
}
