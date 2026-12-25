import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Цветной след за тем, что едет: два цвета «Глитча» отстают от хозяина тем сильнее, чем он быстрее. В покое ничего не рисует.
// Кладётся внутрь движущегося прямоугольника. by: на сколько точек отстать, знак это сторона движения.
Item {
    id: root
    property real by: 0
    property real most: 12
    property bool upright: false     // едет вверх и вниз
    readonly property real d: Glitch.lively ? Phys.clamp(by, -most, most) : 0
    anchors.fill: parent; z: -1; visible: Math.abs(d) > 0.4
    component Shade: Rectangle { property real k: 1; width: root.width; height: root.height; radius: (root.parent as Rectangle)?.radius ?? 0; x: root.upright ? 0 : -root.d * k; y: root.upright ? -root.d * k : 0 }
    Shade { k: 1.8; color: Theme.alpha(Theme.splitB, 0.4) }
    Shade { color: Theme.alpha(Theme.splitA, 0.6) }
}
