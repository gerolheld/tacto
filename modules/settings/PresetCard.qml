import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/tint.js" as Tint

// Карточка пресета: маленький образец его красками. Наведение показывает пресет на всей оболочке, нажатие применяет.
StyleCard {
    id: root
    property var preset
    readonly property var vals: preset.exact ?? preset.set
    readonly property var raw: (Style.styles.find(s => s.id === (vals["look.style"] ?? "nothing")) ?? Style.styles[0])?.raw
    readonly property bool night: (vals["look.mode"] ?? "dark") === "dark"
    readonly property var tint: raw?.glass.on ? Tint.make(vals["look.glass"] ?? "red", night, night ? raw.dark : raw.light)  : raw?.glitch.on ? Tint.split(vals["look.glitchPal"] ?? "neon", night, night ? raw.dark : raw.light) : null
    info: ({ name: preset.name, about: preset.about, raw: vals["bar.clock"] === "text" ? Object.assign({}, raw, { bar: Object.assign({}, raw.bar, { clock: "text" }) }) : raw })
    p: tint ? tint.pal : night ? raw.dark : raw.light
    mark: vals["look.accent"] || (tint ? tint.accent : p.accent || raw.accent)
    on: Presets.current === preset.id
    onClicked: Presets.apply(preset)
    onHoveredChanged: if (hovered) Presets.hover(preset); else Presets.unhover()
}
