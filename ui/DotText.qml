import QtQuick
import qs.core
import "dots.js" as Dots

// Строка точками. Цифры при смене перестраиваются по точкам. Перенос строки ставит строки друг под другом.
DotGrid {
    id: root
    property string text: ""
    property int gap: 1
    property int lineGap: 3
    property int minCols: 0
    property int pad: 0
    property string redChars: ""  // эти знаки красные
    Guise { id: face; anchors.fill: parent; part: "Digits"; host: root }        // стиль рисует цифры сам: точки молчат
    drawn: !face.ok
    readonly property var lines: text.split("\n")
    cols: Math.max(minCols, lines.reduce((m, l) => Math.max(m, Dots.textWidth(l, gap)), 1)) + pad * 2
    rows: lines.length * 7 + (lines.length - 1) * lineGap + pad * 2
    showOff: false
    frame: {
        const g = Dots.grid(cols, rows);
        lines.forEach((l, j) => {
            let x = Math.round((cols - Dots.textWidth(l, gap)) / 2);
            for (const ch of l) x = Dots.text(g, cols, rows, ch, x, pad + j * (7 + lineGap), redChars.includes(ch) ? 3 : 1, gap);
        });
        return g;
    }
}
