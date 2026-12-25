import QtQuick
import qs.core
import qs.ui
import qs.services

// Дашборд: те же виджеты, что на рабочем столе, но поверх окон.
Overlay {
    id: root
    name: "dash"; shade: 0.7
    content: Component {
        Item {
            id: page
            readonly property real cell: 136
            readonly property real gap: 14
            function px(n) { return n * cell + (n - 1) * gap; }
            Item {
                id: board
                width: page.px(6); height: page.px(4); anchors.centerIn: parent
                scale: Math.min(1, (page.width - 120) / width, (page.height - 60) / height)
                Repeater {
                    model: [["clock", 0, 0, 2, 2, {}], ["calendar", 2, 0, 2, 2, {}], ["weather", 4, 0, 2, 2, {}], ["media", 0, 2, 2, 2, {}], ["system", 2, 2, 2, 2, {}], ["glyph", 4, 2, 1, 1, { face: "auto" }], ["timer", 5, 2, 1, 1, {}], ["volume", 4, 3, 1, 1, {}], ["volume", 5, 3, 1, 1, { what: "brightness" }]]
                    Item {
                        id: slot
                        required property var modelData
                        required property int index
                        readonly property var type: Widgets.types[modelData[0]] ?? null
                        readonly property Widget item: l.item as Widget
                        // Каждый прилетает со своей стороны
                        readonly property real ax: (modelData[1] + modelData[3] / 2 - 3) * 60
                        readonly property real ay: (modelData[2] + modelData[4] / 2 - 2) * 60
                        x: modelData[1] * (page.cell + page.gap) + ax * (1 - s.value); y: modelData[2] * (page.cell + page.gap) + ay * (1 - s.value)
                        width: page.px(modelData[3]); height: page.px(modelData[4])
                        opacity: Math.max(0, Math.min(1, s.value * 1.5)) * Math.min(1, root.k * 1.3); scale: 0.7 + 0.3 * s.value
                        Spring { id: s; to: 0; eps: 0.003; Component.onCompleted: start(0) }
                        Timer { running: true; interval: 1 + slot.index * Motion.ms(Motion.staggerMs); onTriggered: s.to = Qt.binding(() => root.open ? 1 : 0) }
                        MouseArea { anchors.fill: parent }
                        readonly property var spec: ({ type: modelData[0], o: modelData[5] })
                        Skin { id: skin; anchors.fill: parent; mat: Widgets.mat(slot.spec) === "air" ? "card" : Widgets.mat(slot.spec); shape: Widgets.shape(slot.spec, slot.item?.round ?? false); hovered: hov.hovered; at: hov.point.position }
                        HoverHandler { id: hov }
                        Loader { id: l; anchors.fill: parent; source: slot.type ? "file://" + slot.type.dir + "/Widget.qml" : ""; onLoaded: { const it = item as Widget; if (!it) return; it.o = Widgets.opts({ type: slot.modelData[0], o: slot.modelData[5] }); it.mat = Qt.binding(() => skin.mat); it.corner = Qt.binding(() => skin.corner); it.gw = slot.modelData[3]; it.gh = slot.modelData[4]; it.save.connect((k, v) => it.o = Object.assign({}, it.o, { [k]: v })); } }
                    }
                }
            }
        }
    }
}
