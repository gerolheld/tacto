.pragma library
.import "dots.js" as Dots
// Точка: маленький жилец точечного экрана 25×25. s: { mood, lx, ly, blink, beat, hop, bars }
function eye(g, cx, cy, w, h) { for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) { if (h > 3 && (j === 0 || j === h - 1) && (i === 0 || i === w - 1)) continue; Dots.put(g, 25, 25, cx - (w - 1) / 2 + i, Math.round(cy - (h - 1) / 2) + j, 1); } }
function draw(s) {
    var g = Dots.grid(25, 25), lx = s.lx || 0, y = 10 + (s.hop || 0), L = 7 + lx, R = 17 + lx, e = y + (s.ly || 0), M = 12 + Math.round(lx * 0.7), i, j;
    function both(lines, dy) { [L, R].forEach(function (x) { Dots.art(g, 25, 25, lines, x - (lines[0].length - 1) / 2, e + dy); }); }
    function mouth(lines, dy) { Dots.art(g, 25, 25, lines, M - Math.floor((lines[0].length - 1) / 2), y + dy); }
    var arc = [" ### ", "#####", "## ##", "#   #"], shut = ["#   #", "#####", " ### "];
    if (s.mood === "sleep") {
        both(shut, 1); mouth([" # "], 8); var k = s.beat % 4;
        if (k > 0) Dots.art(g, 25, 25, ["r"], 16, 7); if (k > 1) Dots.art(g, 25, 25, ["###", " # ", "###"], 17, 3); if (k > 2) Dots.art(g, 25, 25, ["##"], 20, 1);
        return g;
    }
    if (s.blink) both(["#####"], 1);
    else if (s.mood === "happy" || s.mood === "music") both(arc, -2);
    else if (s.mood === "dizzy") both(["#   #", " # # ", "  #  ", " # # ", "#   #"], -2);
    else if (s.mood === "wow") { eye(g, L, e, 5, 9); eye(g, R, e, 5, 9); [L, R].forEach(function (x) { for (i = -1; i < 2; i++) for (j = -1; j < 3; j++) Dots.put(g, 25, 25, x + i, e + j, 0); }); }
    else if (s.mood === "tired") { eye(g, L, e + 2, 5, 5); eye(g, R, e + 2, 5, 5); both(["#####"], -2); }
    else { eye(g, L, e, 5, 9); eye(g, R, e, 5, 9); }
    if (s.mood === "music") for (i = 0; i < 9; i++) { var h = Math.max(1, Math.round((s.bars && s.bars[i + 2] || 0) * 6)); for (j = 0; j < h; j++) Dots.put(g, 25, 25, M - 4 + i, 21 - j, j > 3 ? 3 : 1); }
    else if (s.mood === "wow") mouth([" # ", "# #", " # "], 7);
    else if (s.mood === "happy") mouth(["#     #", " ##### "], 7);
    else if (s.mood === "dizzy") mouth([" #  # ", "# ## #"], 8);
    else if (s.mood === "tired") mouth(["#####"], 9);
    else if (s.mood === "hot") { mouth([" ### ", "#   #"], 8); var d = 3 + s.beat % 5 * 2; Dots.put(g, 25, 25, 22, d, 1); Dots.put(g, 25, 25, 22, d + 1, 1); [-2, 0, 2].forEach(function (x) { Dots.put(g, 25, 25, L + x - 1, y + 7, 3); Dots.put(g, 25, 25, R + x + 1, y + 7, 3); }); }
    else mouth(["#   #", " ### "], 7);
    return g;
}
