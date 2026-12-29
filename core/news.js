.pragma library
// Разбор CHANGELOG.md: какие разделы показать после обновления. Второй копии текста нет, берётся сам список изменений.

function nums(v) { return String(v || "").trim().split(/[.-]/).map(function (x) { return parseInt(x, 10) || 0; }); }
// Меньше нуля: a старше b
function cmp(a, b) { var x = nums(a), y = nums(b); for (var i = 0; i < 3; i++) { var d = (x[i] || 0) - (y[i] || 0); if (d) return d; } return 0; }

// Безопасный текст для Text.StyledText: `код` моноширинным, **жирное** жирным
function rich(s, mono) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/`([^`]+)`/g, "<font face=\"" + mono + "\">$1</font>").replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>").replace(/\[([^\]]+)\]\([^)]*\)/g, "$1");
}
// Разделы новее from и не новее to, новое сверху. from пустая: только сама to
function pick(text, from, to, lang) {
    var out = [], cur = null, on = "";
    text.split("\n").forEach(function (l) {
        var m = l.match(/^## (\d+\.\d+\.\d+)/);
        if (m) { cur = { v: m[1], lines: [] }; on = ""; if (cmp(m[1], to) <= 0 && (from ? cmp(m[1], from) > 0 : cmp(m[1], to) === 0)) out.push(cur); return; }
        m = l.match(/^### (\w+)/); if (m) { on = m[1]; return; }
        if (!cur || on !== lang || !l.trim()) return;
        var item = l.match(/^[-*] (.*)/), more = /^ {2,}\S/.test(l);
        if (item) cur.lines.push({ li: true, t: item[1] });
        else if (more && cur.lines.length) cur.lines[cur.lines.length - 1].t += " " + l.trim();
        else cur.lines.push({ li: false, t: l.trim().replace(/^#+ /, "") });
    });
    return out.filter(function (s) { return s.lines.length > 0; }).sort(function (a, b) { return cmp(b.v, a.v); });
}
