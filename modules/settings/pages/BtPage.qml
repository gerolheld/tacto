import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Bt.scan(true)
    Component.onDestruction: Bt.scan(false)
    Group {
        title: "Bluetooth"; order: 2; pad: Theme.m
        note: Bt.available ? "" : L.t("В этом компьютере нет адаптера Bluetooth. Вставишь, устройства появятся здесь.")
        Item { width: parent.width; height: 34; Txt { text: Bt.title; strong: true; anchors.verticalCenter: parent.verticalCenter } Toggle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; checked: Bt.on; enabled: Bt.available; onToggled: Bt.toggle() } }
    }
    Group {
        visible: Bt.devices.length > 0; title: L.t("Устройства"); order: 3; pad: Theme.s
        Column {
            width: parent.width; spacing: Theme.s
            Repeater { model: Bt.devices; ListRow { required property var modelData; width: parent.width; icon: "bluetooth"; title: modelData.name; active: modelData.connected; sub: modelData.connected ? L.t("Подключено") : modelData.paired ? L.t("Сопряжено") : L.t("Нажми, чтобы связать"); onClicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair() } }
        }
    }
}
