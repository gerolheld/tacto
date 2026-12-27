.pragma library
.import "dotfont.js" as F
// Рисование в сетку: массив чисел cols*rows.
function grid(cols, rows, v) { return new Array(cols * rows).fill(v || 0); }
function glyph(ch) { return F.font[ch] || F.font[ch.toUpperCase()] || F.font["?"]; }
function textWidth(s, gap) { var w = 0; for (var i = 0; i < s.length; i++) w += glyph(s[i]).w + (i ? gap : 0); return w; }
function put(g, cols, rows, x, y, v) { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < cols && y < rows) g[y * cols + x] = v; }
function text(g, cols, rows, s, x, y, v, gap) {
    gap = gap === undefined ? 1 : gap;
    for (var i = 0; i < s.length; i++) {
        var q = glyph(s[i]), k, c;
        for (k = 0; k < 7; k++) for (c = 0; c < q.w; c++) if (q.r[k][c] === "1") put(g, cols, rows, x + c, y + k, v);
        if (q.t) for (k = 0; k < 2; k++) for (c = 0; c < q.w; c++) if (q.t[k][c] === "1") put(g, cols, rows, x + c, y - 2 + k, v);
        if (q.b) for (k = 0; k < 2; k++) for (c = 0; c < q.w; c++) if (q.b[k][c] === "1") put(g, cols, rows, x + c, y + 7 + k, v);
        x += q.w + gap;
    }
    return x;
}
function centered(g, cols, rows, s, y, v, gap) { gap = gap === undefined ? 1 : gap; text(g, cols, rows, s, Math.round((cols - textWidth(s, gap)) / 2), y, v, gap); }
// Кольцо: доля k от 0 до 1 по часовой стрелке сверху, bg яркость остатка
function ring(g, n, r, th, k, v, bg) {
    var c = (n - 1) / 2;
    for (var y = 0; y < n; y++) for (var x = 0; x < n; x++) {
        var dx = x - c, dy = y - c, d = Math.sqrt(dx * dx + dy * dy);
        if (d < r - th / 2 || d >= r + th / 2) continue;
        var a = Math.atan2(dx, -dy) / (2 * Math.PI); if (a < 0) a += 1;
        if (a < k) g[y * n + x] = v; else if (bg) g[y * n + x] = bg;
    }
}
// Кольцо таймера. Меньше десяти минут внутри стоит «4:59», оно шире: кольцо тоньше и ближе к краю
function dial(g, sec, k, v) { var wide = sec < 600; ring(g, 25, wide ? 12 : 11, wide ? 1 : 2, k, v, 0.13); }
// Рисунок строками: "#" горит, "r" красная, "+" половина
function art(g, cols, rows, lines, x, y) {
    for (var j = 0; j < lines.length; j++) for (var i = 0; i < lines[j].length; i++) {
        var ch = lines[j][i], v = ch === "#" ? 1 : ch === "r" ? 3 : ch === "+" ? 0.45 : -1;
        if (v >= 0) put(g, cols, rows, x + i, y + j, v);
    }
}
