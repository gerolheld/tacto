import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Лаунчер: одна строка для программ, окон, команд, настроек и счёта.
Overlay {
    id: root
    name: "launcher"; shade: 0.55
    content: Component {
        Item {
            id: page
            property string q: Ctl.mode
            property int sel: 0
            property int ready: Settings.v.launcher_rows + 1   // остальные строки создаются после появления
            Timer { running: true; interval: Motion.ms(450); onTriggered: page.ready = 40 }
            // Поиск в Spotify работает только после входа, ответ приходит чуть позже остальных строк
            readonly property var songs: Spotify.linked && Spotify.asked === q.trim() ? Spotify.found.map((t, i) => ({ id: "sp:" + t.uri, kind: "Spotify", title: t.name, sub: t.sub, icon: "note", image: t.pic, s: 30 - i, run: () => Spotify.play(t.uri) })) : []
            readonly property var all: Launch.find(q).concat(songs)
            readonly property int rowH: 54
            readonly property int rows: Math.min(Settings.v.launcher_rows, all.length)
            function forceActiveFocus() { field.focusInput(); }
            function go(i) { const r = all[i]; if (!r) { field.shake(); return; } if (!r.keep) Ctl.close("launcher"); r.run(); }
            function step(d) { if (!all.length) return; const n = sel + d; if (n < 0 || n >= all.length) { mark.kick(d * 500); Sfx.play("stop"); return; } sel = n; Sfx.play("tick"); keep(); }
            function keep() { const y = sel * rowH; if (y < list.target) list.scrollTo(y); else if (y + rowH > list.target + list.height) list.scrollTo(y + rowH - list.height); }
            onQChanged: { sel = 0; list.scrollTo(0, true); }
            Card {
                id: card
                readonly property real want: 56 + Theme.s * 2 + (page.rows ? page.rows * page.rowH + Theme.s : page.q ? 86 : 0)
                width: Settings.v.launcher_width; height: hh.value; radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; clip: true
                anchors.horizontalCenter: parent.horizontalCenter
                y: page.height * 0.19 + (1 - root.k) * 70
                opacity: Math.max(0, Math.min(1, root.k * 1.6)); scale: 0.88 + 0.12 * root.k; transformOrigin: Item.Top
                Spring { id: hh; to: card.want; eps: 0.1; Component.onCompleted: start(72) }
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Field {
                    id: field
                    x: Theme.s; y: Theme.s; width: parent.width - Theme.s * 2; thick: 56; icon: page.q.startsWith(Launch.prefix) ? "terminal" : "search"; hint: L.t("Программа, окно, настройка или 12*7"); text: Ctl.mode; color: Theme.card
                    onEdited: t => { page.q = t; Spotify.search(t.trim().startsWith(Launch.prefix) ? "" : t.trim()); }
                    onAccepted: page.go(page.sel)
                    input.font.pixelSize: Theme.tL
                    input.Keys.onDownPressed: page.step(1)
                    input.Keys.onUpPressed: page.step(-1)
                    input.Keys.onTabPressed: page.step(1)
                    input.Keys.onBacktabPressed: page.step(-1)
                    ownEscape: true; onCanceled: if (page.q) { field.text = ""; page.q = ""; } else Ctl.close("launcher")
                    input.Keys.onPressed: e => { if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) { page.sel = Math.max(0, Math.min(page.all.length - 1, page.sel + (e.key === Qt.Key_PageDown ? page.rows : -page.rows))); page.keep(); e.accepted = true; } }
                }
                Scroller {
                    id: list
                    x: Theme.s; y: 56 + Theme.s * 2; width: parent.width - Theme.s * 2; height: page.rows * page.rowH; contentHeight: page.all.length * page.rowH; speed: page.rowH * 1.5
                    Rectangle {
                        width: list.width; radius: Theme.radiusL * 0.8; color: Theme.solid; visible: page.all.length > 0
                        readonly property real st: Math.min(24, Math.abs(mark.velocity) * 0.012)
                        y: mark.value + 1 - st / 2; height: page.rowH - 2 + st
                        Spring { id: mark; kind: Motion.snap; to: page.sel * page.rowH; eps: 0.05 }
                    }
                    Repeater {
                        model: ScriptModel { values: page.all.slice(0, page.ready).map(r => r.id) }
                        Item {
                            id: row
                            required property string modelData
                            required property int index
                            readonly property var r: page.all[index]?.id === modelData ? page.all[index] : page.all.find(x => x.id === modelData) ?? null
                            readonly property bool on: page.sel === index
                            readonly property color ink: on ? Theme.inkSolid : Theme.text
                            width: list.width; height: page.rowH; y: yy.value; opacity: Math.max(0, Math.min(1, born.value))
                            visible: y + height > list.pos - 60 && y < list.pos + list.height + 60
                            Spring { id: yy; to: row.index * page.rowH; eps: 0.1; Component.onCompleted: start(row.index * page.rowH + 22) }
                            Spring { id: born; kind: Motion.space; to: 0; eps: 0.004; Component.onCompleted: start(0) }
                            Timer { running: true; interval: Math.max(1, Math.min(8, row.index) * Motion.ms(Motion.staggerMs * 0.7)); onTriggered: born.to = 1 }
                            TactileSurface {
                                anchors.fill: parent; anchors.margins: 1; radius: Theme.radiusL * 0.8; color: Theme.clear; hoverColor: row.on ? Theme.clear : Theme.alpha(Theme.text, 0.05); downColor: hoverColor; focusable: false; magnet: 0.3; rippleColor: row.ink
                                onClicked: { page.sel = row.index; page.go(row.index); }
                                Item {
                                    x: Theme.m; width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter
                                    Image { id: im; anchors.fill: parent; source: born.to === 1 ? row.r?.image ?? "" : ""; sourceSize: Qt.size(64, 64); visible: status === Image.Ready; scale: row.on ? 1.12 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                                    Icon { anchors.centerIn: parent; visible: !im.visible; name: row.r?.icon ?? ""; size: 24; color: row.ink }
                                }
                                Column {
                                    x: 60; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 - kind.width - Theme.l * 2
                                    Txt { width: parent.width; text: row.r?.title ?? ""; strong: true; color: row.ink; kind: row.r?.calc ? "mono" : "ui"; font.pixelSize: row.r?.calc ? Theme.tL : Theme.tM }
                                    Txt { width: parent.width; visible: text !== "" && !row.r?.calc; text: row.r?.sub ?? ""; font.pixelSize: Theme.tS; color: row.on ? Theme.alpha(Theme.inkSolid, 0.65) : Theme.text2 }
                                }
                                Txt { id: kind; anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; text: row.r?.kind ?? ""; font.pixelSize: Theme.tS; color: row.on ? Theme.alpha(Theme.inkSolid, 0.6) : Theme.text3 }
                            }
                        }
                    }
                }
                Column {
                    y: 56 + Theme.s * 2; width: parent.width; spacing: 4; opacity: page.q && !page.all.length ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 14; text: L.t("Ничего не нашлось"); strong: true }
                    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: L.t("Команды начинаются со знака ") + Launch.prefix; dim: true; font.pixelSize: Theme.tS }
                }
            }
        }
    }
}
