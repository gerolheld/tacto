.pragma library
// Описание своего виджета: { n: имя, wheel: колесо, l: [слои снизу вверх] }. Только данные, кода внутри нет.
// Место слоя в долях виджета: x и y это середина, w и h размер. Поэтому рисунок держится в любом размере.
var MOST = 8;
var base = { x: 0.5, y: 0.5, w: 0.8, h: 0.8, rot: 0, op: 1, c: "ink", c2: "", by: "", how: ["size"], amt: 0.4, soft: 1, roll: false, tap: "", app: "", hide: false, keep: false };
var kinds = {
    wave: { w: 0.86, h: 0.6, form: 0, skin: 1, count: 32, gap: 0.35, bend: 1, twin: false, peak: false, rest: true, bold: 3, way: 0 },
    ring: { w: 0.9, h: 0.9, form: 3, skin: 1, count: 64, gap: 0.35, bend: 1, hole: 0.55, twin: false, peak: false, rest: true, bold: 3, way: 0 },
    dial: { w: 0.8, h: 0.8, src: "cpu", skin: 0, sweep: 270, thick: 0.14, count: 40, gap: 0.35, bend: 1, rest: true },
    bar: { w: 0.8, h: 0.12, src: "progress", skin: 0, up: false, thick: 1, count: 30, gap: 0.35, bend: 1, rest: true },
    text: { w: 0.8, h: 0.3, src: "time", text: "", font: "num", heavy: true, align: 1 },
    cover: { w: 0.5, h: 0.5, r: 0.2, square: true },
    pic: { w: 0.5, h: 0.5, r: 0.2, square: false, path: "" },
    shape: { w: 0.5, h: 0.5, r: 1, square: true, line: 0 },
    icon: { w: 0.24, h: 0.24, icon: "star" }
};
var order = ["wave", "ring", "dial", "bar", "text", "cover", "pic", "shape", "icon"];
var limits = { x: [0, 1], y: [0, 1], w: [0.03, 1], h: [0.03, 1], rot: [-180, 180], op: [0.05, 1], amt: [0.05, 1], soft: [0, 2], form: [0, 3], skin: [0, 4], count: [4, 120], gap: [0, 0.85], bend: [0, 1], hole: [0, 0.9], bold: [1, 14], way: [0, 1], sweep: [60, 360], thick: [0.02, 1], align: [0, 2], r: [0, 1], line: [0, 20] };
var hows = ["size", "op", "spin", "color", "up"];
function copy(o) { return JSON.parse(JSON.stringify(o)); }
// Чужой или старый файл: незнакомое выкидываем, числа держим в границах, недостающее берём обычное
function layer(o) {
    if (!o || typeof o !== "object" || !kinds[o.k]) return null;
    var out = { id: /^[a-z0-9]{1,8}$/.test(o.id) ? o.id : "", k: o.k }, d = Object.assign({}, base, kinds[o.k]);
    for (var k in d) {
        var v = o[k], w = d[k];
        if (typeof w === "number") { v = typeof v === "number" && isFinite(v) ? v : w; if (limits[k]) v = Math.max(limits[k][0], Math.min(limits[k][1], v)); }
        else if (Array.isArray(w)) { v = Array.isArray(v) ? v.filter(function (x) { return hows.indexOf(x) >= 0; }) : w; if (!v.length) v = w; }
        else if (typeof v !== typeof w) v = w;
        else if (typeof v === "string") v = v.slice(0, 300);
        out[k] = v;
    }
    return out;
}
function tidy(d) {
    try { d = copy(d); } catch (e) { d = null; }      // из модели списка приходят не настоящие массивы: переписываем начисто
    if (!d || typeof d !== "object" || !Array.isArray(d.l)) d = ready[0].d;
    var seen = {}, l = d.l.slice(0, MOST).map(layer).filter(function (x) { return x; });
    l.forEach(function (x) { if (!x.id || seen[x.id]) x.id = fresh(l); seen[x.id] = 1; });
    return { n: typeof d.n === "string" ? d.n.slice(0, 40) : "", wheel: typeof d.wheel === "string" ? d.wheel : "", l: l };
}
function fresh(l) { var n = 1; while (l.some(function (x) { return x.id === "a" + n; })) n++; return "a" + n; }
// В настройки идёт только то, что отличается от обычного: файл короткий, а новые умолчания старому рисунку не мешают
function slim(d) {
    return { n: d.n, wheel: d.wheel, l: d.l.map(function (x) { var b = Object.assign({}, base, kinds[x.k]), o = { id: x.id, k: x.k }; for (var k in b) if (JSON.stringify(x[k]) !== JSON.stringify(b[k]) || k === "src" || k === "icon") o[k] = x[k]; return o; }) };
}
// Заготовки: s размер в ячейках, mat материал
var ready = [
    { n: "Кольцо с обложкой", s: [2, 2], mat: "dark", shape: "round", d: { l: [{ id: "a1", k: "ring", w: 0.96, h: 0.96, count: 72, hole: 0.62, c: "ink", c2: "mark" }, { id: "a2", k: "cover", w: 0.54, h: 0.54, r: 1, roll: true, tap: "play" }] } },
    { n: "Волна", s: [4, 1], mat: "card", d: { l: [{ id: "a1", k: "wave", w: 0.92, h: 0.76, skin: 4, twin: true, bold: 3, c: "ink", c2: "mark", tap: "play" }] } },
    { n: "Зеркало", s: [4, 1], mat: "air", d: { l: [{ id: "a1", k: "wave", w: 0.96, h: 0.9, form: 2, twin: true, count: 56, gap: 0.45, c: "mark", c2: "ink", way: 1, tap: "play" }] } },
    { n: "Пульс басов", s: [2, 2], mat: "dark", shape: "round", d: { l: [{ id: "a1", k: "shape", w: 0.86, h: 0.86, line: 2, c: "off", by: "high", amt: 0.25 }, { id: "a2", k: "shape", w: 0.7, h: 0.7, c: "off", by: "mid", amt: 0.5 }, { id: "a3", k: "shape", w: 0.5, h: 0.5, c: "ink", c2: "mark", by: "bass", how: ["size", "color"], amt: 0.6, soft: 0, tap: "play" }] } },
    { n: "Приборы ПК", s: [4, 1], mat: "card", d: { l: [{ id: "a1", k: "dial", src: "cpu", x: 0.17, w: 0.28, h: 0.82, c2: "mark" }, { id: "a2", k: "text", src: "cpu", x: 0.17, w: 0.13, h: 0.24 }, { id: "a3", k: "dial", src: "gpu", x: 0.5, w: 0.28, h: 0.82, c2: "mark" }, { id: "a4", k: "text", src: "gpu", x: 0.5, w: 0.13, h: 0.24 }, { id: "a5", k: "dial", src: "mem", x: 0.83, w: 0.28, h: 0.82, c2: "mark" }, { id: "a6", k: "text", src: "mem", x: 0.83, w: 0.13, h: 0.24 }] } },
    { n: "Часы-дуга", s: [2, 2], mat: "mesh", shape: "round", d: { l: [{ id: "a1", k: "dial", src: "min", skin: 1, sweep: 360, count: 60, thick: 0.07, gap: 0.2, w: 0.92, h: 0.92, c: "ink" }, { id: "a2", k: "dial", src: "hour", sweep: 360, thick: 0.06, w: 0.7, h: 0.7, c: "mark" }, { id: "a3", k: "text", src: "time", w: 0.46, h: 0.22 }] } },
    { n: "Титры", s: [4, 1], mat: "red", d: { l: [{ id: "a1", k: "text", src: "title", y: 0.36, w: 0.88, h: 0.36, font: "head", align: 0, tap: "play" }, { id: "a2", k: "text", src: "artist", y: 0.63, w: 0.88, h: 0.17, font: "ui", heavy: false, align: 0, op: 0.75 }, { id: "a3", k: "bar", src: "progress", y: 0.84, w: 0.88, h: 0.07, skin: 1, count: 48, gap: 0.3 }] } },
    { n: "Минимум", s: [2, 1], mat: "air", d: { l: [{ id: "a1", k: "text", src: "time", y: 0.42, w: 0.9, h: 0.6, font: "dot" }, { id: "a2", k: "text", src: "date", y: 0.86, w: 0.9, h: 0.16, font: "ui", heavy: false, c: "ink2" }] } }
];
// «Перемешать»: те же детали на тех же местах, другие форма, рисунок и цвета. Запертые (keep) не меняются
function any(l) { return l[Math.floor(Math.random() * l.length)]; }
function between(a, b, s) { return Math.round((a + Math.random() * (b - a)) / s) * s; }
var pairs = [["ink", "mark"], ["mark", ""], ["ink", ""], ["mark", "ink"], ["ink2", "mark"], ["ink", "off"]];
function mix(d) {
    var out = copy(d), p = any(pairs), bend = any([0, 0.4, 1, 1]);
    out.l.forEach(function (x) {
        if (x.keep) return; var q = Math.random() < 0.7 ? p : any(pairs);
        if (x.k === "text" || x.k === "icon") { x.c = any(["ink", "ink", "mark"]); x.c2 = ""; if (x.k === "text") x.font = any(["num", "dot", "head", "mono"]); return; }
        if (x.k === "cover" || x.k === "pic") { x.r = x.roll ? 1 : any([0.08, 0.2, 0.4, 1, 1]); return; }
        x.c = q[0]; x.c2 = q[1];
        if (x.k === "wave" || x.k === "ring") {
            x.skin = any([0, 1, 1, 2, 3, 4]); x.count = x.k === "ring" ? any([32, 48, 64, 90]) : any([16, 24, 32, 48, 64]); x.gap = between(0.15, 0.6, 0.05); x.bend = bend; x.twin = Math.random() < 0.5; x.peak = Math.random() < 0.4; x.rest = Math.random() < 0.65; x.way = any([0, 0, 1]); x.bold = any([2, 3, 5]);
            if (x.k === "wave") x.form = any([0, 0, 1, 2, 2]); else x.hole = Math.max(0.3, Math.min(0.75, x.hole + any([-0.1, 0, 0.1])));
        } else if (x.k === "dial") { x.skin = any([0, 1, 2]); x.sweep = any([180, 240, 270, 300, 360]); x.thick = any([0.06, 0.1, 0.14, 0.22]); x.count = any([24, 36, 48, 60]); x.gap = between(0.2, 0.55, 0.05); x.bend = bend; }
        else if (x.k === "bar") { x.skin = any([0, 1, 2]); x.count = any([16, 24, 36, 48]); x.gap = between(0.2, 0.5, 0.05); x.bend = bend; }
        else if (x.k === "shape") { x.r = any([0.15, 0.4, 1, 1]); x.line = any([0, 0, 2, 4]); if (x.c === "off") x.c2 = ""; }
    });
    return out;
}
