import QtQuick
import Quickshell.Networking
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Net.watchers++
    Component.onDestruction: Net.watchers--
    Group {
        title: L.t("Кабель"); pad: Theme.s
        Column {
            width: parent.width; spacing: Theme.s
            Repeater { model: Net.wired; ListRow { required property var modelData; width: parent.width; icon: "ethernet"; title: modelData.name; sub: modelData.connected ? L.t("Подключено · ") + (Net.addrs[modelData.name] || L.t("адрес не получен")) + (modelData.linkSpeed ? " · " + modelData.linkSpeed + L.t(" Мбит/с") : "") : L.t("Не подключено"); active: modelData.connected; interactive: false } }
            Txt { visible: Net.online; leftPadding: Theme.s; text: L.t("Приём ") + Net.speed(Net.down) + L.t(", отдача ") + Net.speed(Net.up); kind: "mono"; dim: true; font.pixelSize: Theme.tS }
        }
    }
    Group {
        title: "Wi-Fi"; order: 1; pad: Theme.s
        note: Net.hasWifi ? "" : L.t("В этом компьютере нет адаптера Wi-Fi. Появится, список сетей будет здесь.")
        Column {
            width: parent.width; spacing: Theme.s
            Txt { visible: !Net.hasWifi; text: L.t("Адаптера нет"); dim: true; leftPadding: Theme.s; height: 34 }
            Repeater {
                model: Net.wifi ? Net.wifi.networks.values : []
                Column {
                    id: n
                    required property var modelData
                    property bool ask: false
                    width: parent.width; spacing: Theme.s
                    ListRow { width: parent.width; icon: "wifi"; title: n.modelData.name; sub: n.modelData.connected ? L.t("Подключено") : n.modelData.known ? L.t("Сохранена") : Math.round(n.modelData.signalStrength * 100) + "%"; active: n.modelData.connected; onClicked: n.modelData.connected ? n.modelData.disconnect() : n.modelData.known || n.modelData.security === WifiSecurityType.Open ? n.modelData.connect() : n.ask = !n.ask }
                    Field { visible: n.ask; width: parent.width; secret: true; hint: L.t("Пароль"); icon: "lock"; onAccepted: t => { n.modelData.connectWithPsk(t); n.ask = false; text = ""; } }
                }
            }
        }
    }
    BtPage { objectName: "row:@bt" }
}
