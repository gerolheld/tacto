pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.core

// Батарея ноутбука. На настольном компьютере её нет, и ничего о ней не показывается.
Singleton {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool has: !!dev && dev.ready && dev.isLaptopBattery
    readonly property int level: has ? Math.round(dev.percentage * 100) : 100
    readonly property bool charging: has && !UPower.onBattery
    readonly property bool low: has && !charging && level <= 15
    readonly property string icon: charging ? "batteryCharge" : low ? "batteryLow" : "battery"
    readonly property string percent: level + "%"
    property int _said: 100          // на каком проценте уже предупредили
    onChargingChanged: if (charging) _said = 100
    onLevelChanged: _check()
    onLowChanged: _check()
    function _check() {
        const at = level <= 5 ? 5 : 15;
        if (!low || _said <= at) return;
        _said = at;
        Env.run(["notify-send", "-a", L.t("Батарея"), "-u", at === 5 ? "critical" : "normal", L.t("Батарея садится: ") + percent, L.t("Подключи зарядку")]);
    }
}
