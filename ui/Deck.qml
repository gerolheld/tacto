import QtQuick
import qs.core
import qs.services

// Проигрыватель с пластинкой для любого размера. src: Players или Spotify, у них одинаковые имена. w: виджет, от него цвета и размер.
Rectangle {
    id: root
    required property var w
    property var src: Players
    property bool on: Players.has
    property string idle: L.t("Включи что-нибудь")
    default property alias extra: more.data
    readonly property bool bare: w.mat === "air"
    readonly property bool wide: w.gw > w.gh
    readonly property bool tiny: w.gw === 1
    readonly property bool low: wide && w.gh === 1
    readonly property bool crop: !wide && !tiny && !bare        // в карточке пластинка уходит за край
    color: Theme.clear; radius: bare ? 0 : w.corner
    Vinyl {
        id: disc
        frame: Qt.vector4d(-x, -y, root.width, root.height); corner: root.crop ? Math.min(root.radius, root.width / 2, root.height / 2) : -1
        readonly property real pad: root.bare ? 0 : root.tiny ? 7 : root.low ? Theme.s : Theme.m
        readonly property real d: root.crop ? root.width * 1.06 : root.wide || root.tiny ? root.height - pad * 2 : root.height - 52
        width: d; height: d; x: root.crop ? root.width * 0.66 - d / 2 : root.wide || root.tiny ? pad : (root.width - d) / 2; y: root.crop ? root.height * 0.70 - d / 2 : pad
        src: root.src; can: root.on; pitch: root.w.gh > 1 ? 7 : 5.5; label: side * (root.w.gh > 1 ? 0.15 : 0.21)
        alive: root.w.alive; ambient: root.w.ambient; ink: root.w.ink; accent: root.w.mark
        TactileSurface {
            anchors.centerIn: parent; width: disc.label * 2; height: width; radius: Theme.pill(width); color: disc.held ? Theme.solid : root.src.playing ? Theme.accent : Theme.solid; onClicked: root.src.toggle(); onSecondary: root.src.next()
            Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            Icon { visible: !disc.held; anchors.centerIn: parent; name: root.src.playing ? "pause" : "play"; size: disc.label * 0.9; color: root.src.playing ? Theme.inkAccent : Theme.inkSolid; accent: false }
            Txt { z: 2; visible: disc.held; anchors.centerIn: parent; elide: Text.ElideNone; text: Players.time(disc.shownAt); kind: "mono"; strong: true; color: Theme.inkSolid; font.pixelSize: disc.label * 0.52 }
        }
    }
    readonly property bool center: !wide && !crop
    Column {
        visible: !root.tiny; spacing: root.low ? 0 : 2
        x: root.wide ? disc.x + disc.width + (root.low ? Theme.m : Theme.l) : root.crop ? Theme.l : 0; width: root.wide ? root.width - x - (root.bare ? 0 : Theme.m) : root.crop ? root.width * 0.72 : root.width
        y: root.wide ? (root.height - height) / 2 : root.crop ? Theme.m + 2 : disc.d + 6
        SwapTxt { width: parent.width; height: root.wide && !root.low ? 28 : 22; text: root.src.title; strong: true; color: root.w.ink; align: root.center ? Text.AlignHCenter : Text.AlignLeft; pixelSize: root.wide && !root.low ? Theme.tXl : Theme.tM }
        SwapTxt { width: parent.width; height: root.low ? 18 : 20; text: root.on ? root.src.artist : root.idle; color: root.w.ink2; align: root.center ? Text.AlignHCenter : Text.AlignLeft; pixelSize: root.wide && !root.low ? Theme.tM : Theme.tS }
        Item { visible: root.wide; width: 1; height: root.low ? 4 : Theme.m }
        Row {
            visible: root.wide; spacing: root.low ? 2 : Theme.s; enabled: root.on; x: -8; opacity: root.on ? 1 : 0.35
            Btn { icon: "prev"; size: root.low ? 34 : 40; look: "ghost"; ink: root.w.ink; onClicked: root.src.prev() }
            Btn { icon: "next"; size: root.low ? 34 : 40; look: "ghost"; ink: root.w.ink; onClicked: root.src.next() }
            Item { id: more; width: childrenRect.width; height: parent.height }
            Txt { visible: !root.low; anchors.verticalCenter: parent.verticalCenter; kind: "mono"; color: root.w.ink2; text: root.src.length > 0 ? Players.time(disc.shownAt) + " / " + Players.time(root.src.length) : "" }
        }
    }
    HoverHandler { id: over }
    Row { // в квадрате кнопки выходят под курсором
        visible: !root.wide && !root.tiny && opacity > 0.01; opacity: over.hovered && root.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        x: root.crop ? Theme.s : 0; y: root.crop ? root.height - height - Theme.s : disc.d - height; width: root.crop ? implicitWidth : root.width; spacing: root.crop ? 2 : root.width - 68
        Btn { icon: "prev"; size: 34; look: "solid"; onClicked: root.src.prev() }
        Btn { icon: "next"; size: 34; look: "solid"; onClicked: root.src.next() }
    }
}
