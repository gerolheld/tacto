import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

Widget {
    id: root
    readonly property bool wide: gw > gh
    readonly property bool sand: gh > 1
    TactileSurface {
        id: face
        visible: !root.sand
        width: root.wide ? parent.height : parent.width; height: parent.height; radius: root.gw === 2 && root.gh === 2 ? Theme.radiusL : Theme.pill(height); color: Theme.clear; wheelable: true; depth: 0.6
        onClicked: Countdown.toggle(); onSecondary: Countdown.reset()
        onScrolled: d => { Countdown.setTotal(Countdown.total + d * 60); Sfx.play("tick"); }
        DotGrid {
            anchors.centerIn: parent; circle: true; onColor: root.ink; offColor: root.off; accentColor: root.mark; cols: 25; rows: 25; cell: (Math.min(face.width, face.height) - 18) / 25; duration: Motion.normalMs
            frame: { const g = Dots.grid(25, 25); Dots.ring(g, 25, 11, 2, Countdown.done ? 1 : Countdown.running ? Countdown.progress : Math.min(1, Countdown.total / 3600), Countdown.done ? 3 : 1, 0.13); const m = Math.floor(Countdown.left / 60); if (Countdown.left >= 600) Dots.centered(g, 25, 25, String(m), 9, 1); else Dots.centered(g, 25, 25, m + ":" + String(Countdown.left % 60).padStart(2, "0"), 9, Countdown.done ? 3 : 1); if (!Countdown.running && !Countdown.done) Dots.art(g, 25, 25, ["r  ", "rr ", "rrr", "rr ", "r  "], 11, 18); return g; }
        }
    }
    Column {
        visible: root.wide; x: parent.height; width: parent.width - x - Theme.l; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
        Txt { color: root.ink; text: Countdown.done ? L.t("Время вышло") : Countdown.running ? L.t("Идёт") : L.t("Таймер"); strong: true }
        Row { spacing: 6; Repeater { model: [5, 15, 25]; Btn { required property int modelData; text: modelData; size: 30; look: Countdown.total === modelData * 60 ? "solid" : "plain"; onClicked: { Countdown.reset(); Countdown.setTotal(modelData * 60); } } } }
    }
    // Песочные часы
    TactileSurface {
        visible: root.sand; anchors.fill: parent; radius: root.corner; color: Theme.clear; wheelable: true; depth: 0.5; rippleColor: root.ink
        onClicked: Countdown.toggle(); onSecondary: Countdown.reset()
        onScrolled: d => { Countdown.setTotal(Countdown.total + d * 60); Sfx.play("tick"); }
        Loader {
            active: root.sand; anchors.fill: parent
            sourceComponent: Item {
                Sand { x: 0; width: parent.width; y: Theme.l; height: parent.height - time.height - Theme.l * 2 - Theme.m; alive: root.alive || Countdown.running; ink: root.ink; accent: root.mark }
                DotText { id: time; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.l; cell: root.gw > 1 ? 5 : 3.2; text: Countdown.left >= 600 ? String(Math.ceil(Countdown.left / 60)) : Math.floor(Countdown.left / 60) + ":" + String(Countdown.left % 60).padStart(2, "0"); onColor: root.ink; duration: Motion.normalMs }
            }
        }
    }
}
