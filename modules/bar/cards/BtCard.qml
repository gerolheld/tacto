import QtQuick
import qs.core
import qs.ui
import qs.services

Column {
    id: root
    property var bar
    property var pop
    width: 280; spacing: Theme.s
    CardHead { width: parent.width; title: "Bluetooth"; sub: Bt.title; page: "bt"; trailing: Toggle { visible: Bt.available; checked: Bt.on; onToggled: Bt.toggle() } }
    Repeater {
        model: Bt.devices
        ListRow {
            required property var modelData
            width: root.width; thick: 46; icon: "bluetooth"; title: modelData.name; active: modelData.connected
            sub: modelData.connected ? (modelData.batteryAvailable ? L.t("Заряд ") + Math.round(modelData.battery * 100) + "%" : L.t("Подключено")) : L.t("Не подключено")
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
        }
    }
}
