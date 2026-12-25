import QtQuick
import qs.core
import qs.ui
import qs.services

Column {
    id: root
    property var bar
    property var pop
    width: 280; spacing: Theme.s
    Component.onCompleted: Net.watchers++
    Component.onDestruction: Net.watchers--
    CardHead { width: parent.width; title: L.t("Сеть"); sub: Net.online ? L.t("Подключено") : L.t("Нет соединения"); page: "net" }
    ListRow { width: parent.width; icon: Net.icon; title: Net.title; sub: Net.ip || L.t("Адрес не получен"); interactive: false }
    Row {
        spacing: Theme.s
        Repeater {
            model: [["down", L.t("Приём")], ["up", L.t("Отдача")]]
            Card {
                id: box
                required property var modelData
                required property int index
                width: (root.width - Theme.s) / 2; height: 62; radius: Theme.radiusM; color: Theme.raised
                Icon { x: Theme.m; y: 12; name: box.modelData[0]; size: 14; accentColor: Theme.accent }
                Txt { x: 32; y: 9; text: box.modelData[1]; dim: true; font.pixelSize: Theme.tS }
                Txt { x: Theme.m; y: 30; kind: "mono"; strong: true; text: Net.speed(box.index ? Net.up : Net.down) }
            }
        }
    }
    Repeater {
        model: Net.wifi ? Net.wifi.networks.values.slice(0, 6) : []
        ListRow { required property var modelData; width: root.width; thick: 44; icon: "wifi"; title: modelData.name; active: modelData.connected; onClicked: if (!Env.sandbox) modelData.connected ? modelData.disconnect() : modelData.connect() }
    }
}
