.pragma library
// Расчёты с цветом: яркость, контраст, оттенок.

function parse(c) { var s = String(c).replace("#", ""), a = s.length === 8 ? s.slice(0, 2) : ""; if (a) s = s.slice(2); return { r: parseInt(s.slice(0, 2), 16) / 255, g: parseInt(s.slice(2, 4), 16) / 255, b: parseInt(s.slice(4, 6), 16) / 255, a: a }; }
function hex(r, g, b, a) { function h(x) { return ("0" + Math.round(Math.max(0, Math.min(1, x)) * 255).toString(16)).slice(-2); } return ("#" + (a || "") + h(r) + h(g) + h(b)).toUpperCase(); }
function lin(x) { return x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4); }
function lumOf(r, g, b) { return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b); }
function lum(c) { var p = parse(c); return lumOf(p.r, p.g, p.b); }
function contrast(a, b) { var x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
function hsl(c) {
    var p = parse(c), mx = Math.max(p.r, p.g, p.b), mn = Math.min(p.r, p.g, p.b), d = mx - mn, l = (mx + mn) / 2, h = 0;
    if (d > 0) h = 60 * (mx === p.r ? ((p.g - p.b) / d + 6) % 6 : mx === p.g ? (p.b - p.r) / d + 2 : (p.r - p.g) / d + 4);
    return { h: h, s: d > 0 ? d / (1 - Math.abs(2 * l - 1)) : 0, l: l };
}
function rgb(h, s, l) {
    var a = s * Math.min(l, 1 - l);
    function f(n) { var k = (n + h / 30) % 12; return l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)); }
    return [f(0), f(8), f(4)];
}
function fromHsl(h, s, l, a) { var c = rgb(h, s, l); return hex(c[0], c[1], c[2], a); }
// Чем писать по яркой заливке
function ink(c) { return contrast(c, "#FFF8F7") >= 3.9 ? "#FFF8F7" : "#140B0C"; }

// Сдвигает светлоту, пока краска не станет видна на фоне
function seen(c, ground, need, up) { for (var i = 0; i < 40 && contrast(c, ground) < need; i++) { var q = hsl(c); c = fromHsl(q.h, q.s, Math.max(0, Math.min(1, q.l + (up ? 0.02 : -0.02)))); } return c; }
