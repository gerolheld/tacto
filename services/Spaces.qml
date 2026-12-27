pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core

// Рабочие столы для панели: постоянные по порядку, потом именованные, если на них что-то есть.
Singleton {
    id: root
    readonly property var all: Hyprland.workspaces.values
    // Номер стола. Незнакомый стол Quickshell заводит с номером -1, настоящий тогда виден только по имени
    function num(w) { return w.id > 0 ? w.id : /^\d+$/.test(w.name) ? Number(w.name) : 0; }
    readonly property var keys: {
        const ids = all.map(num).filter(n => n > 0), top = Math.max(Settings.v.bar_wsCount, ...ids), out = [];
        for (let i = 1; i <= top; i++) if (i <= Settings.v.bar_wsCount || ids.includes(i)) out.push(String(i));
        all.filter(x => !num(x) && !x.name.startsWith("special") && (x.toplevels.values.length || x.focused)).forEach(x => out.push(x.name));
        return out;
    }
    readonly property string current: { const f = Hyprland.focusedWorkspace; return !f ? "" : f.id > 0 ? String(f.id) : f.name; }
    readonly property int index: Math.max(0, keys.indexOf(current))
    function ws(key) { return all.find(x => (x.id > 0 ? String(x.id) : x.name) === key) ?? null; }
    function wins(key) { return ws(key)?.toplevels.values ?? []; }
    function urgent(key) { return ws(key)?.urgent ?? false; }
    function mark(key) { return /^\d+$/.test(key) ? key : key.slice(0, 1).toUpperCase(); }
    // Повторное нажатие возвращает на прежний стол, поэтому двойной щелчок уводил и тут же приводил назад: второй щелчок подряд не в счёт
    function go(key) { const now = Date.now(); if (key === _to && now - _went < 450) return; _to = key; _went = now; Hypr.goto(/^\d+$/.test(key) ? Number(key) : "name:" + key); }
    property string _to: ""
    property real _went: 0
    // Сосед: 1 следующий, -1 предыдущий. Порядок, края и «по кругу» решает hypr/spaces.lua, один на клавиши, колесо и панель
    function step(d) { const i = keys.indexOf(current) + d; if (Settings.v.desks_loop || i >= 0 && i < keys.length) Sfx.play("tick"); Hypr.evalLua("if tacto_spaces then tacto_spaces.step(" + d + ") else hl.dispatch(hl.dsp.focus({ workspace = 'm" + (d > 0 ? "+" : "-") + "1' })) end"); }
    // Колесо: n больше нуля значит «от себя»
    function wheel(n) { const now = Date.now(); if (now - _at < 90) return; _at = now; step((n > 0 ? -1 : 1) * (Settings.v.desks_wheel === "down" ? 1 : -1)); }
    property real _at: 0
    // Упёрлись в край: d в какую сторону
    signal edge(int d, bool side)
    property real _hit: 0        // когда упёрлись в край: пока держат клавишу или крутят колесо, стук один, а не очередь
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "custom" && e.data.startsWith("tacto-edge,")) { const now = Date.now(); if (now - root._hit > 350) Sfx.play("stop"); root._hit = now; const p = e.data.split(","); root.edge(Number(p[1]), p[2] === "side"); } } }
}
