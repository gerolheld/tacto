import QtQuick
import qs.core
import qs.ui
import qs.services

// Только Spotify, даже если играет другая программа. Когда закрыт, пластинка ждёт и по нажатию его запускает.
Widget {
    id: root
    Watch { target: Spotify; active: root.live && Spotify.playing }
    Deck {
        anchors.fill: parent; w: root; src: Spotify; on: Spotify.running; idle: Spotify.installed ? L.t("Нажми, запущу") : ""
        Btn { visible: Spotify.linked; icon: "star"; size: root.gh > 1 ? 40 : 34; look: "ghost"; ink: Spotify.liked ? root.mark : root.ink; onClicked: Spotify.like() }
    }
    WheelHandler { enabled: root.o.volume !== false; onWheel: e => { const n = e.angleDelta.y > 0 ? 1 : -1; Sfx.play("tick"); if (Spotify.hasVolume) Spotify.setVolume(Spotify.volume + n * 0.05); else Audio.add(n * 0.05); } }
}
