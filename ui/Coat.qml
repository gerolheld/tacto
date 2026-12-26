import QtQuick
import qs.core

// Отделка поверхности в стиле «Пластилин»: одним местом на все окна. Рисует заливку хозяина сама, с краем и тенью.
// Glass ставит её всюду, где стоит сам. Там, где стекла нет (дорожки, поля), кладётся отдельно: в прежних стилях её нет совсем.
Item {
    id: root
    property var host: parent
    property color paint: host?.color ?? Theme.card
    property real press: 0
    property bool sunk: false            // углубление: дорожка ползунка, поле ввода
    property vector4d radii: { const r = host?.radius ?? 0, m = Math.min(width, height) / 2; return Qt.vector4d(Math.min(host?.topLeftRadius ?? r, m), Math.min(host?.topRightRadius ?? r, m), Math.min(host?.bottomRightRadius ?? r, m), Math.min(host?.bottomLeftRadius ?? r, m)); }
    anchors.fill: parent
    readonly property real small: Math.min(width, height)
    readonly property real grow: small < 12 ? 4 : small < 60 ? 9 : 16
    Loader {
        anchors.fill: parent; anchors.margins: -root.grow
        active: Theme.coat > 0.01 && Theme.skin !== "" && root.small > 1 && root.paint.a > 0.01; opacity: Theme.coat
        sourceComponent: ShaderEffect {
            property vector2d px: Qt.vector2d(root.width, root.height)
            property vector4d radii: root.radii
            property color fill: root.paint
            property color ink: Theme.text
            property color back: Theme.base
            property real grow: root.grow
            property real press: root.press
            property real sunk: root.sunk ? 1 : 0
            property real dark: Theme.dark ? 1 : 0
            property real seed: Math.floor(Math.random() * 900)        // у каждой карточки свой край, пока она жива, он не меняется
            fragmentShader: Qt.resolvedUrl("shaders/coat_" + Theme.skin + ".frag.qsb")
        }
    }
}
