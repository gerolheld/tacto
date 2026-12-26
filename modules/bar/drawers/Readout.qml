import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import qs.core
import qs.ui
import qs.services

// Подробности одной вещи в одну строку: дата, окна стола или состояние. Один размер значков, все одноцветные, цвет приходит под курсором.
Row {
    id: root
    property var bar
    property string kind: ""         // модуль: clock, desks, status, volume, net, spotify, discord, logo, power
    property string key: ""
    property color ink: Theme.text
    property color ink2: Theme.text2
    property real h: 40
    property bool two: false         // дата в две строки
    readonly property real px: 18
    readonly property real cell: 30
    // Строка стоит серединой или правым краем: пусть её длина не зависит от надписи, иначе после «дальше» кнопки уезжают из-под курсора
    readonly property bool drift: bar.dial ? bar.cornerX > 0 : !bar.vert || bar.far
    spacing: 2; height: h
    component Tap: TactileSurface { width: root.cell; height: root.cell; anchors.verticalCenter: parent.verticalCenter; radius: Theme.pill(height); color: Theme.clear; hoverColor: Theme.alpha(root.ink, 0.12); downColor: Theme.alpha(root.ink, 0.2); rippleColor: root.ink; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
    component Pic: Item { // чужая иконка без цвета
        id: pic
        property alias source: im.source
        property real lit: 0
        anchors.centerIn: parent; width: root.px; height: root.px
        Image { id: im; anchors.fill: parent; visible: false; sourceSize: Qt.size(48, 48); fillMode: Image.PreserveAspectFit; asynchronous: !String(source).startsWith("image:") }
        MultiEffect { anchors.fill: im; source: im; saturation: -1 + pic.lit; brightness: (1 - pic.lit) * (root.ink.hslLightness > 0.5 ? 0.12 : -0.12) }
    }

    // Время: число и день
    Loader {
        active: root.kind === "clock"; visible: active; anchors.verticalCenter: parent.verticalCenter
        sourceComponent: Column {
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Txt { text: root.two ? L.cap(L.daysLong[clock.date.getDay()]) : L.cap(L.full(clock.date)); strong: true; color: root.ink; rightPadding: Theme.s }
            Txt { visible: root.two; text: L.date(clock.date); color: root.ink2; rightPadding: Theme.s }
        }
    }
    // Стол: его программы и название верхнего окна
    readonly property var wins: kind === "desks" ? Spaces.wins(key) : []
    function cls(t) { return t.lastIpcObject?.class ?? t.wayland?.appId ?? ""; }
    readonly property var first: wins.find(t => t.activated) ?? wins[0] ?? null
    Repeater {
        model: ScriptModel { values: root.wins.filter((w, i) => root.wins.findIndex(x => root.cls(x) === root.cls(w)) === i).slice(0, 5) }     // по одному значку на программу
        Tap {
            id: w
            required property var modelData
            readonly property string src: Hypr.iconFor(root.cls(modelData))
            onClicked: Hypr.focusWindow(modelData)
            onSecondary: root.bar.card("desks", w, root.key)
            Pic { visible: w.src !== ""; source: w.src; lit: w.hoverAmount }
            Icon { visible: w.src === ""; anchors.centerIn: parent; name: Games.isGame(w.modelData.lastIpcObject) ? "game" : "window"; size: root.px; color: root.ink }
        }
    }
    Txt {
        visible: root.kind === "desks"; anchors.verticalCenter: parent.verticalCenter; leftPadding: root.wins.length ? Theme.xs : 0; rightPadding: Theme.s; width: Math.min(implicitWidth, 250)
        text: root.first ? root.first.title || Hypr.nameFor(root.first.lastIpcObject?.class ?? "") : L.t("Пусто"); color: root.first ? root.ink : root.ink2
    }
    // Состояние: трей и то, что сейчас не как обычно
    Repeater {
        model: ScriptModel { values: root.kind === "status" ? root.bar.tray : [] }
        Tap {
            id: t
            required property SystemTrayItem modelData
            readonly property bool known: { const m = String(modelData.icon).match(/^image:\/\/icon\/([^?]+)$/); return !m || Quickshell.hasThemeIcon(m[1]) || m[1].startsWith("/"); }
            onClicked: modelData.onlyMenu ? root.bar.card("tray", t, modelData) : modelData.activate()
            onSecondary: root.bar.card("tray", t, modelData)
            wheelable: true; onScrolled: n => modelData.scroll(n * 120, false)
            Pic { visible: t.known; source: t.known ? t.modelData.icon : ""; lit: t.hoverAmount }
            Icon { visible: !t.known; anchors.centerIn: parent; name: "apps"; size: root.px; color: root.ink }
            Rectangle { visible: t.modelData.status === Status.NeedsAttention; width: 5; height: 5; radius: Theme.pill(5); color: Theme.accent; x: 22; y: 4 }
        }
    }
    Repeater {
        model: ScriptModel { values: root.kind === "status" ? root.bar.signs : [] }
        Tap {
            id: s
            required property string modelData
            readonly property bool wide: modelData === "layout" || modelData === "battery" || modelData === root.bar.lead       // главный знак уже виден на панели, здесь его название
            readonly property bool both: modelData === "battery"        // и значок, и число: иначе проценты похожи на громкость
            width: wide ? lab.implicitWidth + 16 + (both ? root.px + 4 : 0) : root.cell
            onClicked: root.bar.tapSign(modelData)
            onSecondary: Ctl.openSettings(({ net: "net", layout: "input", bell: "notif", volume: "audio", perf: "perf", battery: "perf" })[modelData] ?? "bar")
            Icon { visible: !s.wide || s.both; x: s.wide ? 8 : (parent.width - width) / 2; anchors.verticalCenter: parent.verticalCenter; name: root.bar.signIcon(s.modelData); size: root.px; color: root.ink }
            Txt { id: lab; visible: s.wide; x: s.both ? 12 + root.px : 8; anchors.verticalCenter: parent.verticalCenter; strong: true; color: root.ink
                text: root.bar.signName(s.modelData) }
        }
    }
    // Громкость: полоска точек, её можно тянуть
    Loader {
        active: root.kind === "volume"; visible: active; anchors.verticalCenter: parent.verticalCenter
        sourceComponent: Row {
            spacing: Theme.s; leftPadding: Theme.xs; rightPadding: Theme.m
            Item {
                id: vol
                readonly property int n: 20
                readonly property real v: Audio.muted ? 0 : Audio.volume
                width: 160; height: 28; anchors.verticalCenter: parent.verticalCenter
                function put(x) { const v = Math.round(Math.max(0, Math.min(1, x / width)) * n) / n; if (Math.abs(v - Audio.volume) < 0.01 && !Audio.muted) return; Audio.setVolume(v); Sfx.play("tick"); }
                Repeater {
                    model: vol.n
                    Rectangle {
                        required property int index
                        readonly property bool lit: index < Math.round(vol.v * vol.n)
                        readonly property bool last: index === Math.round(vol.v * vol.n) - 1
                        width: 4; height: last ? 16 : lit ? 8 : 4; radius: Theme.pill(4); x: index * vol.width / vol.n + 2; anchors.verticalCenter: parent.verticalCenter; color: last ? Theme.accent : lit ? root.ink : root.ink2; opacity: lit ? 1 : 0.5
                        Behavior on height { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
                    }
                }
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; preventStealing: true; onPressed: e => vol.put(e.x - 4); onPositionChanged: e => { if (pressed) vol.put(e.x - 4); } onWheel: w => { Audio.add(w.angleDelta.y > 0 ? 0.05 : -0.05); Sfx.play("tick"); } }
            }
            Txt { anchors.verticalCenter: parent.verticalCenter; width: 38; horizontalAlignment: Text.AlignRight; kind: "mono"; strong: true; color: root.ink; text: Math.round(vol.v * 100) + "%" }
        }
    }
    // Сеть: чем подключены и сколько идёт прямо сейчас
    Watch { target: Net; active: root.kind === "net" }
    Txt { visible: root.kind === "net"; anchors.verticalCenter: parent.verticalCenter; leftPadding: Theme.xs; rightPadding: Theme.s; strong: true; color: root.ink; text: Net.title }
    Txt { visible: root.kind === "net" && Net.online; anchors.verticalCenter: parent.verticalCenter; rightPadding: Theme.m; kind: "mono"; color: root.ink2; text: "↓ " + Net.speed(Net.down) + "  ↑ " + Net.speed(Net.up) }
    // Spotify: кнопки и название
    Repeater {
        model: root.kind === "spotify" && Spotify.running ? ["prev", "play", "next"] : []
        Tap { id: mu; required property string modelData; onClicked: modelData === "prev" ? Spotify.prev() : modelData === "next" ? Spotify.next() : Spotify.toggle(); Icon { anchors.centerIn: parent; size: root.px; color: root.ink; name: mu.modelData === "play" && Spotify.playing ? "pause" : mu.modelData } }
    }
    Txt { visible: root.kind === "spotify"; anchors.verticalCenter: parent.verticalCenter; leftPadding: Theme.xs; rightPadding: Theme.s; width: root.drift && Spotify.running ? 220 : Math.min(implicitWidth, 240); color: root.ink; text: Spotify.title + (Spotify.artist ? " · " + Spotify.artist : "") }
    // Discord: микрофон в разговоре, иначе что там сейчас
    Tap { id: mi; visible: root.kind === "discord" && Discord.talking; onClicked: Discord.toggleMic(); Icon { anchors.centerIn: parent; size: root.px; color: root.ink; name: Discord.micOff ? "micOff" : "mic" } }
    Txt { visible: root.kind === "discord"; anchors.verticalCenter: parent.verticalCenter; leftPadding: Theme.xs; rightPadding: Theme.s; width: root.drift && Discord.talking ? 220 : implicitWidth; color: root.ink; text: Discord.unread > 0 && !Discord.talking ? L.count(Discord.unread, L.t("новое сообщение"), L.t("новых сообщения"), L.t("новых сообщений")) : Discord.state }
    Txt { visible: root.kind === "logo"; anchors.verticalCenter: parent.verticalCenter; leftPadding: Theme.xs; rightPadding: Theme.s; color: root.ink; text: L.t("Поиск и программы") }
    // Питание: безопасное сразу, выключение и перезагрузка в своём окне, где их надо удержать
    Repeater {
        model: root.kind === "power" ? Session.acts.filter(a => !a.hold) : []
        Tap { id: pw; required property var modelData; width: pl.implicitWidth + 40; onClicked: Session.run(modelData.id); Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; size: root.px; color: root.ink; name: pw.modelData.i } Txt { id: pl; x: 31; anchors.verticalCenter: parent.verticalCenter; color: root.ink; text: pw.modelData.n } }
    }
}
