import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Погода: всё поле это небо, температура лежит поверх. Без города идёт погода по времени года.
Widget {
    id: root
    Watch { target: Weather }
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property var w: Weather.now
    readonly property int month: clock.date.getMonth()
    readonly property string code: w ? w.code : month < 2 || month === 11 ? "snow" : month > 7 ? "rain" : "partly"
    readonly property real t: w ? (o.feels ? w.feels : w.t) : 0
    readonly property bool big: gh > 1
    readonly property bool list: big && o.days !== false && !!w
    readonly property real pad: gw === 1 ? 22 : Theme.l
    Sky {
        id: sky
        anchors.fill: parent; anchors.margins: root.mat === "air" ? 0 : 9; anchors.bottomMargin: root.list ? 54 : root.mat === "air" ? 0 : 9
        code: root.code; day: root.w?.day ?? true; alive: root.alive; ambient: root.ambient && root.awake; ink: root.ink; accent: root.mark; off: root.off
        cell: root.big ? 9.4 : 8; sun: Qt.point(root.gw === 1 ? 0.5 : 0.76, root.gw === 1 ? 0.34 : root.list ? 0.45 : 0.46)
        hole: Qt.vector4d(label.x - x - 6, label.y - y - 4, label.width + 10, label.height + 6)
    }
    Column {
        id: label
        x: root.gw === 1 ? (root.width - width) / 2 : root.pad; y: root.gw === 1 ? root.height - height - 26 : root.big ? root.pad : (root.height - height) / 2; spacing: Theme.xs
        DotText { visible: !!root.w; x: root.gw === 1 ? (label.width - width) / 2 : 0; text: Weather.deg(root.t); cell: root.big ? 7.5 : root.gw === 1 ? 4 : 6; onColor: root.ink }
        Txt { visible: root.gw > 1 || !root.w; width: root.gw > 1 ? implicitWidth : Math.min(implicitWidth, root.width - Theme.m * 2); font.pixelSize: root.gw > 1 ? Theme.tM : Theme.tS; text: root.w ? Weather.names[root.w.code] ?? "" : Weather.state || (Weather.on ? L.t("Загружаю") : L.t("Какой город?")); color: root.ink; strong: true }
        Txt { visible: root.gw > 1 && root.big; text: root.w ? Weather.place.n ?? "" : L.t("Нажми, чтобы назвать"); color: root.ink2; font.pixelSize: Theme.tS }
        TapHandler { enabled: !root.w; onTapped: Ctl.openSettings("widgets", Weather.on ? "" : "weather.on") }
    }
    Row {
        visible: root.list; x: root.pad; width: root.width - root.pad * 2; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.m
        Repeater {
            id: rep
            model: root.gw > 2 ? Weather.hours.map(h => ({ a: h.h, b: Weather.deg(h.t) })).concat(Weather.days.slice(1, 5).map(d => ({ a: L.days[d.d.getDay()], b: Weather.deg(d.max) }))) : Weather.days.slice(1, 5).map(d => ({ a: L.days[d.d.getDay()], b: Weather.deg(d.max) }))
            Column {
                required property var modelData
                width: (root.width - root.pad * 2) / Math.max(1, rep.count); spacing: 2
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.a; color: root.ink2; font.pixelSize: Theme.tS }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.b; kind: "mono"; color: root.ink; strong: true; font.pixelSize: Theme.tS }
            }
        }
    }
}
