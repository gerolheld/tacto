import QtQuick
import qs.core
import qs.ui
import qs.services

// Эмодзи: поиск по-русски, стрелки, Enter вставляет, Shift+Enter только копирует.
Overlay {
    id: root
    name: "emoji"; shade: 0.5
    content: Component {
        Item {
            id: page
            property string q: ""
            property int tab: Emoji.recent.length ? -1 : 0
            property int sel: 0
            readonly property var list: q ? Emoji.find(q) : tab < 0 ? Emoji.recent : Emoji.groups[tab]?.l ?? []
            readonly property var cur: list[sel] ?? null
            readonly property int cols: 9
            function forceActiveFocus() { field.focusInput(); }
            function use(i, type) { const e = list[i]; if (!e) { field.shake(); return; } Sfx.play("release"); Ctl.close("emoji"); Emoji.use(e, type); }
            function step(d) { const n = sel + d; if (n < 0 || n >= list.length) { Sfx.play("stop"); return; } sel = n; Sfx.play("tick"); grid.positionViewAtIndex(n, GridView.Contain); }
            onListChanged: { sel = 0; grid.positionViewAtBeginning(); }
            Card {
                width: 516; height: 560; radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                anchors.horizontalCenter: parent.horizontalCenter; y: (page.height - height) / 2 + (1 - root.k) * 90
                opacity: Math.max(0, Math.min(1, root.k * 1.6)); scale: 0.86 + 0.14 * root.k; transformOrigin: Item.Bottom
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Field {
                    id: field
                    x: Theme.s; y: Theme.s; width: parent.width - Theme.s * 2; thick: 52; icon: "emoji"; hint: L.t("Кот, сердце, огонь"); ownEscape: true
                    onEdited: t => page.q = t
                    onCanceled: if (page.q) { text = ""; page.q = ""; } else Ctl.close("emoji")
                    input.Keys.onDownPressed: page.step(page.cols)
                    input.Keys.onUpPressed: page.step(-page.cols)
                    input.Keys.onPressed: e => {
                        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { page.use(page.sel, !(e.modifiers & Qt.ShiftModifier)); e.accepted = true; }
                        else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { const n = Emoji.groups.length, d = e.key === Qt.Key_Tab ? 1 : -1; page.tab = page.tab + d >= n ? 0 : page.tab + d < 0 ? (d < 0 ? n - 1 : 0) : page.tab + d; e.accepted = true; }
                        else if (e.key === Qt.Key_Right && field.input.cursorPosition === field.text.length) { page.step(1); e.accepted = true; }
                        else if (e.key === Qt.Key_Left && (!field.text || page.sel > 0)) { page.step(-1); e.accepted = true; }
                    }
                }
                Row {
                    id: tabs
                    x: Theme.m; y: 52 + Theme.s * 2; spacing: 4; opacity: page.q ? 0.35 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
                    Repeater { model: [{ n: L.t("Недавние"), i: "clock", k: -1 }].concat(Emoji.groups.map((g, i) => ({ n: L.t(g.n), i: g.i, k: i }))); Btn { required property var modelData; icon: modelData.i; size: 40; look: !page.q && page.tab === modelData.k ? "solid" : "ghost"; onClicked: { field.text = ""; page.q = ""; page.tab = modelData.k; field.focusInput(); } } }
                }
                GridView {
                    id: grid
                    x: Theme.m; y: tabs.y + 40 + Theme.s; width: 54 * page.cols; height: parent.height - y - 62; clip: true
                    cellWidth: 54; cellHeight: 54; model: page.list; boundsBehavior: Flickable.DragAndOvershootBounds; cacheBuffer: 200
                    delegate: Item {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool on: index === page.sel
                        width: 54; height: 54
                        TactileSurface {
                            anchors.fill: parent; anchors.margins: 3; radius: Theme.radiusM; color: cell.on ? Theme.control : Theme.clear
                            onClicked: page.use(cell.index, true); onHoveredChanged: if (hovered) page.sel = cell.index
                            Text { anchors.centerIn: parent; text: cell.modelData[0]; font.pixelSize: 26; scale: cell.on ? 1.18 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                        }
                    }
                }
                Txt { visible: page.list.length === 0; anchors.centerIn: parent; text: page.q ? L.t("Такого нет") : L.t("Тут появятся недавние"); dim: true }
                Row { x: Theme.l; height: 46; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; spacing: Theme.m; visible: !!page.cur
                    Text { anchors.verticalCenter: parent.verticalCenter; text: page.cur?.[0] ?? ""; font.pixelSize: 30 }
                    SwapTxt { anchors.verticalCenter: parent.verticalCenter; width: 400; height: 22; text: L.cap(page.cur?.[1] ?? ""); dim: true } }
            }
        }
    }
}
