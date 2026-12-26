pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core

// Рабочие столы для панели: постоянные по порядку, потом именованные, если на них что-то есть.
Singleton {
    id: root
    readonly property var all: Hyprland.workspaces.values
    readonly property var keys: {
        const ids = all.filter(x => x.id > 0).map(x => x.id), top = Math.max(Settings.v.bar_wsCount, ...ids), out = [];
        for (let i = 1; i <= top; i++) if (i <= Settings.v.bar_wsCount || ids.includes(i)) out.push(String(i));
        all.filter(x => x.id < 0 && !x.name.startsWith("special") && (x.toplevels.values.length || x.focused)).forEach(x => out.push(x.name));
        return out;
    }
    readonly property string current: { const f = Hyprland.focusedWorkspace; return !f ? "" : f.id > 0 ? String(f.id) : f.name; }
    readonly property int index: Math.max(0, keys.indexOf(current))
    function ws(key) { return all.find(x => (x.id > 0 ? String(x.id) : x.name) === key) ?? null; }
    function wins(key) { return ws(key)?.toplevels.values ?? []; }
    function urgent(key) { return ws(key)?.urgent ?? false; }
    function mark(key) { return /^\d+$/.test(key) ? key : key.slice(0, 1).toUpperCase(); }
    function go(key) { Hypr.goto(/^\d+$/.test(key) ? Number(key) : "name:" + key); }
    // Сосед: 1 следующий, -1 предыдущий. Порядок, края и «по кругу» решает hypr/spaces.lua, один на клавиши, колесо и панель
    function step(d) { const i = keys.indexOf(current) + d; if (Settings.v.desks_loop || i >= 0 && i < keys.length) Sfx.play("tick"); Hypr.evalLua("if tacto_spaces then tacto_spaces.step(" + d + ") else hl.dispatch(hl.dsp.focus({ workspace = 'm" + (d > 0 ? "+" : "-") + "1' })) end"); }
    // Колесо: n больше нуля значит «от себя»
    function wheel(n) { const now = Date.now(); if (now - _at < 90) return; _at = now; step((n > 0 ? -1 : 1) * (Settings.v.desks_wheel === "down" ? 1 : -1)); }
    property real _at: 0
    // Упёрлись в край: d в какую сторону
    signal edge(int d, bool side)
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "custom" && e.data.startsWith("tacto-edge,")) { Sfx.play("stop"); const p = e.data.split(","); root.edge(Number(p[1]), p[2] === "side"); } } }
}
