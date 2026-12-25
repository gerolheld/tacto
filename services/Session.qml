pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Питание и сеанс. В песочнице и пока мы не главная оболочка команды только пишутся в журнал.
Singleton {
    id: root
    property bool uwsm: false
    property string up: ""
    readonly property var acts: [
        { id: "lock", n: L.t("Блокировка"), i: "lock", hold: false }, { id: "sleep", n: L.t("Сон"), i: "moon", hold: false }, { id: "logout", n: L.t("Выйти"), i: "logout", hold: true },
        { id: "restart", n: L.t("Перезагрузка"), i: "restart", hold: true }, { id: "off", n: L.t("Выключить"), i: "power", hold: true }]
    Process { running: true; command: ["uwsm", "check", "is-active"]; onExited: code => root.uwsm = code === 0 }
    Process { id: uptime; command: ["cat", "/proc/uptime"]; stdout: StdioCollector { onStreamFinished: { const m = Math.floor(parseFloat(text) / 60), h = Math.floor(m / 60), d = Math.floor(h / 24); root.up = d ? d + L.t(" д ") + h % 24 + L.t(" ч") : h ? h + L.t(" ч ") + m % 60 + L.t(" мин") : m + L.t(" мин"); } } }
    function refresh() { uptime.running = true; }
    function run(id) {
        Ctl.close("power");
        if (id === "lock") Ctl.locked = true;
        else if (id === "sleep") Env.system(["systemctl", "suspend"], L.t("сон"));
        else if (id === "logout") Env.system(uwsm ? ["uwsm", "stop"] : ["hyprctl", "dispatch", "hl.dsp.exit()"], L.t("выход"));
        else if (id === "restart") Env.system(["systemctl", "reboot"], L.t("перезагрузка"));
        else if (id === "off") Env.system(["systemctl", "poweroff"], L.t("выключение"));
    }
    function screen(on) { Env.system(["hyprctl", "dispatch", "hl.dsp.dpms({ action = '" + (on ? "on" : "off") + "' })"], on ? L.t("включить экран") : L.t("погасить экран")); }
}
