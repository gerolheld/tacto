pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Нагрузка системы. Опрашивается, только пока кто-то смотрит.
Singleton {
    id: root
    property int watchers: 0
    property real cpu: 0          // 0..1
    property real mem: 0
    property real memUsed: 0      // ГБ
    property real memTotal: 0
    property real temp: 0         // °C процессора
    property real gpuTemp: 0
    property real disk: 0
    property real diskFree: 0     // ГБ
    property var cpuHist: new Array(80).fill(0)
    property var _c: null
    property string _tp: ""
    property string _gp: ""
    readonly property int period: Perf.widgets === "rare" ? 10000 : 2000
    // Кто смотрит на график, тот просит живой темп: чем выше нагрузка, тем чаще шаг
    readonly property QtObject fast: QtObject { property int watchers: 0 }
    readonly property int step: fast.watchers > 0 && period === 2000 ? (cpu > 0.75 ? 700 : cpu > 0.45 ? 1200 : 2000) : period
    FileView { id: stat; path: "/proc/stat"; blockLoading: true }
    FileView { id: mi; path: "/proc/meminfo"; blockLoading: true }
    FileView { id: tf; path: root._tp; blockLoading: true; printErrors: false }
    FileView { id: gf; path: root._gp; blockLoading: true; printErrors: false }
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name); case $n in k10temp|coretemp|zenpower|cpu_thermal) echo \"c $h/temp1_input\";; xe|i915|amdgpu|nouveau) for t in $h/temp*_input; do [ -f \"$t\" ] && echo \"g $t\" && break; done;; esac; done"]
        stdout: StdioCollector { onStreamFinished: text.split("\n").forEach(l => { if (l.startsWith("c ")) root._tp = l.slice(2); if (l.startsWith("g ")) root._gp = l.slice(2); }) }
    }
    // У драйвера NVIDIA датчика в hwmon нет. Спрашиваем редко и только бодрствующую карту: вопрос будит её и сажает батарею
    property bool _nv: false
    Process {
        running: true
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && [ -e /proc/driver/nvidia/version ]"]
        onExited: code => root._nv = code === 0
    }
    Process {
        id: nv
        command: ["sh", "-c", "for d in /sys/bus/pci/drivers/nvidia/*:*; do [ \"$(cat \"$d/power/runtime_status\" 2>/dev/null)\" = suspended ] && exit; done; exec nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits"]
        stdout: StdioCollector { onStreamFinished: root.gpuTemp = parseInt(text) || 0 }
    }
    Process { id: df; command: ["df", "-B1", "--output=size,avail", "/"]; stdout: StdioCollector { onStreamFinished: { const p = (text.split("\n")[1] || "").trim().split(/\s+/); if (p.length === 2) { root.disk = 1 - p[1] / p[0]; root.diskFree = p[1] / 1073741824; } } } }
    Timer {
        interval: root.step; repeat: true; running: root.watchers > 0; triggeredOnStart: true
        property int n: 0
        onTriggered: {
            stat.reload(); mi.reload(); if (root._tp) tf.reload(); if (root._gp) gf.reload();
            const p = stat.text().split("\n")[0].split(/\s+/).slice(1).map(Number), idle = p[3] + p[4], all = p.slice(0, 8).reduce((a, b) => a + b, 0);
            if (root._c && all > root._c[1]) { root.cpu = 1 - (idle - root._c[0]) / (all - root._c[1]); root.cpuHist = root.cpuHist.slice(1).concat([root.cpu]); }
            root._c = [idle, all];
            const g = k => +(mi.text().match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1] / 1048576;
            root.memTotal = g("MemTotal"); root.memUsed = root.memTotal - g("MemAvailable"); root.mem = root.memTotal ? root.memUsed / root.memTotal : 0;
            root.temp = (+tf.text() || 0) / 1000; if (root._gp) root.gpuTemp = (+gf.text() || 0) / 1000; else if (root._nv && n % 5 === 0) nv.running = true;
            if (n++ % 15 === 0) df.running = true;
        }
    }
}
