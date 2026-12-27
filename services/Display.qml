pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Режим экрана. Новый режим сам откатывается через 15 секунд, если его не подтвердить.
Singleton {
    id: root
    property var monitors: []
    property string pending: ""      // ждёт подтверждения
    property string output: ""
    property var before: null        // правила всех экранов до смены
    property var _next: null         // и после
    property int left: 0
    function refresh() { q.running = true; }
    function modeOf(m) { return m.width + "x" + m.height + "@" + m.refreshRate.toFixed(2); }
    function list(m) {               // без повторов, по убыванию
        const seen = {}, out = [];
        (m.availableModes || []).forEach(s => { const p = s.match(/^(\d+)x(\d+)@([\d.]+)Hz$/); if (!p) return; const res = p[1] + "×" + p[2], hz = Math.round(+p[3]), id = res + hz; if (!seen[id]) { seen[id] = 1; out.push({ mode: p[1] + "x" + p[2] + "@" + p[3], res: res, w: +p[1], h: +p[2], hz: hz }); } });
        return out.sort((a, b) => b.w * b.h - a.w * a.h || b.hz - a.hz);
    }
    // Меняется только режим: место, масштаб и поворот остаются какие были. Один экран всегда стоит в начале
    function _rule(m, mode) { return { mode: mode, position: monitors.length > 1 ? m.x + "x" + m.y : "auto", scale: Math.round(m.scale * 1e6) / 1e6, transform: m.transform ?? 0 }; }
    // Место задаём всем: с «auto» Hyprland переставил бы соседей за тот экран, который меняем. Стал шире или уже: соседи справа и снизу сдвигаются с ним
    function _rules(m, mode) {
        const o = { [m.name]: _rule(m, mode) }, p = mode.match(/^(\d+)x(\d+)/); if (monitors.length < 2) return o;
        const side = (m.transform ?? 0) % 2, size = (w, h) => (side ? [h, w] : [w, h]).map(v => Math.round(v / m.scale)), was = size(m.width, m.height), now = p ? size(+p[1], +p[2]) : was;
        monitors.filter(x => x.name !== m.name && !x.disabled && (x.mirrorOf ?? "none") === "none").forEach(x => { const r = _rule(x, modeOf(x)); r.position = (x.x >= m.x + was[0] ? x.x + now[0] - was[0] : x.x) + "x" + (x.y >= m.y + was[1] ? x.y + now[1] - was[1] : x.y); o[x.name] = r; });
        return o;
    }
    function _all(o) { return Object.keys(o).map(n => lua(n, o[n])).join("; "); }
    function lua(out, r) { return "hl.monitor({ output = '" + out.replace(/['\\\n]/g, "") + "', mode = '" + r.mode + "', position = '" + r.position + "', scale = " + r.scale + ", transform = " + r.transform + " })"; }
    // Подтверждённые режимы, HyprConf кладёт их в hypr.lua
    readonly property string saved: { const l = Settings.v.display_modes, ok = r => r && /^\d+x\d+@[\d.]+$/.test(r.mode) && /^(auto|-?\d+x-?\d+)$/.test(r.position) && r.scale > 0 && r.transform >= 0; return Object.keys(l).filter(o => ok(l[o])).map(o => lua(o, l[o])).join("\n"); }
    function apply(m, mode) {
        if (!Env.main) return;
        output = m.name; before = _rules(m, modeOf(m)); _next = _rules(m, mode); pending = mode; left = 15; Hypr.evalLua(_all(_next)); tick.start();
    }
    function confirm() { tick.stop(); Settings.set("display.modes", Object.assign({}, Settings.v.display_modes, _next)); pending = ""; refresh(); }
    function revert() { tick.stop(); Hypr.evalLua(_all(before)); pending = ""; again.start(); }
    Timer { id: tick; interval: 1000; repeat: true; onTriggered: if (--root.left <= 0) root.revert(); else Sfx.play("tick") }
    Timer { id: again; interval: 600; onTriggered: root.refresh() }
    Process { id: q; command: ["hyprctl", "monitors", "-j"]; stdout: StdioCollector { onStreamFinished: { try { root.monitors = JSON.parse(text); } catch (e) {} } } }
}
