import QtQuick
import qs.core
import qs.ui
import qs.services

// Стили: одна карточка на стиль, его виды кружками. mini: мелкие, для «Главного».
Column {
    id: root
    property bool mini: false
    property bool mine: false        // показать и свои сохранённые
    property var lit: null           // что под мышью: стиль или его вид
    property bool titled: true       // подпись «Стиль» сверху: на вкладке «Стиль» она лишняя
    readonly property var now: Presets.families.find(f => f.id === Presets.style) ?? null
    readonly property string tip: lit ? lit.name + ": " + lit.about : now ? (now.kinds.find(k => k.id === Presets.kind) ?? now).name + ": " + (now.kinds.find(k => k.id === Presets.kind) ?? now).about : ""
    spacing: 12       // здесь размеры не из темы: со сменой стиля карточки и кружки остаются под мышью
    Txt { visible: root.titled; text: L.t("Стиль"); dim: true; leftPadding: Theme.s; height: 18; font.pixelSize: Theme.tS }
    Grid {
        id: grid
        readonly property int least: root.mini ? 160 : 210
        readonly property real side: (width - spacing * (columns - 1)) / columns
        width: parent.width; spacing: 12
        // Отступы окна у стилей разные: пока ширина меняется чуть-чуть, столбцов столько же
        property real wide: 0
        readonly property int fit: Math.max(grid.width < 340 ? 1 : 2, Math.min(cards.count + own.count, Math.floor((wide + spacing) / (least + spacing))))
        onWidthChanged: if (Math.abs(width - wide) > 40) wide = width
        columns: fit === 3 && cards.count + own.count === 4 ? 2 : fit
        Repeater {
            id: cards
            model: Presets.families.length      // число, а не список: новый список пересоздал бы карточки под мышью
            Appear {
                id: ap
                required property int index
                readonly property var family: Presets.families[index] ?? Presets.families[0]
                order: index * 0.6; width: grid.side; height: card.height
                FamilyCard { id: card; family: ap.family; mini: root.mini; width: ap.width; readonly property var eye: lit ?? (hovered ? family : null); onEyeChanged: if (eye) root.lit = eye; else if (root.lit && (root.lit.id === family.id || family.kinds.some(k => k.id === root.lit.id))) root.lit = null }
            }
        }
        Repeater {
            id: own
            model: root.mine ? Presets.saved.filter(p => p.path) : []
            Appear {
                id: op
                required property var modelData
                required property int index
                order: 3 + index * 0.6; width: grid.side; height: pc.height
                PresetCard { id: pc; preset: op.modelData; mini: true; width: op.width }
            }
        }
    }
}
