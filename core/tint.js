.pragma library
// Цвет стекла. Образец это палитра тёмно-красного из style.json: у остальных цветов меняется только оттенок и насыщенность,
// а светлота каждой краски подгоняется под ту же яркость, что у образца. Поэтому текст читается одинаково при любом цвете.

// h: оттенок, k: насыщенность относительно образца, lum: во сколько раз ярче образца поверхности в тёмном виде,
// accent и light: яркий цвет в тёмном и светлом виде
var bases = [
    { id: "red", n: "Тёмно-красный", h: 351, k: 1, lum: 1, accent: "#E5263A", light: "#C5162B" },
    { id: "blue", n: "Голубой", h: 205, k: 0.92, lum: 1.5, accent: "#38B6FF", light: "#0A6FB8" },
    { id: "graphite", n: "Графит", h: 218, k: 0.14, lum: 1.7, accent: "#DCE2EC", light: "#3A424F" },
    { id: "emerald", n: "Изумруд", h: 158, k: 0.85, lum: 1.8, accent: "#22C58B", light: "#08774F" },
    { id: "violet", n: "Фиолетовый", h: 264, k: 0.82, lum: 1.45, accent: "#8250E6", light: "#6A35D0" },
    { id: "amber", n: "Янтарь", h: 32, k: 0.92, lum: 1.5, accent: "#FFAE2B", light: "#9A5B00" }
];
var surfaces = ["base", "bar", "panel", "card", "raised", "control", "line", "scrim", "dotOff"];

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
// Краска заданного оттенка и насыщенности с нужной яркостью
function atLum(h, s, want, a) {
    var lo = 0, hi = 1;
    for (var i = 0; i < 18; i++) { var m = (lo + hi) / 2, c = rgb(h, s, m); if (lumOf(c[0], c[1], c[2]) < want) lo = m; else hi = m; }
    return fromHsl(h, s, (lo + hi) / 2, a);
}
// Чем писать по яркой заливке
function ink(c) { return contrast(c, "#FFF8F7") >= 3.9 ? "#FFF8F7" : "#140B0C"; }

