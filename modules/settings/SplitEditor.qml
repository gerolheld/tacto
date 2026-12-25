import QtQuick
import qs.core
import qs.ui
import qs.services

// Цвета «Глитча» на странице «Внешний вид»: готовые палитры и своя из трёх красок.
Card {
    id: root
    property bool edit: Splits.own
    property string which: "a"       // какую краску меняем
    // Оттенок, насыщенность и светлоту держим здесь: у серого оттенка нет, и бегунок иначе прыгал бы
    property real h: 0
    property real s: 0
    property real l: 0.55
    property bool mine: false        // цвет меняем сами
    function read() { if (mine) return; const q = Tints.hsl(Splits.cur[which]); if (q.s > 0.02) h = q.h / 360; s = q.s; l = Math.max(0.3, Math.min(0.75, q.l)); }
    function put() { mine = true; Splits.put(which, Tints.fromHsl(h * 360, s, l)); mine = false; }
    Component.onCompleted: read()
    onWhichChanged: read()
    Connections { target: Splits; function onNowChanged() { root.read(); } }
    width: parent ? parent.width : 600; height: col.implicitHeight + Theme.l * 2
    Column {
        id: col
        x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.m
        Item {
            width: parent.width; height: name.height
            Txt { id: name; text: L.t("Палитра") }
            Txt { anchors.right: parent.right; text: Splits.own ? L.t("Своя") : L.t(Splits.cur.n); dim: true }
        }
        SplitSwatches { width: parent.width; edit: root.edit; onMore: root.edit = !root.edit }
        Item {
            width: parent.width; height: hh.value; clip: true; visible: height > 1
            Spring { id: hh; to: root.edit ? own.implicitHeight : 0; eps: 0.1 }
            Column {
                id: own
                width: parent.width; spacing: Theme.m; topPadding: Theme.s; bottomPadding: 4
                Row { // какую краску меняем
                    spacing: Theme.s
                    Repeater {
                        model: [["a", L.t("Слева")], ["b", L.t("Справа и акцент")], ["base", L.t("Фон")]]
                        TactileSurface {
                            id: tab
                            required property var modelData
                            readonly property bool on: root.which === modelData[0]
                            width: lab.implicitWidth + 52; height: 38; radius: Theme.pill(38); color: on ? Theme.solid : Theme.control
                            onClicked: root.which = modelData[0]
                            Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: Theme.pill(18); color: Splits.cur[tab.modelData[0]]; scale: 1 + tab.hoverAmount * 0.15 }
                            Txt { id: lab; x: 38; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData[1]; color: tab.on ? Theme.inkSolid : Theme.text; strong: tab.on }
                        }
                    }
                }
                Txt { text: L.t("Оттенок"); dim: true; font.pixelSize: Theme.tS }
                TintStrip { width: parent.width - 4; x: 2; value: root.h; knob: Tints.fromHsl(root.h * 360, 0.8, 0.55); colors: [0, 60, 120, 180, 240, 300, 360].map(a => Tints.fromHsl(a % 360, 0.8, 0.55)); onMoved: v => { root.h = Math.min(0.999, v); root.s = Math.max(root.s, 0.35); root.put(); } }
                Txt { text: L.t("Насыщенность"); dim: true; font.pixelSize: Theme.tS }
                TintStrip { width: parent.width - 4; x: 2; value: root.s; knob: Tints.fromHsl(root.h * 360, root.s, root.l); colors: [0, 1, 2, 3, 4, 5, 6].map(i => Tints.fromHsl(root.h * 360, i / 6, root.l)); onMoved: v => { root.s = v; root.put(); } }
                Flow {
                    width: parent.width; spacing: Theme.s
                    Field { width: 112; thick: 34; text: Splits.cur[root.which]; hint: "#RRGGBB"; onAccepted: t => { if (!Splits.code(root.which, t)) shake(); } }
                    Btn { size: 34; icon: "edit"; text: L.t("Пипетка"); onClicked: Tints.eye(c => Splits.put(root.which, c)) }
                    Btn { size: 34; icon: "image"; text: L.t("С обоев"); onClicked: Tints.fromWall(c => Splits.put(root.which, c)) }
                    Btn { size: 34; icon: "refresh"; text: L.t("Поменять местами"); onClicked: Splits.flip() }
                    Btn { size: 34; icon: "check"; text: L.t("Сохранить"); visible: Splits.own && !Splits.saved.includes(Splits.now); onClicked: Splits.keep() }
                    Btn { size: 34; icon: "trash"; text: L.t("Удалить"); visible: Splits.saved.includes(Splits.now); onClicked: Splits.drop(Splits.now) }
                    Btn { size: 34; icon: "undo"; text: L.t("Вернуть базовую"); visible: Splits.own; onClicked: { Splits.set(Splits.base); root.edit = false; } }
                }
                Txt { visible: text !== ""; width: parent.width; text: Tints.note; dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
            }
        }
    }
}
