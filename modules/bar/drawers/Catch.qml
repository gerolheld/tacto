import QtQuick
import qs.core
import qs.services

// Мышь на самих подробностях. Без неё нажималась только метка у края, а щелчок по выехавшему названию пропадал.
MouseArea {
    id: root
    property var bar
    readonly property string kind: bar.spot?.part ?? ""
    readonly property bool own: kind === "status" || kind === "power" || kind === "volume" || kind === "spotify" && Spotify.running      // внутри свои кнопки: промах мимо них ничего не делает
    enabled: !bar.edit; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: own ? Qt.ArrowCursor : Qt.PointingHandCursor
    onPressed: e => { if (!own || e.button === Qt.RightButton) Sfx.play("press"); }
    onClicked: e => { if (!bar.spot) return; if (e.button === Qt.RightButton) bar.wide(true); else if (!own) { Sfx.play("release"); bar.tap(bar.spot); } }
    onWheel: w => bar.turn(bar.spot, w.angleDelta.y > 0 ? 1 : -1)
}
