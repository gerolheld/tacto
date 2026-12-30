import QtQuick
import qs.core

// Выбор одного из нескольких. Белая капсула переезжает и вытягивается на ходу.
Item {
    id: root
    property var options: []        // [[значение, подпись, иконка?]]
    property var value
    property real thick: 38
    property bool fill: false       // растянуть на всю ширину
    signal picked(var v)
    readonly property int current: options.findIndex(o => o[0] === value)
    readonly property TactileSurface cur: rep.count > current && current >= 0 ? rep.itemAt(current) as TactileSurface : null
    property real room: 0           // сколько места есть, ноль значит «сколько угодно»: не влезли, кнопки переходят на новую строку
    readonly property real need: { let w = 6; for (let i = 0; i < rep.count; i++) w += rep.itemAt(i)?.implicitWidth ?? 0; return w; }
    readonly property real most: fill ? width : room
    readonly property bool packed: most > 0 && need > most
    // Растянутые кнопки равны, пока самая длинная влезает в свою долю. Иначе свободное место делится поровну, и подписи не налезают
    readonly property real widest: { let w = 0; for (let i = 0; i < rep.count; i++) w = Math.max(w, rep.itemAt(i)?.implicitWidth ?? 0); return w; }
    implicitHeight: packed ? row.height + 6 : thick
    implicitWidth: packed ? most : need
    activeFocusOnTab: enabled && visible
    opacity: enabled || Ui.posing(root) ? 1 : 0.4
    function go(d) { const i = current + d; if (i < 0 || i >= options.length) { Sfx.play("stop"); slide.kick(d * 220); return; } Sfx.play("tick", i / Math.max(1, options.length - 1)); picked(options[i][0]); }
    Rectangle { anchors.fill: parent; radius: Theme.pill(root.thick); color: Theme.control; Coat { sunk: true } }
    Spring { id: slide; kind: Motion.space; to: root.cur ? root.cur.x : 0; eps: 0.05 }
    Spring { id: drop; kind: Motion.space; to: root.cur ? root.cur.y : 0; eps: 0.05 }
    Spring { id: wide; kind: Motion.space; to: root.cur ? root.cur.width : 0; eps: 0.05 }
    Rectangle {
        visible: root.current >= 0
        readonly property real stretch: Math.min(26, Math.abs(slide.velocity) * 0.02)
        x: 3 + slide.value - stretch / 2
        readonly property real slim: Math.min(3, stretch * 0.12)
        y: 3 + drop.value + slim
        width: Math.max(root.thick - 6, wide.value + stretch)
        height: root.thick - 6 - slim * 2
        radius: Theme.pill(height)
        color: Theme.solid
        Coat { press: root.cur?.down ? 1 : 0 }
        scale: root.cur && root.cur.down ? 1 - Motion.pressDepth * 0.7 : 1
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
    }
    Flow {
        id: row
        x: 3; y: 3; width: root.packed ? root.most - 6 : Math.max(root.need, root.width)
        Repeater {
            id: rep
            model: root.options
            TactileSurface {
                id: opt
                required property var modelData
                required property int index
                readonly property bool on: index === root.current
                height: root.thick - 6
                implicitWidth: inner.implicitWidth + 26
                width: !root.fill || root.packed ? implicitWidth : root.widest * root.options.length <= root.width - 6 ? (root.width - 6) / root.options.length : implicitWidth + (root.width - root.need) / root.options.length
                color: Theme.clear; hoverColor: on ? Theme.clear : Theme.alpha(Theme.text, 0.06); downColor: hoverColor
                radius: Theme.pill(height)
                focusable: false; ripple: !on
                pressSound: on ? "press" : "tick"
                onClicked: if (!on) root.picked(modelData[0])
                Row {
                    id: inner
                    anchors.centerIn: parent; spacing: 6
                    Icon { visible: !!opt.modelData[2]; name: opt.modelData[2] || ""; size: 17; color: opt.on ? Theme.inkSolid : Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                    Txt { visible: text !== ""; text: L.t(opt.modelData[1]); strong: opt.on; color: opt.on ? Theme.inkSolid : Theme.text2; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
                }
            }
        }
    }
    Rectangle { visible: root.activeFocus && Ui.keyboard; anchors.fill: parent; anchors.margins: -3; radius: Theme.pill(root.thick) + 3; color: Theme.clear; border.width: Theme.focusW; border.color: Theme.accent }
    Keys.onLeftPressed: go(-1)
    Keys.onRightPressed: go(1)
}
