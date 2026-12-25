import QtQuick
import qs.core
import qs.ui
import qs.services

// Кнопки правки: сверху плотность, отмена и раскладки, снизу новые виджеты. Верхний ряд можно утащить за ручку, нижний
// свернуть, а пока несут виджет, уходят оба: под ними тоже сетка.
Item {
    id: root
    property var win
    property real k: 0
    property bool more: true         // нижний ряд развёрнут
    Spring { id: calm; to: root.win.busy ? 0 : 1; eps: 0.004 }
    Spring { id: low; to: root.more ? 1 : 0; eps: 0.004 }
    readonly property real vis: k * Math.max(0, calm.value)
    readonly property real foot: Math.max(Place.bottom_, win.dock)
    property bool sets: false        // открыт ряд с раскладками
    onKChanged: if (k < 0.01) sets = false
    Spring { id: open; to: root.sets ? 1 : 0; eps: 0.004 }
    readonly property real mid: Place.left_ + (width - Place.left_ - Place.right_) / 2
    anchors.fill: parent; visible: k > 0.01
    component Tray: Card { opacity: Math.min(1, root.vis * 1.3); visible: opacity > 0.01; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; radius: Theme.radiusXl; MouseArea { anchors.fill: parent } }
    Tray {
        id: head
        property real dx: 0
        property real dy: 0
        readonly property real bx: root.mid - width / 2
        readonly property real by: Place.top_ + Theme.m
        width: tr.implicitWidth + Theme.m * 2; height: 60; x: bx + dx; y: by + dy - (dy > 200 ? 0 : (height + 40) * (1 - root.vis))
        Row {
            id: tr
            x: Theme.m; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
            Item {
                width: 26; height: 38
                Icon { anchors.centerIn: parent; name: "grip"; size: 18; color: Theme.text2 }
                MouseArea {
                    property point from
                    anchors.fill: parent; anchors.margins: -6; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: e => { from = mapToItem(root, e.x, e.y); from.x -= head.dx; from.y -= head.dy; Sfx.play("lift"); }
                    onPositionChanged: e => { const q = mapToItem(root, e.x, e.y); head.dx = Math.max(-head.bx, Math.min(root.width - head.width - head.bx, q.x - from.x)); head.dy = Math.max(-head.by, Math.min(root.height - head.height - head.by, q.y - from.y)); }
                    onReleased: Sfx.play("drop")
                    onDoubleClicked: { head.dx = 0; head.dy = 0; }
                }
            }
            Btn { icon: "plus"; text: L.t("Виджеты"); look: root.more ? "solid" : "plain"; onClicked: { root.more = !root.more; Sfx.play(root.more ? "open" : "close"); } }
            Choice { thick: 38; options: [["1", L.t("Крупная")], ["2", L.t("Средняя")], ["4", L.t("Мелкая")]]; value: Settings.v.widgets_density; onPicked: v => Settings.set("widgets.density", v) }
            Btn { icon: "undo"; enabled: Widgets.past.length > 0; opacity: enabled ? 1 : 0.35; onClicked: Widgets.undo() }
            Btn { icon: "undo"; enabled: Widgets.future.length > 0; opacity: enabled ? 1 : 0.35; transform: Scale { origin.x: 19; xScale: -1 } onClicked: Widgets.redo() }
            Btn { icon: Widgets.picked.length && Widgets.picked.every(id => Widgets.get(id)?.lock) ? "unlock" : "lock"; enabled: Widgets.picked.length > 0; opacity: enabled ? 1 : 0.35; onClicked: Widgets.lock(Widgets.picked) }
            Rectangle { width: Theme.lineW; height: 26; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }
            Btn { icon: "tiles"; text: L.t("Раскладки"); look: root.sets ? "solid" : "plain"; onClicked: { root.sets = !root.sets; Sfx.play(root.sets ? "open" : "close"); } }
            Btn { icon: "check"; text: L.t("Готово"); look: "accent"; onClicked: Ctl.editWidgets = false }
        }
    }
    Tray { // готовые, потом свои. Правой кнопкой своя удаляется
        visible: open.value > 0.01; opacity: Math.min(1, open.value * 1.3) * root.vis; width: pr.implicitWidth + Theme.m * 2; height: 60; x: Math.max(0, Math.min(root.width - width, head.x + (head.width - width) / 2)); y: head.y + (head.y > root.height / 2 ? -(60 + Theme.s) + 40 * (1 - open.value) : 60 + Theme.s - 40 * (1 - open.value)); scale: 0.92 + 0.08 * open.value
        Row {
            id: pr
            x: Theme.m; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
            Repeater { model: Widgets.ready; Btn { required property var modelData; text: L.t(modelData.n); look: Widgets.worn === modelData.n && Widgets.current === "" ? "solid" : "plain"; onClicked: { Widgets.apply(modelData.n); Sfx.play("drop"); } } }
            Rectangle { visible: Widgets.sets.length > 0; width: Theme.lineW; height: 26; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }
            Repeater { model: Widgets.sets; Btn { required property var modelData; text: L.t(modelData.n); look: Widgets.current === modelData.n ? "solid" : "plain"; onClicked: Widgets.use(modelData.n); onSecondary: Widgets.forget(modelData.n) } }
            Item {
                height: 38; width: nw.value; clip: true
                Spring { id: nw; kind: Motion.snap; to: root.win.naming ? 210 : 38; eps: 0.2; Component.onCompleted: jump(38) }
                Btn { visible: !root.win.naming; icon: "plus"; onClicked: { root.win.naming = true; nf.focusInput(); } }
                Field { id: nf; visible: root.win.naming; width: 210; thick: 38; hint: L.t("Название раскладки"); ownEscape: true; onCanceled: { root.win.naming = false; } onAccepted: t => { Widgets.keepAs(t); text = ""; root.win.naming = false; } }
            }
        }
    }
    Tray { // что поставить: каждый виджет в уменьшенном виде, под курсором оживает. Листается колесом
        id: shelf
        visible: opacity > 0.01 && low.value > 0.01; opacity: Math.min(1, root.vis * 1.3 * low.value)
        width: Math.min(root.width - 160, sr.implicitWidth + Theme.m * 2); height: 152; x: root.mid - width / 2; y: root.height - root.foot - (height + Theme.m) * Math.min(root.vis, Math.max(0, low.value))
        Flickable {
            id: fl
            anchors.fill: parent; anchors.margins: Theme.m; contentWidth: sr.implicitWidth; clip: true; boundsBehavior: Flickable.StopAtBounds; flickableDirection: Flickable.HorizontalFlick
            Behavior on contentX { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
            WheelHandler { onWheel: e => fl.contentX = Math.max(0, Math.min(fl.contentWidth - fl.width, fl.contentX - (e.angleDelta.y || e.angleDelta.x) * 1.6)) }
            Row {
                id: sr
                spacing: Theme.s
                Repeater {
                    model: root.k > 0.01 ? Object.keys(Widgets.types) : []
                    TactileSurface {
                        id: chip
                        required property string modelData
                        width: 138; height: fl.height; radius: Theme.radiusM; color: Theme.raised
                        onClicked: if (Widgets.add(modelData)) Sfx.play("drop"); else { Sfx.play("error"); chip.kick(14); }
                        Look { x: 10; y: 10; width: parent.width - 20; height: parent.height - 40; type: chip.modelData; lively: chip.hovered }
                        Txt { width: parent.width - 12; x: 6; y: parent.height - 24; horizontalAlignment: Text.AlignHCenter; text: Widgets.types[chip.modelData]?.name ?? ""; font.pixelSize: Theme.tXs; dim: true }
                    }
                }
            }
        }
    }
    Txt { x: root.mid - width / 2; y: root.height - root.foot - (152 + Theme.m) * Math.max(0, low.value) - 30; opacity: root.vis * 0.8; dim: true; font.pixelSize: Theme.tS; text: Widgets.bad ? L.t("Здесь не хватает места") : Widgets.picked.length ? L.t("Стрелки двигают, Shift и стрелки меняют размер, L закрепляет, Delete убирает") : L.t("Щёлкни виджет или обведи несколько рамкой. Ctrl+Z отменяет") }
}
