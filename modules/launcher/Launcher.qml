import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../../core/phys.js" as Phys

// Лаунчер: одна строка для программ, окон, команд, настроек и счёта. Tab листает группы,
// стрелка вправо открывает действия строки, Ctrl+P закрепляет.
Overlay {
    id: root
    name: "launcher"; shade: 0.55
    content: Component {
        Item {
            id: page
            property string q: Ctl.mode
            property string tab: "all"
            property var sub: null           // строка, чьи действия открыты
            property int sel: 0
            readonly property bool cmds: q.trim().startsWith(Launch.prefix)
            readonly property string group: cmds ? "cmd" : tab
            readonly property bool idle: q.trim() === "" && !sub

            // Поиск в Spotify работает только после входа, ответ приходит чуть позже остальных строк
            readonly property var songs: Spotify.linked && Spotify.asked === q.trim() ? Spotify.found.map((t, i) => ({ id: "sp:" + t.uri, kind: "Spotify", title: t.name, sub: t.sub, icon: "note", image: t.pic, s: 30 - i, g: "song", run: () => Spotify.play(t.uri) })) : []
            property var pins: Launch.pins   // пока закреплённое несут, здесь новый порядок
            property string held: ""
            function ask() { return q + "\n" + tab + "\n" + (sub?.id ?? ""); }
            readonly property var live: sub ? Launch.acts(sub) : Launch.list(q, group, pins, songs)
            onLiveChanged: if (Ctl.panel === "launcher") take()      // при уходе список стоит, иначе запуск перетасует его на глазах

            // Список и место каждой строки: заголовок ниже обычной строки, лучший результат выше
            property var all: []
            property var tops: [0]
            property var where: ({})
            property string asked: ""
            readonly property int rowH: 54
            function tall(r) { return r.head ? 32 : r.big ? 76 : rowH; }
            function take() {
                const was = all[sel]?.id, fresh = asked !== ask(), t = [0], w = {};
                live.forEach((r, i) => { t.push(t[i] + tall(r)); w[r.id] = i; });
                asked = ask(); tops = t; where = w; all = live;
                if (fresh) { sel = first(0, 1); list.scrollTo(0, true); } else sel = w[was] ?? first(Math.min(sel, live.length - 1), 1);
            }
            function first(i, d) { while (all[i]?.head) i += d; return Math.max(0, i); }
            Component.onCompleted: take()

            function forceActiveFocus() { field.focusInput(); }
            function go(i) {
                const r = all[i]; if (!r || r.head) { field.shake(); return; }
                const stay = r.keep; if (!stay) Ctl.close("launcher");
                if (sub) { const back = sub.id; r.run(); if (stay) leave(back); } else Launch.go(r);
            }
            function step(d) {
                const n = first(sel + d, d < 0 ? -1 : 1);
                if (!all[n] || all[n].head || n === sel) { mark.kick(d * 500); if (d < 0) list.scrollTo(0); Sfx.play("stop"); return; }
                sel = n; Sfx.play("tick"); keep();
            }
            function leap(d) { let n = Phys.clamp(sel + d * Settings.v.launcher_rows, 0, all.length - 1); n = all[n]?.head ? n + 1 : n; if (all[n]) { sel = n; keep(); } }
            function keep() { const y = sel <= 1 ? 0 : tops[sel]; if (y < list.target) list.scrollTo(y); else if (tops[sel + 1] > list.target + list.height) list.scrollTo(tops[sel + 1] - list.height); }
            function turn(d) {
                if (sub) leave();
                if (cmds) { field.text = q.trim().slice(Launch.prefix.length).trim(); tab = "cmd"; q = field.text; }
                const n = Launch.groups.length, i = Launch.groups.findIndex(g => g[0] === tab); tab = Launch.groups[(i + d + n) % n][0]; Sfx.play("tick");
            }
            function enter(i) { const r = all[i]; if (sub || !r?.more) return false; sel = i; sub = r; Sfx.play("open"); return true; }
            function leave(id) { const back = id ?? sub?.id; sub = null; if (where[back] !== undefined) { sel = where[back]; keep(); } Sfx.play("close"); }
            function pin(r) { if (Launch.canPin(r)) Launch.pin(r.id); else field.shake(); }

            Sole { under: card }
            Card {
                id: card
                readonly property real top_: 56 + Theme.s * 2 + 38 + Theme.s
                readonly property real rows: Math.min(Settings.v.launcher_rows * page.rowH, page.tops[page.tops.length - 1])
                readonly property real want: top_ + (page.all.length ? rows : 78) + 34
                width: Settings.v.launcher_width; height: hh.value; radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; clip: true
                anchors.horizontalCenter: parent.horizontalCenter
                y: page.height * 0.17 + (1 - root.k) * 70
                opacity: Math.max(0, Math.min(1, root.k * 1.6)); scale: 0.88 + 0.12 * root.k; transformOrigin: Item.Top
                Spring { id: hh; to: card.want; eps: 0.1; Component.onCompleted: start(72) }
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Field {
                    id: field
                    x: Theme.s; y: Theme.s; width: parent.width - Theme.s * 2; thick: 56; icon: page.cmds ? "terminal" : "search"; hint: L.t("Программа, окно, настройка или 12*7"); text: Ctl.mode; color: Theme.card
                    onEdited: t => { page.sub = null; page.q = t; Spotify.search(t.trim().startsWith(Launch.prefix) || page.tab !== "all" ? "" : t.trim()); }
                    onAccepted: page.go(page.sel)
                    input.font.pixelSize: Theme.tL
                    input.Keys.onDownPressed: page.step(1)
                    input.Keys.onUpPressed: page.step(-1)
                    input.Keys.onTabPressed: page.turn(1)
                    input.Keys.onBacktabPressed: page.turn(-1)
                    // Вправо у конца текста и влево внутри действий: каретке там идти некуда
                    input.Keys.onRightPressed: e => e.accepted = !(e.modifiers & Qt.ShiftModifier) && input.cursorPosition === input.text.length && page.enter(page.sel)
                    input.Keys.onLeftPressed: e => { e.accepted = !!page.sub; if (page.sub) page.leave(); }
                    ownEscape: true; onCanceled: if (page.sub) page.leave(); else if (page.q) { field.text = ""; page.q = ""; } else Ctl.close("launcher")
                    input.Keys.onPressed: e => {
                        if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) { page.leap(e.key === Qt.Key_PageDown ? 1 : -1); e.accepted = true; }
                        // P узнаём и по месту клавиши: в русской раскладке там З
                        else if (e.modifiers & Qt.ControlModifier && (e.key === Qt.Key_P || e.nativeScanCode === 33)) { page.pin(page.sub ?? page.all[page.sel]); e.accepted = true; }
                    }
                }
                Choice {
                    id: tabs
                    readonly property bool slim: width < 560
                    x: Theme.s; y: 56 + Theme.s * 2; width: parent.width - Theme.s * 2; fill: true
                    options: Launch.groups.map((g, i) => slim ? [g[0], g[0] === page.group ? g[1] : "", g[0] === page.group ? "" : ["search", "apps", "window", "terminal", "settings"][i]] : g)
                    activeFocusOnTab: false
                    value: page.group; onPicked: v => { if (page.sub) page.leave(); if (page.cmds) { field.text = page.q.trim().slice(Launch.prefix.length).trim(); page.q = field.text; } page.tab = v; field.focusInput(); }
                }
                Scroller {
                    id: list
                    x: Theme.s; y: card.top_; width: parent.width - Theme.s * 2; height: card.rows; contentHeight: page.tops[page.tops.length - 1]; speed: page.rowH * 1.5
                    // Живут только строки рядом с окошком: список программ может быть любой длины
                    readonly property int from: { let i = 0; while (i < page.all.length && page.tops[i + 1] < pos - 60) i++; return i; }
                    readonly property int till: { let i = from; while (i < page.all.length && page.tops[i] < pos + height + 60) i++; return i; }
                    Rectangle {
                        width: list.width; radius: Theme.radiusL * 0.8; color: Theme.solid; opacity: page.all.length ? 1 : 0; visible: opacity > 0.01; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.InCubic } }      // проявляется вместе с буквами первой строки
                        readonly property real st: Math.min(24, Math.abs(mark.velocity) * 0.012)
                        y: mark.value + 1 - st / 2; height: tallness.value - 2 + st
                        Spring { id: mark; kind: Motion.snap; to: page.tops[page.sel] ?? 0; eps: 0.05 }
                        Spring { id: tallness; kind: Motion.snap; to: page.all[page.sel] ? page.tall(page.all[page.sel]) : page.rowH; eps: 0.05 }
                    }
                    Repeater {
                        model: ScriptModel { values: page.all.slice(list.from, list.till).map(r => r.id) }
                        Item {
                            id: row
                            required property string modelData
                            readonly property int at: page.where[modelData] ?? -1
                            readonly property var r: page.all[at] ?? null
                            readonly property bool on: page.sel === at
                            readonly property bool big: !!r?.big
                            readonly property bool mine: page.held === modelData
                            readonly property color ink: on && !mine ? Theme.inkSolid : Theme.text
                            readonly property real home: page.tops[at] ?? 0
                            width: list.width; height: r ? page.tall(r) : page.rowH; y: mine ? grab.y0 + grab.activeTranslation.y : yy.value; opacity: Math.max(0, Math.min(1, born.value)); z: mine ? 2 : 0
                            Spring { id: yy; to: row.home; eps: 0.1; animate: !row.mine; Component.onCompleted: start(row.home + 22) }
                            Spring { id: born; kind: Motion.space; to: 0; eps: 0.004; Component.onCompleted: start(0) }
                            Timer { running: true; interval: Math.max(1, Phys.clamp(row.at - list.from, 0, 8) * Motion.ms(Motion.staggerMs * 0.7)); onTriggered: born.to = 1 }
                            Txt { visible: !!row.r?.head; text: row.r?.head ?? ""; dim: true; font.pixelSize: Theme.tS; x: Theme.m; width: parent.width - x * 2; anchors.bottom: parent.bottom; anchors.bottomMargin: 6 }
                            TactileSurface {
                                id: face
                                visible: !row.r?.head; dragging: row.mine
                                anchors.fill: parent; anchors.margins: 1; radius: Theme.radiusL * 0.8; color: row.mine ? Theme.control : Theme.clear; hoverColor: row.mine ? Theme.control : row.on ? Theme.clear : Theme.alpha(Theme.text, 0.05); downColor: hoverColor; focusable: false; magnet: 0.4; rippleColor: row.ink
                                onClicked: { page.sel = row.at; page.go(row.at); }
                                onSecondary: { page.sel = row.at; page.pin(page.sub ?? row.r); }
                                Item {
                                    id: pic
                                    readonly property real side: row.big ? 46 : 32
                                    x: Theme.m; width: side; height: side; anchors.verticalCenter: parent.verticalCenter
                                    Image { id: im; anchors.fill: parent; source: born.to === 1 ? row.r?.image ?? "" : ""; sourceSize: Qt.size(96, 96); visible: status === Image.Ready; scale: row.on ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                                    // Значки рисуются фигурами и недёшевы: создаём только нужные, иначе запинается печать
                                    Loader { anchors.centerIn: parent; active: !row.r?.image && !row.r?.head || im.status === Image.Error; sourceComponent: Icon { name: row.r?.icon ?? ""; size: row.big ? 32 : 24; color: row.ink } }
                                }
                                Column {
                                    x: pic.x + pic.width + Theme.m + 4; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - tail.width - Theme.m * 2; spacing: row.big ? 2 : 0
                                    Txt { width: parent.width; text: row.r?.title ?? ""; strong: true; color: row.ink; kind: row.r?.calc ? "mono" : "ui"; font.pixelSize: row.big ? Theme.tL : Theme.tM }
                                    Txt { width: parent.width; visible: text !== "" && !row.r?.calc; text: row.r?.sub ?? ""; font.pixelSize: Theme.tS; color: row.on ? Theme.alpha(Theme.inkSolid, 0.65) : Theme.text2 }
                                }
                                Row {
                                    id: tail
                                    anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
                                    Txt { visible: row.big; text: row.r?.kind ?? ""; font.pixelSize: Theme.tS; color: row.on ? Theme.alpha(Theme.inkSolid, 0.65) : Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                                    Loader { active: !!row.r?.pin; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: Icon { name: "pin"; size: 17; color: row.on ? Theme.inkSolid : Theme.text2; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } } }
                                    Item { visible: more.active; width: 28; height: 28 }
                                }
                                // Строка ловит мышь поверх своего содержимого, стрелке надо быть выше неё
                                Loader { id: more; parent: face; z: 2; active: row.on && !!row.r?.more && !page.sub; anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; sourceComponent: Btn { icon: "right"; look: "ghost"; size: 28; ink: Theme.inkSolid; focusable: false; onClicked: page.enter(row.at) } }
                            }
                            // Закреплённые переставляются мышью. Ловец стоит в самой строке: поверх карточки он не пускал к ней щелчок
                            DragHandler {
                                id: grab
                                property real y0: 0
                                enabled: page.idle && !!row.r?.pin; target: null; xAxis.enabled: false; cursorShape: active ? Qt.ClosedHandCursor : Qt.ArrowCursor
                                onActiveChanged: {
                                    if (active) { y0 = row.home; page.pins = Launch.pins.slice(); page.held = row.modelData; page.sel = row.at; Sfx.play("lift"); return; }
                                    yy.start(row.y); page.held = ""; const l = page.pins; page.pins = Qt.binding(() => Launch.pins); Settings.set("launcher.pins", l); Sfx.play("drop");
                                }
                                onActiveTranslationChanged: if (row.mine) {
                                    const n = page.all.filter(r => r.pin).map(r => r.id), i = n.indexOf(row.modelData), to = Phys.clamp(Math.round((y0 + activeTranslation.y - page.tops[1]) / page.rowH), 0, n.length - 1);
                                    if (to !== i) { const l = page.pins.filter(p => p !== row.modelData); l.splice(l.indexOf(n[to]) + (to > i ? 1 : 0), 0, row.modelData); page.pins = l; Sfx.play("tick"); }
                                }
                            }
                        }
                    }
                }
                Column {
                    // Надпись не меняется, пока тает: иначе на миг мелькает чужая
                    readonly property string now: page.q.trim() ? L.t("Ничего не нашлось") : L.t("Окон нет")
                    property string said: now
                    onNowChanged: Qt.callLater(hear)
                    function hear() { if (!page.all.length) said = now; }
                    y: card.top_; width: parent.width; spacing: 4; opacity: page.all.length ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 14; text: parent.said; strong: true }
                    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: page.group === "all" ? L.t("Команды начинаются со знака ") + Launch.prefix : L.t("Tab ищет в других группах"); dim: true; font.pixelSize: Theme.tS }
                }
                SwapTxt {
                    x: Theme.l; width: parent.width - Theme.l * 2; height: 18; y: card.height - 27; color: Theme.text3; pixelSize: Theme.tS
                    text: page.sub ? L.t("← назад · Enter выполнить") : L.t("Tab группы · → действия · Ctrl+P закрепить")
                }
            }
        }
    }
}
