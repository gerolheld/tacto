import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Source {
    id: root
    sid: "record"; icon: "record"; alert: true; on: Recorder.on
    onOnChanged: if (on) poke()
    property int secs: 0
    Timer { interval: 1000; repeat: true; running: root.on && root.looking; triggeredOnStart: true; onTriggered: root.secs = Math.round((Date.now() - Recorder.since) / 1000) }
    component Dot: Rectangle { width: 12; height: 12; radius: Theme.pill(12); color: Theme.accent; anchors.verticalCenter: parent?.verticalCenter }
    small: Component { Row { spacing: Theme.s; leftPadding: Theme.s; rightPadding: Theme.s; Dot {} Txt { anchors.verticalCenter: parent.verticalCenter; text: Players.time(root.secs); kind: "mono"; strong: true } } }
    wide: Component { Row { spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s; Dot {} Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Запись экрана началась"); strong: true } } }
    card: Component {
        Item {
            implicitWidth: 340; implicitHeight: 96
            Row { spacing: Theme.m; Dot {} Txt { text: L.t("Запись экрана"); strong: true; font.pixelSize: Theme.tL } }
            Txt { anchors.right: parent.right; text: Players.time(root.secs); kind: "mono"; font.pixelSize: Theme.tL }
            Btn { id: mc; visible: Recorder.withMic; y: 48; size: 44; icon: Audio.micMuted ? "micOff" : "mic"; look: Audio.micMuted ? "accent" : "solid"; onClicked: Audio.toggleMic() }
            Btn { y: 48; x: mc.visible ? mc.width + Theme.s : 0; width: parent.width - x; size: 44; icon: "check"; text: L.t("Закончить и сохранить"); look: "accent"; onClicked: Recorder.stop() }
        }
    }
}
