import QtQuick
import qs.core
import qs.ui
import qs.services

// «Стекло» на странице «Внешний вид»: образцы, свой цвет и плотность.
Card {
    id: root
    property bool edit: Tints.own
    // Оттенок и насыщенность держим здесь: у серого оттенка нет, и бегунок иначе прыгал бы
    property real h: 0
    property real s: 0
    property bool mine: false        // цвет меняем сами
    function read() { if (mine) return; const q = Tints.hsl(Tints.spec(Tints.now).accent); h = q.h / 360; s = q.s; }
    function put() { mine = true; Tints.set(Tints.fromHsl(h * 360, s, 0.55)); mine = false; }
    Component.onCompleted: read()
    Connections { target: Tints; function onNowChanged() { root.read(); } }
    width: parent ? parent.width : 600; height: col.implicitHeight + Theme.l * 2
    Column {
        id: col
        x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.m
        Item {
            width: parent.width; height: name.height
            Txt { id: name; text: L.t("Цвет стекла") }
            Txt { anchors.right: parent.right; text: Tints.own ? Tints.now : Tints.spec(Tints.now).n; dim: true; kind: "mono" }
        }
        TintSwatches { width: parent.width; edit: root.edit; onMore: root.edit = !root.edit }
        Item {
            width: parent.width; height: hh.value; clip: true; visible: height > 1
            Spring { id: hh; to: root.edit ? own.implicitHeight : 0; eps: 0.1 }
            Column {
                id: own
                width: parent.width; spacing: Theme.m; topPadding: Theme.s; bottomPadding: 4
                Txt { text: L.t("Оттенок"); dim: true; font.pixelSize: Theme.tS }
                TintStrip { width: parent.width - 4; x: 2; value: root.h; knob: Tints.fromHsl(root.h * 360, 0.8, 0.55); colors: [0, 60, 120, 180, 240, 300, 360].map(a => Tints.fromHsl(a % 360, 0.8, 0.55)); onMoved: v => { root.h = Math.min(0.999, v); root.s = Math.max(root.s, 0.35); root.put(); } }
                Txt { text: L.t("Насыщенность"); dim: true; font.pixelSize: Theme.tS }
                TintStrip { width: parent.width - 4; x: 2; value: root.s; knob: Tints.fromHsl(root.h * 360, root.s, 0.55); colors: [0, 1, 2, 3, 4, 5, 6].map(i => Tints.fromHsl(root.h * 360, i / 6, 0.55)); onMoved: v => { root.s = v; root.put(); } }
                Flow {
                    width: parent.width; spacing: Theme.s
                    Field { width: 112; thick: 34; text: Tints.own ? Tints.now : ""; hint: "#RRGGBB"; onAccepted: t => { if (!Tints.code(t)) shake(); } }
                    Btn { size: 34; icon: "edit"; text: L.t("Пипетка"); onClicked: Tints.eye() }
                    Btn { size: 34; icon: "image"; text: L.t("С обоев"); onClicked: Tints.fromWall() }
                    Btn { size: 34; icon: "check"; text: L.t("Сохранить"); visible: Tints.own && !Tints.saved.includes(Tints.now); onClicked: Tints.keep() }
                    Btn { size: 34; icon: "trash"; text: L.t("Удалить"); visible: Tints.saved.includes(Tints.now); onClicked: Tints.drop(Tints.now) }
                    Btn { size: 34; icon: "undo"; text: L.t("Вернуть базовый"); visible: Tints.own; onClicked: { Tints.set(Tints.base); root.edit = false; } }
                }
                Txt { visible: text !== ""; width: parent.width; text: Tints.note; dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
            }
        }
        Rectangle { width: parent.width; height: Theme.lineW; color: Theme.line; opacity: 0.7 }
        SetRow { key: "look.glassDensity"; objectName: "row:look.glassDensity"; x: -Theme.l; width: parent.width + Theme.l * 2 }
    }
}
