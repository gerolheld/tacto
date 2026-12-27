import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Мировое время. В каждой полосе 24 точки: яркие это день, тусклые ночь, красная посередине это сейчас. Полосу можно тянуть.
Widget {
    id: root
    readonly property real pad: mat === "air" ? 0 : Theme.l
    readonly property var names: { const m = {}; (Widgets.types.world?.settings[0]?.o ?? []).forEach(c => m[c[0]] = c[1]); return m; }
    readonly property var zones: Array.isArray(o.cities) ? o.cities : []
    readonly property int rows: Math.max(1, Math.min(zones.length, Math.floor((height - pad * 2 + 8) / 46)))
    readonly property real each: Math.min(78, (height - pad * 2) / rows)
    // Точка не выше места под подписью: в широком виде их больше, каждая уже не час, а половина или четверть
    readonly property int parts: { const w = width - pad * 2, room = Math.max(6, each - 28); return w / 25 <= room ? 1 : w / 49 <= room ? 2 : w / 97 <= room ? 4 : 8; }
    property real shift: 0           // на сколько часов потянули
    readonly property real now: clock.date.getTime() + Math.round(shift * 4) / 4 * 3600000
    onZonesChanged: Zones.need(zones)
    Component.onCompleted: Zones.need(zones)
    Watch { target: Zones; active: root.live }
    SystemClock { id: clock; enabled: root.live; precision: SystemClock.Minutes }
    Spring { id: ret; kind: Motion.space; to: 0; eps: 0.01; onValueChanged: if (!hand.pressed) root.shift = value }
    Column {
        x: root.pad; width: parent.width - root.pad * 2; anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: root.rows
            Item {
                id: r
                required property int index
                readonly property string zone: root.zones[index] ?? ""
                readonly property var t: Zones.offs ? Zones.at(zone, root.now) : null
                readonly property int h: Math.floor(t.m / 60)
                width: parent.width; height: root.each
                Item {
                    anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 24 + strip.height
                    Txt { width: parent.width - time.width - Theme.m; height: 20; color: root.ink; strong: true; text: L.t(root.names[r.zone] ?? r.zone.split("/").pop().replace(/_/g, " ")) + (r.t.day ? "  " + (r.t.day > 0 ? L.t("завтра") : L.t("вчера")) : "") }
                    Txt { id: time; anchors.right: parent.right; height: 20; kind: "mono"; strong: true; color: root.shift !== 0 ? root.mark : root.ink; text: String(r.h).padStart(2, "0") + ":" + String(r.t.m % 60).padStart(2, "0"); Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
                    DotGrid {
                        id: strip
                        y: 24; cols: 24 * root.parts + 1; rows: 1; cell: parent.width / cols; onColor: root.ink; offColor: root.off; accentColor: root.mark; duration: hand.pressed ? Motion.fastMs : Motion.normalMs; stagger: 0.2; touch: root.alive
                        frame: { const o = []; const p = root.parts, h = p > 1 ? r.t.m / 60 : r.h; for (let i = 0; i <= 24 * p; i++) { const q = ((h + i / p - 12) % 24 + 24) % 24; o.push(i === 12 * p ? 3 : q >= 8 && q < 18 ? 1 : q >= 6 && q < 21 ? 0.55 : 0.12); } return o; }
                    }
                }
            }
        }
    }
    MouseArea {
        id: hand
        property real from: 0
        property real last: 0
        anchors.fill: parent; anchors.margins: root.pad * 0.5; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: e => { from = e.x; last = 0; ret.jump(0); Sfx.play("press"); }
        onPositionChanged: e => { const s = -(e.x - from) / Math.max(1, (width / 25)); root.shift = Math.max(-24, Math.min(24, s)); const q = Math.round(root.shift); if (q !== last) { last = q; Sfx.play("tick"); } }
        onReleased: { ret.jump(root.shift); ret.to = 0; ret.start(root.shift); Sfx.play("release"); }
        onCanceled: root.shift = 0
        onWheel: w => w.accepted = false
    }
}
