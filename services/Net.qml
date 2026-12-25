pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.core

// Сеть. В песочнице только чтение.
Singleton {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.filter(d => d.type === DeviceType.Wired)
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredOn: wired.find(d => d.connected) ?? null
    readonly property var wifiNet: wifi?.networks?.values.find(n => n.connected) ?? null
    // Без NetworkManager устройств не видно совсем. Тогда судим по маршруту наружу, иначе панель вечно пугает обрывом сети
    readonly property bool managed: devices.length > 0
    property bool route: true
    readonly property bool online: managed ? !!wiredOn || !!wifiNet : route
    readonly property bool hasWifi: !!wifi
    readonly property string icon: wifiNet && !wiredOn ? "wifi" : "ethernet"
    readonly property string title: wiredOn ? L.t("Кабель") : wifiNet ? wifiNet.name : !managed && route ? L.t("Подключено") : L.t("Нет сети")
    property var addrs: ({})         // имя -> адрес
    property real down: 0            // байт в секунду
    property real up: 0
    property int watchers: 0
    property var _last: null
    readonly property string ip: addrs[wiredOn?.name ?? wifi?.name ?? ""] ?? ""

    function speed(b) { return b < 1024 ? Math.round(b) + L.t(" Б/с") : b < 1048576 ? Math.round(b / 1024) + L.t(" КБ/с") : (b / 1048576).toFixed(1).replace(".", L.lang === "en" || L.lang === "zh" ? "." : ",") + L.t(" МБ/с"); }
    function refresh() { ipq.running = true; }
    onWatchersChanged: if (watchers > 0) refresh()
    onOnlineChanged: refresh()
    Process {
        id: ipq
        command: ["ip", "-j", "-4", "addr"]
        stdout: StdioCollector { onStreamFinished: { try { const o = {}; JSON.parse(text).forEach(d => { if (d.addr_info?.[0]) o[d.ifname] = d.addr_info[0].local; }); root.addrs = o; } catch (e) {} } }
    }
    Timer { interval: 20000; repeat: true; running: !root.managed; triggeredOnStart: true; onTriggered: way.running = true }
    Process { id: way; command: ["ip", "route", "show", "default"]; stdout: StdioCollector { onStreamFinished: root.route = text.trim() !== "" } }
    FileView { id: dev; path: "/proc/net/dev"; blockLoading: true; printErrors: false }
    Timer {
        interval: 1000; repeat: true; running: root.watchers > 0; triggeredOnStart: true
        onTriggered: {
            dev.reload(); let d = 0, u = 0;
            dev.text().split("\n").slice(2).forEach(l => { const p = l.trim().split(/[:\s]+/); if (p.length > 9 && !/^(lo|veth|docker|br-|virbr|tun|tap)/.test(p[0])) { d += +p[1]; u += +p[9]; } });
            const now = Date.now();
            if (root._last) { const t = (now - root._last.t) / 1000; root.down = Math.max(0, (d - root._last.d) / t); root.up = Math.max(0, (u - root._last.u) / t); }
            root._last = { d: d, u: u, t: now };
        }
    }
}