// Свой цвет: берутся только оттенок и насыщенность. Белый, чёрный и серый дают нейтральное стекло
function custom(c) {
    var q = hsl(c), grey = q.s < 0.08 || q.l < 0.06 || q.l > 0.94, s = grey ? 0 : q.s;
    var accent = grey ? "#DCE2EC" : fromHsl(q.h, Math.max(0.45, s), Math.max(0.46, Math.min(0.62, q.l)));
    // надпись на яркой заливке должна читаться: если ни белая, ни тёмная не проходит, сдвигаем светлоту
    for (var i = 0; i < 12 && contrast(accent, ink(accent)) < 4.5; i++) { var a = hsl(accent); accent = fromHsl(a.h, a.s, a.l - 0.03); }
    var light = accent; for (var j = 0; j < 24 && contrast(light, "#FBF4F4") < 4.6; j++) { var b = hsl(light); light = fromHsl(b.h, b.s, b.l - 0.03); }
    var k = Math.min(1.05, s / 0.75), h = grey ? 218 : q.h;
    return { id: c, n: c, h: h, k: grey ? 0.1 : k, lum: 1.4, accent: accent, light: light };
}
function spec(id) { for (var i = 0; i < bases.length; i++) if (bases[i].id === id) return bases[i]; return /^#[0-9a-fA-F]{6}$/.test(id) ? custom(id) : bases[0]; }

// Палитра «Глитча»: a и b это два цвета, на которые расходится картинка, base даёт оттенок фону
var pairs = [
    { id: "neon", n: "Неон", a: "#3F78FF", b: "#FF2E55", base: "#4B3F9E" },
    { id: "ice", n: "Лёд", a: "#35C6F0", b: "#F0476A", base: "#2E6C8C" },
    { id: "mint", n: "Мята", a: "#3AD6BE", b: "#FF6A8E", base: "#4C6B62" },
    { id: "sunset", n: "Закат", a: "#A06BFF", b: "#FF8A3D", base: "#7A3E5C" },
    { id: "lime", n: "Лайм", a: "#8A7BFF", b: "#B4E34A", base: "#4A5640" },
    { id: "wine", n: "Вино", a: "#FF9A5C", b: "#E5263A", base: "#8A2632" },
    { id: "ash", n: "Пепел", a: "#8FA3BF", b: "#D8DEE8", base: "#7C828C" }
];
var triple = /^#[0-9a-fA-F]{6} #[0-9a-fA-F]{6} #[0-9a-fA-F]{6}$/;
function pair(id) {
    for (var i = 0; i < pairs.length; i++) if (pairs[i].id === id) return pairs[i];
    if (!triple.test(id)) return pairs[0];
    var p = id.split(" "); return { id: id, n: id, a: p[0], b: p[1], base: p[2] };
}
function hasPair(id) { return triple.test(id) || pairs.some(function (p) { return p.id === id; }); }
// Сдвигает светлоту, пока краска не станет видна на фоне
function seen(c, ground, need, up) { for (var i = 0; i < 40 && contrast(c, ground) < need; i++) { var q = hsl(c); c = fromHsl(q.h, q.s, Math.max(0, Math.min(1, q.l + (up ? 0.02 : -0.02)))); } return c; }
// sample: палитра образца (неон) из стиля. У поверхностей меняются только оттенок и насыщенность, яркость прежняя, поэтому текст читается одинаково
function split(id, dark, sample) {
    var t = pair(id), out = {}, ref = hsl(pairs[0].base), to = hsl(t.base), k = Math.min(1.1, to.s / Math.max(0.01, ref.s));
    for (var n in sample) {
        if (!sample[n]) { out[n] = sample[n]; continue; }
        var p = parse(sample[n]), q = hsl(sample[n]);
        out[n] = t.id === "neon" ? sample[n] : atLum((to.h + q.h - ref.h + 360) % 360, Math.min(1, q.s * k), lumOf(p.r, p.g, p.b), p.a);
    }
    var a = seen(t.a, out.card, dark ? 3.4 : 3.6, dark), b = seen(t.b, out.card, dark ? 4 : 4.2, dark), q = hsl(b);
    out.splitA = a; out.splitB = b;
    // Ошибка и «занято»: красным, а рядом с красным акцентом янтарным
    var warm = q.s > 0.3 && (q.h < 24 || q.h > 325);
    return { pal: out, accent: b, warn: warm ? (dark ? "#FFB020" : "#8A5A00") : (dark ? "#FF5A68" : "#B3162A") };
}

// sample: палитра образца (тёмная или светлая) из стиля
function make(id, dark, sample) {
    var t = spec(id), red = t.id === "red", out = {}, ref = hsl(bases[0].accent);
    for (var n in sample) {
        if (red || !sample[n]) { out[n] = sample[n]; continue; }      // пустая краска значит «как обычно»: перекрашенная она становилась чёрной
        var p = parse(sample[n]), q = hsl(sample[n]), y = lumOf(p.r, p.g, p.b);
        var f = !dark ? 1 : surfaces.indexOf(n) >= 0 ? t.lum : n === "rim" ? 1.5 : 1;
        out[n] = atLum((t.h + q.h - ref.h + 360) % 360, Math.min(1, q.s * t.k), Math.min(0.97, y * f), p.a);
    }
    var accent = dark ? t.accent : t.light;
    if (!red) { out.solid = accent; out.inkSolid = ink(accent); }
    // Ошибка и «занято» другим тоном: на красном и янтарном они бы потерялись среди своих
    var warm = t.k > 0.3 && (t.h < 20 || t.h > 320);
    var warn = warm ? (dark ? "#FFB020" : "#8A5A00") : (dark ? "#FF5A68" : "#B3162A");
    return { pal: out, accent: red && dark ? "#E5263A" : accent, warn: warn };
}
