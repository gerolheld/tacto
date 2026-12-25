.pragma library
var busy = new Set();   // пружины, которые сейчас движутся: для поиска тех, что не засыпают
// Один шаг пружины с точным решением. Возвращает [отклонение, скорость] через out.
function step(x, v, to, k, z, t, out) {
    var w = Math.sqrt(k), d = x - to;
    if (z < 0.999) {
        var wd = w * Math.sqrt(1 - z * z), e = Math.exp(-z * w * t), c = Math.cos(wd * t), s = Math.sin(wd * t), b = (v + z * w * d) / wd;
        out[0] = to + e * (d * c + b * s);
        out[1] = e * ((b * wd - z * w * d) * c - (d * wd + z * w * b) * s);
    } else {
        var q = Math.exp(-w * t), g = v + w * d;
        out[0] = to + (d + g * t) * q;
        out[1] = (g - w * (d + g * t)) * q;
    }
    return out;
}
// Резиновый упор: чем дальше тянешь, тем слабее отзывается.
function rubber(over, limit) { return limit * (1 - 1 / (Math.abs(over) / (limit * 2.2) + 1)) * (over < 0 ? -1 : 1); }
function clamp(x, a, b) { return Math.max(a, Math.min(b, x)); }
