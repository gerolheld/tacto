import QtQuick
import qs.core
import "dots.js" as Dots

// Погода точками.
DotGrid {
    id: root
    property string code: "cloud"
    property bool day: true
    readonly property var cloud: ["      ####     ", "    ########   ", "   ##########  ", " ############# ", "###############", "###############", " ############# "]
    cols: 17; rows: 15; showOff: false
    frame: {
        const g = Dots.grid(17, 15), sun = (x, y, v) => { [[0, -5], [0, 5], [5, 0], [-5, 0], [4, 4], [-4, 4], [4, -4], [-4, -4]].forEach(p => Dots.put(g, 17, 15, x + p[0], y + p[1], v)); for (let j = -2; j <= 2; j++) for (let i = -2; i <= 2; i++) if (i * i + j * j < 7) Dots.put(g, 17, 15, x + i, y + j, v); };
        const moon = (x, y) => { for (let j = -5; j <= 5; j++) for (let i = -5; i <= 5; i++) if (i * i + j * j < 28 && (i - 3) * (i - 3) + (j + 2) * (j + 2) > 22) Dots.put(g, 17, 15, x + i, y + j, 1); };
        if (code === "clear") { if (day) sun(8, 7, 3); else moon(8, 7); return g; }
        if (code === "partly") { if (day) sun(11, 5, 3); else moon(11, 5); }
        const y = code === "partly" ? 7 : code === "cloud" ? 4 : 1;
        for (let j = 0; j < 7; j++) for (let i = 0; i < 15; i++) if (cloud[j][i] === "#") Dots.put(g, 17, 15, i + 1, y + j, 1);
        if (code === "rain") [[3, 9], [2, 11], [7, 9], [6, 11], [11, 9], [10, 11], [14, 10]].forEach(p => { Dots.put(g, 17, 15, p[0], p[1], 0.7); Dots.put(g, 17, 15, p[0], p[1] + 1, 0.35); });
        if (code === "snow") [[3, 10], [8, 9], [13, 10], [5, 12], [10, 12]].forEach(p => Dots.put(g, 17, 15, p[0], p[1], 1));
        if (code === "storm") [[9, 8], [8, 9], [7, 10], [8, 10], [9, 10], [8, 11], [7, 12], [6, 13]].forEach(p => Dots.put(g, 17, 15, p[0], p[1], 3));
        if (code === "fog") for (let i = 1; i < 16; i++) { Dots.put(g, 17, 15, i, 10, 0.5); if (i > 2 && i < 14) Dots.put(g, 17, 15, i, 12, 0.3); }
        return g;
    }
}
