.pragma library
// Ритм по полосам cava. Находит темп по нескольким секундам музыки, держит долю и называет удар в сам удар, а не вслед за ним.
// Пока темп неясен (вступление, речь), бьёт по резкому подъёму низов.
//   var b = make(кадров в секунду); feed(b, полосы) → сила удара 0..1 или 0
var LAG = 0;      // запас, на сколько секунд раньше называть удар. Мерено: cava почти не отстаёт, а толчку нужны свои 60 мс на разгон
function make(rate) {
    var n = Math.round(rate * 7);
    return { rate: rate, n: n, hist: new Array(n).fill(0), at: 0, seen: 0, prev: null, mean: 0, dev: 0, rise: 0, last: -99, period: 0, next: 0, sure: 0, loud: 0, misses: 0, job: null, power: 0.6, peak: 0.1 };
}
// Темп считается понемногу, по нескольку шагов за кадр: одним куском это был бы заметный рывок
var G = [0, 0.7, 0.9, 0.35, 0.9];
function _comb(h, lag) {      // насколько музыка повторяет себя через lag. h: подъёмы, h[0] самый свежий
    var s = 0, w = 0, span = h.length;
    for (var k = 1; k <= 4; k++) {
        var q = lag * k, a = Math.floor(q), f = q - a, m = span - a - 1, c = 0; if (q > span * 0.6) break;
        if (f < 0.01) for (var i = 0; i < m; i++) c += h[i] * h[i + a]; else for (var j = 0; j < m; j++) c += h[j] * (h[j + a] * (1 - f) + h[j + a + 1] * f);
        s += c / m * G[k]; w += G[k];
    }
    return w ? s / w : 0;
}
function _begin(b) {
    var span = Math.min(b.seen, b.n - 2); if (span < b.rate * 2.5) return;
    var h = new Array(span), e = 0; for (var i = 0; i < span; i++) { var o = b.hist[(b.at - i + b.n) % b.n]; e += o * o; h[i] = o; }
    for (var s = h.slice(), k = 1; k < span - 1; k++) h[k] = s[k] * 0.5 + (s[k - 1] + s[k + 1]) * 0.25;      // удар на полкадра раньше или позже это тот же удар
    e = 0; for (i = 0; i < span; i++) e += h[i] * h[i]; e /= span; if (e < 1e-6) { b.sure = 0; return; }
    b.job = { h: h, e: e, from: b.seen, lag: Math.floor(b.rate * 60 / 185), best: 0, at: 0, fine: 0 };
}
function _work(b) {
    var j = b.job, end = b.rate * 60 / 68;
    if (j.lag <= end) {
        for (var n = 0; n < 3 && j.lag <= end; n++, j.lag++) {
            var bpm = 60 * b.rate / j.lag, d = Math.log(bpm / 104) / Math.LN2, v = _comb(j.h, j.lag) * Math.exp(-d * d * 0.8);
            if (b.period && Math.abs(j.lag / b.period - 1) < 0.05) v *= 1.25;      // не прыгать между вдвое быстрым и вдвое медленным
            if (v > j.best) { j.best = v; j.at = j.lag; }
        }
        return;
    }
    if (!j.at) { b.sure = 0; b.job = null; return; }
    if (j.fine < 4) {
        if (!j.fine) j.top = _comb(j.h, j.at);
        var st = [0.5, 0.25, 0.12, 0.06][j.fine++], x = j.at; [x - st, x + st].forEach(function (y) { var c = _comb(j.h, y); if (c > j.top) { j.top = c; j.at = y; } }); return;
    }
    _finish(b, j); b.job = null;
}
function _finish(b, j) {
    var h = j.h, at = j.at, span = h.length;
    b.sure += (Math.min(1, j.top / j.e * 1.6) - b.sure) * 0.5;
    // доля: куда ложатся подъёмы, если сложить музыку по этому шагу
    var sum = 0, top = 0, ph = 0, cnt = 0;
    for (var p = 0; p < at; p += 0.5) { var s = 0, w = 1; for (var q = p; q < span - 1; q += at) { var i = Math.floor(q), f = q - i; s += (h[i] * (1 - f) + h[i + 1] * f) * w; w *= 0.88; } sum += s; cnt++; if (s > top) { top = s; ph = p; } }
    if (top < sum / cnt * 1.8) b.sure *= 0.6;
    var due = j.from - ph + at - LAG * b.rate; while (due <= b.seen) due += at;
    // уже держим долю: подтягиваемся плавно, прыгаем, только если разошлись надолго
    if (b.next && b.period && Math.abs(at / b.period - 1) < 0.06) {
        var off = due - b.next; off -= Math.round(off / at) * at;
        if (Math.abs(off) < at * 0.18) { b.next += off * 0.6; b.misses = 0; } else if (++b.misses > 2) { b.next = due; b.misses = 0; }
    } else b.next = due;
    b.period = at;
}
function feed(b, x) {
    var flux = 0, bass = 0, all = 0, i;
    for (i = 0; i < x.length; i++) all += x[i];
    if (b.prev) for (i = 0; i < 20 && i < x.length; i++) { var up = Math.log(1 + x[i] * 0.12) - Math.log(1 + b.prev[i] * 0.12); if (up > 0) flux += up * (i < 6 ? 1 : 0.35); }
    for (i = 0; i < 6; i++) bass += x[i] / 6;
    b.prev = x; b.at = (b.at + 1) % b.n; b.hist[b.at] = flux; b.seen++;
    all /= x.length; b.loud = Math.max(all, b.loud * (1 - 0.7 / b.rate));
    b.peak = Math.max(flux, b.peak * (1 - 0.35 / b.rate), 0.1);
    var k = 1 / (b.rate * 0.9);
    var top = b.rise > b.mean + 1.7 * b.dev + 0.12 && b.rise > b.peak * 0.4 && flux <= b.rise, was = b.rise;      // вершина подъёма: сейчас уже спад
    b.mean += (flux - b.mean) * k; b.dev += (Math.abs(flux - b.mean) - b.dev) * k; b.rise = flux;
    if (b.loud < 1.5) { b.next = 0; b.period = 0; b.sure = 0; b.job = null; b.seen = Math.min(b.seen, b.n); return 0; }
    if (b.job) _work(b); else if (b.seen % Math.round(b.rate * 0.5) === 0) _begin(b);
    if (top) b.power += (Math.min(1, was / b.peak) - b.power) * 0.4; else b.power *= 1 - 0.12 / b.rate;
    var gap = b.seen - b.last, steady = b.sure > 0.42 && b.period > 0;
    if (steady) {
        if (b.seen < b.next) return 0;
        while (b.next <= b.seen) b.next += b.period;
        if (gap < b.period * 0.5) return 0;
        b.last = b.seen; return Math.max(0.35, Math.min(1, b.power));
    }
    if (top && gap > b.rate * 0.28) { b.last = b.seen; return Math.max(0.35, Math.min(1, was / b.peak)); }
    return 0;
}
