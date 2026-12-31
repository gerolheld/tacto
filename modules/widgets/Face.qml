import QtQuick
import qs.core
import qs.ui
import qs.services

// Сам виджет с подложкой: на столе, на полке и в настройках один и тот же.
// Размер свободный. Виджет, который сам умеет растягиваться ("free" в widget.json), получает всё место как есть.
// Остальные рисуются в ближайшем своём размере и увеличиваются целиком, лишнее по одной стороне достаётся им же.
Item {
    id: root
    property string type: ""
    property var w: null             // { type, w, h, o }
    property real cell: 132
    property real gap: 14
    property bool live: true
    property bool awake: true
    property bool show_: false       // показ в меню: музыки нет, а посмотреть хочется
    property bool hovered: false
    property point at: Qt.point(0, 0)
    readonly property var kind: Widgets.types[type] ?? null
    readonly property Item skin: skin_
    readonly property real corner: skin_.corner
    readonly property string mat: skin_.mat
    readonly property Widget item: inner.item as Widget
    readonly property bool broken: inner.status === Loader.Error
    signal save(string k, var v)
    function px(n) { return n * cell + (n - 1) * gap; }
    readonly property var plan: Widgets.plan(type, w?.w ?? 1, w?.h ?? 1)
    readonly property real k: plan.free ? 1 : Math.max(0.05, Math.min(width / px(plan.w), height / px(plan.h)))
    Skin {
        id: skin_
        anchors.fill: parent; mat: Widgets.mat(root.w); shape: Widgets.shape(root.w, (root.item?.round ?? false) && Math.max(root.width, root.height) < 1.3 * Math.min(root.width, root.height)); strength: mat === "air" ? 1 : Settings.v.widgets_opacity
        alive: root.item?.alive ?? false; hovered: root.hovered; at: root.at
    }
    Loader {
        id: inner
        width: root.width / root.k; height: root.height / root.k; scale: root.k; transformOrigin: Item.TopLeft
        source: root.kind ? "file://" + root.kind.dir + "/" + (/^v\d+\/Widget\.qml$/.test(root.kind.main ?? "") ? root.kind.main : "Widget.qml") : ""
        onLoaded: {
            const it = item as Widget; if (!it) return;
            it.o = Qt.binding(() => Widgets.opts(root.w)); it.live = Qt.binding(() => root.live); it.awake = Qt.binding(() => root.awake); it.demo = Qt.binding(() => root.show_);
            it.gw = Qt.binding(() => root.plan.w); it.gh = Qt.binding(() => root.plan.h); it.mat = Qt.binding(() => skin_.mat); it.corner = Qt.binding(() => skin_.corner / root.k); it.save.connect((k, v) => root.save(k, v));
        }
    }
    Txt { visible: root.broken; anchors.centerIn: parent; text: L.t("Виджет не загрузился"); dim: true; font.pixelSize: Theme.tS }
}
