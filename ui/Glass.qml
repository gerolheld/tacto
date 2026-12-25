import QtQuick
import qs.core

// Стеклянный слой поверхности: кладётся внутрь любого прямоугольника с заливкой. В стилях без стекла не создаётся.
// Формы и прозрачность берёт у родителя. Блик идёт за курсором только пока курсор на стекле.
Item {
    id: root
    anchors.fill: parent
    readonly property var host: parent
    // Блик за курсором. Где под стеклом лежит чужая MouseArea, обработчик наведения отнимает у неё мышь: там выключать
    property bool follow: true
    property vector4d radii: {
        const r = host?.radius ?? 0, m = Math.min(width, height) / 2;
        return Qt.vector4d(Math.min(host?.topLeftRadius ?? r, m), Math.min(host?.topRightRadius ?? r, m), Math.min(host?.bottomRightRadius ?? r, m), Math.min(host?.bottomLeftRadius ?? r, m));
    }
    property real strength: host?.color === undefined ? 1 : Math.min(1, host.color.a * 2.5)     // прозрачная поверхность: стекла нет
    opacity: strength * Theme.glass
    visible: opacity > 0.01
    Loader {
        anchors.fill: parent
        active: Theme.glass > 0.01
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
}
