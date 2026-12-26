import QtQuick
import qs.core

// Отделка поверхности: стекло, битый экран «Глитча» или глина (Coat). Кладётся внутрь любого прямоугольника с заливкой. В остальных стилях не создаётся.
// Формы и прозрачность берёт у родителя. Блик идёт за курсором только пока курсор на стекле.
Item {
    id: root
    anchors.fill: parent
    readonly property var host: parent
    // Блик за курсором. Где под стеклом лежит чужая MouseArea, обработчик наведения отнимает у неё мышь: там выключать
    property bool follow: true
    // Где наведение до подложки не доходит (виджеты), хозяин сообщает его сам
    property bool told: false
    property point spot: Qt.point(0, 0)
    property vector4d radii: {
        const r = host?.radius ?? 0, m = Math.min(width, height) / 2;
        return Qt.vector4d(Math.min(host?.topLeftRadius ?? r, m), Math.min(host?.topRightRadius ?? r, m), Math.min(host?.bottomRightRadius ?? r, m), Math.min(host?.bottomLeftRadius ?? r, m));
    }
    property real press: 0               // насколько нажато: глина мнётся
    property bool coated: true           // хозяин кладёт свою отделку сам
    property real strength: host?.color === undefined ? 1 : Math.min(1, host.color.a * 2.5)     // прозрачная поверхность: стекла нет
    opacity: strength
    visible: opacity * Math.max(Theme.glass, Theme.glitch, Theme.coat) > 0.01
    Loader { anchors.fill: parent; active: root.coated && Theme.coat > 0.01; sourceComponent: Coat { host: root.host; radii: root.radii; press: root.press } }
    Loader {
        anchors.fill: parent
        opacity: Theme.glass; active: Theme.glass > 0.01
        sourceComponent: ShaderEffect {
            id: fx
            property real hot: over.hovered ? 1 : 0
            property vector2d px: Qt.vector2d(width, height)
            property vector2d cursor: Qt.vector2d(width / 2, 0)
            property vector4d radii: root.radii
            property color rim: Theme.rim
            property color glint: Theme.glint
            Behavior on hot { NumberAnimation { duration: Motion.ms(Motion.slowMs) } }
            Behavior on cursor { PropertyAnimation { duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutCubic } }
            fragmentShader: Qt.resolvedUrl("shaders/glass.frag.qsb")
            HoverHandler { id: over; parent: root.host; enabled: root.follow; onPointChanged: if (hovered) fx.cursor = Qt.vector2d(point.position.x, point.position.y) }
        }
    }
    Loader {
        id: crt
        // Полосы и помехи вылезают за край. У мелких кнопок и у поверхностей с обрезкой запас не нужен
        readonly property real grow: Math.min(root.width, root.height) < 34 ? 0 : 14
        anchors.fill: parent; anchors.margins: -grow
        opacity: Math.min(1, Theme.glitch); active: Theme.glitch > 0.01
        sourceComponent: ShaderEffect {
            id: tube
            property real lines: Theme.style.glitch.lines * Theme.glitch
            property real grain: Theme.style.glitch.grain * Theme.glitch
            property real split: Math.min(1.5, Glitch.power)
            property real way: Theme.dark ? 1 : -1
            property real grow: crt.grow
            property real seed: Math.floor(Math.random() * 900)
            property real phase: crt.grow > 0 ? Glitch.phase : 0
            // Появилась: полосы съезжаются на место. Под курсором форма почти собирается целиком, ушёл: снова расходится
            property real apart: Glitch.lively && crt.grow > 0 ? 2.6 : 1
            property real loose: apart * (Glitch.lively && (aim.hovered || root.told) ? 0.25 : 1)
            Component.onCompleted: apart = 1
            Behavior on apart { NumberAnimation { duration: Motion.ms(Motion.slowMs * 2); easing.type: Easing.OutCubic } }
            Behavior on loose { enabled: tube.apart === 1; NumberAnimation { duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutCubic } }
            property vector2d px: Qt.vector2d(root.width, root.height)
            // Под курсором цвет расходится в его сторону
            property vector2d lean: {
                if (!aim.hovered && !root.told) return Qt.vector2d(-0.94, -0.34);
                const at = root.told ? root.spot : aim.point.position, x = at.x - root.width / 2, y = at.y - root.height / 2, l = Math.max(1, Math.hypot(x, y)); return Qt.vector2d(x / l, y / l);
            }
            Behavior on lean { PropertyAnimation { duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutCubic } }
            property vector4d radii: root.radii
            property color splitA: Theme.splitA
            property color splitB: Theme.splitB
            property color ink: Theme.text
            property color fill: root.host?.color ?? Theme.card
            property color back: Theme.base
            fragmentShader: Qt.resolvedUrl("shaders/crt.frag.qsb")
            HoverHandler { id: aim; parent: root.host; enabled: root.follow && Math.min(root.width, root.height) >= 34 }
        }
    }
}
