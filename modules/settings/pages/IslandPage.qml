import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    property string sub: "capsule"
    width: parent ? parent.width : 600; spacing: Theme.l
    AutoPage { page: "island"; sub: root.sub }
    Group {
        visible: root.sub === "load"; objectName: "row:load.items"; title: L.t("Нагрузка ПК: что в капсуле, до двух"); order: 1; pad: Theme.m
        Flow { width: parent.width; spacing: Theme.s; Repeater { model: Object.keys(Load.items); Btn { required property string modelData; size: 36; text: Load.items[modelData][3]; look: Load.chosen.includes(modelData) ? "solid" : "plain"; onClicked: Load.choose(modelData) } } }
    }
    Group {
        visible: root.sub === "tabs"; objectName: "row:island.tabs"; title: L.t("Кнопки в раскрытой карточке"); pad: Theme.s; note: L.t("Музыка, нагрузка и таймер под рукой всегда, остальные появляются, когда им есть что показать. Колесо над кнопками листает")
        Reorder {
            width: parent.width; items: Isle.tabOrder; onChanged: i => Settings.set("island.tabs", i)
            labels: { const o = {}; Isle.tabKeys.forEach(k => o[k] = Isle.defs[k][0]); return o; }
            icons: { const o = {}; Isle.tabKeys.forEach(k => o[k] = Isle.defs[k][1]); return o; }
        }
    }
    Group {
        visible: root.sub === "events"; objectName: "row:island.order"; title: L.t("События: сверху важнее"); pad: Theme.s; note: L.t("Нажатие раскрывает, колесо меняет громкость, сдвиг вбок переключает трек, средняя кнопка ставит паузу")
        Reorder {
            width: parent.width; items: Isle.order; onChanged: i => Settings.set("island.order", i)
            labels: { const o = {}; for (const k in Isle.defs) o[k] = Isle.defs[k][0]; return o; }
            icons: { const o = {}; for (const k in Isle.defs) o[k] = Isle.defs[k][1]; return o; }
        }
    }
}
