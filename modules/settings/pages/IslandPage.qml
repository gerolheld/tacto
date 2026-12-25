import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    AutoPage { page: "island"; base: 0 }
    Group {
        objectName: "row:load.items"; title: L.t("Нагрузка ПК: что в капсуле, до двух"); order: 3; pad: Theme.m
        Flow { width: parent.width; spacing: Theme.s; Repeater { model: Object.keys(Load.items); Btn { required property string modelData; size: 36; text: Load.items[modelData][3]; look: Load.chosen.includes(modelData) ? "solid" : "plain"; onClicked: Load.choose(modelData) } } }
    }
    Group {
        title: L.t("События: сверху важнее"); order: 4; pad: Theme.s; note: L.t("Нажатие раскрывает, колесо меняет громкость, сдвиг вбок переключает трек, средняя кнопка ставит паузу")
        Reorder {
            width: parent.width; items: Isle.order; onChanged: i => Settings.set("island.order", i)
            labels: { const o = {}; for (const k in Isle.defs) o[k] = Isle.defs[k][0]; return o; }
            icons: { const o = {}; for (const k in Isle.defs) o[k] = Isle.defs[k][1]; return o; }
        }
    }
}
