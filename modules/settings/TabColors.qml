import QtQuick
import qs.core
import qs.ui
import qs.services

// Виды стиля кружками, тема и акцент
Column {
    id: root
    property var family
    width: parent ? parent.width : 600; spacing: Theme.l
    Txt { text: L.t("Виды стиля"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Grid {
        id: grid
        readonly property var list: root.family?.kinds ?? []
        width: parent.width; columns: width < 460 ? 1 : 2; spacing: 12
        Repeater {
            model: grid.list.length
            TactileSurface {
                id: tile
                required property int index
                readonly property var kind: grid.list[index]
                readonly property var pal: (kind?.set["look.mode"] ?? "dark") === "dark" ? root.family.raw.dark : root.family.raw.light
                readonly property bool on: !!kind && Presets.kind === kind.id
                width: (grid.width - (grid.columns - 1) * grid.spacing) / grid.columns; height: 84; radius: Theme.radiusL
                color: Theme.card; lineColor: on ? Theme.text : Theme.line
                onClicked: Presets.apply(kind)
                Rectangle {
                    x: 16; anchors.verticalCenter: parent.verticalCenter; width: 46; height: 46; radius: Theme.pill(width); color: tile.pal.base; border.width: Theme.focusW; border.color: tile.on ? Theme.text : Theme.line
                    Rectangle { anchors.centerIn: parent; width: tile.on ? 26 : 18; height: width; radius: Theme.pill(width); color: tile.kind?.set["bar.clock"] === "text" ? tile.pal.text : tile.pal.accent || root.family.raw.accent; Behavior on width { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                }
                Column {
                    x: 76; width: parent.width - 88; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Txt { width: parent.width; text: tile.kind?.name ?? ""; strong: true; elide: Text.ElideRight }
                    Txt { width: parent.width; text: tile.kind?.about ?? ""; dim: true; font.pixelSize: Theme.tS; elide: Text.ElideRight }
                }
            }
        }
    }
    RowList { keys: ["look.mode", "look.accent"] }
}
