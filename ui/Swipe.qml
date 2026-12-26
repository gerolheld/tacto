import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Карточка, которую можно смахнуть вбок. Уходит с той скоростью, с какой её бросили.
Item {
    id: root
    default property alias content: inner.data
    property bool both: true           // в обе стороны
    property int side: 1               // куда уходит сама
    readonly property bool hovered: hov.hovered
    readonly property real shift: x_.value
    property bool gone: false
    signal swiped()
    signal tapped()
    function leave(dir) { if (gone) return; gone = true; x_.to = (dir || side) * (width + 80); if (!Motion.on) swiped(); }
    implicitHeight: inner.childrenRect.height
    HoverHandler { id: hov }
    Spring { id: x_; kind: root.gone ? Motion.gentle : Motion.snap; to: 0; eps: 0.5; onValueChanged: if (root.gone && Math.abs(value) > root.width + 20) { x_.jump(value); root.swiped(); } }
    Item {
        id: inner
        width: root.width; height: root.height; x: x_.value
        rotation: Phys.clamp(x_.value / Math.max(1, root.width) * 5, -5, 5)
        opacity: 1 - Math.min(1, Math.abs(x_.value) / Math.max(1, root.width) * 0.9)
        scale: 1 - tap.value * 0.02
        Spring { id: tap; kind: Motion.press; to: th.pressed && !drag.active ? 1 : 0; eps: 0.01 }
    }
    TapHandler { id: th; gesturePolicy: TapHandler.DragThreshold; onTapped: if (!root.gone) root.tapped(); onPressedChanged: if (pressed) Sfx.play("press") }
    DragHandler {
        id: drag
        target: null; yAxis.enabled: false; cursorShape: Qt.ClosedHandCursor
        property real vel: 0
        onTranslationChanged: { if (root.gone) return; const t = translation.x, ok = root.both || t * root.side > 0; x_.jump(ok ? t : Phys.rubber(t, 30)); vel = centroid.velocity.x; }
        onActiveChanged: if (!active && !root.gone) {
            const v = x_.value, d = v > 0 ? 1 : -1;
            if ((root.both || d === root.side) && (Math.abs(v) > root.width * 0.32 || Math.abs(vel) > 700 && vel * d > 0)) { Sfx.play("release"); root.leave(d); x_.kick(vel); } else { x_.to = 1; x_.to = 0; }
        }
    }
}
