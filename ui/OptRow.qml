import QtQuick
import qs.core

// Строка настройки по описанию { n, t, d, o, min, max, step, u, most }: для виджетов и живых обоев.
Item {
    id: root
    property var it: ({})
    property var val
    signal put(var v)
    width: parent ? parent.width : 300
    implicitHeight: it.t === "bool" ? 44 : it.t === "enum" || it.t === "many" ? 28 + ch.implicitHeight + 8 : 76
    readonly property var cur: val === undefined ? it.d : val
    // many: несколько сразу, порядок как выбирали, не больше most
    readonly property bool many: it.t === "many" && Array.isArray(cur)
    function flip(v) { const l = cur.includes(v) ? cur.filter(x => x !== v) : cur.concat([v]); if (!l.length || l.length > (it.most ?? 99)) { Sfx.play("stop"); return; } put(l); }
    Txt { id: cap; y: root.it.t === "bool" ? (parent.height - height) / 2 : 6; width: parent.width - 80; text: L.t(root.it.n || ""); dim: root.it.t !== "bool" }
    Txt { visible: root.it.t === "int" || root.it.t === "real"; anchors.right: parent.right; y: 6; kind: "mono"; dim: true; text: visible ? String(Math.round(Number(root.cur) * 100) / 100).replace(".", ",") + (root.it.u ? " " + root.it.u : "") : "" }
    Toggle { visible: root.it.t === "bool"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; checked: root.it.t === "bool" && !!root.cur; onToggled: on => root.put(on) }
    Flow {
        id: ch
        visible: root.it.t === "enum" || root.many; y: 28; width: parent.width; spacing: 5
        Repeater { model: root.it.t === "enum" || root.many ? root.it.o : []; Btn { required property var modelData; text: L.t(modelData[1]); size: 32; look: (root.many ? root.cur.includes(modelData[0]) : root.cur === modelData[0]) ? "solid" : "plain"; onClicked: root.many ? root.flip(modelData[0]) : root.put(modelData[0]) } }
    }
    Loader { active: root.it.t === "int" || root.it.t === "real"; y: 30; width: parent.width; sourceComponent: Slider { thick: 34; from: root.it.min; to: root.it.max; step: root.it.step || 1; value: Number(root.cur); onMoved: v => root.put(v) } }
    Loader { active: root.it.t === "string"; y: 30; width: parent.width; sourceComponent: Field { thick: 36; text: root.cur || ""; hint: root.it.h ? L.t(root.it.h) : L.t("Не задано"); onAccepted: t => root.put(t); input.onActiveFocusChanged: if (!input.activeFocus && text !== (root.cur || "")) root.put(text) } }
    Loader { active: root.it.t === "color"; y: 28; width: parent.width; sourceComponent: ColorPick { value: root.cur || ""; onPicked: c => root.put(c) } }
}
