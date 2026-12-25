import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// Громкость, яркость и микрофон: только широкий вид на пару секунд.
Source {
    id: root
    sid: "osd"; icon: "volume"
    property string kind: "volume"
    readonly property real value: kind === "brightness" ? Bright.value : kind === "mic" ? Audio.micVolume : Audio.volume
    readonly property bool off: kind === "mic" ? Audio.micMuted : kind === "volume" && Audio.muted
    readonly property bool allowed: Settings.v.osd_on && Ctl.panel !== "quick" && !(Ctl.settings && (Ctl.settingsPage === "audio" || Ctl.settingsPage === "display"))
    Connections { target: Ctl; function onOsd(k) { if (root.allowed) { root.kind = k; root.poke(); } } }
    function pressed() { if (kind === "mic") Audio.toggleMic(); else if (kind === "volume") Audio.toggleMute(); return true; }
    function turned(n) { if (kind === "brightness") Bright.add(n * Bright.step); else if (kind === "mic") Audio.setMic(Audio.micVolume + n * 0.05); else Audio.add(n * 0.05); }
    wide: Component {
        Row {
            spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s
            Icon { anchors.verticalCenter: parent.verticalCenter; name: root.kind === "brightness" ? "sun" : root.kind === "mic" ? (root.off ? "micOff" : "mic") : Audio.icon; size: 22 }
            DotBar { anchors.verticalCenter: parent.verticalCenter; width: 180; duration: Motion.fastMs; value: root.off ? 0 : root.value }
            Txt { anchors.verticalCenter: parent.verticalCenter; width: 30; horizontalAlignment: Text.AlignRight; text: root.off ? L.t("нет") : Math.round(root.value * 100); kind: "mono"; strong: true }
        }
    }
}
