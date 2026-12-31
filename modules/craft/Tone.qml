import QtQuick
import qs.core
import qs.ui

// Цвет блока: четыре из стиля, они меняются вместе с ним, или любой свой.
Column {
    id: root
    property string name: ""
    property string value: ""
    property bool none: false
    signal picked(string v)
    spacing: 6; topPadding: 4; bottomPadding: 6
    Txt { visible: root.name !== ""; text: root.name; dim: true; height: 22 }
    Flow {
        width: parent.width; spacing: 5
        Repeater {
            model: (root.none ? [["", L.t("Нет")]] : []).concat([["ink", L.t("Основной")], ["ink2", L.t("Тише")], ["mark", L.t("Акцент")], ["off", L.t("Еле видный")]])
            Btn { required property var modelData; size: 32; text: modelData[1]; look: root.value === modelData[0] ? "solid" : "plain"; onClicked: root.picked(modelData[0]) }
        }
    }
    ColorPick { room: parent.width; value: root.value.startsWith("#") ? root.value : ""; onPicked: c => root.picked(c) }
}
