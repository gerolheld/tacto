import QtQuick
import QtQuick.Effects
import Quickshell
import qs.core
import qs.ui
import qs.services

// Маленький стол: в ленте и в сетке это один и тот же элемент, он перелетает с места на место.
// Ключ «+» это первый пустой стол: туда можно бросить окно.
Item {
    id: root
    required property var host
    required property string modelData
    required property int index
    readonly property string key: modelData
    readonly property bool plus: key === "+"
    readonly property var slot: host.slotOf(key)
    readonly property bool here: Spaces.current === key
    readonly property bool aim: Survey.over === key && Survey.carry !== null
    readonly property bool grid: Survey.view === "all"
    readonly property bool sel: grid && Survey.desk === key
    readonly property var wins: plus ? [] : Survey.on(key)
    readonly property bool hot: area.containsMouse || aim
    readonly property bool lit: hot || (grid ? sel : here)         // светлый, остальные приглушены

    // Приезжает из-за края по очереди, при уходе уезжает обратно
    readonly property bool shown: Survey.open && !(Survey.seeking && grid) && !slot.off
    Spring { id: s; kind: Motion.spring(300, 0.8); to: root.shown ? 1 : 0; eps: 0.004; Component.onCompleted: start(0) }
    Flight { id: fly; kind: Motion.spring(230, 0.84); to: [root.slot.x + root.slot.w / 2, root.slot.y + root.slot.h / 2, root.slot.w / root.host.width]; Component.onCompleted: jump(to) }
    Spring { id: grow; kind: Motion.snap; to: root.aim ? 1.09 : root.sel ? 1.05 : root.hot ? 1.03 : 1; eps: 0.002; Component.onCompleted: jump(1) }
    Connections { target: root.host; function onWidthChanged() { fly.jump(fly.to); } function onHeightChanged() { fly.jump(fly.to); } }        // окно обзора получает размер не сразу
    readonly property real late: Math.max(0, Math.min(1, s.value))
    width: host.width * fly.at[2]; height: host.height * fly.at[2]
    x: fly.at[0] - width / 2 + (1 - s.value) * host.away.x * (1 + index * 0.18); y: fly.at[1] - height / 2 + (1 - s.value) * host.away.y * (1 + index * 0.18); scale: grow.value
    opacity: late; visible: opacity > 0.01
    readonly property real round: Math.min(Theme.radiusM, height * 0.12)

    Spring { id: glow; to: root.aim || root.sel ? 1 : 0; kind: Motion.snap; eps: 0.01 }
    RectangularShadow { anchors.fill: parent; radius: root.round; blur: 34; spread: 3; color: Theme.alpha(Survey.glow, 0.8); opacity: Math.max(0, Math.min(1, glow.value)); visible: opacity > 0.01 }
    WinPic { visible: !root.plus; anchors.fill: parent; of: root.host.paper; radius: root.round; rim: 0; fade: root.lit ? 0.04 : 0.45; Behavior on fade { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
    Rectangle { visible: root.plus; anchors.fill: parent; radius: root.round; color: root.hot ? Theme.raised : Theme.alpha(Theme.panel, 0.7); border.width: Theme.lineW; border.color: Theme.line; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } } Icon { anchors.centerIn: parent; name: "plus"; size: Math.min(34, root.height * 0.36) } }
    MouseArea {
        id: area
        anchors.fill: parent; enabled: Survey.open && root.shown; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton
        onEntered: { Sfx.play("hover"); if (root.grid && !root.plus && root.host.awake) Survey.desk = root.key; }
        onPressed: Sfx.play("press", 0, root)
        onClicked: root.host.openDesk(root.key)
        onWheel: w => root.host.wheel(w)
    }
    Repeater {
        model: ScriptModel { values: root.wins }
        Item {
            id: th
            required property var modelData
            readonly property var r: root.host.fitOf(modelData)
            readonly property var lay: root.host.lay(modelData, root.host.width, root.host.height)
            readonly property real q: lay.q * root.width / root.host.width
            readonly property var pic: root.host.view(modelData)
            readonly property bool held: Survey.carry === modelData
            readonly property bool dimmed: Survey.seeking && !Survey.hits.includes(modelData)
            Behavior on x { enabled: root.host.settled; NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
            Behavior on y { enabled: root.host.settled; NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
            readonly property real bx: (lay.x + r.x * lay.q) / root.host.width
            readonly property real by: (lay.y + r.y * lay.q) / root.host.height
            x: bx * root.width; y: by * root.height; width: Math.max(6, r.w * q); height: Math.max(6, r.h * q)
            // Пока окна этого стола летят в сетку, маленьких копий ещё нет
            opacity: held || root.host.covers(root.key) ? 0 : dimmed ? 0.25 : 1; scale: th.held ? 0.8 : ta.containsMouse && root.grid ? 1.08 : 1
            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
            WinPic { anchors.fill: parent; visible: th.pic?.hasContent ?? false; of: th.pic; fade: root.lit ? 0 : 0.35; Behavior on fade { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } radius: Math.min(root.round, Settings.v.win_rounding * th.q * 1.6); rim: Theme.lineW; line: Theme.line }
            Rectangle { anchors.fill: parent; visible: !(th.pic?.hasContent ?? false); radius: root.round * 0.6; color: Theme.card; border.width: Theme.lineW; border.color: Theme.line }
            AppIcon { visible: th.width > 26 && th.height > 22; cls: th.modelData.lastIpcObject?.class ?? ""; size: Math.min(root.grid ? 30 : 18, th.height * 0.45); anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: Math.min(6, th.height * 0.1) }
            MouseArea {
                id: ta
                anchors.fill: parent; enabled: Survey.open; hoverEnabled: root.grid; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; preventStealing: true; cursorShape: Qt.PointingHandCursor
                property point a: Qt.point(0, 0)
                onContainsMouseChanged: { root.host.hover(th.modelData, containsMouse); if (containsMouse && root.grid) Survey.sel = th.modelData.address; }
                onPressed: e => { a = Qt.point(e.x, e.y); Sfx.play("press", 0, root); }
                onPositionChanged: e => { if (!pressed) return; if (!th.held && Math.hypot(e.x - a.x, e.y - a.y) > 6) { const p = th.mapToItem(root.host, 0, 0); root.host.lift(th.modelData, Qt.rect(p.x, p.y, th.width, th.height)); } if (th.held) root.host.lead(mapToItem(root.host, e.x, e.y)); }
                onReleased: if (th.held) root.host.release()
                onCanceled: if (th.held) root.host.release()
                onClicked: e => { if (root.host.justDropped) return; if (e.button === Qt.MiddleButton) Survey.shutWindow(th.modelData); else if (root.grid) Survey.pick(th.modelData); else root.host.openDesk(root.key); }
                onWheel: w => root.host.wheel(w)
            }
        }
    }
    Rectangle { // где мы сейчас: полоска с той стороны, где карточка стола, в сетке снизу
        readonly property bool stand: root.host.upright && !root.grid
        readonly property real len: (stand ? parent.height : parent.width) * 0.42 * Math.max(0, mark.value)
        Spring { id: mark; to: root.here ? 1 : 0; kind: Motion.snap; eps: 0.004 }
        width: stand ? 5 : len; height: stand ? len : 5; radius: Theme.pill(5); color: Theme.solid; visible: len > 1
        x: stand ? (root.host.side === "left" ? parent.width + 8 : -13) : (parent.width - width) / 2; y: stand ? (parent.height - height) / 2 : root.host.side === "bottom" && !root.grid ? -13 : parent.height + 8
    }
    Rectangle { // номер
        id: tag; visible: !root.plus; x: root.vertTag ? 6 : (parent.width - width) / 2; y: root.vertTag ? 6 : parent.height - height - 6
        height: root.grid ? 26 : 20; width: Math.max(height, num.implicitWidth + height * 0.7); radius: Theme.pill(height); color: Spaces.urgent(root.key) ? Theme.warn : root.here ? Theme.solid : Theme.panel
        Icon { visible: Spaces.gaming(root.key); anchors.centerIn: parent; name: "game"; size: root.grid ? 17 : 13; color: num.color }
        Txt { id: num; anchors.centerIn: parent; text: Spaces.gaming(root.key) ? "" : root.key.startsWith("special") ? "S" : root.grid && root.key.length > 2 ? root.key : Spaces.mark(root.key); kind: "mono"; strong: true; font.pixelSize: root.grid ? Theme.tM : Theme.tXs; color: Spaces.urgent(root.key) ? Theme.inkWarn : root.here ? Theme.inkSolid : Theme.text }
    }
    readonly property bool vertTag: true
    HoverHandler { id: over; enabled: Survey.open }
    Btn { // убрать стол, окна с него переедут на соседний
        readonly property bool may: !root.plus && Survey.spareDesk(root.key) && !Survey.carry && (over.hovered || hovered)
        z: 4; anchors { right: parent.right; top: parent.top; margins: root.grid ? 8 : 4 } size: root.grid ? 28 : 22; icon: "close"; look: "solid"; objectName: "cutDesk"
        scale: may ? 1 : 0; visible: scale > 0.01; onClicked: Survey.cutDesk(root.key)
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
    }
}
