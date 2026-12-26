import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/phys.js" as Phys

// Рамка виджета: место на сетке, подложка, появление, правка.
Item {
    id: root
    required property string wid
    required property int index
    property var desk                  // рабочий стол: cell, gap, step, перенос
    readonly property var w: Widgets.get(wid)
    readonly property var type: Widgets.types[w?.type] ?? null
    readonly property bool edit: Ctl.editWidgets
    readonly property bool on: edit && Widgets.picked.includes(wid)
    readonly property bool locked: !!w?.lock
    readonly property bool carried: desk.dragging && on && !locked
    property bool sizing: false
    readonly property Widget item: face.item
    signal options()
    function px(n) { return n * desk.cell + (n - 1) * desk.gap; }
    property real _sx: 0
    property real _sy: 0
    onCarriedChanged: if (carried) { _sx = xx.value; _sy = yy.value; } else { xx.start(_sx + desk.dx); yy.start(_sy + desk.dy); xx.to = Qt.binding(() => (root.w?.x ?? 0) * root.desk.step); yy.to = Qt.binding(() => (root.w?.y ?? 0) * root.desk.step); }
    x: carried ? _sx + desk.dx : xx.value; y: carried ? _sy + desk.dy : yy.value; width: ww.value; height: vv.value
    z: carried || sizing ? 5 : on ? 3 : xx.running || yy.running ? 2 : 1
    Spring { id: xx; to: (root.w?.x ?? 0) * root.desk.step; eps: 0.1 }
    Spring { id: yy; to: (root.w?.y ?? 0) * root.desk.step; eps: 0.1 }
    Spring { id: ww; to: root.px(root.w?.w ?? 1); eps: 0.1 }
    Spring { id: vv; to: root.px(root.w?.h ?? 1); eps: 0.1 }
    Spring { id: born; to: 0; eps: 0.003; Component.onCompleted: start(0) }
    Timer { running: !!root.type; interval: root.carried ? 1 : 60 + Math.min(10, (root.w?.x ?? 0) + (root.w?.y ?? 0)) * Motion.ms(Motion.staggerMs * 1.5); onTriggered: born.to = 1 }
    Spring { id: lift; kind: Motion.press; to: root.carried || root.sizing ? 1 : 0; eps: 0.004 }
    Spring { id: em; kind: Motion.snap; to: root.edit ? 1 : 0; eps: 0.004 }
    Spring { id: sel; kind: Motion.snap; to: root.on ? 1 : 0; eps: 0.004 }
    Spring { id: hv; kind: Motion.snap; to: hov.hovered && !root.edit ? 1 : 0; eps: 0.01 }
    HoverHandler { id: hov }
    TapHandler { acceptedButtons: Qt.LeftButton; enabled: !root.edit; onLongPressed: { Ctl.editWidgets = true; Widgets.picked = [root.wid]; Sfx.play("lift"); } }
    TapHandler { acceptedButtons: Qt.RightButton; enabled: !root.edit; onTapped: if (root.w?.type !== "toggles" && root.w?.type !== "timer") { Ctl.editWidgets = true; Widgets.picked = [root.wid]; } }
    Item {
        id: body
        anchors.fill: parent
        scale: (0.72 + 0.28 * born.value) * (1 + 0.012 * hv.value - 0.03 * em.value + 0.07 * lift.value); opacity: Math.max(0, Math.min(1, born.value * 1.4))
        rotation: tilt.value
        GlitchHost { host: face; tag: ["media", "spotify"].includes(root.w?.type) ? "music" : "widget" }
        Spring { id: tilt; to: root.carried ? Phys.clamp(root.desk.vel * 0.006, -5, 5) : 0; eps: 0.01 }
        Face {
            id: face
            anchors.fill: parent; type: root.w?.type ?? ""; w: root.w; cell: root.desk.cell; gap: root.desk.gap; live: root.desk.live; awake: Widgets.awake
            hovered: hov.hovered && !root.edit; at: hov.point.position; onSave: (k, v) => Widgets.opt(root.wid, k, v)
        }
        Rectangle { visible: em.value > 0.01 && face.mat === "air"; anchors.fill: parent; z: -1; radius: face.corner; opacity: em.value; color: Theme.alpha(Theme.card, 0.45); border.width: Theme.lineW; border.color: Theme.alpha(Theme.text, 0.22) }
        Rectangle { visible: sel.value > 0.01; anchors.fill: parent; anchors.margins: -5 * sel.value; radius: face.corner + 5; color: Theme.clear; opacity: sel.value; border.width: Theme.focusW; border.color: root.locked ? Theme.text2 : Theme.accent }
    }
    // Правка: щелчок выбирает, Shift добавляет, тянуть можно всю группу
    MouseArea {
        id: mover
        property point from: Qt.point(0, 0)
        property bool moved: false
        anchors.fill: parent; visible: root.edit; preventStealing: true; cursorShape: root.locked ? Qt.ArrowCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: e => {
            from = mapToItem(root.parent, e.x, e.y); moved = false; root.desk.focusKeys(); const p = Widgets.picked;
            if (e.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)) Widgets.picked = p.includes(root.wid) ? p.filter(x => x !== root.wid) : p.concat([root.wid]); else if (!p.includes(root.wid)) Widgets.picked = [root.wid];
            Sfx.play("press");
        }
        onPositionChanged: e => { const q = mapToItem(root.parent, e.x, e.y); if (!moved && Math.abs(q.x - from.x) + Math.abs(q.y - from.y) > 5 && root.on && !root.locked) { moved = true; root.desk.grab(); } if (moved) root.desk.drag(q.x - from.x, q.y - from.y); }
        onReleased: e => { if (moved) root.desk.drop(); else if (!(e.modifiers & (Qt.ShiftModifier | Qt.ControlModifier))) Widgets.picked = [root.wid]; }
        onCanceled: { root.desk.dragging = false; Widgets.preview = null; }
        onWheel: w => w.accepted = true
        onDoubleClicked: root.options()
    }
    // Размер: за правый край, за нижний и за уголок
    Bead { visible: em.value > 0.01 && !root.locked; opacity: em.value; lit: gr.containsMouse || gr.pressed; x: root.width - 7; anchors.verticalCenter: parent.verticalCenter; width: 5; height: Math.min(44, root.height * 0.3) }
    Bead { visible: em.value > 0.01 && !root.locked; opacity: em.value; lit: gb.containsMouse || gb.pressed; y: root.height - 7; anchors.horizontalCenter: parent.horizontalCenter; height: 5; width: Math.min(44, root.width * 0.3) }
    Grip { id: gr; frame: root; ay: 0; x: root.width - 12; width: 20; y: 34; height: root.height - 66 }
    Grip { id: gb; frame: root; ax: 0; y: root.height - 12; height: 20; x: 20; width: root.width - 56 }
    Rectangle {
        visible: em.value > 0.01 && !root.locked; scale: em.value; anchors { right: parent.right; bottom: parent.bottom; margins: root.item?.round ? 6 : 2 }
        width: 26; height: 26; radius: Theme.pill(26); color: Theme.accent
        Icon { anchors.centerIn: parent; name: "resize"; size: 16; color: Theme.inkAccent; accent: false }
        Grip { frame: root; anchors.fill: parent; anchors.margins: -8 }
    }
    Btn { visible: em.value > 0.01 && !root.locked; scale: em.value; x: 4; y: 4; size: 28; icon: "minus"; look: "solid"; onClicked: Widgets.remove([root.wid]) }
    Btn { visible: em.value > 0.01 && root.locked; scale: em.value; x: 4; y: 4; size: 28; icon: "lock"; look: "solid"; onClicked: Widgets.lock([root.wid]) }
    Btn { visible: em.value > 0.01; scale: em.value; anchors.right: parent.right; anchors.rightMargin: 4; y: 4; size: 28; icon: "settings"; look: "solid"; onClicked: root.options() }
}
