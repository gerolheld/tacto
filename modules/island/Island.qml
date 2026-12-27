import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "sources"

// Живой островок. Одна форма тянется между полоской, капсулой, широким видом и карточкой.
// Места у окон не занимает, нажатия мимо него проходят дальше.
Scope {
    id: root
    MusicSrc { id: music } TimerSrc { id: timer } RecordSrc { id: record } OsdSrc { id: osd } NotifSrc { id: notif } NotifSrc { id: dcMsg; dc: true } DiscordSrc { id: dcTalk } MicSrc { id: mic } LayoutSrc { id: lay } DeskSrc { id: desk } PerfSrc { id: perf } LoadSrc { id: load; alone: !root.all.some(s => s !== load && s.on && Isle.takes(s.rid)); under: root.covered }
    readonly property list<Source> all: [music, timer, record, osd, notif, dcMsg, dcTalk, mic, lay, desk, perf, load]
    readonly property var live: all.filter(s => s.on && Isle.takes(s.rid)).sort((a, b) => Isle.rank(a.rid) - Isle.rank(b.rid))
    property string prefer: ""           // что пользователь поставил главным
    readonly property Source main: live.find(s => s.sid === prefer) ?? live[0] ?? null
    property var events: []              // { s, until }: свежее событие сверху, под ним прежние
    readonly property Source event: events.length ? events[events.length - 1].s : null
    property Source opened: null
    readonly property Source shown: opened ?? event ?? main
    readonly property Source second: live.find(s => s !== shown) ?? null
    readonly property bool covered: !Isle.inBar && Hypr.tiled(Isle.ws)
    property bool over: false
    readonly property string mode: Isle.away || !shown ? "none" : opened ? "card" : event ? "wide" : covered && !over && Settings.v.island_over !== "keep" ? Settings.v.island_over === "hide" ? "none" : "strip" : "small"
    readonly property bool visible: mode === "small" || mode === "wide" || mode === "card"
    Binding { target: Isle; property: "state"; value: root.mode + " " + (root.shown?.sid ?? "-") + " | " + (root.second?.sid ?? "-") }
    function look() { all.forEach(s => { s.looking = s === shown && visible; s.reading = s === opened; }); }
    onShownChanged: look()
    property Source _was: null
    onOpenedChanged: { const w = _was; _was = opened; look(); if (w && w !== opened && !events.some(e => e.s === w)) w.closed(); }
    onVisibleChanged: look()

    signal fell()
    function poke(s) {
        if (!Isle.takes(s.rid) || !s.wide) return;
        if (opened && opened !== s && !s.holds) return;
        if (!event && mode === "small") fell();
        events = events.filter(e => e.s !== s).concat([{ s: s, until: Date.now() + s.wideMs }]); plan();
    }
    function plan() { if (events.length) { due.interval = Math.max(20, Math.min(...events.map(e => e.until)) - Date.now()); due.restart(); } else due.stop(); }
    Timer {
        id: due
        onTriggered: {
            const now = Date.now(); if (root.over && root.event?.holds) { root.events = root.events.map(e => e.until <= now + 30 ? { s: e.s, until: now + 500 } : e); root.plan(); return; }
            const gone = root.events.filter(e => e.until <= now + 30); root.events = root.events.filter(e => !gone.includes(e)); gone.forEach(e => e.s.closed()); root.plan();
        }
    }
    function act(button) {
        if (!shown) return;
        if (button === Qt.MiddleButton) { shown.middle(); return; }
        if (button === Qt.RightButton) { Ctl.openSettings("island"); return; }
        if (opened) { opened = null; return; }
        if (shown.pressed()) return;
        if (shown.card) opened = shown;
    }
    function drop(s) { events = events.filter(e => e.s !== s); plan(); }
    Connections { target: notif; function onOnChanged() { if (!notif.on) { root.drop(notif); if (root.opened === notif) root.opened = null; } } }
    Connections { target: dcMsg; function onOnChanged() { if (!dcMsg.on) { root.drop(dcMsg); if (root.opened === dcMsg) root.opened = null; } } }
    Connections { target: timer; function onAlertChanged() { if (!timer.alert) root.drop(timer); } }
    onLiveChanged: if (opened && !live.includes(opened) && opened !== event) opened = null
    onOverChanged: if (!over && opened) away_.restart(); else away_.stop()
    Timer { id: away_; interval: 700; onTriggered: root.opened = null }
    Connections { target: Isle; function onShow(id) { const s = root.all.find(s => s.sid === id); if (!s?.card || !Isle.takes(s.rid)) return; root.opened = s; root.drop(s); Sfx.play("open"); away_.interval = 700; } function onToggle() { if (root.opened) root.opened = null; else if (root.shown?.card) { root.opened = root.shown; Sfx.play("open"); away_.interval = 700; } } }
    Component.onCompleted: { all.forEach(s => s.poke.connect(() => root.poke(s))); look(); }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        WlrLayershell.namespace: "tacto-island"
        WlrLayershell.layer: Ctl.overview && !Isle.full ? WlrLayer.Overlay : WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: true; right: true }
        implicitHeight: 520
        color: Theme.clear
        Eye { parent: win.contentItem; Component.onCompleted: Probe.add("island", win.contentItem) }
        mask: Region { item: hold.active ? holder : hit; Region { item: bud.visible ? bud : null } }
        readonly property real cap: Isle.inBar ? Math.min(Settings.v.island_size, Place.t) : Settings.v.island_size
        readonly property Item body_: stack.now.item as Item
        readonly property real cw: body_ ? body_.implicitWidth || body_.width : 60
        readonly property real ch: body_ ? body_.implicitHeight || body_.height : 20
        readonly property real wantW: root.mode === "strip" ? 104 : root.mode === "card" ? cw + Theme.l * 2 : root.mode === "wide" ? cw + Theme.m * 2 : Math.max(cap * 1.6, cw + 14)
        readonly property real wantH: root.mode === "strip" ? 5 : root.mode === "card" ? ch + Theme.l * 2 : root.mode === "wide" ? Math.max(cap, ch + Theme.s * 2) : cap
        readonly property real top_: Isle.inBar ? Place.edge + (root.mode === "card" ? 0 : Math.max(0, (Place.t - wantH) / 2)) : Place.top_ + (root.mode === "strip" ? 3 : Theme.s)
        Binding { target: Isle; property: "width"; value: !root.visible ? 0 : root.mode === "card" ? win.cap * 2 : win.wantW + (bud.on ? (win.cap + 8) * 2 : 0) }
        Spring { id: sw; to: win.wantW; eps: 0.1 }
        Spring { id: sh; to: win.wantH; eps: 0.1 }
        Spring { id: sy; to: root.mode === "none" ? -win.wantH - 12 : win.top_; eps: 0.1; Component.onCompleted: start(-70) }
        Spring { id: sr; to: root.mode === "card" ? Theme.radiusXl : Theme.pill(win.wantH); eps: 0.1 }
        Spring { id: shift; kind: Motion.snap; to: 0; eps: 0.2 }
        Spring { id: press; kind: Motion.press; to: touch.pressed && !touch.moved ? 1 : 0; eps: 0.004 }
        Spring { id: hov; kind: Motion.snap; to: root.over && root.mode === "small" ? 1 : 0; eps: 0.004 }

        // Наведение считается по всему окну: кнопки и ползунок в карточке забирают его у соседей, и раньше островок
        // думал, что мышь ушла. Пока кнопка мыши зажата, он тоже не сворачивается, даже если ползунок увели за край.
        // Считается по событию, а не привязкой: размер зоны сам зависит от того, наведена ли мышь
        property bool near: false
        function inside(i, p) { return i.visible && p.x >= i.x && p.x <= i.x + i.width && p.y >= i.y && p.y <= i.y + i.height; }
        function feel() { near = hold.active || here.hovered && (inside(hit, here.point.position) || inside(bud, here.point.position)); }
        onNearChanged: if (near) { calm.stop(); root.over = true; } else calm.restart()
        Timer { id: calm; interval: root.covered ? 450 : 200; onTriggered: root.over = false }
        Item { // держит нажатие, сам ничего не перехватывает
            id: holder
            anchors.fill: parent; z: 9
            PointHandler { id: hold; acceptedButtons: Qt.LeftButton; onActiveChanged: Qt.callLater(win.feel) }
        }
        HoverHandler { id: here; onHoveredChanged: win.feel(); onPointChanged: win.feel() }
        Item { // куда попадает курсор
            id: hit
            // Зона сразу берёт конечный размер, а не догоняет пружину. Щель до кружка тоже наша, иначе островок
            // считал бы, что мышь ушла. Раскрытому над окнами добавлен запас вокруг: промах рядом всё равно попадает
            readonly property bool strip: root.mode === "strip"
            onWidthChanged: Qt.callLater(win.feel)
            onHeightChanged: Qt.callLater(win.feel)
            readonly property real extra: root.covered && root.over ? 14 : 0
            readonly property real w: Math.max(body.width, win.wantW)
            readonly property real side: strip ? 64 : extra
            // От верхнего края до формы щели нет, иначе раскрытие теряло бы курсор
            readonly property real head: Isle.inBar ? body.y : 0
            x: (win.width - w) / 2 + shift.value - side; y: head
            width: root.mode === "none" ? 0 : w + side * 2 + (bud.on ? bud.d + 8 : 0)
            height: root.mode === "none" ? 0 : strip ? 11 : Math.max(body.y + body.height, root.over ? win.top_ + win.wantH : 0) - head + extra
            MouseArea { // щелчок рядом: справа от капсулы это кружок, в остальных местах сама капсула
                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                function onBud(e) { return bud.on && hit.x + e.x > body.x + body.width + 2; }
                onPressed: Sfx.play("press")
                onClicked: e => { Sfx.play("release"); if (onBud(e)) bud.take(); else root.act(e.button); }
                onWheel: w => touch.roll(w)
            }
        }
        // Капли: капсула, кружок и верхний край стекаются. Перемычка густеет, когда они рядом, и рвётся на отдалении
        readonly property color skin: root.mode === "strip" ? Theme.control : Theme.dark && Theme.glass < 0.5 ? Theme.base : Theme.panel
        Drops {
            id: goo
            visible: Theme.wet && body.visible
            readonly property real sx: 1 - 0.03 * press.value + 0.03 * hov.value
            readonly property real sy_: 1 - 0.05 * press.value + 0.05 * hov.value
            readonly property real bw: body.width * sx
            readonly property real bh: body.height * sy_
            readonly property real bx: body.x + (body.width - bw) / 2
            readonly property real bd: bud.d * bud.scale
            readonly property real by: bud.y + (bud.d - bd) / 2
            readonly property real bl: bud.x + (bud.d - bd) / 2
            // Полоска над окнами к краю не липнет, капсула отрывается от него каплей
            readonly property real free: Isle.inBar || Place.top_ > 0 ? 0 : Math.max(0, Math.min(1, (body.height - 8) / 20))
            readonly property real edge: free * Math.min(1, Math.max(0, (body.y + body.height) / 24)) * pull(body.y, 7.5, 34)
            x: bx - 24; y: 0; width: Math.max(bx + bw, bud.visible ? bl + bd : 0, body.x + body.width) + 24 - x; height: body.y + bh + 16
            fill: win.skin; Behavior on fill { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            line: Theme.line; lw: slim.k * Theme.lineW; glass: Theme.glass * slim.k
            Spring { id: slim; readonly property real k: Math.min(1, value); kind: Motion.snap; to: root.mode === "strip" ? 0 : 1; eps: 0.01 }
            hot: near_.value; cursor: Qt.vector2d(here.point.position.x - x, here.point.position.y)
            Spring { id: near_; kind: Motion.gentle; to: win.near && Theme.glass > 0.01 ? 1 : 0; eps: 0.01 }
            shapes: {
                const o = [[24, body.y, bw, bh, body.radius, 0, 0]];
                if (bud.visible) o.push([bl - x, by, bd, bd, Theme.pill(bd), 0, Math.min(1, bk.value * 1.8) * pull(bl - bx - bw, 7.5, 26)]);
                if (edge > 0.1) o.push([24 + bw * 0.2, -40, bw * 0.6, 40, 2, 0, edge]);
                if (drip.on) o.push([24 + bw / 2 - 8, drip.value, 16, 16, 8, 0, 18 * Math.min(1, Math.max(0, (body.y - drip.value + 10) / 14))]);
                return o;
            }
            // Событие падает в капсулу каплей с края
            Spring { id: drip; property bool on: false; kind: Motion.snap; to: body.y + body.height / 2 - 8; eps: 0.5; onSettled: on = false }
            Connections { target: root; function onFell() { if (goo.visible && goo.free > 0.9 && Motion.on) { drip.on = true; drip.start(-18); } } }
        }
        Rectangle { // второе событие отделяется кружком
            id: bud
            readonly property bool on: !!root.second && root.visible && root.mode !== "card"
            readonly property real d: win.cap
            Spring { id: bk; to: bud.on ? 1 : 0; eps: 0.004 }
            property Source keep: null
            property Source cur: root.second
            onCurChanged: if (cur) keep = cur
            visible: bk.value > 0.02 && sy.value > -win.cap; width: d; height: d; radius: Theme.pill(d); color: goo.visible ? Theme.clear : win.skin; border.width: goo.visible ? 0 : Theme.lineW; border.color: Theme.line
            Glass {}
            // Каплей кружок выходит из края капсулы, поэтому считаем от его левого края, а не от середины
            readonly property real slip: d * (1 - scale) / 2
            x: body.x + body.width + (Theme.wet ? (8 + d) * bk.value - d - slip + d * (1 - scale) * (1 - bk.value) + tail.value - shift.value - 4 * lean.value : (d + 8) * bk.value - d); y: body.y + (root.mode === "wide" ? (body.height - d) / 2 : 0); scale: (0.4 + 0.6 * bk.value) * tap
            property real tap: budTouch.pressed ? 0.9 : budHover.hovered ? 1.06 : 1
            Behavior on tap { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
            Spring { id: tail; kind: Motion.snap; to: shift.value; eps: 0.2 }      // за капсулой идёт с опозданием, перемычка тянется
            Spring { id: lean; kind: Motion.snap; to: budTouch.pressed ? 1.6 : budHover.hovered ? 1 : 0; eps: 0.01 }      // под курсором тянется к капсуле
            Repeater { // кольцо доли вокруг значка
                model: (bud.keep?.level ?? -1) >= 0 ? 16 : 0
                Item { required property int index; anchors.centerIn: parent; rotation: index * 22.5; Rectangle { readonly property bool lit: parent.index < Math.round((bud.keep?.level ?? 0) * 16); width: 3; height: 3; radius: Theme.pill(3); x: -1.5; y: -bud.d / 2 + 4; color: lit ? bud.keep?.alert ? Theme.warn : Theme.text : Theme.dotOff; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.slowMs) } } } }
            }
            Icon { anchors.centerIn: parent; name: bud.keep?.icon ?? ""; size: bud.d * ((bud.keep?.level ?? -1) >= 0 ? 0.4 : 0.5) }
            Rectangle { visible: bud.keep?.alert ?? false; width: 8; height: 8; radius: Theme.pill(8); color: Theme.warn; x: parent.width - 11; y: 3 }
            HoverHandler { id: budHover }
            MouseArea { id: budTouch; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: Sfx.play("press"); onClicked: { bud.take(); Sfx.play("release"); } }
            function take() { const id = keep?.sid ?? ""; root.events = []; root.plan(); root.prefer = id; }        // имя запомнить до очистки: после неё в кружке уже другой
        }
        Sole { under: body; transform: Scale { origin.x: body.width / 2; origin.y: 0; xScale: 1 - 0.03 * press.value + 0.03 * hov.value; yScale: 1 - 0.05 * press.value + 0.05 * hov.value } }
        Rectangle {
            id: body
            width: Math.max(8, sw.value); height: Math.max(3, sh.value); radius: Math.min(sr.value, width / 2, height / 2); clip: true
            x: (win.width - width) / 2 + shift.value; y: sy.value
            color: goo.visible ? Theme.clear : win.skin; border.width: goo.visible || root.mode === "strip" ? 0 : Theme.lineW; border.color: Theme.line
            Behavior on color { enabled: !Theme.wet; ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
            Glass {}
            visible: sy.value > -height - 8
            GlitchHost { host: body; tag: "island" }
            transform: Scale { origin.x: body.width / 2; origin.y: 0; xScale: 1 - 0.03 * press.value + 0.03 * hov.value; yScale: 1 - 0.05 * press.value + 0.05 * hov.value }
            Rectangle { // полоска: доля трека или таймера
                visible: opacity > 0.01; opacity: root.mode === "strip" ? 1 : 0; height: parent.height; radius: height / 2; width: parent.width * Math.max(0.08, Math.min(1, root.shown?.strip ?? 1)); color: root.shown?.alert ? Theme.warn : Theme.text
                Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
            }
            MouseArea {
                id: touch
                property real from: 0
                property bool moved: false
                property real acc: 0
                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; preventStealing: true
                function at(e) { return mapToItem(null, e.x, 0).x; }
                onPressed: e => { from = at(e); moved = false; Sfx.play("press"); }
                onPositionChanged: e => { if (!pressed || root.mode === "card") return; const d = at(e) - from; if (Math.abs(d) > 8) moved = true; if (moved) { shift.jump(d * 0.6); } }
                onReleased: e => { Sfx.play("release"); if (moved) { const d = shift.value; if (Math.abs(d) > 34 && root.shown?.swiped(d < 0 ? -1 : 1)) { shift.start(-d * 0.8); } else { shift.start(d); } } }
                onCanceled: shift.start(shift.value)
                onClicked: e => { if (!moved) root.act(e.button); }
                onWheel: w => roll(w)
                function roll(w) { acc += w.angleDelta.y; while (Math.abs(acc) >= 120) { const n = acc > 0 ? 1 : -1; acc -= n * 120; root.shown?.turned(n); } }
            }
            Item {
                id: stack
                anchors.fill: parent
                property Loader now: a
                readonly property string key: root.visible && root.shown ? root.shown.sid + ":" + root.mode : ""
                onKeyChanged: {
                    if (!key) return; const next = now === a ? b : a; now = next;
                    next.sourceComponent = root.mode === "card" ? root.shown.card : root.mode === "wide" ? root.shown.wide : root.shown.small ?? root.shown.wide;
                }
                component Page: Loader {
                    id: page
                    readonly property bool on: stack.now === page && root.visible
                    x: root.mode === "card" ? (stack.width - win.cw) / 2 : (stack.width - width) / 2; y: root.mode === "card" ? Theme.l : (stack.height - height) / 2
                    enabled: on; opacity: on ? 1 : 0; scale: on ? 1 : 0.88
                    Behavior on opacity { NumberAnimation { duration: Motion.ms(page.on ? Motion.normalMs : Motion.fastMs) } }
                    Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
                    onOpacityChanged: if (opacity === 0 && !on) sourceComponent = null
                }
                Page { id: a }
                Page { id: b }
            }
        }
    }
}
