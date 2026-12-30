import QtQuick
import qs.core
import qs.ui
import qs.services

// Под стилями: вернуть прежний вид, свои пресеты
Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Btn { size: 34; icon: "undo"; text: L.t("Вернуть прежний вид"); visible: Presets.canBack; onClicked: Presets.back() }
    Repeater {
        model: Style.problems
        ListRow { required property var modelData; width: root.width; icon: "info"; title: L.t("Ошибка в стиле: ") + modelData.k; sub: L.why(modelData.why) + L.t(". Взято значение по умолчанию"); interactive: false }
    }
    Fold { objectName: "row:@presets"; keys: ["@presets"]; title: L.t("Свои пресеты"); note: L.t("Сохранить облик, поделиться, добавить из файла"); PresetShelf { width: parent.width } }
}
