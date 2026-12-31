import QtQuick
import qs.core
import qs.ui
import qs.services
import "../widgets"

// Один виджет крупно: слева как он выглядит, справа размер и настройки. Правится новый или любой из стоящих на столе.
Card {
    id: root
    property string type: ""
    readonly property var t: Widgets.types[type] ?? null
    readonly property var placed: Widgets.saved.filter(w => w.type === type)
    property string pick: ""         // номер стоящего на столе, пусто: новый
    readonly property var real_: placed.find(w => w.id === pick) ?? null
    property var size: [1, 1]        // у нового
    property var o: ({})
    readonly property var now: real_ ? [real_.w, real_.h] : size
    readonly property var opts: real_ ? Widgets.opts(real_) : Object.assign(Widgets.opts({ type: type }), o)
    readonly property bool narrow: width < 620
    property string said: ""
    onTypeChanged: begin()
    Component.onCompleted: begin()
    function begin() { const k = Widgets.types[type]; size = k?.start ?? k?.sizes[0] ?? [1, 1]; o = {}; said = ""; pick = Widgets.saved.find(w => w.type === type)?.id ?? ""; }
    onPickChanged: said = ""
    function put(k, v) { if (real_) Widgets.opt(pick, k, v); else o = Object.assign({}, o, { [k]: v }); }
    function grow(dx, dy) {
        const step = Math.max(Widgets.unit, 0.5), z = Widgets.size(type, now[0] + dx * step, now[1] + dy * step); said = "";
        if (z[0] === now[0] && z[1] === now[1] || z[0] > Widgets.cols || z[1] > Widgets.rows) { Sfx.play("stop"); return; }
        if (!real_) size = z; else if (!Widgets.resize(pick, z[0], z[1])) { said = L.t("Рядом не хватает места"); Sfx.play("error"); return; }
        Sfx.play("tick");
    }
    height: Math.max(narrow ? 0 : 300, side.y + side.height + Theme.l); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
    Rectangle {
        id: stage
        x: Theme.l; y: Theme.l; width: root.narrow ? parent.width - Theme.l * 2 : (parent.width - Theme.l * 3) * 0.52; height: root.narrow ? 220 : 268; radius: Theme.radiusM; color: Theme.base; clip: true
        Look { anchors.fill: parent; anchors.margins: Theme.l; type: root.type; size: root.now; o: root.opts; lively: true }
    }
    component Sizer: Item {
        id: sz
        property string name
        property real val
        signal step(int d)
        width: side.width; height: 40
        Txt { text: sz.name; dim: true; anchors.verticalCenter: parent.verticalCenter }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.xs
            Btn { icon: "minus"; size: 34; onClicked: sz.step(-1) }
            Txt { width: 52; height: 34; horizontalAlignment: Text.AlignHCenter; kind: "mono"; strong: true; text: String(sz.val).replace(".", ",") }
            Btn { icon: "plus"; size: 34; onClicked: sz.step(1) }
        }
    }
    Column {
        id: side
        x: root.narrow ? Theme.l : stage.x + stage.width + Theme.l; y: root.narrow ? stage.y + stage.height + Theme.m : Theme.l; width: root.narrow ? stage.width : parent.width - x - Theme.l; spacing: Theme.xs
        Head { width: parent.width; title: root.t?.name ?? ""; font.pixelSize: Theme.tL }
        Txt { visible: text !== ""; width: parent.width; text: root.t?.about ?? ""; dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
        Flow {
            visible: root.placed.length > 0; width: parent.width; spacing: 5; topPadding: Theme.xs
            Repeater { model: root.placed.map(w => w.id); Btn { required property string modelData; required property int index; size: 32; text: root.placed.length > 1 ? L.t("На столе ") + (index + 1) : L.t("На столе"); look: root.pick === modelData ? "solid" : "plain"; onClicked: root.pick = modelData } }
            Btn { size: 32; icon: "plus"; text: L.t("Новый"); look: root.pick === "" ? "solid" : "plain"; onClicked: root.pick = "" }
        }
        Btn { visible: root.type === "own"; size: 40; icon: "brush"; text: root.real_ ? L.t("Собрать") : L.t("Собрать новый"); look: "accent"; onClicked: Ctl.open("craft", root.pick) }
        Sizer { name: L.t("Ширина"); val: root.now[0]; onStep: d => root.grow(d, 0) }
        Sizer { name: L.t("Высота"); val: root.now[1]; onStep: d => root.grow(0, d) }
        Repeater { model: (root.t?.settings ?? []).concat(root.t ? Widgets.common : []); OptRow { required property var modelData; it: modelData; visible: Widgets.fits(modelData, root.opts); val: root.opts[modelData.k]; onPut: v => root.put(modelData.k, v) } }
        Txt { visible: root.said !== ""; width: parent.width; text: root.said; color: Theme.warn; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
        Item {
            width: parent.width; height: 48
            Btn {
                visible: !root.real_; anchors.bottom: parent.bottom; size: 40; look: root.type === "own" ? "plain" : "accent"; icon: "plus"; text: L.t("Поставить на стол")
                onClicked: if (Widgets.add(root.type, root.size, root.o)) { Sfx.play("drop"); root.pick = root.placed[root.placed.length - 1]?.id ?? ""; } else { Sfx.play("error"); root.said = L.t("На столе нет места такого размера"); }
            }
            Btn { visible: !!root.real_; anchors.bottom: parent.bottom; size: 40; icon: "trash"; text: L.t("Убрать со стола"); onClicked: { const i = root.pick; root.pick = root.placed.find(w => w.id !== i)?.id ?? ""; Widgets.remove([i]); Sfx.play("release"); } }
        }
    }
}
