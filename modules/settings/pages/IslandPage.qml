import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    AutoPage { page: "island"; base: 0 }
    Group {
        title: L.t("События: сверху важнее"); order: 3; pad: Theme.s; note: L.t("Нажатие раскрывает, колесо меняет громкость, сдвиг вбок переключает трек, средняя кнопка ставит паузу")
        Reorder {
            width: parent.width; items: Isle.order; onChanged: i => Settings.set("island.order", i)
            labels: { const o = {}; for (const k in Isle.defs) o[k] = Isle.defs[k][0]; return o; }
            icons: { const o = {}; for (const k in Isle.defs) o[k] = Isle.defs[k][1]; return o; }
        }
    }
}
