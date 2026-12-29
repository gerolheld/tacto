import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/schema.js" as Schema

// Строка настройки. Вид управления выбирается по типу из схемы.
Item {
    id: root
    property string key: ""
    readonly property var it: Schema.get(key)
    readonly property var val: { const _ = Settings.revision; return Settings.value(key); }
    readonly property bool mine: { const _ = Settings.revision; return Settings.isUser(key); }
    property bool off: false
    property string note: ""
    property string name: L.t(it.n)
    readonly property bool wide: it.t === "string" || it.t === "enum" && it.o.length > 3
    width: parent ? parent.width : 400
    readonly property bool many: it.t === "enum" && it.o.length > 6      // в одну строку не влезут: кнопки ложатся под подпись
    implicitHeight: Math.max(58, texts.implicitHeight + 22) + (many ? ctl.height + 6 : stacked ? Math.max(46, ctl.height + 8) : 0)
    // Подписи должно остаться место хотя бы на пару слов в строке: крупный текст и длинный выбор съедали его целиком
    readonly property bool stacked: many || it.t !== "bool" && (width < 520 || need_ > width - Theme.l * 3 - back.width - 170 * Settings.v.look_fontScale)
    property real need_: 0           // сколько хочет выбор в одну строку. Присваиваем после раскладки, иначе высота строки ждёт сама себя
    Binding { target: root; property: "need_"; value: (ctl.item as Choice)?.need ?? 0; delayed: true }
    enabled: !off
    function fmt(v) { const d = it.step < 0.1 ? 2 : it.step < 1 ? 1 : 0; return Number(v).toFixed(d).replace(".", L.lang === "en" || L.lang === "zh" ? "." : ",") + (it.u ? (it.u === "×" || it.u === "%" ? "" : " ")  + L.t(it.u) : ""); }
    function flash() { glow.restart(); }

    Rectangle {
        anchors.fill: parent; anchors.margins: 3; radius: Theme.radiusM; color: Theme.clear; border.width: Theme.focusW; border.color: Theme.accent; opacity: 0
        SequentialAnimation on opacity { id: glow; running: false; loops: 2; NumberAnimation { to: 1; duration: Motion.ms(Motion.normalMs) } NumberAnimation { to: 0; duration: Motion.ms(Motion.slowMs) } }
    }
    Column {
        id: texts
        x: Theme.l; y: root.stacked ? 11 : (root.height - height) / 2
        width: root.stacked ? root.width - Theme.l * 2 : root.width - ctl.width - Theme.l * 3 - back.width
        Row {
            spacing: Theme.s
            Txt { text: root.name; opacity: root.enabled ? 1 : 0.5 }
            Cost { level: root.it.c || 0; anchors.verticalCenter: parent.verticalCenter }
        }
        Txt { visible: text !== ""; width: parent.width; text: root.note || L.t(root.it.h || ""); dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap }
    }
    Btn {
        id: back
        icon: "undo"; look: "ghost"; size: 30
        x: root.many ? root.width - width - Theme.l : ctl.x - width - Theme.s; y: root.many ? 12 : ctl.y + (ctl.height - height) / 2
        scale: root.mine ? 1 : 0; visible: scale > 0.01; onClicked: Settings.reset(root.key)
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
    }
    Loader {
        id: ctl
        anchors.right: parent.right; anchors.rightMargin: Theme.l
        y: root.stacked ? root.height - height - 11 : (root.height - height) / 2
        sourceComponent: ({ bool: toggle, int: slider, real: slider, "enum": root.many ? flow : choice, color: color_, string: field })[root.it.t]
    }
    Component { id: toggle; Toggle { checked: root.val; onToggled: on => Settings.set(root.key, on) } }
    Component {
        id: slider
        Row {
            spacing: Theme.m
            Txt { id: num; text: root.fmt(s.shown); kind: "mono"; dim: true; width: Math.max(72, Math.ceil(Math.max(lo.advanceWidth, hi.advanceWidth)) + 2); TextMetrics { id: lo; font: num.font; text: root.fmt(root.it.min) } TextMetrics { id: hi; font: num.font; text: root.fmt(root.it.max) } horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
            Slider { id: s; width: root.stacked ? root.width - 88 - num.width : Math.min(260, root.width * 0.36); thick: 34; from: root.it.min; to: root.it.max; step: root.it.step; value: root.val; onMoved: v => Settings.set(root.key, v) }
        }
    }
    Component { id: choice; Choice { room: root.width - Theme.l * 2; options: root.key === "bar.side" ? Place.sides : root.it.o; value: root.val; onPicked: v => Settings.set(root.key, v) } }
    Component { id: flow; Flow { width: root.width - Theme.l * 2; spacing: 6; Repeater { model: root.it.o; Btn { required property var modelData; size: 34; text: L.t(modelData[1]); look: root.val === modelData[0] ? "solid" : "plain"; onClicked: Settings.set(root.key, modelData[0]) } } } }
    Component { id: field; Field { width: Math.min(280, root.width * 0.42); text: root.val; hint: root.it.d || L.t("Не задано"); onAccepted: t => Settings.set(root.key, t); input.onActiveFocusChanged: if (!input.activeFocus && text !== root.val) Settings.set(root.key, text) } }
    Component { id: color_; ColorPick { Component.onCompleted: if (root.key === "cross.color") presets = Gamebar.colors; room: root.width - Theme.l * 2; value: root.val || String(Theme.want.accent); onPicked: c => Settings.set(root.key, c) } }
}
