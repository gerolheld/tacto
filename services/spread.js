.pragma library
// Раскладка обзора: окна без наложений, пропорции свои, взаимное расположение похоже на настоящее.
// Окна делятся на ряды сверху вниз, внутри ряда стоят слева направо. Число рядов то, при котором окна крупнее.

// wins: [{ id, x, y, w, h }], a: { x, y, w, h } куда разложить, gap между окнами, foot место под подпись, top самый крупный масштаб
function spread(wins, a, gap, foot, top) {
    var n = wins.length, out = {}; if (!n) return out;
    // Мелкие окна чуть подрастают, иначе рядом с большими их не разглядеть
    var list = wins.map(function (w) { var W = Math.max(40, w.w), H = Math.max(40, w.h), f = 1 + 0.6 * Math.max(0, 1 - Math.max(W / a.w, H / a.h) * 1.6); return { id: w.id, W: W, H: H, w: W * f, h: H * f, cx: w.x + W / 2, cy: w.y + H / 2 }; });
    var best = null;
    for (var rows = 1; rows <= n; rows++) {
        var r = split(list, rows); if (r.length < rows && best) continue;
        var wide = 0, tall = 0, many = 0;
        r.forEach(function (row) { row.w = row.reduce(function (s, x) { return s + x.w; }, 0); row.h = Math.max.apply(null, row.map(function (x) { return x.h; })); tall += row.h; });
        var s = (a.h - gap * (r.length - 1) - foot * r.length) / tall;
        r.forEach(function (row) { s = Math.min(s, fit(row, a.w - gap * (row.length - 1), s, top)); });
        if (s > 0 && (!best || s > best.s * 1.02)) best = { s: s, r: r, tall: tall };
    }
    if (!best) { best = { s: 0.05, r: split(list, 1), tall: 0 }; best.r[0].w = 1; best.r[0].h = 1; best.r[0].tag = 1; }
    var k = best.s, tot = best.r.reduce(function (t, row) { return t + Math.max.apply(null, row.map(function (x) { return x.h * lim(x, k, top); })) + foot; }, gap * (best.r.length - 1));
    var y = a.y + Math.max(0, (a.h - tot) / 2);
    best.r.forEach(function (row) {
        row.sort(function (p, q) { return p.cx - q.cx || (p.id < q.id ? -1 : 1); });
        var len = row.reduce(function (t, x) { return t + slot(x, k, top, row.tag); }, gap * (row.length - 1)), high = Math.max.apply(null, row.map(function (x) { return x.h * lim(x, k, top); })), x0 = a.x + (a.w - len) / 2;
        row.forEach(function (x) { var q = lim(x, k, top), w = x.w * q, h = x.h * q, p = slot(x, k, top, row.tag); out[x.id] = { x: x0 + (p - w) / 2, y: y + (high - h) / 2, w: w, h: h }; x0 += p + gap; });
        y += high + foot + gap;
    });
    return out;
}
// Под совсем мелким окном подпись шире его самого: место не уже её
var TAG = 104;
function slot(x, k, top, tag) { return Math.max(tag, x.w * lim(x, k, top)); }
// Самый крупный масштаб, при котором ряд влезает в ширину
function fit(row, w, s, top) {
    row.tag = Math.min(TAG, 0.7 * w / row.length);
    function len(k) { return row.reduce(function (t, x) { return t + slot(x, k, top, row.tag); }, 0); }
    if (len(s) <= w) return s;
    var lo = 0, hi = s; for (var i = 0; i < 18; i++) { var m = (lo + hi) / 2; if (len(m) <= w) lo = m; else hi = m; } return lo;
}
// Крупнее настоящего размера окно не рисуем
function lim(x, k, top) { return Math.min(k, top * x.W / x.w); }
function split(list, rows) {
    var l = list.slice().sort(function (p, q) { return p.cy - q.cy || p.cx - q.cx || (p.id < q.id ? -1 : 1); }), sum = l.reduce(function (s, x) { return s + x.w; }, 0), want = sum / rows, out = [], row = [], w = 0;
    l.forEach(function (x, i) {
        var left = rows - out.length;            // рядов ещё надо набрать
        if (row.length && out.length < rows - 1 && (w + x.w / 2 > want || l.length - i <= left - 1)) { out.push(row); row = []; w = 0; }
        row.push(x); w += x.w;
    });
    if (row.length) out.push(row); return out;
}
// Ближайшее окно в сторону (dx, dy) от окна id. Пусто, если дальше никого
function toward(pos, id, dx, dy) {
    var a = pos[id], best = "", low = Infinity; if (!a) return Object.keys(pos)[0] || "";
    var ax = a.x + a.w / 2, ay = a.y + a.h / 2;
    for (var k in pos) {
        if (k === id) continue; var b = pos[k], bx = b.x + b.w / 2 - ax, by = b.y + b.h / 2 - ay, along = bx * dx + by * dy, side = Math.abs(bx * dy) + Math.abs(by * dx);
        if (along < 8 || side > along * 2.2 + 40) continue; var v = along + side * 2; if (v < low) { low = v; best = k; }
    }
    return best;
}
