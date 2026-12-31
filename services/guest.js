.pragma library
// Сторонний виджет одним текстом: описание (JSON) и сам виджет (QML), как их отдаёт нейросеть или другой человек.
// Здесь только разбор. Проверка опасного это подсказка человеку, а не защита: QML это программа.
var SAFE = ["QtQuick", "QtQuick.Shapes", "QtQuick.Effects", "QtQuick.Layouts", "qs.core", "qs.ui", "qs.services"];
var MOST = 100000;
// Первый целый { … }: кавычки внутри строк не мешают
function braces(s, from) {
    var i = s.indexOf("{", from || 0); if (i < 0) return null;
    for (var j = i, d = 0, q = false; j < s.length; j++) { var c = s[j]; if (q) { if (c === "\\") j++; else if (c === "\"") q = false; } else if (c === "\"") q = true; else if (c === "{") d++; else if (c === "}" && --d === 0) return { a: i, z: j + 1 }; }
    return null;
}
function json(s) { for (var at = 0, b; (b = braces(s, at)); at = b.a + 1) { try { var o = JSON.parse(s.slice(b.a, b.z)); if (o && typeof o === "object" && !Array.isArray(o)) return o; } catch (e) {} } return null; }
function qml(s) {
    var m = /^[ \t]*(?:pragma\s+\w+|import\s+[\w."]+)/m.exec(s); if (!m) return null;
    var end = s.length, rest = s.slice(m.index), f = rest.search(/^[ \t]*(?:```|===)/m); if (f >= 0) end = m.index + f;
    return { a: m.index, z: end, text: s.slice(m.index, end).trim() + "\n" };
}
var abc = { а: "a", б: "b", в: "v", г: "g", д: "d", е: "e", ё: "e", ж: "zh", з: "z", и: "i", й: "y", к: "k", л: "l", м: "m", н: "n", о: "o", п: "p", р: "r", с: "s", т: "t", у: "u", ф: "f", х: "h", ц: "c", ч: "ch", ш: "sh", щ: "sch", ы: "y", э: "e", ю: "yu", я: "ya", і: "i", ї: "i", є: "e", ґ: "g" };
// Своя приставка: чужой виджет никогда не займёт имя встроенного
function slug(s) { var r = String(s || "").toLowerCase().replace(/^x-/, "").replace(/[а-яёіїєґ]/g, function (c) { return abc[c] || ""; }).replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 32); return "x-" + (r || "widget"); }
var types = { bool: "boolean", int: "number", real: "number", enum: "", string: "string", color: "string" };
function meta(o, icons) {
    var ok = function (s) { return Array.isArray(s) && s.length === 2 && s.every(function (v) { return typeof v === "number" && v >= 1 && v <= 8; }); };
    var sizes = (Array.isArray(o.sizes) ? o.sizes : []).filter(ok).slice(0, 12); if (!sizes.length) sizes = [[2, 2], [4, 2]];
    var set = (Array.isArray(o.settings) ? o.settings : []).filter(function (s) {
        if (!s || typeof s !== "object" || !/^[a-zA-Z]\w{0,23}$/.test(s.k) || ["mat", "fx", "shape"].indexOf(s.k) >= 0 || !(s.t in types) || typeof s.n !== "string") return false;
        if (s.t === "enum") return Array.isArray(s.o) && s.o.length > 0 && s.o.every(function (v) { return Array.isArray(v) && v.length === 2; }) && s.o.some(function (v) { return v[0] === s.d; });
        return typeof s.d === types[s.t] && (types[s.t] !== "number" || typeof s.min === "number" && typeof s.max === "number" && s.max > s.min);
    }).slice(0, 16);
    return { name: String(o.name || "").trim().slice(0, 40), icon: icons.indexOf(o.icon) >= 0 ? o.icon : "widgets", about: String(o.about || "").slice(0, 200), free: o.free !== false, sizes: sizes, start: ok(o.start) ? o.start : sizes[0], settings: set };
}
// Что виджет, судя по тексту, умеет лишнего: [вид, строка]
function risks(t) {
    var out = [], put = function (k, l) { if (!out.some(function (x) { return x[0] === k; })) out.push([k, l.trim().slice(0, 90)]); };
    t.split("\n").forEach(function (l) {
        var m = /^\s*import\s+(\S+)/.exec(l); if (m && SAFE.indexOf(m[1].replace(/;$/, "")) < 0) put(/^["']/.test(m[1]) ? "file" : "import", l);
        if (/\bProcess\b|execDetached|Env\s*\.\s*run|\bEnv\s*\[|DesktopEntries|\.\s*execute\s*\(|\bHypr\s*\.|evalLua|Session\s*\./.test(l)) put("run", l);
        if (/XMLHttpRequest|WebSocket|WebEngine|https?:|openUrlExternally|curl/i.test(l)) put("net", l);
        if (/FileView|file:|LocalStorage|Clip\s*\./.test(l)) put("file", l);
        if (/createQmlObject|createComponent|\beval\s*\(|\bFunction\s*\(|setSource|\bLoader\b.*source\s*:/.test(l)) put("code", l);
        if (/Settings\s*\.\s*(set|reset)|Widgets\s*\.\s*(remove|save|add)/.test(l)) put("set", l);
    });
    return out;
}
function take(text, icons) {
    var s = String(text || "").replace(/\r/g, "").replace(/\u00a0/g, " "); if (!s.trim()) return { err: "empty" }; if (s.length > MOST) return { err: "long" };
    var q = qml(s), o = json(q ? s.slice(0, q.a) + "\n" + s.slice(q.z) : s);
    if (!q) return o && Array.isArray(o.l) ? { design: o } : { err: o ? "noqml" : "none" };
    if (!o) return { err: "nojson" }; if (!String(o.name || "").trim()) return { err: "noname" };
    if (!/^\s*Widget\s*\{/m.test(q.text)) return { err: "nobase" };
    return { id: slug(o.id || o.name), meta: meta(o, icons), qml: q.text, risks: risks(q.text) };
}
