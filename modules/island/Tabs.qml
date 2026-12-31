import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Вкладки раскрытого островка. Кнопки не создаются заново: вкладка, которой сейчас нечего показать, складывается,
// соседи съезжаются пружиной. row: в ряд, у нынешней видно имя. Столбиком (upright) имён нет. loose: каждая сама по себе, каплей.
Item {
    id: root
    property var tabs: []            // что сейчас доступно, по порядку
    property string now: ""
    property var marks: ({})         // где без нас что-то случилось
    property bool upright: false
    property bool loose: false
    property bool on: true
    property color skin: Theme.panel
    property bool melted: false      // кружки рисует Drops снаружи, самим фон не нужен
    property real d: 38
    property real gap: loose ? 8 : 4
    property var names: ({})         // ширина имён, меряют сами кнопки
    function len(id) { return !upright && !loose && id === now ? d + (names[id] ?? 0) + 8 : d; }
    readonly property var spots: { const o = {}; let p = 0; tabs.forEach(t => { o[t] = p; p += len(t) + gap; }); o.end = Math.max(0, p - gap); return o; }
    readonly property real need: spots.end
    implicitWidth: upright ? d : need; implicitHeight: upright ? need : d
    signal picked(string id)
    signal rolled(int n)
    // Кружки для Drops: [x, y, сторона, доля нынешнего] в своих координатах
    readonly property var beads: { const o = []; for (let i = 0; i < rep.count; i++) { const t = rep.itemAt(i) as Tab; if (t && t.k > 0.03) o.push([t.x + (t.width - t.width * t.scale) / 2, t.y + (t.height - t.height * t.scale) / 2, t.width * t.scale, t.lit]); } return o; }

    MouseArea { // промах между кнопками карточку не закрывает
        anchors.fill: parent; anchors.margins: -5; property real acc: 0
        onWheel: w => { acc += w.angleDelta.y; while (Math.abs(acc) >= 120) { const n = acc > 0 ? 1 : -1; acc -= n * 120; root.rolled(-n); } }
    }
    Rectangle { // подложка нынешней: края едут с разной скоростью, поэтому она тянется, как капля
        id: pill
        readonly property real a0: root.spots[root.now] ?? 0
        readonly property real b0: a0 + root.len(root.now)
        readonly property bool down: _last <= a0
        property real _last: 0
        onA0Changed: Qt.callLater(() => pill._last = pill.a0)
        Spring { id: ea; to: pill.a0; kind: pill.down ? Motion.space : Motion.snap; eps: 0.1 }
        Spring { id: eb; to: pill.b0; kind: pill.down ? Motion.snap : Motion.space; eps: 0.1 }
        visible: !root.loose && root.tabs.includes(root.now)
        readonly property real l: Math.max(root.d * 0.6, eb.value - ea.value)
        x: root.upright ? 0 : ea.value; y: root.upright ? ea.value : 0; width: root.upright ? root.d : l; height: root.upright ? l : root.d
        radius: Theme.pill(root.d); color: Theme.solid
    }
    component Tab: Item {
        id: tab
        required property string modelData
        readonly property bool there: root.on && root.tabs.includes(modelData)
        readonly property bool mine: root.now === modelData
        readonly property int nth: Math.max(0, root.tabs.indexOf(modelData))
        readonly property alias k: k_.value
        readonly property alias lit: lit_.value
        property real last: 0
        readonly property real goal: root.spots[modelData] ?? last
        onGoalChanged: if (there) last = goal
        Spring { id: at; to: tab.goal; eps: 0.1 }
        // По очереди: ближняя к карточке первой
        property bool out: false
        onThereChanged: wait.restart()
        Component.onCompleted: wait.restart()
        Timer { id: wait; interval: tab.there ? Math.max(1, tab.nth * Motion.staggerMs) : 1; onTriggered: { if (tab.there && k_.value < 0.02) at.jump(tab.goal); tab.out = tab.there; } }
        Spring { id: k_; to: tab.out ? 1 : 0; eps: 0.004; Component.onCompleted: jump(0) }
        Spring { id: lit_; kind: Motion.snap; to: tab.mine ? 1 : 0; eps: 0.01 }
        Spring { id: push; kind: Motion.press; to: touch.pressed ? 1 : 0; eps: 0.004 }
        Spring { id: wide; to: root.len(tab.modelData); eps: 0.1 }
        x: root.upright ? 0 : at.value; y: root.upright ? at.value : 0
        width: root.upright ? root.d : wide.value; height: root.d
        visible: k > 0.02; opacity: Math.max(0, Math.min(1, k * 1.4)); scale: (0.5 + 0.5 * k) * (1 - 0.1 * push.value) * (over.hovered && !touch.pressed ? 1.04 : 1)
        Behavior on scale { enabled: !k_.running && !push.running; NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        Rectangle {
            anchors.fill: parent; radius: Theme.pill(root.d)
            color: root.loose ? root.melted ? Theme.clear : tab.mine ? Theme.solid : root.skin : Theme.alpha(Theme.text, over.hovered && !tab.mine ? 0.1 : 0)
            border.width: root.loose && !root.melted ? Theme.lineW : 0; border.color: Theme.line
            Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        }
        Icon { id: pic; x: (root.d - width) / 2; anchors.verticalCenter: parent.verticalCenter; name: Isle.tabIcon(tab.modelData); size: 18; color: tab.mine ? Theme.inkSolid : Theme.text; accent: !tab.mine; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } } }
        Item {
            x: root.d - 3; width: Math.max(0, parent.width - x); height: parent.height; clip: true; visible: !root.upright && !root.loose
            Txt { id: name; anchors.verticalCenter: parent.verticalCenter; text: Isle.defs[tab.modelData][0]; strong: true; color: Theme.inkSolid; opacity: tab.lit; font.pixelSize: Theme.tS; onImplicitWidthChanged: { const n = Object.assign({}, root.names); n[tab.modelData] = implicitWidth; root.names = n; } }
        }
        Rectangle { // без нас что-то случилось
            readonly property bool hot: !!root.marks[tab.modelData] && !tab.mine
            width: 8; height: 8; radius: Theme.pill(8); color: Theme.warn; x: root.d - 11; y: 3; scale: hot ? 1 : 0; visible: scale > 0.01
            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
        }
        HoverHandler { id: over }
        MouseArea { id: touch; anchors.fill: parent; enabled: tab.there; cursorShape: Qt.PointingHandCursor; onPressed: Sfx.play("press"); onClicked: { Sfx.play("release"); root.picked(tab.modelData); } }
    }
    Repeater { id: rep; model: Isle.tabKeys; Tab { objectName: "tab:" + modelData } }
}
