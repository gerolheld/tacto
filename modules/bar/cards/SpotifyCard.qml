import QtQuick
import qs.core
import qs.ui
import qs.services

// Карточка Spotify. С входом добавляются «нравится», очередь, плейлисты и устройства.
Column {
    id: root
    property var bar
    property var pop
    property string tab: "queue"
    readonly property var rows: tab === "queue" ? Spotify.queue : tab === "lists" ? Spotify.playlists : Spotify.devices
    width: 340; spacing: Theme.m
    Component.onCompleted: Spotify.refresh()
    Watch { target: Spotify; active: true }
    Item {
        width: parent.width; height: 72
        SpotifyArt { id: art; side: 72; rad: Theme.radiusM; dim: !Spotify.running }
        SwapTxt { x: 72 + Theme.m; y: 12; width: parent.width - x - (heart.visible ? 44 : 0); height: 24; text: Spotify.title; strong: true; pixelSize: Theme.tL }
        SwapTxt { x: 72 + Theme.m; y: 38; width: parent.width - x; height: 20; text: Spotify.running ? Spotify.artist : L.t("Музыка появится здесь"); dim: true }
        Btn { id: heart; visible: Spotify.linked && Spotify.uri !== ""; anchors.right: parent.right; y: 4; size: 36; icon: "star"; look: Spotify.liked ? "accent" : "ghost"; onClicked: Spotify.like() }
    }
    DotBar {
        id: line
        visible: Spotify.running; width: parent.width; pitch: 8; value: Spotify.progress; opacity: Spotify.length > 0 ? 1 : 0.35
        MouseArea { anchors.fill: parent; anchors.margins: -9; cursorShape: Qt.PointingHandCursor; onPressed: e => { Sfx.play("tick"); Spotify.seek(Math.max(0, Math.min(1, (e.x - 9) / line.width))); } }
    }
    Item {
        visible: Spotify.running; width: parent.width; height: 48
        Btn { icon: "shuffle"; size: 36; visible: Spotify.player?.shuffleSupported ?? false; look: Spotify.player?.shuffle ? "solid" : "ghost"; anchors.verticalCenter: parent.verticalCenter; onClicked: Spotify.shuffle() }
        Row {
            anchors.centerIn: parent; spacing: Theme.s
            Btn { icon: "prev"; size: 40; look: "ghost"; anchors.verticalCenter: parent.verticalCenter; onClicked: Spotify.prev() }
            Btn { icon: Spotify.playing ? "pause" : "play"; size: 48; look: Spotify.playing ? "accent" : "solid"; onClicked: Spotify.toggle() }
            Btn { icon: "next"; size: 40; look: "ghost"; anchors.verticalCenter: parent.verticalCenter; onClicked: Spotify.next() }
        }
        Btn { icon: "loop"; size: 36; anchors.right: parent.right; visible: Spotify.player?.loopSupported ?? false; look: (Spotify.player?.loopState ?? 0) === 0 ? "ghost" : "solid"; text: (Spotify.player?.loopState ?? 0) === 1 ? "1" : ""; anchors.verticalCenter: parent.verticalCenter; onClicked: Spotify.loop() }
    }
    Slider { visible: Spotify.hasVolume; width: parent.width; thick: 40; from: 0; to: 100; step: 5; icon: "volume"; value: Math.round(Spotify.volume * 100); onMoved: v => Spotify.setVolume(v / 100) }
    Column {
        visible: Spotify.linked; width: parent.width; spacing: 4
        Choice { width: parent.width; options: [["queue", L.t("Очередь")], ["lists", L.t("Плейлисты")], ["devices", L.t("Устройства")]]; value: root.tab; onPicked: v => root.tab = v }
        Txt { visible: root.rows.length === 0; text: L.t("Пусто"); dim: true; topPadding: Theme.s }
        Repeater {
            model: root.rows.slice(0, 5)
            ListRow {
                required property var modelData
                width: root.width; thick: 42; active: modelData.active ?? false; icon: root.tab === "devices" ? (modelData.type === "Computer" ? "monitor" : "headphones") : root.tab === "lists" ? "list" : "note"; title: modelData.name; sub: modelData.sub ?? ""
                onClicked: root.tab === "devices" ? Spotify.device(modelData.id) : Spotify.play(modelData.uri)
            }
        }
    }
    Btn { width: parent.width; size: 40; icon: "right"; text: Spotify.running ? L.t("Открыть Spotify") : L.t("Запустить Spotify"); look: Spotify.running ? "plain" : "solid"; enabled: Spotify.installed; onClicked: { Spotify.open(); root.pop.close(); } }
}
