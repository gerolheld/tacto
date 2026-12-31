pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core

// Всё, что связано с Hyprland: команды на Lua, столы, окна, раскладка, полный экран.
Singleton {
    id: root
    readonly property var active: Hyprland.activeToplevel
    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property string activeClass: active?.lastIpcObject?.class ?? active?.wayland?.appId ?? ""
    readonly property string activeTitle: active?.title ?? ""
    readonly property bool hasWindow: !!active && !!active.workspace && active.workspace.focused
    property string layout: "us"
    property var layouts: ["us", "ru"]
    property string keymapName: ""
    property bool caps: false
    property bool num: false
    property string submap: ""
    property string special: ""           // открытый особый стол

    // Есть ли на столе окна, которые его закрывают (плавающие не в счёт)
    function tiled(ws) { return !!ws && Hyprland.toplevels.values.some(t => t.workspace === ws && (t.lastIpcObject?.floating === false || (t.lastIpcObject?.fullscreen ?? 0) > 0)); }
    readonly property var windows: Hyprland.toplevels.values
    // Настоящий полный экран. Развёрнутое окно (Super+D) сюда не входит, а hasFullscreen у стола его считает
    // В ленте такое окно может уйти за край, на экране остаётся полоска в отступ: тогда оно ничего не закрывает
    function filled(ws) { return !!ws && Games.staged(ws) || !!ws && Hyprland.toplevels.values.some(t => t.workspace === ws && (t.lastIpcObject?.fullscreen ?? 0) >= 2 && onScreen(t.lastIpcObject, ws.monitor)); }
    function onScreen(o, m) { if (!m || !o?.at || !o.size) return true; const w = m.width / (m.scale || 1), x = o.at[0] - m.x; return x < w - 40 && x + o.size[0] > 40; }
    function dispatch(lua) { Hyprland.dispatch(lua); }
    function evalLua(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]); }
    function goto(name) { dispatch("hl.dsp.focus({ workspace = " + (typeof name === "number" ? name : "'" + name + "'") + " })"); }
    function winArg(t) { return "window = 'address:0x" + t.address.replace(/^0x/, "") + "'"; }
    function closeWindow(t) { dispatch("hl.dsp.window.close({ " + winArg(t) + " })"); }
    function focusWindow(t) { dispatch("hl.dsp.focus({ " + winArg(t) + " })"); }
    // То же, но курсор остаётся на месте: нужно доку, иначе он уезжает из-под мыши
    function focusStill(t) { evalLua("local w = hl.get_config('cursor.no_warps'); hl.config({ cursor = { no_warps = true } }); hl.dispatch(hl.dsp.focus({ " + winArg(t) + " })); hl.config({ cursor = { no_warps = w } })"); }
    // Перенести окно на тот стол, где сейчас человек, и отдать ему клавиатуру. Курсор остаётся на месте
    function bring(t) {
        const ws = Hyprland.focusedWorkspace; if (!t || !ws) return;
        const move = t.workspace === ws ? "" : "hl.dispatch(hl.dsp.window.move({ workspace = " + (ws.id > 0 ? ws.id : "'name:" + ws.name + "'") + ", follow = false, " + winArg(t) + " })); ";
        evalLua("local w = hl.get_config('cursor.no_warps'); hl.config({ cursor = { no_warps = true } }); " + move + "hl.dispatch(hl.dsp.focus({ " + winArg(t) + " })); hl.config({ cursor = { no_warps = w } })");
    }
    // Окно программы по номеру процесса или по именам: класс, ярлык, название. Из нескольких то, где человек был последним
    function appWindow(names, pid) {
        const all = windows.filter(w => w.lastIpcObject?.class).sort((a, b) => (a.lastIpcObject.focusHistoryID ?? 999) - (b.lastIpcObject.focusHistoryID ?? 999));
        const own = pid > 0 ? all.find(w => w.lastIpcObject.pid === pid) : null; if (own) return own;
        for (const n of names) {
            const q = (n || "").toLowerCase(), s = q.replace(/\.desktop$/, ""); if (!s) continue;      // у Telegram «.desktop» это часть имени: org.telegram.desktop
            const hit = all.find(w => { const c = w.lastIpcObject.class.toLowerCase(); return c === q || c === s || c.endsWith("." + s) || s.endsWith("." + c) || nameFor(c).toLowerCase() === s; });
            if (hit) return hit;
        }
        return null;
    }
    function focusApp(name) { const t = appWindow([name], 0); if (t) focusWindow(t); return !!t; }
    function floatWindow(t) { dispatch("hl.dsp.window.float({ action = 'toggle', " + winArg(t) + " })"); }
    function fullWindow(t) { dispatch("hl.dsp.window.fullscreen({ " + winArg(t) + " })"); }
    function moveWindow(t, ws) { dispatch("hl.dsp.window.move({ workspace = " + ws + ", follow = false, " + winArg(t) + " })"); }
    function nextLayout() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); }
    function setLayout(i) { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(i)]); }

    // Номер игры Steam из класса окна. Ноль бывает у чужих игр, добавленных в Steam вручную, по нему ничего не найти
    function steamId(cls) { const m = /^steam_app_(\d+)$/i.exec(cls || ""); return m && m[1] !== "0" ? m[1] : ""; }
    // Ярлык программы по классу окна. У игр Steam класс с ярлыком не совпадает, их номер есть только в команде запуска
    function entryFor(cls) {
        if (!cls) return null; const n = steamId(cls); if (!n) return DesktopEntries.heuristicLookup(cls);
        const re = new RegExp("steam://(run|rungameid|launch)/" + n + "(\\D|$)"); return DesktopEntries.applications.values.find(e => re.test(e.command.join(" "))) ?? null;
    }
    function iconFor(cls) {
        if (!cls) return "";
        const e = entryFor(cls), n = steamId(cls);
        return (e?.icon ? Quickshell.iconPath(e.icon, true) : "") || Quickshell.iconPath(n ? "steam_icon_" + n : e?.icon ? e.icon : cls.toLowerCase(), true);
    }
    function nameFor(cls) { return cls === "tacto" ? "tacto" : entryFor(cls)?.name ?? cls; }

    // Виртуальные клавиатуры (wtype, экранная) на миг становятся главными и приносят свою раскладку. На язык они не влияют
    property string _main: ""
    function _virtual(name) { return name.startsWith("hl-virtual-keyboard"); }
    // Спросили, пока прошлый ответ ещё идёт: он может быть уже старым, спрашиваем ещё раз
    property bool _again: false
    function refreshKeys() { if (devices.running) _again = true; else devices.running = true; }
    Process {
        id: devices
        running: true
        command: ["hyprctl", "devices", "-j"]
        onExited: if (root._again) { root._again = false; Qt.callLater(root.refreshKeys); }
        stdout: StdioCollector {
            onStreamFinished: {
                let o; try { o = JSON.parse(text); } catch (e) { return; }
                const l = (o.keyboards || []).filter(x => !root._virtual(x.name)), k = l.find(x => x.main) || l.find(x => x.name === root._main) || l[0]; if (!k) return;
                root._main = k.name;
                root.layouts = k.layout.split(",").map(x => x.trim());
                root.keymapName = k.active_keymap;
                root.layout = root.layouts[k.active_layout_index ?? 0] || root._code(k.active_keymap);
                root.caps = !!k.capsLock; root.num = !!k.numLock;
            }
        }
    }
    function _code(name) { const n = name.toLowerCase(); return n.startsWith("rus") ? "ru" : n.startsWith("eng") ? "us" : n.slice(0, 2); }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "activelayout") { const p = e.data.split(","); if (root._virtual(p[0])) return; root.keymapName = p[p.length - 1]; const c = root._code(root.keymapName); if (root.layouts.includes(c)) root.layout = c; root.refreshKeys(); }
            else if (e.name === "submap") root.submap = e.data;
            else if (e.name === "activespecial") root.special = e.data.split(",")[0].replace(/^special:?/, "") || (e.data.startsWith("special") ? L.t("особый") : "");
            else if (["openwindow", "closewindow", "movewindow", "windowtitle", "fullscreen", "changefloatingmode", "activewindow"].includes(e.name)) late.restart();
        }
    }
    Timer { id: late; interval: 60; onTriggered: Hyprland.refreshToplevels() }
    // Столы Quickshell узнаёт сам. refreshWorkspaces() здесь опережал его, пустые столы терялись, а потом появлялись двойниками с номером -1
    // После перезагрузки окна уже известны. Прежняя копия ещё мгновение подписана на них и сыплет в журнал, даём ей уйти
    Timer { id: first; interval: 400; onTriggered: root._ask() }
    function _ask() { Hyprland.refreshToplevels(); }
    function refresh() { late.restart(); }
    Component.onCompleted: Hyprland.toplevels.values.length ? first.start() : _ask()
}
