import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Прокрутка колесом с пружиной и упругими краями. Содержимое кладётся колонкой.
Item {
    id: root
    default property alias content: inner.data
    property alias holder: inner
    property real contentHeight: inner.childrenRect.height
    readonly property real maxY: Math.max(0, contentHeight - height)
    property real target: 0
    readonly property real pos: y_.value
    property real speed: 90
    property bool bar: true
    property real fade: 18
    property bool clips: true
    property real aside: 0             // полоска стоит правее содержимого на столько точек
    // Отделка карточек выступает за их край: по бокам ей нужно место
    readonly property real side: Theme.coat > 0 ? 14 : 0
    onMaxYChanged: target = Phys.clamp(target, 0, maxY)
    function scrollTo(v, now) { target = Phys.clamp(v, 0, maxY); if (now) y_.jump(target); }
    function reveal(item, pad) {
        const p = item.mapToItem(inner, 0, 0).y, h = item.height; pad = pad === undefined ? 24 : pad;
        if (p - pad < target) scrollTo(p - pad); else if (p + h + pad > target + height) scrollTo(p + h + pad - height);
    }
    Spring { id: y_; kind: Motion.gentle; to: root.target; eps: 0.05; property var _: null }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            const d = -(e.angleDelta.y / 120) * root.speed; Ui.roll(root, e.x, e.y); if (!d || root.maxY <= 0 && !d) return;
            const t = Phys.clamp(root.target + d, 0, root.maxY);
            if (t === root.target && root.maxY > 0) y_.kick(d * 3.2);
            root.target = t;
        }
    }
    Item { x: -root.side; width: root.width + root.side * 2; height: root.height; clip: root.clips; Item { id: inner; x: root.side; width: root.width; height: root.contentHeight; y: -Math.round(y_.value * 2) / 2 } }
    Rectangle {
        id: thumb
        visible: root.bar && root.maxY > 1
        anchors.right: parent.right; anchors.rightMargin: 3 - root.aside
        width: grab.containsMouse || grab.pressed ? 7 : 4; radius: Theme.pill(width)
        height: Math.max(32, root.height * root.height / Math.max(1, root.contentHeight) - Math.max(0, -y_.value, y_.value - root.maxY))
        y: Phys.clamp(y_.value / Math.max(1, root.maxY), 0, 1) * (root.height - height - 8) + 4
        color: grab.pressed ? Theme.accent : Theme.text
        opacity: grab.containsMouse || grab.pressed ? 0.8 : y_.running ? 0.45 : 0.16
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        Behavior on width { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        MouseArea {
            id: grab
            anchors.fill: parent; anchors.leftMargin: -8; anchors.rightMargin: -3; hoverEnabled: true; preventStealing: true
            property real at: 0
            onPressed: e => at = mapToItem(root, e.x, e.y).y - thumb.y
            onPositionChanged: e => { if (pressed) root.scrollTo((mapToItem(root, e.x, e.y).y - at) / Math.max(1, root.height - thumb.height) * root.maxY); }
        }
    }
}
