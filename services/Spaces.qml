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
        all.filter(x => !num(x) && x.name !== play && !x.name.startsWith("special") && (x.toplevels.values.length || x.focused)).forEach(x => out.push(x.name));
        if (play) { const g = all.find(x => x.name === play); if (Settings.v.game_deskShow || g && (g.toplevels.values.length || g.focused)) out.push(play); }
        return out;
    }
    // Игровой стол всегда последний. Имя то же, что во многих готовых конфигах, поэтому их правила ведут туда же
    readonly property string play: Settings.v.game_desk ? "gaming" : ""
    function gaming(key) { return play !== "" && key === play; }
    readonly property int last: Math.max(Settings.v.bar_wsCount, ...all.map(num))       // номер последнего обычного стола
    // Столов больше, чем влезает на панель: видны соседи нынешнего, остальные приезжают при листании. Игровой виден всегда
    readonly property int most: 10
    property int _from: 0
    readonly property var shown: { const g = keys.filter(gaming), l = keys.filter(k => !gaming(k)), n = most - g.length; return keys.length <= most ? keys : l.slice(_from, _from + n).concat(g); }
    function _slide() {
        const l = keys.filter(k => !gaming(k)), n = most - (keys.length - l.length), i = l.indexOf(current); if (keys.length <= most) { _from = 0; return; }
        let s = _from; if (i >= 0) { if (i < s + 1) s = i - 1; if (i > s + n - 2) s = i - n + 2; } _from = Math.max(0, Math.min(l.length - n, s));
    }
    onKeysChanged: _slide()
    onCurrentChanged: _slide()
    // За этим столом есть ещё, но они не показаны
    function edgy(key) { return keys.length > most && !gaming(key) && (key === shown[0] && _from > 0 || shown.indexOf(key) === shown.filter(k => !gaming(k)).length - 1 && _from + most - keys.filter(gaming).length < keys.filter(k => !gaming(k)).length); }
    readonly property string current: { const f = Hyprland.focusedWorkspace; return !f ? "" : f.id > 0 ? String(f.id) : f.name; }
    readonly property int index: Math.max(0, keys.indexOf(current))
    function ws(key) { return all.find(x => (x.id > 0 ? String(x.id) : x.name) === key) ?? null; }
    function wins(key) { return ws(key)?.toplevels.values ?? []; }
    function urgent(key) { return ws(key)?.urgent ?? false; }
    function icon(key) { return gaming(key) ? "game" : ""; }      // вместо номера
    function title(key) { return gaming(key) ? L.t("Игровой стол") : /^\d+$/.test(key) ? L.t("Стол ") + key : key; }
    function mark(key) { return gaming(key) ? "" : /^\d+$/.test(key) ? key : key.slice(0, 1).toUpperCase(); }
    // Повторное нажатие возвращает на прежний стол, поэтому двойной щелчок уводил и тут же приводил назад: второй щелчок подряд не в счёт
    function go(key) { const now = Date.now(); if (key === _to && now - _went < 450) return; _to = key; _went = now; const n = /^\d+$/.test(key); if (key === current || n && /^\d+$/.test(current)) Hypr.goto(n ? Number(key) : "name:" + key); else Hypr.evalLua("if tacto_spaces then tacto_spaces.fly('" + key.replace(/['\\]/g, "\\$&") + "') end"); }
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
