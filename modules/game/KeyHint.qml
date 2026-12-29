import QtQuick
import qs.core
import qs.ui

// Сочетание мелкими клавишами, просто подсказка.
Row {
    id: root
    property var caps: []
    spacing: 3
    Repeater { model: root.caps; Rectangle { required property string modelData; height: 20; width: Math.max(20, t.implicitWidth + 10); radius: Theme.radiusS * 0.6; color: Theme.control; Txt { id: t; anchors.centerIn: parent; text: L.t(parent.modelData); kind: "mono"; font.pixelSize: Theme.tXs; dim: true } } }
}
