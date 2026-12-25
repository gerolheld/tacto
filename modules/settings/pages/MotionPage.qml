import QtQuick
import qs.core
import qs.ui
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    // Проба: сразу чувствуется, что меняют ползунки
    Card {
        width: parent.width; height: 150; screws: true
        Row {
            anchors.centerIn: parent; spacing: Theme.l
            TactileSurface { width: 150; height: 92; radius: Theme.radiusL; color: Theme.raised; Column { anchors.centerIn: parent; spacing: 6; Icon { name: "motion"; size: 26; anchors.horizontalCenter: parent.horizontalCenter } Txt { text: L.t("Нажми меня"); dim: true } } }
            TactileSurface { id: t; property bool on: false; width: 92; height: 92; radius: Theme.pill(92); color: on ? Theme.solid : Theme.raised; onClicked: on = !on; Icon { anchors.centerIn: parent; name: t.on ? "moon" : "sun"; size: 30; color: t.on ? Theme.inkSolid : Theme.text } }
            Item {
                width: 200; height: 92; id: lane
                property bool far: false
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: Theme.lineW; color: Theme.line }
                Spring { id: ball; to: lane.far ? lane.width - 44 : 0; eps: 0.05 }
                Rectangle { x: ball.value; anchors.verticalCenter: parent.verticalCenter; width: 44 + Math.min(30, Math.abs(ball.velocity) * 0.02); height: 44; radius: Theme.pill(44); color: Theme.accent }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: { lane.far = !lane.far; Sfx.play("press"); } }
            }
        }
    }
    AutoPage { page: "motion"; base: 1 }
}
