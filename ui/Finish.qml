import QtQuick
import qs.core

// Отделка поверхности: свой материал стиля, как глина у «Пластилина» (Coat). Кладётся внутрь любого прямоугольника с заливкой, форму берёт у него. Без материала не создаётся.
Item {
    id: root
    anchors.fill: parent
    readonly property var host: parent
    property vector4d radii: {
        const r = host?.radius ?? 0, m = Math.min(width, height) / 2;
        return Qt.vector4d(Math.min(host?.topLeftRadius ?? r, m), Math.min(host?.topRightRadius ?? r, m), Math.min(host?.bottomRightRadius ?? r, m), Math.min(host?.bottomLeftRadius ?? r, m));
    }
    property real press: 0               // насколько нажато: глина мнётся
    property real strength: host?.color === undefined ? 1 : Math.min(1, host.color.a * 2.5)     // прозрачная поверхность: материала нет
    opacity: strength
    visible: opacity * Theme.coat > 0.01
    Loader { anchors.fill: parent; active: Theme.coat > 0.01; sourceComponent: Coat { host: root.host; radii: root.radii; press: root.press } }
}
