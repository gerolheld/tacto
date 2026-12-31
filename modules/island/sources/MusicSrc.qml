import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import ".."

Source {
    id: root
    // spot: Spotify на своём месте всё время, пока он открыт (island.spotify). Остальные плееры живут по-прежнему
    property bool spot: false
    readonly property var from: spot ? Spotify : Players
    readonly property bool held: Settings.v.island_spotify && Spotify.running
    readonly property bool named: !spot || !!Spotify.player?.trackTitle     // трек известен, иначе на его месте значок Spotify
    sid: spot ? "spotify" : "music"; rid: "music"; tab: spot ? on : true; icon: "note"; wideMs: 2600
    // На паузе висит ещё немного, потом уходит
    property bool fresh: false
    readonly property bool playing: from.playing
    onPlayingChanged: { if (playing) { fresh = true; old.stop(); } else old.restart(); }
    Component.onCompleted: fresh = playing
    Timer { id: old; interval: Math.max(1, Settings.v.island_paused * 1000); onTriggered: root.fresh = false }
    on: spot ? held : Players.has && fresh && !(held && Spotify.here)
    strip: 0.4 + 0.6 * (Players.length > 0 ? 1 : 0)
    property string last: ""
    Connections { target: root.from; function onTitleChanged() { if (root.on && root.playing && root.last && root.from.title !== root.last) root.poke(); root.last = root.from.title; } }
    function middle() { from.toggle(); Sfx.play("press"); }
    function swiped(d) { d < 0 ? from.next() : from.prev(); return true; }
    Watch { target: root.from; active: root.looking }
    // У Spotify свой вид: значок программы на обложке, её громкость, перемешивание и повтор
    readonly property bool sp: spot || Spotify.here
    component Art: Cover {
        id: art_
        source: root.from.art; px: 160
        Rectangle { visible: root.sp && art_.side > 40; width: 22; height: 22; radius: Theme.pill(22); color: Theme.base; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 2; AppIcon { anchors.centerIn: parent; cls: "spotify"; size: 18 } }
    }
    // Полоски под звук: пять рядов точек, растут от середины. Крайние точки загораются плавно, поэтому движение видно и на пяти рядах
    component Bars: DotGrid {
        id: bars
        readonly property bool live: Settings.v.island_bars && Perf.visualizer !== "no"
        cols: 9; rows: 5; cell: 4; duration: 0; showOff: false // тема:ok кадры идут со звуком
        Watch { target: Cava; active: bars.live && bars.visible }
        frame: {
            const g = new Array(45).fill(0); if (!live || !root.from.playing) { for (let x = 0; x < 9; x += 1) g[18 + x] = root.from.playing ? 1 : 0.4; return g; }
            for (let x = 0; x < 9; x++) { const v = Cava.bars[Math.round(x * 1.5)] ?? 0; for (let y = -2; y < 3; y++) g[(2 + y) * 9 + x] = y ? Math.round(Math.max(0, Math.min(1, v * 2.6 - Math.abs(y) + 0.8)) * 20) / 20 : 0.5 + Math.round(Math.min(1, v * 2) * 10) / 20; }
            return g;
        }
    }
    small: Component { Row { spacing: Theme.m; leftPadding: 2; rightPadding: root.named ? Theme.s : 2; Art { visible: root.named; side: Settings.v.island_size - 14; radius: Theme.pill(side) } AppIcon { visible: !root.named; cls: "spotify"; size: Settings.v.island_size - 16; anchors.verticalCenter: parent.verticalCenter }
        // На паузе вместо полосок название: видно, что стоит
        Txt { visible: root.spot && root.named && !root.playing; anchors.verticalCenter: parent.verticalCenter; width: Math.min(170, implicitWidth); text: root.from.title; dim: true; font.pixelSize: Theme.tS }
        Bars { visible: !root.spot || root.playing; anchors.verticalCenter: parent.verticalCenter } } }
    wide: Component {
        Row {
            spacing: Theme.m; rightPadding: Theme.s
            Art { side: 44; radius: Theme.radiusS }
            Column { anchors.verticalCenter: parent.verticalCenter; width: Math.min(260, Math.max(t.implicitWidth, a.implicitWidth)); Txt { id: t; width: parent.width; text: root.from.title; strong: true } Txt { id: a; width: parent.width; text: root.from.artist; dim: true; font.pixelSize: Theme.tS } }
            Bars { anchors.verticalCenter: parent.verticalCenter }
        }
    }
    card: spot || Players.has ? full : none
    // Плеера нет: вкладка всё равно открывается и предлагает его запустить
    property Component none: Component {
        Item {
            implicitWidth: 400; implicitHeight: 128
            readonly property var app: Spotify.installed ? null : DesktopEntries.byId((Apps.current["audio/mpeg"] ?? "").replace(/\.desktop$/, ""))
            Component.onCompleted: if (!Spotify.installed) Apps.refresh()
            Bars { anchors.horizontalCenter: parent.horizontalCenter; y: 12 }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 46; text: L.t("Сейчас ничего не играет"); dim: true }
            Btn { visible: Spotify.installed || !!parent.app; anchors.horizontalCenter: parent.horizontalCenter; y: 82; size: 42; icon: "play"; text: Spotify.installed ? L.t("Открыть Spotify") : L.t("Открыть ") + (parent.app?.name ?? ""); onClicked: Spotify.installed ? Spotify.open() : Launch.start(parent.app) }
        }
    }
    property Component full: Component {
        Item {
            implicitWidth: 400; id: big; readonly property real more: root.sp ? 48 : 0; readonly property real base: 206 + more + (Players.list.length > 1 ? 44 : 0); implicitHeight: base + ((mix.item as Item)?.implicitHeight ?? 0)
            // Программы, которые сейчас звучат. Строка складывается сама, островок вырастает и сжимается следом
            Loader { id: mix; y: big.base; width: parent.width; active: Settings.v.island_mixer; sourceComponent: Mixer { live: true; hint: false; thick: 30 } }
            Art { id: art; side: 84; radius: Theme.radiusM }
            Column {
                x: art.width + Theme.m; y: 8; width: parent.width - x
                SwapTxt { width: parent.width - 60; height: 24; text: root.from.title; strong: true; pixelSize: Theme.tL }
                SwapTxt { width: parent.width; height: 20; text: root.from.artist; dim: true }
            }
            Bars { anchors.right: parent.right; y: 10 }
            DotBar {
                id: line
                y: 98; width: parent.width; pitch: 8; value: root.from.progress; opacity: root.from.length > 0 ? 1 : 0.35
                MouseArea { anchors.fill: parent; anchors.margins: -9; preventStealing: true; cursorShape: Qt.PointingHandCursor; function put(e) { root.from.seek(Math.max(0, Math.min(1, (e.x - 9) / line.width))); } onPressed: e => { Sfx.play("tick"); put(e); } onPositionChanged: e => { if (pressed) put(e); } }
            }
            Txt { y: 110; text: root.from.length > 0 ? Players.time(root.from.position) : ""; kind: "mono"; faint: true; font.pixelSize: Theme.tXs }
            Txt { y: 110; anchors.right: parent.right; text: root.from.length > 0 ? Players.time(root.from.length) : ""; kind: "mono"; faint: true; font.pixelSize: Theme.tXs }
            Row {
                y: 144; spacing: Theme.s
                Btn { icon: "prev"; size: 44; look: "ghost"; anchors.verticalCenter: parent.verticalCenter; onClicked: root.from.prev() }
                Btn { icon: root.from.playing ? "pause" : "play"; size: 56; look: root.from.playing ? "accent" : "solid"; onClicked: root.from.toggle() }
                Btn { icon: "next"; size: 44; look: "ghost"; anchors.verticalCenter: parent.verticalCenter; onClicked: root.from.next() }
            }
            Slider { anchors.right: parent.right; y: 152; width: 200; thick: 40; from: 0; to: 100; step: 5; readonly property bool own: root.sp && Spotify.hasVolume; icon: own ? "note" : Audio.icon; value: Math.round((own ? Spotify.volume : Audio.volume) * 100); onMoved: v => own ? Spotify.setVolume(v / 100) : Audio.setVolume(v / 100) }
            Row {
                visible: root.sp; y: 212; spacing: Theme.s
                Btn { visible: Spotify.player?.shuffleSupported ?? false; size: 36; icon: "shuffle"; look: Spotify.player?.shuffle ? "solid" : "ghost"; onClicked: Spotify.shuffle() }
                Btn { visible: Spotify.player?.loopSupported ?? false; size: 36; icon: "loop"; look: (Spotify.player?.loopState ?? 0) === 0 ? "ghost" : "solid"; text: (Spotify.player?.loopState ?? 0) === 1 ? "1" : ""; onClicked: Spotify.loop() }
                Btn { visible: Spotify.linked && Spotify.uri !== ""; size: 36; icon: "star"; look: Spotify.liked ? "accent" : "ghost"; onClicked: Spotify.like() }
            }
            Btn { visible: root.sp; anchors.right: parent.right; y: 212; size: 36; icon: "right"; text: L.t("Открыть Spotify"); onClicked: Spotify.open() }
            Row { visible: Players.list.length > 1; y: 212 + big.more; spacing: 6; Repeater { model: Players.list; Btn { required property var modelData; size: 32; text: modelData.identity; look: Players.active === modelData ? "solid" : "plain"; onClicked: Players.pick(modelData) } } }
        }
    }
}
