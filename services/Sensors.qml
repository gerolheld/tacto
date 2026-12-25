pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Температуры и вентилятор: всё, что нашлось в hwmon. Опрашивается, только пока кто-то смотрит.
Singleton {
    id: root
    property int watchers: 0
    property var found: []           // [[вид, путь]]
    property var vals: ({})          // путь -> °C или об/мин
    property var peaks: ({})         // самое горячее с тех пор, как открыли глаза
    readonly property var kinds: ({ cpu: [L.t("Процессор"), L.t("ЦП")], gpu: [L.t("Видеокарта"), L.t("ГП")], vram: [L.t("Видеопамять"), L.t("ВП")], ssd: [L.t("Накопитель"), "SSD"], ram: [L.t("Память"), L.t("ОЗУ")] })
    readonly property var temps: {   // [{ id, name, short, val, peak }]
        const out = [], n = {};
        for (const [k, p] of found) { if (k === "fan" || !(vals[p] > 0)) continue; n[k] = (n[k] ?? 0) + 1; const s = n[k] > 1 ? " " + n[k] : ""; out.push({ id: p, kind: k, name: kinds[k][0] + s, short: kinds[k][1] + s, val: vals[p], peak: peaks[p] ?? vals[p] }); }
        if (Sys._nv && Sys.gpuTemp > 0) out.splice(1, 0, { id: "nv", kind: "gpu", name: kinds.gpu[0], short: kinds.gpu[1], val: Sys.gpuTemp, peak: peaks.nv ?? Sys.gpuTemp });
        return out;
    }
    readonly property bool hasFan: found.some(f => f[0] === "fan")
    readonly property real fan: found.reduce((m, f) => f[0] === "fan" ? Math.max(m, vals[f[1]] ?? 0) : m, 0)     // самый быстрый, об/мин
    // Температуру NVIDIA знает только Sys
    readonly property bool _nv: watchers > 0 && Sys._nv
    on_NvChanged: Sys.watchers += _nv ? 1 : -1
    Process {
        running: true
        command: ["sh", "-c", `l() { cat "$1" 2>/dev/null; }
for h in /sys/class/hwmon/hwmon*; do n=$(l $h/name); case $n in
  k10temp|coretemp|zenpower|cpu_thermal) [ -r $h/temp1_input ] && echo "1 cpu $h/temp1_input";;
  xe|i915|amdgpu|nouveau) g=; v=
    for t in $h/temp*_input; do [ -r "$t" ] || continue; case $(l "\${t%_input}_label") in pkg|edge|"") [ -z "$g" ] && g=$t;; vram|mem) [ -z "$v" ] && v=$t;; esac; done
    [ -n "$g" ] && echo "2 gpu $g"; [ -n "$v" ] && echo "3 vram $v"
    for t in $h/fan*_input; do [ -r "$t" ] && echo "9 fan $t"; done;;
  nvme|drivetemp) [ -r $h/temp1_input ] && echo "4 ssd $h/temp1_input";;
  spd5118|jc42) [ -r $h/temp1_input ] && echo "5 ram $h/temp1_input";;
  *) for t in $h/fan*_input; do [ -r "$t" ] && echo "9 fan $t"; done;;
esac; done | sort -s -k1,1`]
        stdout: StdioCollector { onStreamFinished: { const seen = {}; root.found = text.split("\n").filter(x => x).map(x => x.split(" ").slice(1)).filter(x => x[0] !== "ram" || !seen.ram && (seen.ram = true)); } }
    }
    Instantiator { id: files; model: root.watchers > 0 ? root.found.map(f => f[1]) : []; delegate: FileView { required property string modelData; path: modelData; blockLoading: true; printErrors: false } }
    Timer {
        interval: Perf.widgets === "rare" ? 10000 : 3000; repeat: true; running: root.watchers > 0 && root.found.length > 0; triggeredOnStart: true
        onTriggered: {
            const v = {}, top = Object.assign({}, root.peaks);
            for (let i = 0; i < files.count; i++) { const f = files.objectAt(i) as FileView, fan = f.modelData.includes("/fan"); f.reload(); v[f.modelData] = (+f.text() || 0) / (fan ? 1 : 1000); if (!fan) top[f.modelData] = Math.max(v[f.modelData], (top[f.modelData] ?? 0)); }
            if (Sys._nv) top.nv = Math.max(Sys.gpuTemp, top.nv ?? 0);
            root.vals = v; root.peaks = top;
        }
    }
    function forget() { peaks = {}; }      // щелчок по виджету начинает счёт заново
}
