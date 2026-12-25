import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Source {
    id: root
    sid: "perf"; icon: "gauge"; wideMs: 1500
    property bool armed: false
    Timer { running: true; interval: 2500; onTriggered: root.armed = true }
    readonly property string now: Perf.active
    onNowChanged: if (armed) poke()
    function pressed() { Ctl.openSettings("perf"); return true; }
    wide: Component { Row { spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s; Icon { anchors.verticalCenter: parent.verticalCenter; size: 22; name: Perf.icon } Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Профиль «") + Perf.title + L.t("»"); strong: true } } }
}
