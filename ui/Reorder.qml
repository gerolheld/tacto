import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Список, который можно переставлять мышью. items: [[ключ, включено]], label и icon дают подпись.
Item {
    id: root
    property var items: []
    property var labels: ({})
    property var icons: ({})
    property bool toggles: true
    property var heads: ({})         // ключи с # это неподвижные заголовки: { "#start": подпись }
    readonly property int first: items.length && items[0][0][0] === "#" ? 1 : 0       // выше первого заголовка ставить нельзя
    property real rowH: 46
    signal changed(var items)
    implicitHeight: items.length * rowH
    readonly property var keys: items.map(i => i[0]).slice().sort()
    property string held: ""
    property int at: -1
    readonly property var order: {   // порядок с учётом того, что держим
        const o = items.map(i => i[0]);
        if (held && at >= 0) { o.splice(o.indexOf(held), 1); o.splice(at, 0, held); }
        return o;
    }
    function drop() {
        const o = order.map(k => items.find(i => i[0] === k)); held = ""; at = -1;
        Sfx.play("drop"); if (JSON.stringify(o) !== JSON.stringify(items)) changed(o);
    }
    Repeater {
        model: root.keys
        Item {
            id: row
            required property string modelData
            readonly property var item: root.items.find(i => i[0] === modelData) ?? [modelData, true]
            readonly property bool mine: root.held === modelData
            readonly property bool head: modelData[0] === "#"
            width: root.width; height: root.rowH - 4
            z: mine ? 2 : y_.running ? 1 : 0
            y: mine ? drag.py : y_.value
            Spring { id: y_; to: row.mine ? drag.py : root.order.indexOf(row.modelData) * root.rowH; eps: 0.05; animate: !row.mine }
            Spring { id: lift; to: row.mine ? 1 : 0; kind: Motion.press; eps: 0.004 }
            // Наклон считаем от ширины: у длинной строки край уходит на те же несколько точек
            Spring { id: tilt; to: row.mine ? Phys.clamp(drag.vel * 0.02, -1, 1) * Math.min(2.5, 700 / Math.max(1, row.width)) * Motion.tilt / 8 : 0; eps: 0.004 }
            Timer { id: calm; interval: 70; onTriggered: drag.vel = 0 }
            Txt { visible: row.head; text: root.heads[row.modelData] ?? ""; dim: true; font.pixelSize: Theme.tS; x: Theme.s; anchors.bottom: parent.bottom; anchors.bottomMargin: 6 }
            Rectangle {
                visible: !row.head; anchors.fill: parent; radius: Theme.radiusS
                color: row.mine ? Theme.control : over.hovered ? Theme.mix(Theme.raised, Theme.text, 0.05) : Theme.raised
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                scale: 1 + lift.value * 0.025; rotation: tilt.value
                Icon { id: g; name: "grip"; size: 18; x: Theme.s; anchors.verticalCenter: parent.verticalCenter; color: Theme.text3; accent: false }
                Icon { id: ic; name: root.icons[row.modelData] || ""; visible: name !== ""; size: 20; x: 36; anchors.verticalCenter: parent.verticalCenter }
                Txt { x: ic.visible ? 66 : 36; width: parent.width - x - 70; anchors.verticalCenter: parent.verticalCenter; text: root.labels[row.modelData] || row.modelData; dim: !row.item[1] }
                HoverHandler { id: over }
                Toggle { visible: root.toggles; anchors.right: parent.right; anchors.rightMargin: Theme.s; anchors.verticalCenter: parent.verticalCenter; checked: row.item[1]; onToggled: on => root.changed(root.items.map(i => i[0] === row.modelData ? [i[0], on] : i)) }
            }
            MouseArea {
                id: drag
                property real py: 0
                property real off: 0
                property real vel: 0
                enabled: !row.head; anchors.fill: parent; anchors.rightMargin: root.toggles ? 70 : 0; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: e => { off = e.y; py = y_.value; root.at = root.order.indexOf(row.modelData); root.held = row.modelData; Sfx.play("lift"); }
                onPositionChanged: e => {
                    if (!row.mine) return;
                    const t = Phys.clamp(mapToItem(root, e.x, e.y).y - off, -8, root.height - root.rowH + 8); vel = vel * 0.7 + (t - py) * 6; py = t; calm.restart();
                    const n = Phys.clamp(Math.round(t / root.rowH), root.first, root.items.length - 1); if (n !== root.at) { root.at = n; Sfx.play("tick"); }
                }
                onReleased: { y_.jump(py); vel = 0; root.drop(); }
                onCanceled: { root.held = ""; root.at = -1; }
            }
        }
    }
}
