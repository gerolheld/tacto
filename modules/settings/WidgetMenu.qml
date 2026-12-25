import QtQuick
import qs.core
import qs.ui
import qs.services
import "../widgets"

// Меню виджетов: все виджеты такими, какими они будут на столе. Щелчок раскрывает под рядом крупный показ,
// размер и настройки. Там же правятся те, что уже стоят.
Column {
    id: root
    width: parent ? parent.width : 700; spacing: Theme.s
    property string sel: ""          // раскрытый виджет
    readonly property var ids: Object.keys(Widgets.types)
    readonly property int across: Math.max(2, Math.floor((width + Theme.s) / 230))
    readonly property real cw: (width - Theme.s * (across - 1)) / across
    Repeater {
        model: Math.ceil(root.ids.length / root.across)
        Column {
            id: line
            required property int index
            readonly property var mine: root.ids.slice(index * root.across, (index + 1) * root.across)
            readonly property bool open: mine.includes(root.sel)
            property string kept: ""     // что показываем, пока сворачивается
            readonly property string chosen: open ? root.sel : ""
            onChosenChanged: if (chosen) kept = chosen
            width: root.width; spacing: 0
            Row {
                spacing: Theme.s
                Repeater {
                    model: line.mine
                    TactileSurface {
                        id: card
                        required property string modelData
                        readonly property var t: Widgets.types[modelData]
                        readonly property int n: Widgets.saved.filter(w => w.type === modelData).length
                        readonly property bool on: root.sel === modelData
                        width: root.cw; height: 178; radius: Theme.radiusM; color: Theme.raised
                        onClicked: { root.sel = on ? "" : modelData; Sfx.play(on ? "open" : "close"); }
                        Rectangle { anchors.fill: parent; radius: card.radius; color: Theme.clear; border.width: card.on ? Theme.focusW : Theme.lineW; border.color: card.on ? Theme.accent : Theme.line; Behavior on border.color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
                        Look { x: Theme.m; y: Theme.m; width: parent.width - Theme.m * 2; height: 112; type: card.modelData; lively: card.hovered }
                        Txt { x: Theme.m; y: 138; width: parent.width - Theme.m * 2 - (tag.visible ? tag.width + Theme.s : 0); height: 28; text: card.t?.name ?? ""; strong: true }
                        Txt { id: tag; visible: card.n > 0; anchors.right: parent.right; anchors.rightMargin: Theme.m; y: 138; height: 28; text: L.t("на столе") + (card.n > 1 ? " " + card.n : ""); font.pixelSize: Theme.tXs; color: Theme.accent }
                    }
                }
            }
            Item {
                width: parent.width; height: Math.max(0, k.value) * ((body.item as Item)?.height ?? 0) + (k.value > 0.004 ? Theme.s * Math.min(1, k.value) : 0); clip: k.value < 0.999; visible: k.value > 0.004; opacity: Math.min(1, Math.max(0, k.value))
                Spring { id: k; to: line.open ? 1 : 0; eps: 0.003 }
                Loader { id: body; y: Theme.s; width: parent.width; active: k.value > 0.004 || line.open; sourceComponent: WidgetDetail { width: line.width; type: line.kept } }
            }
        }
    }
}
