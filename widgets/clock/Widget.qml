import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../../ui/dots.js" as Dots

// Часы роем точек. Щелчок: точки разлетаются и на три секунды собираются в дату.
Widget {
    id: root
    SystemClock { id: clock; precision: SystemClock.Minutes }
    property bool asDate: false
    Timer { id: back; interval: 3000; onTriggered: root.asDate = false }
    readonly property bool hands: o.face === "hands"
    readonly property bool tall: gw === 1 || gh >= gw           // часы над минутами
    readonly property int grain: o.grain === "2" && gw > 1 ? 2 : 1
    readonly property string text: { const s = asDate ? Qt.formatDate(clock.date, "dd.MM") : Qt.formatTime(clock.date, "HH:mm"); return tall ? s.replace(/[:.]/, "\n") : s; }
    readonly property bool dated: o.date !== false && gw > 1 && !hands
    // Стрелки из точек
    DotGrid {
        visible: root.hands; anchors.centerIn: parent
        circle: true; cols: 25; rows: 25; touch: root.alive; onColor: root.ink; offColor: root.off; accentColor: root.mark
        cell: (Math.min(root.width, root.height) - Theme.s * 2) / 25
        frame: {
            const g = Dots.grid(25, 25), h = clock.date.getHours() % 12 + clock.date.getMinutes() / 60, m = clock.date.getMinutes();
            for (let i = 0; i < 12; i++) { const a = i / 6 * Math.PI; Dots.put(g, 25, 25, 12 + Math.sin(a) * 11, 12 - Math.cos(a) * 11, i % 3 ? 0.4 : 1); }
            const line = (a, len, v) => { for (let r = 0; r <= len; r += 0.5) Dots.put(g, 25, 25, 12 + Math.sin(a) * r, 12 - Math.cos(a) * r, v); };
            line(m / 30 * Math.PI, 9, 0.75); line(h / 6 * Math.PI, 6, 1); Dots.put(g, 25, 25, 12, 12, 3); return g;
        }
    }
    // Стиль со своими цифрами рисует их сам, рой точек тут ни к чему
    readonly property bool own: Theme.component("Digits") !== ""
    Loader {
        active: !root.hands && root.own; anchors.fill: parent
        sourceComponent: Item {
            readonly property real under: root.dated ? day.height + Theme.s : 0
            readonly property real pad: root.mat === "air" ? Theme.s : Theme.l
            DotText {
                id: dt; text: root.text; redChars: ":."; onColor: root.ink; accentColor: root.mark
                cell: Math.min((parent.width - parent.pad * 2) / cols, (parent.height - parent.pad * 2 - parent.under) / rows); x: (parent.width - width) / 2; y: (parent.height - parent.under - height) / 2
                MouseArea { anchors.fill: parent; enabled: root.alive; cursorShape: Qt.PointingHandCursor; onClicked: { root.asDate = !root.asDate; back.restart(); Sfx.play("release"); } }
            }
        }
    }
    Loader {
        active: !root.hands && !root.own; anchors.fill: parent
        sourceComponent: Item {
            readonly property var lines: root.text.split("\n")
            readonly property int w: root.tall ? 11 : 25
            readonly property int h: root.tall ? 17 : 7
            readonly property real under: root.dated ? day.height + Theme.s : 0
            readonly property real pad: root.gw === 1 ? 22 : root.mat === "air" ? Theme.s : root.tall ? Theme.l : Theme.xl
            Swarm {
                id: sw
                cols: parent.w * root.grain; rows: parent.h * root.grain
                cell: Math.min((root.width - parent.pad * 2) / cols, (root.height - parent.pad * 2 - parent.under) / rows)
                x: (parent.width - width) / 2; y: (parent.height - parent.under - height) / 2; floor: root.height - y - Theme.s
                alive: root.alive; ink: root.ink; accent: root.mark; reach: Math.max(60, cell * 3.4 * root.grain); force: reach * 0.55
                onPoked: { root.asDate = !root.asDate; back.restart(); Sfx.play("release"); }
                dots: {
                    const o = [], g = root.grain, L = parent.lines;
                    L.forEach((l, j) => {
                        let x = Math.round((parent.w - Dots.textWidth(l, 1)) / 2); const y0 = root.tall ? j * 10 : 0;
                        // У каждой цифры своё место в пять точек, чтобы соседние не ехали
                        if (!root.tall) x = 0;
                        for (let i = 0; i < l.length; i++) { const q = Dots.glyph(l[i]), mark = l[i] === ":" || l[i] === ".", at = root.tall ? i * 6 : i < 2 ? i * 6 : i === 2 ? 12 : 14 + (i - 3) * 6, off = mark ? 0 : Math.floor((5 - q.w) / 2); q.r.forEach((r, k) => { for (let c = 0; c < q.w; c++) if (r[c] === "1") for (let a = 0; a < g; a++) for (let b = 0; b < g; b++) o.push([(at + off + c) * g + a, (y0 + k) * g + b, mark]); }); }
                    });
                    return o;
                }
            }
        }
    }
    Txt {
        id: day
        visible: root.dated; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root.mat === "air" ? Theme.xs : Theme.l
        text: { const s = L.cap(L.daysLong[clock.date.getDay()]); return root.gw > 2 ? L.cap(L.full(clock.date)) : s; } color: root.ink2; font.pixelSize: root.gw > 2 ? Theme.tL : Theme.tM
    }
}
