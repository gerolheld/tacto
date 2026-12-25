import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../../core/fuzzy.js" as Fuzzy

// История буфера. Enter копирует, Delete или бросок вбок убирает запись.
Overlay {
    id: root
    name: "clip"; shade: 0.55
    onOpenChanged: if (open) Clip.refresh()
    content: Component {
        Item {
            id: page
            property string q: ""
            property string kind: "all"
            property int sel: 0
            property int ready: 9
            readonly property var hits: Clip.items.filter(i => kind === "all" || (kind === "text" ? i.kind !== "image" && i.kind !== "link" : i.kind === kind)).filter(i => !q || Fuzzy.score(q, [[i.text, 1]]) > 0 || i.text.toLowerCase().includes(q.toLowerCase()))
            function forceActiveFocus() { field.focusInput(); }
            function use(i) { const it = hits[i]; if (!it) { field.shake(); return; } Clip.copy(it); Sfx.play("release"); Ctl.close("clip"); }
            function step(d) { const n = sel + d; if (n < 0 || n >= hits.length) { Sfx.play("stop"); mark.kick(d * 400); return; } sel = n; Sfx.play("tick"); Qt.callLater(show); }
            function show() { const r = rep.itemAt(sel); if (r) list.reveal(r, 6); }
            onQChanged: { sel = 0; list.scrollTo(0); }
            onKindChanged: { sel = 0; list.scrollTo(0); }
            onHitsChanged: sel = Math.max(0, Math.min(sel, hits.length - 1))
            Timer { running: true; interval: Motion.ms(380); onTriggered: page.ready = 60 }
            Connections { target: list; function onPosChanged() { if (list.pos > list.maxY - 500 && page.ready < page.hits.length) page.ready += 40; } }
            Card {
                id: card
                width: 560; height: Math.min(680, page.height - 120); radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                anchors.horizontalCenter: parent.horizontalCenter; y: (page.height - height) / 2 + (1 - root.k) * 90
                opacity: Math.max(0, Math.min(1, root.k * 1.6)); scale: 0.88 + 0.12 * root.k; transformOrigin: Item.Bottom
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Field {
                    id: field
                    x: Theme.s; y: Theme.s; width: parent.width - Theme.s * 2; thick: 52; icon: "clipboard"; hint: L.t("Найти в буфере"); ownEscape: true
                    onEdited: t => page.q = t
                    onAccepted: page.use(page.sel)
                    onCanceled: if (page.q) { text = ""; page.q = ""; } else Ctl.close("clip")
                    input.Keys.onDownPressed: page.step(1)
                    input.Keys.onUpPressed: page.step(-1)
                    input.Keys.onDeletePressed: e => { if (page.q && field.input.cursorPosition < page.q.length) { e.accepted = false; return; } const r = rep.itemAt(page.sel) as Swipe; if (r) r.leave(1); }
                }
                Row {
                    id: tabs
                    x: Theme.m; y: 52 + Theme.s * 2; spacing: Theme.s
                    Choice { thick: 34; options: [["all", L.t("Всё")], ["text", L.t("Текст")], ["image", L.t("Картинки")], ["link", L.t("Ссылки")]]; value: page.kind; onPicked: v => page.kind = v }
                }
                Hold { anchors.right: parent.right; anchors.rightMargin: Theme.m; y: tabs.y; size: 34; icon: "trash"; text: L.t("Держи, чтобы очистить"); visible: Clip.items.length > 0; onDone: Clip.wipe() }
                Scroller {
                    id: list
                    x: Theme.s; y: tabs.y + 34 + Theme.s; width: parent.width - Theme.s * 2; height: parent.height - y - Theme.s; contentHeight: col.height
                    Rectangle {
                        id: hl
                        readonly property Item it: rep.count > page.sel ? rep.itemAt(page.sel) : null
                        visible: !!it; width: list.width; radius: Theme.radiusM; color: Theme.solid; y: mark.value; height: mh.value
                        Spring { id: mark; kind: Motion.snap; to: hl.it?.y ?? 0; eps: 0.05 }
                        Spring { id: mh; kind: Motion.snap; to: hl.it?.height ?? 48; eps: 0.05 }
                    }
                    Column {
                        id: col
                        width: list.width; spacing: 3
                        move: Transition { NumberAnimation { properties: "y"; duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
                        Repeater {
                            id: rep
                            model: ScriptModel { values: page.hits.slice(0, page.ready); objectProp: "id" }
                            Swipe {
                                id: row
                                required property var modelData
                                required property int index
                                readonly property bool on: index === page.sel
                                readonly property color ink: on ? Theme.inkSolid : Theme.text
                                width: list.width; height: modelData.img ? 112 : Math.min(76, 24 + tx.implicitHeight)
                                Component.onCompleted: Clip.need(modelData)
                                onTapped: page.use(index)
                                onSwiped: Clip.remove(modelData)
                                onHoveredChanged: if (hovered && !Ui.keyboard) page.sel = index
                                Icon { visible: row.modelData.kind !== "color"; x: 14; anchors.verticalCenter: parent.verticalCenter; name: row.modelData.kind; size: 20; color: row.ink }
                                Rectangle { visible: row.modelData.kind === "color"; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; radius: Theme.pill(24); color: visible ? row.modelData.text : Theme.clear; border.width: Theme.lineW; border.color: Theme.line }
                                Txt { id: tx; visible: !row.modelData.img; x: 48; width: row.width - x - 40; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text; color: row.ink; wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText }
                                Photo { visible: row.modelData.img; x: 48; y: 8; height: 96; width: Math.min(300, height * row.modelData.w / Math.max(1, row.modelData.h)); radius: Theme.radiusM * 0.7; source: Clip.pics[row.modelData.id] ? "file://" + Clip.pics[row.modelData.id] : ""; fill: Image.PreserveAspectFit }
                                Txt { visible: row.modelData.img; anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text; color: row.ink; opacity: 0.7; font.pixelSize: Theme.tS }
                                Btn { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; size: 28; icon: "close"; look: "ghost"; ink: row.ink; visible: row.on; onClicked: row.leave(1) }
                            }
                        }
                    }
                }
                Column { visible: page.hits.length === 0; anchors.centerIn: parent; spacing: Theme.m; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "clipboard"; size: 40 } Txt { text: page.q ? L.t("Ничего не нашлось") : L.t("Буфер пуст"); dim: true } }
            }
        }
    }
}
