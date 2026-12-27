.pragma library
// Калькулятор лаунчера: выражения и перевод единиц. eval не используется, разбор свой.
var F = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: function (x) { return Math.log(x) / Math.LN10; }, abs: Math.abs, round: Math.round, "корень": Math.sqrt };
var K = { pi: Math.PI, "пи": Math.PI, e: Math.E };
var U = [ // [вид, множитель, слова]
    ["длина", 1, "м метр метра метров метры метрах m meter meters metre metres"], ["длина", 1000, "км километр километра километров километрах km kilometer kilometers"], ["длина", 0.01, "см сантиметр сантиметра сантиметров сантиметрах cm centimeter centimeters"], ["длина", 0.001, "мм миллиметр миллиметра миллиметров миллиметрах mm millimeter millimeters"],
    ["длина", 1609.344, "миля мили миль милях mi mile miles"], ["длина", 0.3048, "фут фута футов футах ft foot feet"], ["длина", 0.0254, "дюйм дюйма дюймов дюймах in inch inches"], ["длина", 0.9144, "ярд ярда ярдов ярдах yd yard yards"],
    ["вес", 1, "кг килограмм килограмма килограммов килограммах kg kilogram kilograms"], ["вес", 0.001, "г грамм грамма граммов граммах g gram grams"], ["вес", 0.45359237, "фунт фунта фунтов фунтах lb lbs pound pounds"], ["вес", 0.028349523, "унция унции унций унциях oz ounce ounces"], ["вес", 1000, "т тонна тонны тонн тоннах"],
    ["объём", 1, "л литр литра литров литрах l liter liters litre litres"], ["объём", 0.001, "мл миллилитр миллилитра миллилитров миллилитрах ml milliliter milliliters"], ["объём", 3.785411784, "галлон галлона галлонов галлонах gal gallon gallons"],
    ["время", 1, "с сек секунда секунды секунд секундах s sec second seconds"], ["время", 60, "мин минута минуты минут минутах min minute minutes"], ["время", 3600, "ч час часа часов часах h hour hours"], ["время", 86400, "день дня дней днях сутки суток day days"], ["время", 604800, "неделя недели недель неделях week weeks"],
    ["данные", 1, "б байт байта байтах b byte bytes"], ["данные", 1024, "кб килобайт килобайта килобайтах kb"], ["данные", 1048576, "мб мегабайт мегабайта мегабайтах mb"], ["данные", 1073741824, "гб гигабайт гигабайта гигабайтах gb"], ["данные", 1099511627776, "тб терабайт терабайта терабайтах tb"],
    ["скорость", 1, "м/с m/s"], ["скорость", 1 / 3.6, "км/ч km/h kmh"], ["скорость", 0.44704, "миль/ч mph"]
];
function unit(w) { w = w.toLowerCase(); for (var i = 0; i < U.length; i++) if (U[i][2].split(" ").indexOf(w) >= 0) return U[i]; return null; }
function word(u, v) {    // «3,1 мили», «5 миль», «21 миля»
    var w = u[2].split(" "); if (w[0].length < 3 || w[0].length < 4 && w[1].indexOf(w[0]) < 0 || w.length < 4) return w[0];
    v = Math.round(v * 1e8) / 1e8; if (v % 1) return w[1]; var a = Math.abs(v) % 100, b = a % 10;
    return a > 10 && a < 20 ? w[2] : b === 1 ? w[0] : b > 1 && b < 5 ? w[1] : w[2];
}
function fmt(x) {
    if (!isFinite(x)) return "";
    var a = Math.abs(x), s = a !== 0 && (a >= 1e15 || a < 1e-6) ? x.toExponential(6) : String(Math.round(x * 1e8) / 1e8);
    var p = s.split("."); if (s.indexOf("e") < 0) p[0] = p[0].replace(/\B(?=(\d{3})+(?!\d))/g, "\u202f");
    return p.join(",");
}
function parse(src) {
    var s = src.replace(/\u202f|\s+/g, "").replace(/,/g, ".").replace(/[×хx](?=[\d(])/gi, "*").replace(/÷|:/g, "/").replace(/−/g, "-").replace(/\*\*/g, "^").toLowerCase(), i = 0;
    function fail() { throw "нет"; }
    function sum() { var v = mul(); while (s[i] === "+" || s[i] === "-") { var op = s[i++], at = i, r = mul(); if (s[i - 1] === "%" && /^[\d.]+%$/.test(s.slice(at, i))) r = v * r; v = op === "+" ? v + r : v - r; } return v; }
    function mul() { var v = pow(); while (s[i] === "*" || s[i] === "/") { var op = s[i++], r = pow(); v = op === "*" ? v * r : v / r; } return v; }
    function pow() { var v = un(); if (s[i] === "^") { i++; return Math.pow(v, pow()); } return v; }
    function un() { if (s[i] === "-") { i++; return -pow(); } if (s[i] === "+") { i++; return pow(); } var v = atom(); while (s[i] === "%") { i++; v /= 100; } return v; }
    function atom() {
        var m;
        if (s[i] === "(") { i++; var v = sum(); if (s[i] !== ")") fail(); i++; return v; }
        if ((m = /^\d*\.?\d+(e[+-]?\d+)?/.exec(s.slice(i)))) { i += m[0].length; return parseFloat(m[0]); }
        if ((m = /^[a-zа-яё]+/.exec(s.slice(i)))) { i += m[0].length; if (F[m[0]] && s[i] === "(") { i++; var a = sum(); if (s[i] !== ")") fail(); i++; return F[m[0]](a); } if (m[0] in K) return K[m[0]]; }
        fail();
    }
    var r = sum(); if (i < s.length) fail(); return r;
}
// Лишние знаки после запятой убираем, но огромное число от умножения стало бы бесконечностью
function trim(v, k) { return String(Math.abs(v) < 1e15 ? Math.round(v * k) / k : v); }
// Ответ: { text, value, note } или null
function solve(q) {
    q = q.trim(); if (!q || q.length > 200) return null;
    var m = /^([-\d\s.,]+)\s*°?\s*([cfcфц])\s+(?:в|to|in|=)\s+°?([cfcфц])[а-я]*$/i.exec(q);
    if (m) { var t = parseFloat(m[1].replace(/\s/g, "").replace(",", ".")), from = /[fф]/i.test(m[2]), to = /[fф]/i.test(m[3]); if (from !== to) { var o = from ? (t - 32) * 5 / 9 : t * 9 / 5 + 32; return { text: fmt(o) + (to ? " °F" : " °C"), value: String(Math.round(o * 100) / 100), note: "Температура" }; } }
    m = /^(.*?[\d)])\s*([a-zа-яё\/]+)\s+(?:в|to|in|=)\s+([a-zа-яё\/]+)$/i.exec(q);
    if (m) {
        var a = unit(m[2]), b = unit(m[3]);
        if (a && b && a[0] === b[0]) { try { var v = parse(m[1]) * a[1] / b[1]; return { text: fmt(v) + " " + (/^[a-z]/i.test(m[3]) ? m[3] : word(b, v)), value: trim(v, 1e6), note: a[0].charAt(0).toUpperCase() + a[0].slice(1) }; } catch (e) { return null; } }
    }
    if (!/\d/.test(q) || !/[-+*\/^%×÷:(хx]|\*\*/i.test(q.replace(/^\s*-/, ""))) return null;
    try { var r = parse(q); if (!isFinite(r)) return null; return { text: fmt(r), value: trim(r, 1e10), note: q }; } catch (e) { return null; }
}
