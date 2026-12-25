import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

// Вопрос после смены режима экрана: молчание возвращает прежний.
PanelWindow {
    WlrLayershell.namespace: "tacto-confirm"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 460; implicitHeight: 250
    color: Theme.clear
    Appear {
        anchors.fill: parent; dy: 40
        Card {
            width: 460; height: 250; color: Theme.panel; screws: true; border.width: Theme.lineW; border.color: Theme.line
            focus: true; Keys.onEscapePressed: Display.revert(); Keys.onReturnPressed: Display.confirm()
            DotGrid { x: Theme.xl; y: Theme.xl; circle: true; cols: 25; rows: 25; cell: 5.2; duration: Motion.normalMs; frame: { const g = Dots.grid(25, 25); Dots.ring(g, 25, 11, 2, Display.left / 15, 1, 0.12); Dots.centered(g, 25, 25, String(Display.left), 9, Display.left < 6 ? 3 : 1); return g; } }
            Txt { x: 180; y: 40; text: L.t("Оставить этот режим?"); kind: "head"; font.pixelSize: Theme.tL }
            Txt { x: 180; y: 72; width: 250; text: Display.pending.replace("x", "×").replace(/@([\d.]+)/, (m, h) => ", " + Math.round(+h)) + L.t(" Гц. Если картинка пропала, просто подожди: вернётся прежний."); dim: true; wrapMode: Text.Wrap }
            Row { x: 180; y: 180; spacing: Theme.s; Btn { text: L.t("Оставить"); look: "solid"; onClicked: Display.confirm() } Btn { text: L.t("Вернуть"); onClicked: Display.revert() } }
        }
    }
}
