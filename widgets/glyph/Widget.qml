import QtQuick
import qs.core
import qs.ui
import qs.services

Widget {
    id: root
    round: true
    TactileSurface {
        id: pad
        anchors.fill: parent; radius: root.corner; color: Theme.clear; depth: 0.7; wheelable: true; rippleColor: root.ink
        onClicked: face.poke()
        onScrolled: d => Audio.add(d * 0.05)
        GlyphFace {
            id: face
            readonly property point eye: { const p = Widgets.cursor, c = root.mapToItem(null, root.width / 2, root.height / 2); if (p.x < 0 || !root.alive) return Qt.point(0, 0); const dx = p.x - c.x, dy = p.y - c.y, d = Math.max(1, Math.hypot(dx, dy)), k = Math.min(1, d / 220); return Qt.point(dx / d * k, dy / d * k); }
            anchors.centerIn: parent; width: parent.width - 18; height: width; face: root.o.face || "auto"; live: root.live; alive: root.alive; look: eye; circle: root.corner > root.width * 0.4
            onColor: root.ink; offColor: root.off; accentColor: root.mark
        }
    }
}
