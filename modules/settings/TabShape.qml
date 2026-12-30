import QtQuick
import qs.core
import qs.ui
import "../../core/schema.js" as Schema

Column {
    id: root
    property var family
    // Что в этом стиле ничего не меняет, того здесь нет
    readonly property var rare: [family?.raw.fonts.head !== family?.raw.fonts.ui ? "look.dotHeads" : "", "look.radius", family?.raw.hardware ? "look.hardware" : ""].filter(k => k)
    width: parent ? parent.width : 600; spacing: Theme.l
    RowList { keys: ["look.fontScale"] }
    Fold { keys: root.rare; note: root.rare.map(k => L.t(Schema.get(k).n)).join(" · "); RowList { keys: root.rare } }
}
