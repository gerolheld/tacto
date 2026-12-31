pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Виджеты рабочего стола. Каждый тип лежит отдельной папкой: widgets/имя/widget.json и Widget.qml.
// Свои можно класть в ~/.config/tacto/widgets. Место считается в крупных ячейках, дробное при мелкой сетке.
Singleton {
    id: root
    property var raw: ({})           // как в widget.json, по-русски
    readonly property var types: {   // id -> { id, name, icon, about, sizes, settings, dir }
        const out = {};
        for (const id in raw) {
            const w = raw[id];
            out[id] = Object.assign({}, w, { name: L.t(w.name), about: L.t(w.about ?? ""), settings: (w.settings ?? []).map(s => Object.assign({}, s, { n: L.t(s.n), h: s.h ? L.t(s.h) : s.h, o: s.o ? s.o.map(o => [o[0], L.t(o[1])]) : s.o })) });
        }
        return out;
    }
    property real cols: 12           // сколько крупных ячеек влезает, кратно четверти
    property real rows: 7
    // Сетка идёт до самых краёв экрана. Сколько её с каждой стороны закрывают панель и док: новое и готовые раскладки ставим мимо них
    property var edge: ({ l: 0, t: 0, r: 0, b: 0, low: 0 })   // b вместе с доком, low без него: углы док не закрывает
    // До 25.12.2026 сетка начиналась после панели. Один раз сдвигаем прежнюю расстановку, чтобы на экране она осталась там же
    function widen(dx, dy) {
        if (Settings.v.widgets_whole || Settings.previewing) return; const q = v => Math.round(v * 4) / 4;
        const go = l => { const mx = Math.max(0, ...l.map(w => w.x + w.w)), my = Math.max(0, ...l.map(w => w.y + w.h)), ax = Math.max(0, Math.min(q(dx), q(cols - mx))), ay = Math.max(0, Math.min(q(dy), q(rows - my))); return l.map(w => Object.assign({}, w, { x: w.x + ax, y: w.y + ay })); };
        Settings.set("widgets.whole", true); Settings.set("widgets.layout", Settings.isUser("widgets.layout") ? go(saved) : home()); if (sets.length) Settings.set("widgets.sets", sets.map(s => Object.assign({}, s, { l: go(s.l) })));
    }
    // Стартовая расстановка на этом экране: что по центру, остаётся по центру, что в углу, остаётся в углу. Панель не задевает
    function home() {
        const q = v => Math.round(v * 4) / 4, at = (p, size, all, all0, a, b) => Math.max(0, Math.min(all - size, Math.max(a, Math.min(all - b - size, q(p / Math.max(0.25, all0 - size) * (all - size))))));
        return Settings.def("widgets.layout").map(w => { const m = Math.min(w.w, Math.floor(cols)), h = Math.min(w.h, Math.floor(rows)); return Object.assign({}, w, { x: at(w.x, m, cols, 13, edge.l, edge.r), y: at(w.y, h, rows, 7.25, edge.t, edge.low ?? 0), w: m, h: h }); });
    }
    function fresh() { keepPast(); _set(home()); }
    property var preview: null       // { id: { x, y, w, h } }: что показываем, пока тянут
    property int typing: 0           // в скольких виджетах сейчас пишут
    property var picked: []          // выбранные в правке
    property point cursor: Qt.point(-1, -1)   // курсор над столом, чтобы Точка знала, куда смотреть
    onCursorChanged: stir()
    // Между окнами оболочки курсор на миг ничей: ждём, не подхватит ли его соседнее, и только потом забываем
    property var _eye: null
    function see(who, x, y) { _eye = who; gone.stop(); cursor = Qt.point(x, y); }
    function lose(who) { if (_eye === who) { _eye = null; gone.restart(); } }
    Timer { id: gone; interval: 600; onTriggered: root.cursor = Qt.point(-1, -1) }
    property bool awake: true
    function stir() { awake = true; nap.restart(); }
    Timer { id: nap; running: true; interval: 12000; onTriggered: root.awake = false }
    // Виды: из чего сделан каждый виджет и какой он формы. Свой выбор у виджета важнее
    readonly property var looks: ({
        plain: { mat: "card", shape: "card", mats: {}, shapes: {} },
        gear: { mat: "card", shape: "card", mats: { clock: "mesh", media: "dark", glyph: "dark", calendar: "white", timer: "red", volume: "metal", toggles: "white", weather: "dark", system: "card", spotify: "dark", spectrum: "dark", pulse: "dark", relief: "dark", poster: "dark", cassette: "metal", meters: "white", mixer: "dark", lyrics: "card", todo: "white", focus: "red", net: "mesh", temps: "metal", world: "dark", updates: "card" }, shapes: { focus: "round", todo: "soft", meters: "soft", pulse: "round", glyph: "round", calendar: "soft", timer: "round", volume: "round", toggles: "soft", weather: "leaf", photo: "soft" } },
        swarm: { mat: "air", shape: "card", mats: { photo: "card" }, shapes: { focus: "round", glyph: "round", pulse: "round", volume: "round", toggles: "round", photo: "soft" } },
        poster: { mat: "card", shape: "sharp", mats: { clock: "white", calendar: "red", media: "dark", volume: "red", toggles: "white", timer: "white", system: "dark", weather: "card", spectrum: "red", pulse: "dark", relief: "dark", poster: "dark", cassette: "white", meters: "card", mixer: "dark", lyrics: "red", todo: "white", focus: "red", net: "dark", temps: "card", world: "white", updates: "red" }, shapes: {} }
    })
    readonly property var look: looks[Settings.v.widgets_look] ?? looks.plain
    readonly property var mats: [["auto", L.t("Как в наборе")], ["card", L.t("Серый")], ["dark", L.t("Чёрный")], ["mesh", L.t("Сетка")], ["metal", L.t("Металл")], ["white", L.t("Белый")], ["red", L.t("Красный")], ["air", L.t("Без подложки")]]
    function mat(w) { const m = w?.o?.mat; return m && m !== "auto" ? m : w?.o?.bare ? "air" : look.mats[w?.type] ?? look.mat; }
    function shape(w, round) { const s = w?.o?.shape; return s && s !== "auto" ? s : look.shapes[w?.type] ?? (round && look.shape !== "sharp" ? "round" : look.shape); }
    readonly property var common: [{ k: "mat", t: "enum", d: "auto", n: L.t("Материал"), o: mats }, { k: "fx", t: "bool", d: true, n: L.t("Живой") }]
    readonly property real unit: 1 / Number(Settings.v.widgets_density)
    readonly property var saved: Settings.v.widgets_layout
    readonly property var list: preview ? settle(saved.map(w => preview[w.id] ? Object.assign({}, w, preview[w.id]) : w), Object.keys(preview)) : saved
    readonly property var ids: saved.map(w => w.id)
    readonly property bool shown: Settings.v.widgets_on && Perf.widgets !== "no"
    // Занято закреплённым, или соседям некуда отойти: сюда не встанет
    readonly property bool bad: { if (!preview) return false; const m = list.filter(w => preview[w.id]); return list.some(o => !preview[o.id] && m.some(w => hit(w, o))); }
    function get(id) { return list.find(w => w.id === id) ?? null; }
    // Настройка, которая сейчас ничего не меняет, не показывается: "when": { "face": "digits" }
    function fits(s, o) { return !s.when || Object.keys(s.when).every(k => String(o[k]) === String(s.when[k])); }
    function opts(w) { const t = types[w?.type], o = {}; if (t) (t.settings || []).forEach(s => o[s.k] = s.d); return Object.assign(o, w?.o || {}); }
    function hit(a, b) { const e = 0.001; return a.x < b.x + b.w - e && b.x < a.x + a.w - e && a.y < b.y + b.h - e && b.y < a.y + a.h - e; }
    function snap(v) { return Math.round(v / unit) * unit; }
    function spot(list, w) {         // ближайшее свободное место
        let best = null, d0 = 1e9; const nx = Math.floor((cols - w.w) / unit + 0.001), ny = Math.floor((rows - w.h) / unit + 0.001);
        for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) { const x = i * unit, y = j * unit, d = (x - w.x) * (x - w.x) + (y - w.y) * (y - w.y); if (d >= d0) continue; const r = { x: x, y: y, w: w.w, h: w.h }; if (list.some(o => hit(r, o))) continue; d0 = d; best = r; }
        return best;
    }
    function settle(list, moved) {   // сдвинутые и запертые стоят на месте, остальные расступаются
        const done = list.filter(w => moved.includes(w.id) || w.lock), free = list.filter(w => !done.includes(w)), out = {};
        free.forEach((w, i) => { const s = done.some(o => hit(o, w)) ? spot(done.concat(free.slice(i + 1).filter(o => !done.some(q => hit(q, o)))), w) || spot(done, w) : null; const n = s ? Object.assign({}, w, { x: s.x, y: s.y }) : w; done.push(n); out[w.id] = n; });
        return list.map(w => out[w.id] ?? w);
    }

    // История правок
    property var past: []
    property var future: []
    function save(l) { keepPast(); _set(l); }
    // Готовая раскладка меняет и вид, поэтому в истории лежит всё вместе
    function shot() { return { l: saved, look: Settings.v.widgets_look, cell: Settings.v.widgets_cell, gap: Settings.v.widgets_gap }; }
    function keepPast() { _tuned = ""; past = past.concat([shot()]).slice(-60); future = []; }
    function _back(s) { for (const k of ["look", "cell", "gap"]) if (Settings.v["widgets_" + k] !== s[k]) Settings.set("widgets." + k, s[k]); _tuned = ""; _set(s.l); }
    function _set(l) { Settings.set("widgets.layout", l); picked = picked.filter(id => l.some(w => w.id === id)); }
    function undo() { if (!past.length) { Sfx.play("stop"); return; } const s = past[past.length - 1]; future = future.concat([shot()]); past = past.slice(0, -1); _back(s); Sfx.play("tick"); }
    function redo() { if (!future.length) { Sfx.play("stop"); return; } const s = future[future.length - 1]; past = past.concat([shot()]); future = future.slice(0, -1); _back(s); Sfx.play("tick"); }

    function commit() { const l = list, ok = !bad; preview = null; if (ok && JSON.stringify(l) !== JSON.stringify(saved)) save(l); return ok; }
    function remove(ids) { save(saved.filter(w => !ids.includes(w.id))); }
    // Настройку помнит история, а число или строка за один ход это один шаг. Написанное в заметке сюда не попадает: это не настройка
    property string _tuned: ""
    Timer { id: tuned; interval: 1200; onTriggered: root._tuned = "" }
    function _knob(type, k) { return common.concat(types[type]?.settings ?? []).find(s => s.k === k) ?? null; }
    function opt(id, k, v) {
        const w = saved.find(x => x.id === id), s = _knob(w?.type, k), long = s?.t === "int" || s?.t === "string";
        if (s && !(long && _tuned === id + k)) keepPast(); if (long) { _tuned = id + k; tuned.restart(); }
        Settings.set("widgets.layout", saved.map(w => w.id === id ? Object.assign({}, w, { o: Object.assign({}, w.o, { [k]: v }) }) : w));
    }
    function rig(id, o) { save(saved.map(w => w.id === id ? Object.assign({}, w, { o: Object.assign({}, w.o, o) }) : w)); }      // собранный пользователем: рисунок и материал одним шагом
    function lock(ids) { const on = !ids.every(id => get(id)?.lock); save(saved.map(w => ids.includes(w.id) ? Object.assign({}, w, { lock: on }) : w)); }
    // Сдвиг группы: вся группа упирается в край вместе
    function shifted(ids, dx, dy) {
        const l = saved.filter(w => ids.includes(w.id) && !w.lock); if (!l.length) return null;
        dx = Math.max(-Math.min(...l.map(w => w.x)), Math.min(Math.min(...l.map(w => cols - w.x - w.w)), dx)); dy = Math.max(-Math.min(...l.map(w => w.y)), Math.min(Math.min(...l.map(w => rows - w.y - w.h)), dy));
        const o = {}; l.forEach(w => o[w.id] = { x: snap(w.x + dx), y: snap(w.y + dy), w: w.w, h: w.h }); return o;
    }
    function nudge(ids, dx, dy) { const p = shifted(ids, dx * unit, dy * unit); if (!p) return false; preview = p; const same = saved.every(w => !p[w.id] || p[w.id].x === w.x && p[w.id].y === w.y); if (same) { preview = null; return false; } return commit(); }
    function grow(ids, dx, dy) {
        const p = {}; let any = false;
        saved.filter(w => ids.includes(w.id) && !w.lock).forEach(w => {
            const c = size(w.type, w.w + dx * unit, w.h + dy * unit); if (c[0] === w.w && c[1] === w.h || w.x + c[0] > cols + 0.001 || w.y + c[1] > rows + 0.001) return; any = true; p[w.id] = { x: w.x, y: w.y, w: c[0], h: c[1] };
        });
        if (!any) return false; preview = p; return commit();
    }
    // Место для нового: сначала мимо панели и дока, потом где угодно
    function room(w) {
        const wall = [[0, 0, edge.l, rows], [0, 0, cols, edge.t], [cols - edge.r, 0, edge.r, rows], [0, rows - edge.b, cols, edge.b]].filter(b => b[2] > 0 && b[3] > 0).map(b => ({ x: b[0], y: b[1], w: b[2], h: b[3] })), at = { x: edge.l, y: edge.t, w: w[0], h: w[1] };
        return spot(saved.concat(wall), at) || spot(saved, at);
    }
    function add(type, size, o) {
        const t = types[type]; if (!t) return false; const z = size || t.start || t.sizes[0], s = room(z); if (!s) return false;
        let n = 1; while (saved.some(w => w.id === "w" + n)) n++;
        save(saved.concat([{ id: "w" + n, type: type, x: s.x, y: s.y, w: z[0], h: z[1], o: o ?? {} }])); picked = ["w" + n]; return true;
    }
    // Новый виджет прямо под рукой: он сразу на столе и едет за мышью. Отпустили, где тесно: будто и не брали. В истории это один шаг
    property var _ahead: []
    function fetch(type, x, y) {
        const t = types[type]; if (!t) return null; const z = t.start || t.sizes[0]; if (z[0] > cols || z[1] > rows) return null;
        let n = 1; while (saved.some(w => w.id === "w" + n)) n++;
        const w = { id: "w" + n, type: type, x: snap(Math.max(0, Math.min(cols - z[0], x - z[0] / 2))), y: snap(Math.max(0, Math.min(rows - z[1], y - z[1] / 2))), w: z[0], h: z[1], o: {} };
        _ahead = future; keepPast(); _set(saved.concat([w])); picked = [w.id]; return w;
    }
    function land(no) {
        const l = list, ok = !no && !bad; preview = null; if (ok) { _set(l); return true; }
        const s = past[past.length - 1]; past = past.slice(0, -1); future = _ahead; if (s) _back(s); return false;
    }
    // Размер любой, меньше самого маленького из widget.json нельзя. Шаг как у сетки
    function least(type) { const l = types[type]?.sizes ?? [[1, 1]]; return [Math.min(...l.map(s => s[0])), Math.min(...l.map(s => s[1]))]; }
    function size(type, w, h) { const m = least(type), f = (v, a) => Math.max(a, Math.round(v / unit) * unit); return [f(w, m[0]), f(h, m[1])]; }
    // Каким его рисовать: растяжимый как есть, остальные в своём размере, самом похожем по форме
    function plan(type, w, h) {
        const t = types[type]; if (!t || t.free) return { free: true, w: Math.max(1, Math.floor(w + 0.001)), h: Math.max(1, Math.floor(h + 0.001)) };
        let b = [1, 1], d0 = 1e9; t.sizes.forEach(s => { const k = Math.min(w / s[0], h / s[1]), d = Math.abs(Math.log(w / h / (s[0] / s[1]))) + 0.5 * Math.abs(Math.log(k)) + (k < 1 ? 0.12 : 0); if (d < d0 - 1e-6) { d0 = d; b = s; } }); return { free: false, w: b[0], h: b[1] };
    }
    function resize(id, w, h) { // из настроек: точный размер, не влезает рядом, ищет место
        const o = get(id); if (!o || o.lock) return false; const c = size(o.type, w, h); if (c[0] > cols || c[1] > rows) return false;
        preview = { [id]: { x: Math.min(o.x, cols - c[0]), y: Math.min(o.y, rows - c[1]), w: c[0], h: c[1] } }; return commit();
    }
    // Именованные раскладки
    readonly property var sets: Settings.v.widgets_sets
    readonly property string current: sets.find(s => JSON.stringify(s.l) === JSON.stringify(saved))?.n ?? ""
    function keepAs(n) { n = n.trim(); if (!n) return; Settings.set("widgets.sets", sets.filter(s => s.n !== n).concat([Object.assign({ n: n }, shot())])); }
    function use(n) { const s = sets.find(x => x.n === n); if (!s) return; keepPast(); _heed(); const to = sets.find(x => x.n === n); _back(Object.assign(shot(), to, { l: _notes(to.l) })); }
    // Написанное в заметках не теряется. Раскладка, с которой уходят, запоминает свежий текст сама; если уходят с несохранённой, заметка переезжает в новую
    function _said(w) { return w.type === "note" ? String(w.o?.text ?? "").trim() : ""; }
    function _bare(l) { return JSON.stringify(l.map(w => { if (w.type !== "note") return w; const o = Object.assign({}, w.o); delete o.text; return Object.assign({}, w, { o: o }); })); }
    function _heed() { const b = _bare(saved), i = sets.findIndex(s => _bare(s.l) === b); if (i >= 0 && JSON.stringify(sets[i].l) !== JSON.stringify(saved)) Settings.set("widgets.sets", sets.map((s, n) => n === i ? Object.assign({}, s, { l: saved }) : s)); }
    function _notes(l) {
        const out = l.slice(), has = t => out.some(w => _said(w) === t) || sets.some(s => s.l.some(w => _said(w) === t));
        saved.filter(w => _said(w) && !has(_said(w))).forEach(w => {
            const i = out.findIndex(x => x.type === "note" && !_said(x)); if (i >= 0) { out[i] = Object.assign({}, out[i], { o: Object.assign({}, out[i].o, { text: w.o.text }) }); return; }
            const s = spot(out, w); let n = 1; while (out.some(x => x.id === "w" + n)) n++; if (s) out.push(Object.assign({}, w, { id: "w" + n, x: s.x, y: s.y }));
        });
        return out;
    }
    function forget(n) { Settings.set("widgets.sets", sets.filter(s => s.n !== n)); }
    // Готовые: вид, размер ячейки и расстановка разом. side: к какому краю прижать на любом экране
    readonly property var ready: [
        { n: "Рой", look: "swarm", cell: 132, gap: 14, l: [["clock",0,0,6,2,{ grain: "2" }],["glyph",0,2.25,2,2],["media",2.5,2.25,4,2],["weather",0,4.75,4,2],["timer",4.5,4.75,1,2],["volume",5.5,5.25,1,1]] },
        { n: "Рой справа", look: "swarm", cell: 132, gap: 14, side: "right", l: [["clock",0,0,6,2,{ grain: "2" }],["media",0,2.25,4,2],["glyph",4,2.25,2,2],["calendar",0,4.5,2,2],["weather",2,4.5,4,2]] },
        { n: "Тишина", look: "swarm", cell: 132, gap: 14, side: "center", l: [["clock",0,0,6,2,{ grain: "2" }],["glyph",2.5,2.25,1,1]] },
        { n: "Музыка", look: "swarm", cell: 132, gap: 14, side: "bottom", l: [["media",0,0,4,2],["glyph",4,0,2,2],["volume",6,1,1,1],["clock",6,0,2,1]] },
        { n: "Концерт", look: "swarm", cell: 132, gap: 14, l: [["clock",0,0,4,1],["pulse",0,1.25,2,2],["relief",2.25,1.25,4,2],["spectrum",0,3.5,6,1]] },
        { n: "Приборы", look: "gear", cell: 132, gap: 14, l: [["clock",0,0,4,2],["media",0,2,2,2],["glyph",2,2,2,2],["calendar",0,4,2,2],["timer",2,4,1,2],["volume",3,4,1,1],["toggles",3,5,1,1,{ what: "dnd" }],["system",4,0,2,1],["weather",4,1,2,1]] },
        { n: "Плакат", look: "poster", cell: 144, gap: 4, l: [["clock",0,0,3,4],["calendar",3,0,2,2,{ face: "leaf" }],["media",3,2,2,2],["glyph",0,4,2,2],["volume",2,4,1,2,{ face: "fill" }],["timer",3,4,1,2],["toggles",4,4,1,1,{ what: "dnd" }],["toggles",4,5,1,1,{ what: "mode" }]] } ]
    function apply(n) {
        const r = ready.find(x => x.n === n); if (!r) return; keepPast(); _heed();
        Settings.set("widgets.look", r.look); Settings.set("widgets.cell", r.cell); Settings.set("widgets.gap", r.gap);
        const w = Math.max(...r.l.map(p => p[1] + p[3])), h = Math.max(...r.l.map(p => p[2] + p[4])), q = v => Math.max(0, Math.round(v * 4) / 4);
        const e = edge, mx = e.l + (cols - e.l - e.r - w) / 2, my = e.t + (rows - e.t - e.b - h) / 2;
        const dx = r.side === "right" ? q(cols - e.r - w) : r.side === "center" || r.side === "bottom" ? q(mx) : e.l, dy = r.side === "center" ? q(my) : r.side === "bottom" ? q(rows - e.b - h) : e.t;
        _set(_notes(r.l.map((p, i) => ({ id: "w" + (i + 1), type: p[0], x: p[1] + dx, y: Math.max(0, Math.min(p[2] + dy, rows - p[4])), w: p[3], h: p[4], o: p[5] ?? {} }))));
    }
    readonly property string worn: { const m = saved.map(w => w.type + w.w + w.h).sort().join(); return ready.find(r => r.look === Settings.v.widgets_look && r.l.map(p => p[0] + p[3] + p[4]).sort().join() === m && (!r.side || saved.length > 0 && saved[0].x > edge.l))?.n ?? ""; }

    function rescan() { scan.running = false; scan.running = true; }
    Process {
        id: scan
        running: true
        command: ["sh", "-c", "for d in \"$0\" \"$1\"; do for f in \"$d\"/*/widget.json; do [ -f \"$f\" ] && printf '\\001%s\\n' \"$(dirname \"$f\")\" && cat \"$f\"; done; done", Env.shellDir + "/widgets", Env.configDir + "/widgets"]
        stdout: StdioCollector { onStreamFinished: { const t = {}; text.split("\u0001").filter(x => x).forEach(p => { const n = p.indexOf("\n"), dir = p.slice(0, n), id = dir.split("/").pop(); try { t[id] = Object.assign(JSON.parse(p.slice(n)), { id: id, dir: dir }); } catch (e) { console.warn("виджет", id, "не читается:", e.message); } }); root.raw = t; } }
    }
}
