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
    // Колесо упирается в края
    function step(n) {
        const i = keys.indexOf(current) + (n > 0 ? -1 : 1);
        if (i < 0 || i >= keys.length) { Sfx.play("stop"); return false; } Sfx.play("tick"); go(keys[i]); return true;
    }
}
