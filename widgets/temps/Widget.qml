import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

// Градусники. Вентилятор крутится со скоростью настоящего.
Widget {
    id: root
    readonly property real pad: mat === "air" ? 0 : Theme.l
    readonly property bool one: gw === 1
    readonly property var list: demo && !Sensors.temps.length ? [{ id: "a", short: L.t("ЦП"), name: L.t("Процессор"), val: 61, peak: 78 }, { id: "b", short: L.t("ГП"), name: L.t("Видеокарта"), val: 54, peak: 66 }, { id: "c", short: "SSD", name: L.t("Накопитель"), val: 43, peak: 47 }] : Sensors.temps
    readonly property var most: list.reduce((m, t) => !m || t.val > m.val ? t : m, null)
    Watch { target: Sensors; active: root.live }
    round: one && gh === 1
    TactileSurface { anchors.fill: parent; radius: root.corner; color: Theme.clear; hoverColor: Theme.clear; depth: 0.4; rippleColor: root.ink; onClicked: Sensors.forget() }
    DotGrid { // маленький: самый горячий
        visible: root.one; anchors.centerIn: parent; circle: true; cols: 25; rows: 25; cell: (Math.min(root.width, root.height) - 18) / 25; onColor: root.ink; offColor: root.off; accentColor: root.mark; touch: root.alive
        frame: { const g = Dots.grid(25, 25), v = root.most?.val ?? 0; Dots.ring(g, 25, 11, 2, v / 100, v >= 85 ? 3 : 1, 0.13); Dots.centered(g, 25, 25, v ? String(Math.round(v)) : "-", 9, 1); return g; }
    }
    Txt { visible: !root.one && !root.list.length; anchors.centerIn: parent; text: L.t("Датчиков не нашлось"); color: root.ink2 }
    Row {
        id: row
        visible: !root.one; x: root.pad; y: root.pad; height: parent.height - root.pad * 2; spacing: 6
        readonly property int n: Math.max(0, Math.min(root.list.length, Math.floor((parent.width - root.pad * 2 + 6) / 48)))
        readonly property bool fan: Sensors.hasFan && parent.width - root.pad * 2 > n * 48 + 74
        readonly property real each: Math.min(110, (parent.width - root.pad * 2 - (fan ? 84 : 0) + 6) / Math.max(1, n) - 6)
        Repeater {
            model: row.n
            Item {
                id: th
                required property int index
                readonly property var t: root.list[index] ?? ({ val: 0, peak: 0, short: "", name: "" })
                readonly property real hot: 85
                width: row.each; height: row.height
                HoverHandler { id: over }
                DotGrid {
                    id: tube
                    cell: Math.max(3, Math.min(8.5, (th.height - 38) / 4)); cols: Math.max(3, Math.min(7, Math.floor(th.width / (cell + 0.5)))); rows: Math.max(4, Math.floor((th.height - 40) / 8.5)); anchors.horizontalCenter: parent.horizontalCenter; touch: root.alive; onColor: root.ink; offColor: root.off; accentColor: root.mark; duration: Motion.slowMs
                    readonly property int lvl: Math.max(1, Math.round((th.t.val - 20) / 80 * rows))
                    readonly property int mem: Math.max(1, Math.min(rows, Math.round((th.t.peak - 20) / 80 * rows)))
                    readonly property int red: Math.round((th.hot - 20) / 80 * rows)
                    frame: { const o = new Array(cols * rows).fill(0); for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) { const k = rows - y, e = Math.abs(x - (cols - 1) / 2), wave = k === lvl && e > cols * 0.3 ? 0.4 : 1; if (k <= lvl) o[y * cols + x] = (k > red ? 2 : 0) + wave; else if (k === mem && e < 0.6) o[y * cols + x] = 3; } return o; }
                }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; y: th.height - 36; kind: "mono"; strong: true; color: th.t.val >= th.hot ? root.mark : root.ink; text: Math.round(over.hovered ? th.t.peak : th.t.val) + "°" }
                Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; y: th.height - 17; color: root.ink2; font.pixelSize: Theme.tS; text: over.hovered ? L.t("макс.") : longer.advanceWidth < th.width ? th.t.name : th.t.short; TextMetrics { id: longer; font.family: Theme.fontUi; font.pixelSize: Theme.tS; text: th.t.name } }
            }
        }
        Item {
            visible: row.fan; width: 78; height: row.height
            Item {
                id: prop_
                readonly property real r: Math.min(34, (parent.height - 44) / 2)
                width: r * 2; height: r * 2; anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - 40 - height) / 2
                Repeater { model: 18; Rectangle { required property int index; readonly property int blade: Math.floor(index / 6); readonly property int i: index % 6; readonly property real a: (blade / 3 + i * 0.034) * 2 * Math.PI; width: 2.6 + i * 0.75; height: width; radius: width / 2 * Theme.dots.round; color: root.ink; x: prop_.r + Math.cos(a) * prop_.r * (0.2 + i * 0.145) - width / 2; y: prop_.r + Math.sin(a) * prop_.r * (0.2 + i * 0.145) - width / 2 } }
                Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 2.5 * Theme.dots.round; color: root.mark }
                property real speed: root.ambient && root.awake ? Math.min(900, Sensors.fan * 0.3) : 0
                Behavior on speed { NumberAnimation { duration: Motion.ms(1400); easing.type: Easing.OutCubic } } // тема:ok
                FrameAnimation { running: prop_.speed > 1; onTriggered: prop_.rotation = (prop_.rotation + prop_.speed * Math.min(frameTime, 0.05)) % 360 }
            }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 36; kind: "mono"; strong: true; color: root.ink; text: Math.round(Sensors.fan) }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 17; color: root.ink2; font.pixelSize: Theme.tS; text: L.t("об/мин") }
        }
    }
}
