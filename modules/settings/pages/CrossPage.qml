import QtQuick
import qs.core
import qs.ui
import ".."
import "../../game"

Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    Group {
        title: L.t("Как выглядит"); pad: Theme.m
        Card { width: parent ? parent.width : 0; height: 132; color: Theme.base; radius: Theme.radiusM; CrossMark { anchors.centerIn: parent; opacity: Settings.v.cross_on ? 1 : 0.35; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } } }
    }
    AutoPage { page: "cross"; base: 1 }
}
