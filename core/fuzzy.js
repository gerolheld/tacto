.pragma library
// Поиск по словам с учётом раскладки: «ашкуащч» находит firefox.
var EN = "`qwertyuiop[]asdfghjkl;'zxcvbnm,.", RU = "ёйцукенгшщзхъфывапролджэячсмитьбю";
function norm(s) { return (s || "").toLowerCase().replace(/ё/g, "е"); }
function swap(s) { var o = ""; for (var i = 0; i < s.length; i++) { var a = EN.indexOf(s[i]), b = RU.indexOf(s[i]); o += a >= 0 ? RU[a] : b >= 0 ? EN[b] : s[i]; } return norm(o); }
function one(w, t) {
    if (!t) return 0;
    if (t === w) return 110;
    var i = t.indexOf(w);
    if (i === 0) return 100 - Math.min(20, (t.length - w.length) * 0.4);
    if (i > 0) return /[\s\-_.(«"]/.test(t[i - 1]) ? 78 : 52;
    if (w.length < 3) return 0;
    var k = 0, gaps = 0, last = -1;                    // буквы по порядку, но не подряд
    for (var j = 0; j < t.length && k < w.length; j++) if (t[j] === w[k]) { if (last >= 0) gaps += j - last - 1; last = j; k++; }
    return k === w.length && gaps <= w.length ? 30 - gaps * 2 : 0;
}
function words(q, fields) {   // fields: [[текст, вес]]
    var ws = q.split(/\s+/).filter(function (x) { return x; }), sum = 0;
    for (var i = 0; i < ws.length; i++) { var best = 0; for (var j = 0; j < fields.length; j++) { var v = one(ws[i], fields[j][0]) * fields[j][1]; if (v > best) best = v; } if (best <= 0) return 0; sum += best; }
    return ws.length ? sum / ws.length : 0;
}
function score(q, fields) { q = norm(q).trim(); return Math.max(words(q, fields), words(swap(q), fields) * 0.9); }
