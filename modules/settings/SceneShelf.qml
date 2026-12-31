import QtQuick
import qs.core
import qs.ui
import qs.services
import "../wall"

// Фоны tacto: любой с любым стилем. Образцы настоящие, нарисованы один раз и стоят.
Grid {
    id: root
    readonly property var names: ({ auto: [L.t("Как в стиле"), L.t("Меняется вместе со стилем")], eclipse: [L.t("Затмение"), L.t("Корона дышит под музыку, луч смотрит на курсор")], balls: [L.t("Шары"), L.t("Катятся от курсора и при смене стола")], pins: [L.t("Иглы"), L.t("Рельеф ходит волной, под мышью вмятина")], slice: [L.t("Срез"), L.t("Ломти ездят, под курсором сходятся")], clay: [L.t("Комки"), L.t("Слипаются и делятся, курсор оставляет ямку")],
        folds: [L.t("Складки"), L.t("Мягкие слои лежат друг на друге")], heights: [L.t("Высоты"), L.t("Линии, как на карте гор")], raster: [L.t("Растр"), L.t("Точки растут к углу, как в печати")], arcs: [L.t("Дуги"), L.t("Большие круги, срезанные краем экрана")] })
    property var list: ["auto"].concat(Wall.scenes)
    property real cell: 210          // меньше этого образец не сжимается
    columns: Math.max(2, Math.floor((width + Theme.m) / cell)); spacing: Theme.m
    Repeater {
        model: root.list
        TactileSurface {
            id: tile
            required property string modelData
            required property int index
            readonly property bool on: Wall.now === "theme:" + modelData
            width: (root.width - (root.columns - 1) * root.spacing) / root.columns; height: width * 0.6; radius: Theme.radiusM; color: Theme.card; depth: 0.8
            onClicked: { const p = tile.mapToGlobal(width / 2, height / 2); Wall.set("theme:" + modelData, p.x, p.y); }
            Scene { id: pic; anchors.fill: parent; small: true; visible: false; layer.enabled: true; layer.smooth: true; clip: true; scene: tile.modelData === "auto" ? Wall.styleScene : tile.modelData; paint: tile.modelData === "auto" ? "style" : Settings.v.scene_paint }
            Appear { anchors.fill: parent; order: tile.index * 0.4; WinPic { anchors.fill: parent; of: pic; radius: tile.radius } }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 58; radius: tile.radius; gradient: Gradient { GradientStop { position: 0; color: Theme.alpha(Theme.scrim, 0) } GradientStop { position: 1; color: Theme.alpha(Theme.scrim, 1.5) } } }
            Txt { x: Theme.m; width: parent.width - Theme.m * 2; y: parent.height - height - 9; text: root.names[tile.modelData][0]; color: Theme.dark ? Theme.text : Theme.card; strong: true }
            Rectangle { anchors.fill: parent; radius: tile.radius; color: Theme.clear; border.color: Theme.accent; border.width: tile.on ? 3 : 0; Behavior on border.width { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
        }
    }
}
