import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import ".."

Source {
    id: root
    sid: "desk"; icon: "wait"; wideMs: 800
    property bool armed: false
    Timer { running: true; interval: 2500; onTriggered: root.armed = true }
    readonly property var ws: Hyprland.focusedWorkspace
    readonly property string mon: Hyprland.focusedMonitor?.name ?? ""
    property string was: ""
    onWsChanged: { if (armed && ws && mon === was) poke(); was = mon; }
    function turned(n) { Spaces.wheel(n); }
    wide: Component {
        Row {
            spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s
            Icon { visible: Spaces.gaming(root.ws?.name); anchors.verticalCenter: parent.verticalCenter; name: "game"; size: 22 }
            DotText { visible: !Spaces.gaming(root.ws?.name); anchors.verticalCenter: parent.verticalCenter; text: root.ws?.id > 0 ? String(root.ws.id) : "*"; cell: 3.4 }
            Txt { anchors.verticalCenter: parent.verticalCenter; text: root.ws?.toplevels.values.length ? L.count(root.ws.toplevels.values.length, L.t("окно"), L.t("окна"), L.t("окон")) : Spaces.gaming(root.ws?.name) ? L.t("Игровой стол") : L.t("Пустой стол"); dim: true }
        }
    }
}
