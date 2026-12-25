import QtQuick
import QtQuick.Effects
import qs.core
import qs.ui
import qs.services

// Spotify на панели: обложка, в деталях ещё и кольцо точек с местом в треке. В покое без цвета.
// Сам показывается, только когда музыка играет, а островок её не показывает.
Part {
    id: root
    want: Spotify.on && Spotify.installed ? slim ? cell : t : 0
    ping: Spotify.playing && !Isle.takes("music")
    Watch { target: Spotify; active: root.want > 0 && Spotify.playing && !root.slim && root.visible && (root.awake || root.ping) }
    TactileSurface {
        id: b
        anchors.centerIn: parent; width: root.want; height: root.want; radius: root.rad(root.want); color: root.bar.face; lineColor: root.bar.faceLine; visible: root.want > 0
        mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("spotify", b) : root.bar.leave(b)
        onClicked: root.tap(() => Spotify.toggle())
        onSecondary: Spotify.open()
        wheelable: true; onScrolled: n => { if (root.wheel(n)) return; Sfx.play("tick"); kick(n * 3); if (Spotify.hasVolume) Spotify.setVolume(Spotify.volume + n * 0.05); else Audio.add(n * 0.05); }
        Repeater {
            model: root.slim ? 0 : 20
            Rectangle {
                required property int index
                readonly property real a: index * 18 * Math.PI / 180
                readonly property bool lit: Spotify.running && index / 20 < Spotify.progress
                readonly property real r: root.t / 2 - 4.5
                width: 2; height: 2; radius: Theme.pill(2); x: root.t / 2 + Math.sin(a) * r - 1; y: root.t / 2 - Math.cos(a) * r - 1
                color: lit ? root.ink : Theme.control; opacity: Spotify.running ? 1 : 0
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
            }
        }
        SpotifyArt { anchors.centerIn: parent; side: root.slim ? Math.round(root.cell * 0.72) : root.t - 18; round: true; dim: !Spotify.running && b.hoverAmount < 0.5; layer.enabled: Settings.v.bar_trayMono && !Spotify.playing; layer.effect: MultiEffect { saturation: -1 + b.hoverAmount } }
    }
}
