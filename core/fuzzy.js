.pragma library
// Поиск по словам с учётом раскладки и опечаток: «ашкуащч» и «fierfox» находят firefox.
var EN = "`qwertyuiop[]asdfghjkl;'zxcvbnm,.", RU = "ёйцукенгшщзхъфывапролджэячсмитьбю";
function norm(s) { return (s || "").toLowerCase().replace(/ё/g, "е"); }
function swap(s) { var o = ""; for (var i = 0; i < s.length; i++) { var a = EN.indexOf(s[i]), b = RU.indexOf(s[i]); o += a >= 0 ? RU[a] : b >= 0 ? EN[b] : s[i]; } return norm(o); }
function part(w, t) {                                  // слово целиком внутри текста
    if (!t) return 0;
    if (t === w) return 110;
    var i = t.indexOf(w);
    if (i === 0) return 100 - Math.min(20, (t.length - w.length) * 0.4);
    if (i > 0) return SEP.test(t[i - 1]) ? 78 : 52;
    return 0;
}
var SEP = /[\s\-_.,:;(«"]/;
function one(w, t) {
    var v = part(w, t);
    if (v || !t || w.length < 3) return v;
    var k = 0, gaps = 0, last = -1;                    // буквы по порядку, но не подряд
    for (var j = 0; j < t.length && k < w.length; j++) if (t[j] === w[k]) { if (last >= 0) gaps += j - last - 1; last = j; k++; }
    return k === w.length && gaps <= w.length ? 30 - gaps * 2 : 0;
}
// Сколько правок отделяет a от b: замена, лишняя, пропущенная буква или две переставленные рядом. Больше top не считаем.
function dist(a, b, top) {
    if (Math.abs(a.length - b.length) > top) return top + 1;
    var p2 = [], p = [], c;
    for (var j = 0; j <= b.length; j++) p[j] = j;
    for (var i = 1; i <= a.length; i++) {
        c = [i]; var low = i;
        for (j = 1; j <= b.length; j++) {
            var v = Math.min(p[j] + 1, c[j - 1] + 1, p[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
            if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) v = Math.min(v, p2[j - 2] + 1);
            c[j] = v; if (v < low) low = v;
        }
        if (low > top) return top + 1;
        p2 = p; p = c;
    }
    return p[b.length];
}
function typo(w, t) {                                  // слово с опечаткой: сверяем с каждым словом текста и с его началом
    if (!t || w.length < 4) return 0;
    var top = w.length < 7 ? 1 : 2, best = top + 1, ws = t.split(SEP);
    for (var i = 0; i < ws.length && best > 1; i++) {
        var x = ws[i], miss = 0; if (x.length < w.length - top) continue;
        for (var j = 0; j < w.length && miss <= top; j++) if (x.indexOf(w[j]) < 0) miss++;      // дёшево отсеиваем непохожее
        if (miss > top) continue;
        best = Math.min(best, dist(w, x, top), x.length > w.length ? dist(w, x.slice(0, w.length), top) : best);
    }
    return best > top ? 0 : 60 - best * 10;
}
function words(q, fields, how) {   // fields: [[текст, вес]]
    var ws = q.split(/\s+/).filter(function (x) { return x; }), sum = 0;
    for (var i = 0; i < ws.length; i++) { var best = 0; for (var j = 0; j < fields.length; j++) { var v = how(ws[i], fields[j][0], fields[j][1]) * fields[j][1]; if (v > best) best = v; } if (best <= 0) return 0; sum += best; }
    return ws.length ? sum / ws.length : 0;
}
function both(q, fields, how) { q = norm(q).trim(); return Math.max(words(q, fields, how), words(swap(q), fields, how) * 0.9); }
function score(q, fields) { return both(q, fields, one); }                                                   // как раньше: с пропущенными буквами
function plain(q, fields) { return both(q, fields, part); }                                                  // только целые куски
function loose(q, fields) { return both(q, fields, function (w, t, k) { return part(w, t) || (k > 0.7 ? typo(w, t) : 0); }); }   // с опечатками в названии и словах для поиска
