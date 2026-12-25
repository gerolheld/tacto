import QtQuick
import qs.core

// Тумблер. Стиль может подставить свой: "components": { "Toggle": "Toggle.qml" }. Не загрузился, значит обычный.
Item {
    id: root
    property bool checked: false
    signal toggled(bool on)
    implicitWidth: 54; implicitHeight: 30
    readonly property string own: Theme.component("Toggle")
    property bool broken: false
    function feed(o) { o.checked = Qt.binding(() => root.checked); }
    onOwnChanged: broken = false
    Loader {
        id: load
        anchors.fill: parent
        source: root.own !== "" && !root.broken ? root.own : "ToggleBase.qml"
        onStatusChanged: if (status === Loader.Error && !root.broken) { console.warn("стиль", Style.current, "свой тумблер не загрузился"); Qt.callLater(() => root.broken = true); }
        onLoaded: root.feed(item)
    }
    Connections { target: load.item; ignoreUnknownSignals: true; function onToggled(on) { root.toggled(on); } }
}
