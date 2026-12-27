import QtQuick
import Quickshell
import qs.core
import qs.ui

// Часы. Без подложек это две тихие строки, в деталях две тёмные пластины. От наведения часы и минуты расходятся,
// дата выезжает, когда на панель смотрят.
Part {
    id: root
    readonly property bool dots: Settings.v.bar_clock === "dots"
    readonly property bool tiles: !slim && bar.look !== "board"
    readonly property real cell_: tiles ? Math.max(2, Math.min((t - 18) / 11, 3)) : Math.max(1.8, Math.min((t - 13) / 11, 2.6))
    readonly property real px: Math.round(Math.max(12, t * (tiles ? 0.4 : 0.38)))
    readonly property real w1: dots ? cell_ * 11 : px * 1.25       // ширина и высота одной пары цифр
    readonly property real h1: dots ? cell_ * 7 : px * 1.05
    readonly property real tile: vert ? Math.round(h1 + (tiles ? t * 0.4 : 5)) : Math.round(w1 + (tiles ? t * 0.42 : 7))
    readonly property bool dated: Settings.v.bar_date && awake
    want: tile * 2 + 2 + (dated ? vert ? 22 : 50 : 0); most: tile * 2 + 2 + (Settings.v.bar_date ? vert ? 22 : 50 : 0)
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Spring { id: gap; kind: Motion.snap; to: root.hot ? 5 : 2; eps: 0.02 }
    Spring { id: day; to: root.dated ? 1 : 0; eps: 0.004 }
    component Tile: Rectangle {
        id: pl
        property string text: ""
        property color ink: Theme.text
        property real at: 0
        x: root.vert ? 0 : at; y: root.vert ? at : 0; width: root.vert ? root.t : root.tile; height: root.vert ? root.tile : root.t; radius: root.rad(Math.min(width, height), 0.62)
        color: root.tiles ? root.bar.face : Theme.clear; border.width: root.tiles && root.bar.faceLine.a > 0 ? Theme.lineW : 0; border.color: root.bar.faceLine
        Loader { active: root.dots; anchors.centerIn: parent; sourceComponent: DotText { text: pl.text; cell: root.cell_; onColor: pl.ink } }
        SwapTxt { visible: !root.dots; anchors.centerIn: parent; width: parent.width; height: Math.round(root.px * 1.3); align: Text.AlignHCenter; text: pl.text; kind: "mono"; strong: true; pixelSize: root.px; color: pl.ink }
    }
    TactileSurface {
        id: s
        anchors.fill: parent; color: Theme.clear; hoverColor: Theme.clear; downColor: Theme.clear; radius: root.rad(root.t, 0.55); ripple: root.tiles
        mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("clock", s) : root.bar.leave(s)
        onClicked: root.tap(() => Ctl.toggle("dash"))
        Tile { text: Qt.formatTime(clock.date, "HH"); at: 2 - gap.value; ink: Theme.mix(root.ink, Theme.text, 0.55) }
        Tile { text: Qt.formatTime(clock.date, "mm"); at: root.tile + gap.value; ink: Theme.mix(Theme.text3, root.ink, 0.6) }
        Rectangle { visible: day.value > 0.02 && root.bar.look === "thread"; opacity: date.opacity; x: date.x - 5; y: date.y - 2; width: date.width + 10; height: date.height + 4; radius: root.rad(height); color: root.bar.face }
        Txt {
            id: date
            visible: day.value > 0.02; opacity: Math.max(0, Math.min(1, day.value)); kind: root.slim ? "ui" : "mono"; dim: true; font.pixelSize: Theme.tXs; text: L.days[clock.date.getDay()] + " " + clock.date.getDate()
            readonly property real off: root.tile * 2 + gap.value + 4 - 8 * (1 - day.value)
            x: root.vert ? (root.t - width) / 2 : off + 3; y: root.vert ? off : (root.t - height) / 2
        }
    }
}
