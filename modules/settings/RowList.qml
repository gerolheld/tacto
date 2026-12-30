import QtQuick
import qs.core
import qs.ui

// Карточка с перечисленными настройками
Group {
    id: root
    property var keys: []
    Repeater {
        model: root.keys
        Column {
            required property string modelData
            required property int index
            width: parent ? parent.width : 0
            Rectangle { visible: parent.index > 0; x: Theme.l; width: parent.width - Theme.l * 2; height: Theme.lineW; color: Theme.line; opacity: 0.7 }
            SetRow { key: parent.modelData; objectName: "row:" + key }
        }
    }
}
