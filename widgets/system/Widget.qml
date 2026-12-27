import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

Widget {
    id: root
    Watch { target: Sys; active: root.live }
    Watch { target: Sys.fast; active: root.ambient && root.gw > 1 }
    readonly property var all: ({ cpu: [L.t("Процессор"), Sys.cpu, Math.round(Sys.cpu * 100), "%"], mem: [L.t("Память"), Sys.mem, Math.round(Sys.mem * 100), "%"], temp: [L.t("Температура"), Sys.temp / 100, Math.round(Sys.temp), "°"], disk: [L.t("Диск"), Sys.disk, Math.round(Sys.disk * 100), "%"] })
    DotGrid { // маленький: кольцо
        readonly property var v: root.all[root.o.one || "cpu"]
        visible: root.gw === 1; anchors.centerIn: parent; circle: true; cols: 25; rows: 25; cell: (Math.min(root.width, root.height) - 18) / 25; touch: root.alive; onColor: root.ink; offColor: root.off; accentColor: root.mark
        frame: { const g = Dots.grid(25, 25); Dots.ring(g, 25, 11, 2, v[1], v[1] > 0.9 ? 3 : 1, 0.13); Dots.centered(g, 25, 25, String(v[2]), 9, 1); return g; }
    }
    // График. Под курсором видно, сколько было в этот момент
    Item {
        id: big
        visible: root.gw > 1; anchors.fill: parent; anchors.margins: root.mat === "air" ? 0 : Theme.l
        readonly property bool tall: root.gh > 1
        readonly property real side: tall ? 0 : 86
        readonly property real cw: root.gw > 2 ? 11 : 8.5
        readonly property int back: graph.pointer.hovered ? Math.max(0, graph.cols - 1 - Math.floor(graph.pointer.point.position.x / graph.cell)) : 0
        readonly property real val: { const h = Sys.cpuHist; return graph.pointer.hovered ? h[h.length - 1 - Math.min(back, h.length - 1)] ?? 0 : Sys.cpu; }
        DotText { id: num; y: big.tall ? 0 : (parent.height - height - 20) / 2; text: String(Math.round(big.val * 100)); cell: big.tall ? 8 : 6.5; onColor: big.val > 0.9 ? root.mark : root.ink; duration: Motion.normalMs }
        Txt { y: big.tall ? 4 : num.y + num.height + 4; x: big.tall ? num.width + Theme.m : 0; text: graph.pointer.hovered && big.back > 0 ? L.t("раньше") : big.tall ? L.t("% процессор") : L.t("процессор"); color: root.ink2; font.pixelSize: Theme.tS }
        DotGrid {
            id: graph
            x: big.side; y: big.tall ? num.height + Theme.m : (parent.height - height) / 2; touch: root.alive; onColor: root.ink; offColor: root.off; accentColor: root.mark
            cols: Math.floor((big.width - big.side) / big.cw); rows: Math.max(4, Math.floor((big.tall ? big.height - num.height - Theme.m - 74 : big.height) / big.cw)); cell: big.cw; duration: Math.min(Motion.slowMs, Sys.step * 0.6); sweep: 0.8
            frame: { const g = Dots.grid(cols, rows), n = Sys.cpuHist.length, top = Math.max(0.3, ...Sys.cpuHist.slice(-cols)), m = pointer.hovered ? cols - 1 - big.back : cols - 1; for (let x = 0; x < cols; x++) { const v = Sys.cpuHist[n - cols + x] ?? 0, h = Math.max(1, Math.round(v / top * rows)); for (let y = 0; y < h; y++) Dots.put(g, cols, rows, x, rows - 1 - y, x === m ? 3 : y === h - 1 ? 1 : 0.45); } return g; }
        }
        Column {
            visible: big.tall; anchors.bottom: parent.bottom; width: parent.width; spacing: Theme.s
            Repeater {
                model: [[L.t("Память"), Sys.mem, Sys.memUsed.toFixed(1).replace(".", ",") + L.t(" ГБ")], [L.t("Диск"), Sys.disk, Math.round(Sys.diskFree) + L.t(" ГБ своб.")], [L.t("Температура"), Sys.temp / 100, Math.round(Sys.temp) + L.t("°, видео ") + Math.round(Sys.gpuTemp) + "°", Math.round(Sys.temp) + "°"]]
                Item { id: ln; required property var modelData; width: parent.width; height: 16; TextMetrics { id: whole; font: vt.font; text: ln.modelData[2] } Txt { id: nm; width: Math.min(92, parent.width - vt.width - Theme.s); text: parent.modelData[0]; color: root.ink2; font.pixelSize: Theme.tS } DotBar { x: 96; visible: width > 11; width: parent.width - 96 - vt.width - Theme.s; anchors.verticalCenter: parent.verticalCenter; value: parent.modelData[1]; pitch: 6; onColor: root.ink; offColor: root.off; accentColor: root.mark } Txt { id: vt; anchors.right: parent.right; text: ln.modelData[3] && nm.implicitWidth + whole.advanceWidth + Theme.s > ln.width ? ln.modelData[3] : ln.modelData[2]; color: root.ink; font.pixelSize: Theme.tS; kind: "mono" } }
            }
        }
    }
}
