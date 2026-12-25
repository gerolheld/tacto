import QtQuick
import qs.core
import qs.ui

// Группа строк: подпись и карточка. Между строками тонкие линии.
Column {
    id: root
    property string title: ""
    property string note: ""
    property int order: 0
    property real pad: 0
    default property alias rows: body.data
    width: parent ? parent.width : 400
    spacing: Theme.s
    Txt { visible: root.title !== ""; text: root.title; dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Appear {
        order: root.order; width: parent.width; height: card.height
        Card {
            id: card
            width: root.width; height: body.implicitHeight + Theme.xs * 2 + root.pad * 2; screws: false
            Column { id: body; x: root.pad; y: Theme.xs + root.pad; width: parent.width - root.pad * 2 }
        }
    }
    Txt { visible: root.note !== ""; width: parent.width - Theme.l; text: root.note; faint: true; leftPadding: Theme.s; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
}
