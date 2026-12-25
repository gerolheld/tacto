import QtQuick
import qs.core
import qs.ui
import "../../core/schema.js" as Schema

// Цена по производительности: 1..3 точки и слово.
Row {
    id: root
    property int level: 0
    visible: level > 0; spacing: 3
    Repeater { model: 3; Rectangle { required property int index; width: 5; height: 5; radius: Theme.pill(5); anchors.verticalCenter: parent.verticalCenter; color: index < root.level ? (root.level === 3 ? Theme.accent : Theme.text2) : Theme.control } }
    Txt { text: L.t(Schema.costNames[root.level]); font.pixelSize: Theme.tXs; faint: true; leftPadding: 3 }
}
