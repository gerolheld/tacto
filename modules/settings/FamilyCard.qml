import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/tint.js" as Tint

// Стиль одной карточкой. Его виды (цвета и настроение) это кружки в углу. Под мышью красками вида рисуется только карточка:
// если переодевать всю оболочку, меняются шрифты и отступы, и кружок уезжает из-под мыши.
StyleCard {
    id: root
    property var family
    readonly property var lit: area.containsMouse ? family.kinds[area.at] ?? null : null     // вид под мышью: карточка рисуется его красками
    readonly property bool night: ((lit?.set ?? {})["look.mode"] ?? Settings.v.look_mode) === "dark"
    function paint(p, night) {      // краски вида: палитра и акцент
        const s = family.raw, set = p?.set ?? {}, base = night ? s.dark : s.light;
        const t = s.glass.on ? Tint.make(set["look.glass"] ?? Settings.v.look_glass, night, base) : s.glitch.on ? Tint.split(set["look.glitchPal"] ?? Settings.v.look_glitchPal, night, base) : null;
        return { pal: t ? t.pal : base, accent: t ? t.accent : base.accent || s.accent };
    }
    readonly property var look: paint(lit, night)
    info: ({ name: family.name, about: lit ? lit.name : family.about, raw: (lit?.set ?? {})["bar.clock"] === "text" ? Object.assign({}, family.raw, { bar: Object.assign({}, family.raw.bar, { clock: "text" }) }) : family.raw })
    p: look.pal; mark: look.accent
    on: Presets.style === family.id
    tail: dots.width
    onLitChanged: if (lit) Sfx.play("hover")
    onClicked: if (Settings.v.look_style !== family.id) Presets.apply(family)
    Row {
        id: dots
        parent: root; z: 2
        readonly property real side: root.mini ? 18 : 22
        readonly property real step: side + spacing
        visible: root.family.kinds.length > 1; width: visible ? implicitWidth : 0
        x: root.width - width - root.pad; y: root.nameY + 10 - height / 2; spacing: 6
        Repeater {
            model: root.family.kinds.length
            Rectangle {
                id: dot
                required property int index
                readonly property var kind: root.family.kinds[index]
                readonly property var look: root.paint(kind, (kind?.set["look.mode"] ?? "dark") === "dark")
                readonly property bool on: !!kind && Presets.kind === kind.id
                readonly property bool near: area.containsMouse && area.at === index
                width: dots.side; height: width; radius: Theme.pill(width); color: look.pal.base; border.width: Theme.focusW; border.color: on ? Theme.text : Theme.line
                scale: near ? area.pressed ? 0.86 : 1.22 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
                Behavior on border.color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                Rectangle { anchors.centerIn: parent; width: parent.width * (dot.on ? 0.55 : 0.4); height: width; radius: Theme.pill(width); color: dot.kind?.set["bar.clock"] === "text" ? dot.look.pal.text : dot.look.accent; Behavior on width { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
            }
        }
    }
    // Одна зона на весь ряд, без щелей: щелчок достаётся ближайшему кружку, а не соседу и не карточке. Карточка ловит мышь поверх своего содержимого, поэтому зона выше неё
    MouseArea {
        id: area
        parent: root; z: 3
        readonly property int at: Math.max(0, Math.min(root.family.kinds.length - 1, Math.floor((mouseX - dots.x + x + dots.spacing / 2) / dots.step)))
        visible: dots.visible; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        x: dots.x - 8; width: root.width - x; y: root.nameY - 7; height: root.height - y
        onPressed: Sfx.play("press", 0, root)
        onClicked: Presets.apply(root.family.kinds[at])
    }
}
