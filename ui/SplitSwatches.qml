import QtQuick
import qs.core
import qs.services

// Палитры «Глитча» в один ряд: два кружка на своём фоне. Под курсором и у выбранной они расходятся.
Flow {
    id: root
    property real side: 40
    property bool edit: false        // раскрыт ли свой выбор
    signal more()
    spacing: Theme.s
    Repeater {
        model: Splits.pairs.map(p => p.id).concat(Splits.saved).concat(Splits.own && !Splits.saved.includes(Splits.now) ? [Splits.now] : [])
        TactileSurface {
            id: sw
            required property string modelData
            readonly property bool on: Splits.now === modelData
            readonly property var p: Splits.pair(modelData)
            readonly property var q: Tints.hsl(p.base)
            width: root.side * 1.45; height: root.side; radius: Theme.pill(root.side)
            color: Tints.fromHsl(q.h, Math.min(0.6, q.s), Theme.dark ? 0.15 : 0.86); lineColor: on ? Theme.text : Theme.line
            onClicked: Splits.set(modelData)
            component Dot: Rectangle { width: root.side * 0.42; height: width; radius: Theme.pill(width); y: (sw.height - height) / 2 }
            Spring { id: away; to: sw.on ? 0.30 : 0.15 + sw.hoverAmount * 0.07; eps: 0.002 }
            Dot { color: sw.p.a; x: (sw.width - width) / 2 - away.value * root.side }
            Dot { color: sw.p.b; x: (sw.width - width) / 2 + away.value * root.side }
        }
    }
    TactileSurface {
        width: root.side; height: root.side; radius: Theme.pill(root.side); color: root.edit ? Theme.solid : Theme.raised
        onClicked: root.more()
        Icon { anchors.centerIn: parent; name: "plus"; size: root.side * 0.45; color: root.edit ? Theme.inkSolid : Theme.text; accent: false }
    }
}
