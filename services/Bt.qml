pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.core

// Bluetooth. С настоящим адаптером ещё не проверяли: у автора его нет.
Singleton {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: !!adapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var linked: devices.filter(d => d.connected)
    readonly property string title: !available ? L.t("Адаптера нет") : !on ? L.t("Выключен") : linked.length ? linked[0].name : L.t("Включён")
    function toggle() { if (adapter && !Env.sandbox) adapter.enabled = !adapter.enabled; }
    function scan(v) { if (adapter && !Env.sandbox) adapter.discovering = v; }
}
