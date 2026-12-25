pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Нагрузка ПК для островка: числа на выбор, занятость, предупреждения, список программ и их завершение.
Singleton {
    id: root
    readonly property bool on: Isle.takes("load")
    Watch_ { target: Sys.slow; active: root.on && (Settings.v.load_warn || Settings.v.load_show !== "always") }
    component Watch_: QtObject { property var target; property bool active: false; property bool _in: false; onActiveChanged: _put(); Component.onCompleted: _put(); function _put() { if (active === _in) return; _in = active; target.watchers += active ? 1 : -1; } }

    // Всё, что можно вынести в капсулу: [короткое имя, доля, текст, полное имя]
    readonly property var items: ({
        cpu: [L.t("ЦП"), Sys.cpu, Math.round(Sys.cpu * 100) + "%", L.t("Процессор")],
        gpu: [L.t("ГП"), Sys.gpu, Math.round(Sys.gpu * 100) + "%", L.t("Видеокарта")],
        mem: [L.t("ОЗУ"), Sys.mem, Math.round(Sys.mem * 100) + "%", L.t("Память")],
        cpuTemp: [L.t("ЦП"), Sys.temp / 100, Math.round(Sys.temp) + "°", L.t("Температура процессора")],
        gpuTemp: [L.t("ГП"), Sys.gpuTemp / 100, Math.round(Sys.gpuTemp) + "°", L.t("Температура видеокарты")],
        net: ["↓", Math.min(1, Net.down / 2e7), Net.speed(Net.down), L.t("Скорость сети")]
    })
    readonly property var chosen: { const l = Settings.v.load_items.filter(k => items[k] && (k !== "gpu" || Sys.hasGpu)); return l.length ? l.slice(0, 2) : ["cpu"]; }
    function choose(k) { const l = chosen; if (l.includes(k)) { if (l.length > 1) Settings.set("load.items", l.filter(x => x !== k)); else Sfx.play("stop"); } else Settings.set("load.items", l.slice(-1).concat([k])); }
    readonly property real level: Math.max(...chosen.map(k => items[k][1]))

    // Занят: два взгляда подряд выше 70%. Отпускает не сразу, чтобы кружок не мигал
    property bool busy: false
    property int _hot: 0
    property int _cool: 0
    property var _since: ({})        // что не так и с какого времени
    property var _told: ({})         // когда об этом уже сказали
    property string trouble: ""      // hotCpu, hotGpu, mem, disk, stuck
    property string culprit: ""      // кто грузит, если узнали
    property string said: ""         // о чём сказали последним: надпись не меняется, если беда прошла, пока её читают
    signal warned()
    readonly property var words: ({
        hotCpu: ["temp", L.t("Процессор горячий: ") + Math.round(Sys.temp) + "°"], hotGpu: ["temp", L.t("Видеокарта горячая: ") + Math.round(Sys.gpuTemp) + "°"],
        mem: ["ram", L.t("Память кончается: занято ") + Math.round(Sys.mem * 100) + "%"], disk: ["disk", L.t("Мало места: ") + Sys.diskFree.toFixed(1).replace(".", L.lang === "en" || L.lang === "zh" ? "." : ",") + L.t(" ГБ")],
        stuck: ["cpu", culprit ? culprit + L.t(" долго грузит процессор") : L.t("Процессор долго занят")]
    })
    readonly property var _beat: Sys.cpuHist
    on_BeatChanged: if (on) _look()
    function _look() {
        const v = Math.max(Sys.cpu, Sys.gpu), t = Date.now();
        if (v > 0.7) { _cool = 0; if (++_hot >= 2) busy = true; } else { _hot = 0; if (v < 0.5 && ++_cool >= 4) busy = false; }
        if (!Settings.v.load_warn) { trouble = ""; return; }
        // Столько секунд подряд должно держаться, чтобы это было бедой, а не всплеском
        const bad = { hotCpu: [Sys.temp >= Settings.v.load_hotCpu, 15], hotGpu: [Sys.gpuTemp >= Settings.v.load_hotGpu, 15], mem: [Sys.mem * 100 >= Settings.v.load_mem, 10], disk: [Sys.diskFree > 0 && Sys.diskFree < Settings.v.load_disk, 0], stuck: [Sys.cpu > 0.85 && !Games.running, 180] };
        let now = "";
        for (const k in bad) { if (!bad[k][0]) { delete _since[k]; continue; } _since[k] = _since[k] ?? t; if (!now && t - _since[k] >= bad[k][1] * 1000) now = k; }
        if (now) tell(now); else trouble = "";
    }
    function tell(k) {
        trouble = k; const t = Date.now(); if (t - (_told[k] ?? 0) < (k === "disk" ? 6 * 3600e3 : 15 * 60e3)) return;       // об одном и том же не чаще
        _told[k] = t; said = k; if (k === "stuck") { culprit = ""; ask.running = true; } else warned();
    }
    Process { id: ask; command: ["python3", root.tool, "once"]; stdout: StdioCollector { onStreamFinished: { try { const a = JSON.parse(text).apps.sort((x, y) => y.cpu - x.cpu)[0]; root.culprit = a && a.cpu > 0.2 ? root.name(a.id) : ""; } catch (e) {} root.warned(); } } }

    // Список программ: только при открытой карточке
    property int watchers: 0
    property var apps: []
    property real vram: 0            // ГБ
    property real reading: 0         // Б/с
    property real writing: 0
    readonly property string tool: Env.shellDir + "/scripts/load.py"
    Process {
        running: root.watchers > 0
        command: ["python3", root.tool, "watch", "2"]
        stdout: SplitParser { onRead: l => { try { const d = JSON.parse(l); root.apps = d.apps; root.vram = d.vram / 1073741824; root.reading = d.read; root.writing = d.write; } catch (e) {} } }
        onRunningChanged: if (!running) root.apps = []
    }
    // Процесс зовётся не так, как ярлык (zen-bin, Telegram, steamwebhelper): ищем и по имени, и по команде запуска
    property var _known: ({})
    function entry(id) {
        if (id in _known) return _known[id];
        const low = id.toLowerCase().replace(/^\./, ""), bare = ({ steamwebhelper: "steam" })[low] ?? low.replace(/-(bin|wrapped|desktop)$/, ""), all = DesktopEntries.applications.values;
        const cmd = e => String(e.command?.[0] ?? "").split("/").pop().toLowerCase();
        return _known[id] = all.find(e => e.id.toLowerCase() === low) ?? all.find(e => [low, bare].includes(cmd(e)) || e.name.toLowerCase() === bare) ?? all.find(e => e.id.toLowerCase().split(".").includes(bare)) ?? null;
    }
    function icon(id) { const e = entry(id); return e?.icon ? Quickshell.iconPath(e.icon, true) : Hypr.iconFor(id); }
    function name(id) { return id === "quickshell" || id === "qs" ? "tacto" : entry(id)?.name ?? id.replace(/^\./, "").replace(/-(bin|wrapped|desktop)$/, "").replace(/^./, c => c.toUpperCase()); }

    // Завершение: просьбой, а если не послушалась, то силой по второму слову
    property string ending: ""
    property var stuck: ({})         // не послушались
    function finish(a, force) { if (!a.safe || ending) return; ending = a.id; kill.command = ["python3", tool, "stop"].concat(force ? ["-9"] : [], a.pids); kill.running = true; }
    Process {
        id: kill
        stdout: StdioCollector { onStreamFinished: { const o = Object.assign({}, root.stuck); if (text.startsWith("left")) o[root.ending] = true; else delete o[root.ending]; root.stuck = o; Sfx.play(text.startsWith("left") ? "error" : "drop"); root.ending = ""; } }
    }
}
