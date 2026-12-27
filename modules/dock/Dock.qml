import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "../../core/phys.js" as Phys

// Выдвижной док. Спрятан за нижним краем, выезжает от касания, значки поднимаются по очереди.
Scope {
    id: root
    readonly property var ws: Hyprland.focusedMonitor?.activeWorkspace ?? null
    readonly property bool away: Hypr.filled(ws) || Perf.paused
    // Программы: закреплённые по порядку, потом запущенные незакреплённые
    readonly property var pins: Settings.v.dock_pins
    readonly property int known: DesktopEntries.applications.values.length   // список программ читается не сразу
    property var trial: null             // порядок в своей группе, пока значок несут
    function idOf(t) { const c = t.lastIpcObject?.class ?? t.wayland?.appId ?? ""; if (!c || c === "tacto") return ""; const e = Hypr.entryFor(c); return e ? e.id : "?" + c; }
    readonly property var wins: { const o = {}; if (known >= 0) Hyprland.toplevels.values.forEach(t => { const i = idOf(t); if (i) (o[i] = o[i] || []).push(t); }); return o; }
    readonly property var shownPins: (heldGame ? pins : trial ?? pins).filter(i => known > 0 && DesktopEntries.byId(i))
    readonly property var loose: Settings.v.dock_running ? Object.keys(wins).filter(i => !shownPins.includes(i) && i !== held && !isGame(i)).sort() : []
    // Игры стоят отдельно, за своей чертой: закреплённые по порядку, потом запущенные. Нет ни тех, ни других, нет и группы
    readonly property var gamePins: Settings.v.dock_gamePins
    function isGame(id) { return gamePins.includes(id) || !pins.includes(id) && (wins[id] ?? []).some(t => Games.isGame(t.lastIpcObject)); }
    readonly property var shownGamePins: (heldGame ? trial ?? gamePins : gamePins).filter(i => known > 0 && DesktopEntries.byId(i))
    readonly property var games: Settings.v.dock_games ? shownGamePins.concat(Object.keys(wins).filter(i => !shownGamePins.includes(i) && i !== held && isGame(i)).sort()) : []
    readonly property var apps: (Settings.v.dock_launcher ? ["*"] : []).concat(Settings.v.over_dock ? ["*окна"] : [], shownPins, loose.length ? ["|"] : [], loose)
    readonly property var ids: apps.concat(apps.length && games.length ? ["|игры"] : [], games)
    property string held: ""
    property bool heldGame: false        // несут игру: меняется порядок игр, а не программ
    property bool tossed: false          // значок вынесли из дока, место под ним сомкнулось
    // Значок при откреплении исчезает вместе со своим обработчиком, поэтому конец переноса живёт здесь
    function drop(id, out) { const l = trial; if (l) setPins(out ? l.filter(i => i !== id) : l, heldGame); tossed = false; trial = null; held = ""; heldGame = false; }
    function setPins(l, game) { Settings.set(game ? "dock.gamePins" : "dock.pins", l); }
    function pinned(id) { return pins.includes(id) || gamePins.includes(id); }
    function pin(id) { const g = isGame(id), l = g ? gamePins : pins; setPins(l.includes(id) ? l.filter(i => i !== id) : l.concat([id]), g); }
    function launch(id) { const e = DesktopEntries.byId(id); if (e) Launch.start(e); }
    function press(id) {
        if (id === "*") { Ctl.toggle("launcher"); return false; } if (id === "*окна") { Survey.toggle(); return false; } const l = wins[id] || [];
        if (!l.length) { launch(id); return true; }
        const i = l.findIndex(t => t.activated); Hypr.focusStill(l[i < 0 ? 0 : (i + 1) % l.length]); return false;
    }

    property bool peek: false            // выехал от касания или клавиши
    readonly property bool wantHide: Settings.v.dock_hide === "always" || Settings.v.dock_hide === "windows" && Hypr.tiled(ws)
    readonly property bool under_: Ctl.editWidgets && Settings.v.dock_hide !== "always"      // расставляют виджеты: видно, что окажется под доком, мышь он пропускает
    readonly property bool out: !away && !Ctl.overview && (!wantHide || peek) || under_
    Connections { target: Ctl; function onDock() { root.peek = !root.peek; if (root.peek) byKey.restart(); Sfx.play(root.peek ? "open" : "close"); } }
    Timer { id: byKey; interval: 4000; onTriggered: if (!win.inside) root.peek = false }   // вызванный клавишей ждёт дольше
    Timer { id: leave; interval: Math.max(Settings.v.dock_delay, 60); onTriggered: if (!win.inside) root.peek = false }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        WlrLayershell.namespace: "tacto-dock"
        WlrLayershell.layer: root.under_ || Ctl.overview && !root.away ? WlrLayer.Overlay : WlrLayer.Top
        Spring { id: ghost; to: root.under_ ? 0.6 : 1; eps: 0.004; Component.onCompleted: jump(1) }
        Binding { target: win.contentItem; property: "opacity"; value: ghost.value }
        exclusionMode: ExclusionMode.Ignore
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 480
        color: Theme.clear
        Eye { parent: win.contentItem; corner: Qt.point(0, (win.screen?.height ?? 0) - win.height) }
        // Пока значок несут, мышь нужна во всём окне: за краем дока кнопка отпустилась бы сама
        mask: Region { item: root.away || Ctl.editWidgets ? null : root.held ? win.contentItem : root.out ? plate : lip; Region { item: tip.open ? tipBox : null } }
        readonly property bool inside: over.hovered || lipOver.hovered || tipOver.hovered || root.held !== ""
        onInsideChanged: if (inside) { leave.stop(); byKey.stop(); root.peek = true; } else leave.restart()

        // С панелью из ящиков док выглядит так же: общей подложки нет, у каждой программы свой язычок у края, под курсором он выезжает
        readonly property bool keys: Bars.drawers
        readonly property real asked: Settings.v.dock_size
        // Значков больше, чем помещается: уменьшаем их, запас на увеличение под курсором уже учтён
        readonly property real s: {
            const lines = root.ids.filter(i => i[0] === "|").length, n = root.ids.length - lines, gaps = Math.max(0, root.ids.length - 1), room = width - Theme.l * 2 - lines * 9;
            return Math.max(20, Math.min(asked, Math.floor((room - (keys ? gaps * 10 : 0)) / (n + (keys ? 0 : gaps * 0.2 + 0.4) + Math.max(0, zoom) * 2.4))));
        }
        // Размер поменяли в настройках: док выезжает показать, что вышло
        onAskedChanged: if (born) { root.peek = true; byKey.restart(); }
        property bool born: false
        Component.onCompleted: { born = true; Probe.add("dock", win.contentItem); }
        readonly property real gap: keys ? 10 : Math.round(s * 0.2)
        readonly property real pad: Math.round(s * 0.18)
        readonly property real foot: keys ? 6 : 7       // место под значком
        readonly property real zoom: Settings.v.dock_zoom - 1
        readonly property real floorY: height - (keys ? 0 : Place.bottom_ + Theme.s)     // язычки растут из самого края, даже рядом с нижней панелью
        function base(id) { return id[0] === "|" ? 9 : s; }
        function step(id) { return root.tossed && id === root.held ? 0 : base(id) + gap; }
        // Места в покое, от середины дока
        readonly property var rest: { const o = {}; let x = 0; root.ids.forEach(i => { o[i] = x + base(i) / 2; x += step(i); }); const w = Math.max(0, x - gap); for (const i in o) o[i] -= w / 2; o.w = w; return o; }
        property real mx: 0
        Spring { id: amt; kind: Motion.snap; to: over.hovered && !root.held ? 1 : 0; eps: 0.004 }
        Spring { id: cur; kind: Motion.snap; to: win.mx; eps: 0.2 }
        function grow(id) { if (id[0] === "|") return 1; const d = Math.abs(rest[id] - cur.value) / (s * 2.3); return 1 + zoom * amt.value * (d < 1 ? (Math.cos(d * Math.PI) + 1) / 2 : 0); }
        readonly property var laid: { const o = {}; let x = 0; root.ids.forEach(i => { const w = base(i) * grow(i); o[i] = [x + w / 2, w]; x += step(i) ? w + gap : 0; }); o.w = Math.max(0, x - gap); return o; }
        Spring { id: rise; to: root.out ? 1 : 0; eps: 0.002 }
        Spring { id: wide; kind: Motion.snap; to: win.rest.w; eps: 0.1 }

        Item { // край, который вытаскивает док
            id: lip
            width: Math.max(360, win.rest.w + 80); height: 2; x: (win.width - width) / 2; y: win.height - 2
            HoverHandler { id: lipOver; enabled: !root.away }
        }
        // Капли: язычки у края стекаются под курсором, вынесенный значок отрывается каплей. Сплошной док сам отрывается от края
        Drops {
            id: goo
            readonly property bool fits: !win.keys || root.ids.length <= 15
            visible: Theme.wet && fits && plate.visible
            x: plate.x - 40; y: plate.y - 90; width: plate.width + 80; height: win.height - y
            fill: win.keys ? Theme.bar : Theme.panel
            shapes: win.keys ? tabs : [[40, 90, plate.width, plate.height, plate.radius, 0, 0], [40 + plate.width * 0.2, height, plate.width * 0.6, 40, 2, 0, Math.min(1, Math.max(0, rise.value * 2)) * pull(win.height - plate.y - plate.height, 7.5, 34)]]
            property var tabs: []
            hot: warm.value; cursor: Qt.vector2d(over.point.position.x + 40, over.point.position.y + 90)
            Spring { id: warm; kind: Motion.gentle; to: over.hovered && Theme.glass > 0.01 ? 1 : 0; eps: 0.01 }
            property bool _due: false
            readonly property real stir: amt.value > 0.004 ? cur.value + amt.value * 9 : 0      // курсор ведут над доком
            onStirChanged: dirty()
            function dirty() { if (_due || !win.keys || !Theme.wet) return; _due = true; Qt.callLater(collect); }
            onVisibleChanged: dirty()
            // За кадр сдвигаются все значки сразу, поэтому список собирается один раз в конце
            function collect() {
                _due = false; const o = []; let prev = null; const free = [];
                for (let i = 0; i < rep.count; i++) {
                    const it = rep.itemAt(i) as Tab; if (!it || it.line) { prev = null; continue; }
                    const w = (it.width + win.gap - 4) * it.scale, x = 40 + it.x + it.width / 2 - w / 2, top = 90 + it.y + it.height - (it.height + win.pad) * it.scale;
                    if (it.mine) {      // несут: пока близко, тянется от края, дальше отрывается
                        const base = height - 12, far = Math.max(0, base - (top + it.height + win.pad)), k = pull(far, 46, 44), stub = Math.max(0, 1 - far / 60);
                        free.push([x, top, w, it.height + win.pad * 2, Theme.radiusM * 0.7 + Math.min(8, far / 6), it.tone, 0]);
                        if (stub > 0.05) free.push([x + w * (1 - stub) / 2, base + 12 * (1 - stub), w * stub, 40, 5, it.tone, k]);
                        prev = null; continue;
                    }
                    const near = prev ? 1.25 - Math.abs(((win.rest[it.modelData] ?? 0) + (win.rest[prev.modelData] ?? 0)) / 2 - cur.value) / (win.s * 1.3) : 0, wet = prev ? 24 * amt.value * Math.max(0, Math.min(1, near)) : 0;
                    o.push([x, top, w, height - top + 20, Theme.radiusM * 0.7 * it.scale, it.tone, wet]); prev = it;
                }
                tabs = o.concat(free);
            }
        }
        Rectangle {
            id: plate
            onWidthChanged: goo.dirty()
            onYChanged: goo.dirty()
            width: wide.value + (win.laid.w - win.rest.w) + win.pad * 2; height: win.s + win.pad * 2 + win.foot; x: (win.width - width) / 2; y: win.floorY - height * rise.value + (1 - rise.value) * (win.height - win.floorY + 20)
            visible: rise.value > 0.005; radius: Math.min(Theme.radiusXl, height / 2); color: win.keys || goo.visible ? Theme.clear : Theme.panel; border.width: win.keys || goo.visible ? 0 : Theme.lineW; border.color: Theme.line
            HoverHandler { id: over; onPointChanged: win.mx = point.position.x - plate.width / 2 }
            Glass {}
            GlitchHost { host: plate; tag: "dock" }
            Repeater {
                id: rep
                onItemAdded: goo.dirty(); onItemRemoved: goo.dirty()
                model: ScriptModel { values: root.ids }
                Tab {
                    id: it
                    onXChanged: goo.dirty(); onYChanged: goo.dirty(); onWidthChanged: goo.dirty(); onScaleChanged: goo.dirty(); onToneChanged: goo.dirty(); onMineChanged: goo.dirty()
                    tone: active ? 1 : 0
                    Behavior on tone { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                    required property int index
                    line: modelData[0] === "|"
                    readonly property bool home: modelData[0] === "*"         // кнопки оболочки: лаунчер и обзор окон
                    readonly property bool spread: modelData === "*окна"
                    readonly property var entry: line || home || modelData[0] === "?" || !root.known ? null : DesktopEntries.byId(modelData)
                    readonly property var list: root.wins[modelData] ?? []
                    readonly property bool active: list.some(t => t.activated)
                    mine: root.held === modelData
                    readonly property bool game: !line && !home && root.isGame(modelData)
                    readonly property string name: spread ? L.t("Обзор окон") : home ? L.t("Лаунчер") : entry?.name ?? ((game ? list[0]?.title : "") || modelData.replace("?", ""))     // у игры без ярлыка название окна
                    readonly property var spot: win.laid[modelData] ?? [0, 0]
                    readonly property real d: spot[1]
                    Spring { id: px_; to: (win.rest[it.modelData] ?? 0); eps: 0.05; Component.onCompleted: jump(to) }
                    // Пружина держит порядок, увеличение накладывается сверху без запаздывания
                    x: mine ? drag.gx - width / 2 : plate.width / 2 + px_.value + (spot[0] - win.laid.w / 2 - (win.rest[modelData] ?? 0)) - width / 2
                    readonly property real lift: win.keys && !line ? 8 * Math.max(0, 1 - Math.abs((win.rest[modelData] ?? 0) - cur.value) / (win.s * 2)) * amt.value : 0        // язычок выезжает
                    y: mine ? drag.gy - height / 2 : plate.height - win.pad - win.foot - height + (1 - up.value) * 60 + hop.value - lift
                    Rectangle { // язычок
                        visible: win.keys && !it.line && !goo.visible; z: -1; x: -win.gap / 2 + 2; y: -win.pad; width: parent.width + win.gap - 4; height: plate.height - parent.y + win.pad + (it.mine ? 0 : 20); topLeftRadius: Theme.radiusM * 0.7; topRightRadius: topLeftRadius
                        color: it.active ? Theme.solid : Theme.bar; border.width: it.active ? 0 : Theme.lineW; border.color: Theme.line
                        Glass {}
                        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
                    }
                    width: line ? 9 : d; height: line ? win.s : d; z: mine ? 5 : 0
                    Spring { id: born; to: 1; eps: 0.004; Component.onCompleted: start(0) }
                    Spring { id: up; to: wait.done ? 1 : 0; eps: 0.004 }
                    Timer { id: wait; property bool done: false; interval: 1 + Math.abs(it.index - root.ids.length / 2) * Motion.ms(Motion.staggerMs); running: root.out && !done; onTriggered: done = true }
                    Connections { target: root; function onOutChanged() { if (!root.out) wait.done = false; } }
                    Spring { id: hop; to: 0; eps: 0.2 }
                    Spring { id: down; kind: Motion.press; to: touch.pressed && !drag.on ? 1 : 0; eps: 0.004 }
                    scale: born.value * (1 - 0.14 * down.value) * (mine ? 1.12 : 1); opacity: mine && drag.away ? 0.4 : Math.min(1, Math.max(0, up.value) * 1.5)
                    transformOrigin: Item.Bottom
                    onListChanged: if (launching && list.length) launching = false
                    property bool launching: false
                    Timer { interval: 620; repeat: true; running: it.launching; property int n: 0; triggeredOnStart: true; onRunningChanged: n = 0; onTriggered: { if (++n > 6) { it.launching = false; return; } hop.kick(-560); } }
                    Rectangle { visible: it.line && !win.keys; anchors.centerIn: parent; width: Theme.lineW; height: win.s * 0.7; color: Theme.line }
                    // У язычков черта это засечка у самого края, как пустой стол на панели
                    Rectangle { visible: it.line && win.keys; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height + win.foot + win.pad - 16; width: 6; height: 36; radius: Theme.pill(6); color: Theme.text2; border.width: Theme.lineW; border.color: Theme.line }
                    Rectangle { visible: it.home; anchors.fill: parent; radius: Theme.pill(width); color: (!it.spread && Ctl.panel === "launcher") ? Theme.solid : win.keys ? Theme.clear : Theme.raised; Icon { anchors.centerIn: parent; name: it.spread ? "windows" : "logo"; size: parent.width * 0.5; rotation: touch.containsMouse && !it.spread ? 45 : 0; scale: touch.containsMouse && it.spread ? 1.16 : 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } color: (!it.spread && Ctl.panel === "launcher") ? Theme.inkSolid : Theme.text; Behavior on rotation { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } } }
                    readonly property string src: line || home ? "" : (entry?.icon ? Quickshell.iconPath(entry.icon, true) : "") || Hypr.iconFor(modelData.replace("?", ""))
                    Image { id: pic; anchors.fill: parent; anchors.margins: parent.width * 0.04; visible: it.src !== "" && !Settings.v.dock_mono; source: it.src; sourceSize: Qt.size(128, 128); smooth: true; mipmap: true; fillMode: Image.PreserveAspectFit }
                    MultiEffect { anchors.fill: pic; source: pic; visible: it.src !== "" && Settings.v.dock_mono; saturation: -1 }
                    Rectangle { visible: !it.line && !it.home && it.src === ""; anchors.fill: parent; anchors.margins: 2; radius: Theme.radiusM; color: Theme.raised; Icon { visible: it.game; anchors.centerIn: parent; name: "game"; size: parent.width * 0.64 } Txt { visible: !it.game; anchors.centerIn: parent; text: it.name.slice(0, 1).toUpperCase(); kind: "head"; font.pixelSize: parent.width * 0.5 } }
                    Row { // точки окон, у активной программы первая вытянута
                        visible: !it.line; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height + 3; spacing: 3
                        Repeater { model: Math.min(4, it.list.length); Rectangle { required property int index; width: it.active && index === 0 ? 14 : 4; height: 4; radius: Theme.pill(4); color: it.active && index === 0 ? Theme.accent : Theme.text3; Behavior on width { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } } }
                    }
                    MouseArea {
                        id: touch
                        anchors.fill: parent; anchors.margins: -win.gap / 2; anchors.bottomMargin: -20 - it.lift; enabled: !it.line; hoverEnabled: true; preventStealing: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; cursorShape: drag.on ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        QtObject { id: drag; property bool on: false; property bool was: false; property bool away: false; property real gx: 0; property real gy: 0; property point from: Qt.point(0, 0) }
                        onEntered: { Sfx.play("tick", it.index / Math.max(1, root.ids.length - 1)); if (!root.held) tip.request(it); }
                        onExited: tip.leave(it)
                        onPressed: e => { drag.was = false; drag.from = mapToItem(plate, e.x, e.y); Sfx.play("press", 0, it); }
                        onPositionChanged: e => {
                            if (!(pressedButtons & Qt.LeftButton) || it.home || it.modelData[0] === "?") return; const q = mapToItem(plate, e.x, e.y);
                            if (!drag.on) { if (Math.abs(q.x - drag.from.x) + Math.abs(q.y - drag.from.y) < 8) return; drag.on = drag.was = true; drag.gx = q.x; drag.gy = q.y; const g = it.game, now = g ? root.shownGamePins : root.shownPins; root.heldGame = g; root.trial = now.includes(it.modelData) ? now : now.concat([it.modelData]); root.held = it.modelData; tip.close(); Sfx.play("lift"); }
                            drag.gx = q.x; drag.gy = q.y; const a = q.y < -60; if (a !== drag.away) { drag.away = a; root.tossed = a; Sfx.play("tick"); }
                            const was = root.heldGame ? root.shownGamePins : root.shownPins, l = was.filter(i => i !== it.modelData), c = q.x - plate.width / 2; let n = l.findIndex(i => (win.rest[i] ?? 0) > c); if (n < 0) n = l.length; if (a) return;
                            l.splice(n, 0, it.modelData); if (l.join() !== was.join()) { root.trial = l; Sfx.play("tick"); }
                        }
                        onReleased: {
                            if (!drag.on) return; const gx = drag.gx, a = drag.away, id = it.modelData; drag.on = false; drag.away = false;
                            px_.start(gx - plate.width / 2); Sfx.play(a ? "error" : "drop"); leave.restart(); root.drop(id, a);
                        }
                        onCanceled: { drag.on = false; drag.away = false; root.tossed = false; root.trial = null; root.held = ""; root.heldGame = false; }
                        onClicked: e => {
                            if (drag.was) return;       // значок несли, а не нажимали
                            if (e.button === Qt.RightButton) { tip.menu(it); return; } tip.close();
                            if (e.button === Qt.MiddleButton) { if (!it.home && !(it.game && it.list.length)) { root.launch(it.modelData); it.launching = true; } } else if (root.press(it.modelData)) it.launching = true;
                            Sfx.play("release");
                        }
                        onWheel: w => { const l = it.list; if (l.length < 2) return; const i = l.findIndex(t => t.activated), n = w.angleDelta.y > 0 ? -1 : 1; Hypr.focusStill(l[(i + n + l.length) % l.length]); }
                    }
                }
            }
        }
        // Подпись, превью окон или меню над значком. Одна карточка на все значки.
        QtObject {
            id: tip
            property bool open: false
            property bool asMenu: false
            property Item at: null
            property Item next: null
            property string id: ""
            readonly property var list: at ? root.wins[id] ?? [] : []
            readonly property bool live: Settings.v.dock_previews && Perf.active !== "eco" && !asMenu && list.length > 0
            function request(i) { stay.stop(); next = i; if (open && !asMenu) show(i); else if (!asMenu) soon.restart(); }
            function show(i) { at = i; id = i.modelData; open = true; }
            function menu(i) { soon.stop(); asMenu = true; show(i); Sfx.play("open"); }
            function leave(i) { if (next !== i) return; next = null; soon.stop(); stay.restart(); }
            function close() { soon.stop(); open = false; asMenu = false; }
        }
        Timer { id: soon; interval: 380; onTriggered: if (tip.next && root.out) tip.show(tip.next) }
        Timer { id: stay; interval: 260; onTriggered: if (!tipOver.hovered) tip.close() }
        Connections { target: root; function onOutChanged() { if (!root.out) tip.close(); } }
        Spring { id: tk; to: tip.open && !!tip.at ? 1 : 0; eps: 0.004; onSettled: if (!tip.open) tip.at = null }
        Spring { id: tx; kind: Motion.snap; to: tip.at ? Phys.clamp(plate.x + tip.at.x + tip.at.width / 2, tipBox.width / 2 + 8, win.width - tipBox.width / 2 - 8) : win.width / 2; eps: 0.1 }
        Spring { id: tw; to: body.implicitWidth + Theme.m * 2; eps: 0.1 }
        Spring { id: th; to: body.implicitHeight + Theme.s * 2; eps: 0.1 }
        Rectangle {
            id: tipBox
            visible: tk.value > 0.01; width: tw.value; height: th.value; x: tx.value - width / 2; y: plate.y - height - Theme.m - Math.max(0, win.zoom * win.s * 0.95) + (1 - tk.value) * 16
            opacity: Math.min(1, Math.max(0, tk.value * 1.4)); scale: 0.88 + 0.12 * tk.value; transformOrigin: Item.Bottom; radius: Math.min(Theme.radiusL, height / 2); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; clip: true
            HoverHandler { id: tipOver; onHoveredChanged: if (hovered) stay.stop(); else stay.restart() }
            Glass {}
            Column {
                id: body
                x: Theme.m; y: Theme.s; spacing: Theme.s
                Txt { text: tip.at?.name ?? ""; strong: true; x: tip.asMenu ? 0 : (parent.width - width) / 2 }
                Row { // живые превью
                    visible: tip.live; spacing: Theme.s; bottomPadding: Theme.xs
                    Repeater {
                        model: ScriptModel { values: tip.live ? tip.list.slice(0, 4) : [] }
                        TactileSurface {
                            id: pv
                            required property var modelData
                            width: 168; height: 118; radius: Theme.radiusM; color: Theme.card; depth: 0.6
                            onClicked: { Hypr.focusWindow(modelData); tip.close(); }
                            Item {
                                x: 6; y: 6; width: parent.width - 12; height: 84; clip: true
                                ScreencopyView {
                                    id: view
                                    readonly property real k: Math.min(parent.width / Math.max(1, sourceSize.width), parent.height / Math.max(1, sourceSize.height))
                                    anchors.centerIn: parent; width: sourceSize.width; height: sourceSize.height; scale: k; captureSource: pv.modelData.wayland; live: true; paintCursor: false
                                    layer.enabled: true; layer.smooth: true; layer.mipmap: true
                                }
                            }
                            Txt { x: 8; y: 94; width: parent.width - 16; text: pv.modelData.title; font.pixelSize: Theme.tS; dim: true }
                            Btn { id: shut; parent: pv; z: 2; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4; size: 26; icon: "close"; look: "solid"; scale: pv.hovered || shut.hovered ? 1 : 0; visible: scale > 0.01; onClicked: Hypr.closeWindow(pv.modelData); Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } } }
                        }
                    }
                }
                Column {
                    visible: tip.asMenu; width: 236; spacing: 2; bottomPadding: Theme.xs
                    component Row_: TactileSurface { id: rw; property string text: ""; property string icon: ""; width: 236; height: 36; radius: Theme.radiusS; color: Theme.clear; hoverColor: Theme.raised; Icon { x: Theme.s; anchors.verticalCenter: parent.verticalCenter; name: rw.icon; size: 18 } Txt { x: 36; width: parent.width - 44; anchors.verticalCenter: parent.verticalCenter; text: rw.text } }
                    Repeater { model: tip.asMenu ? tip.list.slice(0, 6) : []; Row_ { required property var modelData; icon: "window"; text: modelData.title; onClicked: { Hypr.focusWindow(modelData); tip.close(); } } }
                    Repeater { model: tip.asMenu ? (tip.at?.entry?.actions ?? []).slice(0, 5) : []; Row_ { required property var modelData; icon: "right"; text: modelData.name; onClicked: { modelData.execute(); tip.close(); } } }
                    Row_ { visible: !!tip.at?.entry && !(tip.at.game && tip.list.length); icon: "plus"; text: tip.list.length ? L.t("Новое окно") : L.t("Запустить"); onClicked: { root.launch(tip.id); tip.close(); } }
                    Row_ { visible: !!tip.at?.entry; icon: "pin"; text: root.pinned(tip.id) ? L.t("Открепить") : L.t("Закрепить"); onClicked: { root.pin(tip.id); tip.close(); } }
                    Row_ { visible: tip.list.length > 0; icon: "close"; text: tip.list.length > 1 ? L.t("Закрыть все окна") : L.t("Закрыть"); onClicked: { tip.list.forEach(t => Hypr.closeWindow(t)); tip.close(); } }
                    Row_ { visible: tip.at?.home ?? false; icon: "settings"; text: L.t("Настроить док"); onClicked: { Ctl.openSettings("dock"); tip.close(); } }
                }
            }
        }
    }
}
