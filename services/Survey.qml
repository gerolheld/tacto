pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import "../core/fuzzy.js" as Fuzzy

// Обзор окон: что открыто, что ищут, что выбрано и что несут. Рисует modules/overview.
Singleton {
    id: root
    readonly property bool open: Ctl.overview
    property string view: "desk"          // desk: окна этого стола и лента, all: сетка всех столов
    property string query: ""
    property string sel: ""               // адрес выбранного окна
    property string desk: ""              // выбранный стол в сетке
    property var carry: null              // окно, которое несут
    property string over: ""              // стол под ним
    readonly property bool calm: Perf.paused         // игра: одни снимки, ничего живого

    readonly property var wins: Hypr.windows.filter(t => t.workspace && t.wayland && t.lastIpcObject?.size)
    function keyOf(ws) { return !ws ? "" : ws.id > 0 ? String(ws.id) : ws.name; }
    // Выбранное окно закрылось: выбор переходит на то, где человек был перед ним, иначе Delete и Enter молчат
    onWinsChanged: if (open && !seeking && sel && !byAddr(sel)) sel = _first(here)
    function on(key) { return wins.filter(t => keyOf(t.workspace) === key).sort(_order); }
    // Снизу вверх: обычные, плавающие, развёрнутые, внутри по времени последнего фокуса
    function _order(a, b) { const p = a.lastIpcObject, q = b.lastIpcObject, r = o => (o.fullscreen > 0 ? 2 : 0) + (o.floating ? 1 : 0); return r(p) - r(q) || (q.focusHistoryID ?? 99) - (p.focusHistoryID ?? 99); }
    readonly property var desks: { const l = Spaces.keys.slice(); wins.forEach(t => { const k = keyOf(t.workspace); if (k.startsWith("special") && !l.includes(k)) l.push(k); }); return l; }
    function deskName(k) { return k.startsWith("special") ? L.t("Особый стол") : Spaces.title(k); }
    // Окно на «+» ложится на первый пустой стол, щелчок по «+» добавляет новый
    readonly property string next: Spaces.last < 99 ? String(Spaces.last + 1) : ""
    function grow() { const n = Number(next); if (n > Settings.v.bar_wsCount) Settings.set("bar.wsCount", n); }
    // Убрать можно любой обычный стол: окна переезжают на соседний, следующие столы сдвигаются.
    // На двух экранах номера поделены между ними, и сдвиг увёл бы окна на чужой: там только последний и пустой
    function spareDesk(k) { return /^\d+$/.test(k) && Spaces.last > 1 && Settings.v.bar_wsCount > 1 && (Quickshell.screens.length < 2 || k === String(Settings.v.bar_wsCount) && Number(k) === Spaces.last && k !== here && !Spaces.wins(k).length); }
    function cutDesk(k) { if (!spareDesk(k)) return; Sfx.play("drop"); const n = Number(k); if (Spaces.wins(k).length || n < Spaces.last || k === here) Hypr.evalLua("if tacto_spaces then tacto_spaces.cut(" + n + ") end"); if (n <= Settings.v.bar_wsCount) Settings.set("bar.wsCount", Settings.v.bar_wsCount - 1); }
    readonly property string empty: { const k = Spaces.keys.find(x => /^\d+$/.test(x) && !Spaces.wins(x).length); return k ?? next; }
    function app(t) { return Hypr.nameFor(t.lastIpcObject?.class ?? ""); }
    function title(t) { return t.title || app(t); }

    // Поиск по всем столам: название, программа, класс. Опечатки и чужая раскладка прощаются
    readonly property bool seeking: open && query.trim() !== ""
    readonly property var hits: {
        if (!seeking) return []; const q = query.trim();
        return wins.map(t => ({ t: t, s: Fuzzy.loose(q, [[Fuzzy.norm(app(t)), 1], [Fuzzy.norm(t.title), 0.95], [Fuzzy.norm(t.lastIpcObject.class), 0.8], [_tags(t), 0.7]]) })).filter(x => x.s > 0).sort((a, b) => b.s - a.s).map(x => x.t);
    }
    function _tags(t) { const e = Hypr.entryFor(t.lastIpcObject?.class ?? ""); return e ? Fuzzy.norm((e.genericName ?? "") + " " + Array.from(e.keywords ?? []).join(" ")) : ""; }
    readonly property var offers: seeking && !hits.length ? Launch.list(query.trim(), "app", [], []).filter(r => !r.head).slice(0, 5) : []
    onHitsChanged: if (seeking) sel = hits[0]?.address ?? ""
    onQueryChanged: if (query !== "" && view === "all") view = "desk"

    // За отъехавшим столом: ровный фон, на нём окна видно лучше, чем на обоях
    readonly property color shade: Theme.pitch
    readonly property color back: Settings.v.over_back === "black" ? Theme.pitch : Settings.v.over_back === "theme" ? Theme.base : Theme.slate
    // Свечение выбранного: цвет подписи, а если он бесцветный, то акцент
    readonly property color glow: Theme.solid.hsvSaturation > 0.25 ? Theme.solid : Theme.accent
    property real born: 0                // когда нажали, и через сколько мс двинулись окна
    property int took: 0
    property var page: null               // главная страница: для проверок
    function byAddr(a) { return wins.find(t => t.address === a) ?? null; }
    function _first(key) { const l = on(key); return l.length ? l.reduce((a, b) => (a.lastIpcObject.focusHistoryID ?? 99) <= (b.lastIpcObject.focusHistoryID ?? 99) ? a : b).address : ""; }
    readonly property string here: Spaces.current
    // Стол сменился. Пока обзор открыт, сразу называем Hyprland последнее окно этого стола; а если на выходе стол прыгнул назад, возвращаем
    onHereChanged: {
        if (open) { goal = ""; desk = here; if (!seeking) sel = _first(here); const t = byAddr(_first(here)); if (t) Hypr.focusStill(t); }
        else if (goal && here !== goal && here === _from && Date.now() - _left < 200) { _from = ""; if (target) Hypr.focusStill(target); else Spaces.go(goal); }
    }
    property string _from: ""
    property real _left: 0

    function show(v) {
        if (Ctl.locked || open) return;
        was = Hypr.active; goal = ""; _from = here; born = Date.now(); Hyprland.refreshToplevels(); carry = null; over = ""; query = ""; view = v || "desk"; desk = here; sel = _first(here); target = null;
        Ctl.panel = ""; Sfx.play("open"); Ctl.overview = true;
    }
    property var was: null                // кто был в фокусе до обзора: вышел без выбора, фокус ему и вернётся, а не окну под курсором
    property string goal: ""              // стол, который открывают на выходе
    // Hyprland, забрав клавиатуру у обзора, отдаёт её последнему окну, даже если оно на другом столе, и стол прыгает назад.
    // Поэтому окно называем сами: прежнее, а если стол сменили, последнее на нём
    function hide() {
        if (!open) return; const k = target ? keyOf(target.workspace) : goal || here;
        if (!target) { target = was && keyOf(was.workspace) === k ? was : byAddr(_first(k)) ?? null; if (target) Hypr.focusStill(target); }
        goal = k; _left = Date.now(); leave();
    }
    property real shut: 0                // когда закрыли: мышь, оставшаяся в углу экрана, не должна открыть его снова
    function leave() { if (!open) return; shut = Date.now(); if (_left < born) goal = ""; was = null; carry = null; over = ""; Sfx.play("close"); Ctl.overview = false; }
    // Та же клавиша: окна этого стола, потом все столы, потом закрыть
    function toggle() { if (!open) show(); else if (view === "desk" && !seeking) { view = "all"; Sfx.play("tick"); } else hide(); }

    property var target: null             // к кому уходим: фокус подтверждается ещё раз, когда обзор закрылся
    function pick(t) { if (!t) { hide(); return; } target = t; Hypr.focusWindow(t); hide(); }
    // Пока обзор накрывает экран, столы под ним меняются без анимации
    function opened() { Hypr.evalLua("if tacto_spaces then tacto_spaces.hush(true) end"); }
    function closed() { const t = target, k = goal; Hypr.evalLua("if tacto_spaces then " + (t ? "" : "tacto_spaces.bare() ") + "tacto_spaces.hush(false) end"); target = null; goal = ""; if (!t && k && k !== here) Spaces.go(k); if (t && wins.includes(t) && Hypr.active !== t) Hypr.focusStill(t); }
    // Окно закрывают: больше его не снимаем. Съёмка окна, которое в этот миг исчезает, может оборвать связь с Hyprland.
    // Программа переспросила и осталась: через полторы секунды копия снова живая
    property var dying: []
    function shutWindow(t) { if (!t) return; dying = dying.concat(t.address); spare_.restart(); Hypr.closeWindow(t); }
    // Super+Q, пока открыт обзор: закрываем выбранное в нём окно, а не то, что Hyprland помнит под ним
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name !== "custom" || e.data !== "tacto-close") return; if (root.open) { if (root.view === "desk") root.shutWindow(root.byAddr(root.sel)); } else if (Hypr.hasWindow) Hypr.closeWindow(Hypr.active); } }
    Timer { id: spare_; interval: 1500; onTriggered: root.dying = [] }
    function drop(t, key) {
        const to = key === "+" ? empty : key; if (!t || !to || keyOf(t.workspace) === to) return false;
        if (key === "+" && to === next) grow();
        Hypr.moveWindow(t, /^\d+$/.test(to) ? to : to.startsWith("special") ? "'" + to + "'" : "'name:" + to + "'"); Sfx.play("drop"); return true;
    }
    function goDesk(key) {
        const k = key === "+" ? next || empty : key; if (!k) return;
        if (key === "+" && k === next) grow();
        if (k.startsWith("special")) { Hypr.dispatch("hl.dsp.workspace.toggle_special('" + k.replace(/^special:?/, "") + "')"); leave(); return; }
        if (k !== here) { goal = k; Spaces.go(k); }
    }
    Connections { target: Ctl; function onLockedChanged() { if (Ctl.locked) root.leave(); } }
}
