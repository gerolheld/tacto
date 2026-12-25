import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

// Меню питания. Опасное надо подержать: кольцо из точек заполнится, и действие сработает.
Overlay {
    id: root
    name: "power"; shade: 0.8
    onOpenChanged: if (open) Session.refresh()
    content: Component {
        FocusScope {
            id: page
            property int sel: 0
            function forceActiveFocus() { pick(0); }
            function pick(i) { sel = (i + Session.acts.length) % Session.acts.length; const b = rep.itemAt(sel) as Round; if (b) b.surface.forceActiveFocus(); }
            Keys.onLeftPressed: { pick(sel - 1); Sfx.play("tick"); }
            Keys.onRightPressed: { pick(sel + 1); Sfx.play("tick"); }
            Row {
                id: row
                anchors.centerIn: parent; spacing: 26
                Repeater { id: rep; model: Session.acts; Round { required property var modelData; act: modelData } }
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter; y: row.y + row.height + 46; spacing: 6; opacity: root.k
                SwapTxt { width: 420; height: 24; align: Text.AlignHCenter; text: { const a = Session.acts[page.sel]; return a.hold ? L.t("Держи, чтобы: ") + a.n.toLowerCase() : a.n; } pixelSize: Theme.tL }
                Txt { width: 420; horizontalAlignment: Text.AlignHCenter; text: L.t("Компьютер работает ") + Session.up; dim: true; font.pixelSize: Theme.tS }
            }
            component Round: Item {
                id: it
                property var act
                required property int index
                property alias surface: face
                property real got: 0
                width: 132; height: 132
                opacity: Math.max(0, Math.min(1, s.value * 1.5)) * Math.min(1, root.k * 1.4); scale: 0.5 + 0.5 * s.value
                transform: Translate { y: (1 - s.value) * 90 }
                Spring { id: s; to: 0; eps: 0.003; Component.onCompleted: start(0) }
                Timer { running: true; interval: 1 + it.index * Motion.ms(Motion.staggerMs * 1.6); onTriggered: s.to = Qt.binding(() => root.open ? 1 : 0) }
                TactileSurface {
                    id: face
                    anchors.fill: parent; radius: Theme.pill(132); color: page.sel === it.index ? Theme.raised : Theme.card; lineColor: Theme.line; depth: 1.2
                    onHoveredChanged: if (hovered && page.sel !== it.index) page.pick(it.index)
                    onClicked: if (!it.act.hold) Session.run(it.act.id)
                    onDownChanged: { if (!it.act.hold) return; if (down) fill.start(); else if (fill.running) { fill.stop(); it.got = 0; Sfx.play("stop"); } }
                    NumberAnimation { id: fill; target: it; property: "got"; from: 0; to: 1; duration: 1100; onFinished: { Sfx.play("release"); Session.run(it.act.id); it.got = 0; } } // тема:ok время удержания, от скорости анимаций не зависит
                    DotGrid {
                        readonly property int step: Math.round(it.got * 60)
                        anchors.centerIn: parent; circle: true; cols: 25; rows: 25; cell: 5; duration: 0; showOff: false // тема:ok кольцо идёт за удержанием кадр в кадр
                        frame: { const g = Dots.grid(25, 25); if (it.act.hold) Dots.ring(g, 25, 11, 1, step / 60, 3, 0.16); return g; }
                    }
                    Icon { anchors.centerIn: parent; name: it.act.i; size: 40 + it.got * 10 }
                }
            }
        }
    }
}
