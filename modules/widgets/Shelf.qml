import QtQuick
import qs.core
import qs.ui
import qs.services

// Кнопки правки: сверху плотность, отмена и раскладки. Снизу язычок, за него выдвигается полка со всеми виджетами.
// Верхний ряд можно утащить за ручку. Пока несут виджет, уходят оба: под ними тоже сетка.
Item {
    id: root
    property var win
    property real k: 0
    property var desk                // сетка стола: на неё вытаскивают виджет
    property bool more: false        // полка выдвинута
    property real pull: -1           // за язычок тянут: докуда вытянули, 0..1
    function shut() { if (more) { more = false; Sfx.play("close"); } }
    Connections { target: Widgets; function onPickedChanged() { if (Widgets.picked.length && !root.carrying) root.shut(); } }
    property bool carrying: false    // виджет тянут с полки
    Spring { id: calm; to: root.win.busy ? 0 : 1; eps: 0.004 }
    Spring { id: low; to: root.pull >= 0 ? root.pull : root.more ? 1 : 0; eps: 0.002 }
    readonly property real vis: k * Math.max(0, calm.value)
    readonly property real foot: Math.max(Place.bottom_, win.dock)
    property bool sets: false        // открыт ряд с раскладками
    onKChanged: if (k < 0.01) { sets = false; more = false; }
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
            Btn { icon: "plus"; text: L.t("Виджеты"); look: root.more ? "solid" : "plain"; onClicked: { if (!root.more) Widgets.picked = []; root.more = !root.more; Sfx.play(root.more ? "open" : "close"); } }
            Btn { icon: "brush"; text: L.t("Собрать свой"); onClicked: { root.shut(); Ctl.open("craft", ""); } }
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
            Repeater { model: Widgets.sets; SetBtn { required property var modelData; name: modelData.n; now: Widgets.current === modelData.n; onUse: Widgets.use(modelData.n); onForget: Widgets.forget(modelData.n) } }
            Item {
                height: 38; width: nw.value; clip: true
                Spring { id: nw; kind: Motion.snap; to: root.win.naming ? 210 : 38; eps: 0.2; Component.onCompleted: jump(38) }
                Btn { visible: !root.win.naming; icon: "plus"; onClicked: { root.win.naming = true; nf.focusInput(); } }
                Field { id: nf; visible: root.win.naming; width: 210; thick: 38; hint: L.t("Название раскладки"); ownEscape: true; onCanceled: { root.win.naming = false; } onAccepted: t => { Widgets.keepAs(t); text = ""; root.win.naming = false; } }
            }
        }
    }
    Sole { under: shelf; visible: Theme.coat > 0.01 && root.vis > 0.01 }
    Tray { // полка. Закрыта: один язычок. Растёт из него же, поэтому на середине её можно схватить и вернуть
        id: shelf
        readonly property int n: Object.keys(Widgets.types).length
        readonly property real cw: 138
        readonly property real ch: 112
        readonly property int cols: Math.max(2, Math.min(9, Math.floor((root.width - 200 + Theme.s) / (cw + Theme.s))))
        readonly property real fullW: cols * (cw + Theme.s) - Theme.s + Theme.l * 2
        readonly property real need: Math.ceil(n / cols) * (ch + Theme.s) - Theme.s
        readonly property real body: Math.min(need, root.height * 0.56)
        readonly property real tab: 46
        readonly property real q: Math.max(0, low.value)
        // Мышь держит карточка на полке, поэтому пока виджет несут, полка прозрачна, но на месте
        visible: root.k > 0.01; opacity: root.vis < 0.01 ? 0 : Math.min(1, root.vis * 1.3); clip: true
        width: tb.width + 24 + (fullW - tb.width - 24) * Math.min(1.02, q); height: tab + (body + Theme.l) * q
        x: root.mid - width / 2; y: root.height - root.foot - Theme.m - height + (tab + Theme.m + 20) * (1 - root.vis)
        Item {
            id: handle
            width: parent.width; height: shelf.tab
            Row {
                id: tb
                anchors.centerIn: parent; spacing: Theme.s; leftPadding: Theme.m; rightPadding: Theme.m
                Icon { anchors.verticalCenter: parent.verticalCenter; name: "plus"; size: 18; rotation: 45 * shelf.q; accent: false; color: Theme.text }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Виджеты"); font.pixelSize: Theme.tM }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: shelf.n; dim: true; font.pixelSize: Theme.tS }
            }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 5; height: 3; radius: 1.5; width: 34 + 16 * hand.k; color: Theme.mix(Theme.line, Theme.text, 0.25 + 0.5 * hand.k) }
            MouseArea { // щёлкнуть или потянуть: полка идёт за рукой, а бросок доводит её до конца
                id: hand
                property real k: hk.value
                property real from: 0
                property real base: 0
                property real vel: 0
                property real last: 0
                property bool moved: false
                Spring { id: hk; kind: Motion.snap; to: hand.containsMouse || hand.pressed ? 1 : 0; eps: 0.01 }
                anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                onPressed: e => { from = last = mapToItem(root, e.x, e.y).y; base = low.value; moved = false; vel = 0; Sfx.play("press"); }
                onPositionChanged: e => {
                    if (!pressed) return; const y = mapToItem(root, e.x, e.y).y; if (!moved && Math.abs(y - from) < 6) return; moved = true;
                    vel = vel * 0.5 + (last - y) * 0.5; last = y; root.pull = Math.max(0, Math.min(1, base + (from - y) / shelf.body)); low.jump(root.pull);
                }
                onReleased: {
                    const was = root.more; if (!moved) root.more = !root.more; else root.more = Math.abs(vel) > 3 ? vel > 0 : root.pull > 0.4;
                    root.pull = -1; Sfx.play(root.more === was ? "release" : root.more ? "open" : "close");
                }
                onCanceled: root.pull = -1
            }
        }
        Scroller {
            id: sc
            x: (parent.width - width) / 2; y: shelf.tab; width: shelf.fullW - Theme.l * 2; height: shelf.body; contentHeight: shelf.need; opacity: Math.max(0, Math.min(1, shelf.q * 1.6 - 0.4)); visible: shelf.q > 0.01 || root.carrying
            // Виджеты для показа собираются понемногу, пока полка закрыта, чтобы выдвигалась она без рывка
            Loader {
                active: root.k > 0.5 || root.carrying; asynchronous: true; width: parent.width; height: shelf.need
                sourceComponent: Item {
                    Repeater {
                        model: Object.keys(Widgets.types)
                        TactileSurface {
                            id: chip
                            required property string modelData
                            required property int index
                            property bool gone: false
                            property point from
                            x: index % shelf.cols * (shelf.cw + Theme.s); y: Math.floor(index / shelf.cols) * (shelf.ch + Theme.s)
                            width: shelf.cw; height: shelf.ch; radius: Theme.radiusM; color: Theme.raised; interactive: shelf.q > 0.5 || gone
                            onClicked: { if (gone) return; if (modelData === "own") { root.shut(); Ctl.open("craft", ""); return; } if (Widgets.add(modelData)) Sfx.play("drop"); else { Sfx.play("error"); chip.kick(14); } }
                            Component.onCompleted: mouse.preventStealing = true
                            Connections {
                                target: chip.mouse
                                function onPressed(e) { chip.gone = false; chip.from = chip.mouse.mapToItem(root, e.x, e.y); }
                                function onPositionChanged(e) {
                                    if (!(chip.mouse.pressedButtons & Qt.LeftButton)) return; const p = chip.mouse.mapToItem(root.desk, e.x, e.y);
                                    if (root.carrying) { root.desk.carry(p); return; }
                                    const s = chip.mouse.mapToItem(root, e.x, e.y); if (chip.gone || Math.hypot(s.x - chip.from.x, s.y - chip.from.y) < 8) return;
                                    chip.gone = true; root.carrying = true; if (root.desk.fetch(chip.modelData, p)) root.more = false; else { root.carrying = false; Sfx.play("error"); chip.kick(14); }
                                }
                                function onReleased() { if (root.carrying) { root.carrying = false; root.desk.drop(); } }
                                function onCanceled() { if (root.carrying) { root.carrying = false; root.desk.drop(); } }
                            }
                            Look { x: 10; y: 10; width: parent.width - 20; height: parent.height - 40; type: chip.modelData; lively: chip.hovered && root.more }
                            Txt { width: parent.width - 12; x: 6; y: parent.height - 24; horizontalAlignment: Text.AlignHCenter; text: Widgets.types[chip.modelData]?.name ?? ""; font.pixelSize: Theme.tXs; dim: true }
                        }
                    }
                }
            }
        }
    }
    Rectangle { // подсказка. На своей подложке: под ней любой фон
        x: root.mid - width / 2; y: shelf.y - height - Theme.s; width: tip.implicitWidth + 24; height: 26; radius: Theme.pill(26); color: Theme.alpha(Theme.panel, 0.82); opacity: root.vis
        Txt { id: tip; anchors.centerIn: parent; color: Theme.text2; font.pixelSize: Theme.tS; text: Widgets.bad ? L.t("Здесь не хватает места") : root.more ? L.t("Щёлкни, и виджет встанет сам, или вытащи его мышью на место") : Widgets.picked.length ? L.t("Стрелки двигают, Shift и стрелки меняют размер, L закрепляет, Delete убирает") : L.t("Щёлкни виджет или обведи несколько рамкой. Ctrl+Z отменяет") }
    }
}
