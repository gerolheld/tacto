import QtQuick
import qs.core
import qs.ui
import qs.services

// Одна карточка на все модули: переезжает между ними и меняет размер, а не закрывается и открывается.
// Всегда растёт внутрь экрана, на какой бы стороне ни стояла панель.
Item {
    id: root
    property var bar
    property Item strip
    readonly property bool vert: bar.vert
    readonly property bool before: vert ? strip.x + strip.width / 2 > width / 2 : strip.y + strip.height / 2 > height / 2   // карточка левее или выше панели
    property bool barHovered: false
    property bool stay: false        // курсор ещё на том, что открыло карточку
    property Item perch: null        // у вертикальной панели карточка встаёт над этим значком, а не сбоку (меню трея)
    readonly property bool above: perch && vert ? target.y > height / 2 : false
    property point target: Qt.point(0, 0)
    property real lift: 24
    property string name: ""
    property string shownName: ""
    property var data_: null
    property Item source: null
    property bool open: false
    property bool pinned: false
    property bool foot: false        // открыта нажатием: внизу строка «Править панель»
    readonly property real footH: foot ? 40 : 0
    property alias hit: card
    readonly property var files: ({ spotify: "SpotifyCard", discord: "DiscordCard", audio: "AudioCard", net: "NetCard", bt: "BtCard", layout: "LayoutCard", lock: "LocksCard", perf: "PerfCard", window: "WindowCard", menu: "MenuCard", tray: "TrayCard", clock: "ClockCard", desks: "DesksCard" })
    property real anchor: 0          // середина модуля вдоль панели

    function request(n, item, click) {
        closing.stop();
        if (!click && open && pinned && name === "tray") return;      // меню открыли нажатием: по дороге к нему соседние блоки его не подменяют
        if (click && open && name === n && source === item && pinned) { close(); return; }
        pinned = click; if (click || !open) foot = click && n !== "menu" && n !== "tray";
        if (open || click) _show(n, item); else { wait.n = n; wait.item = item; wait.restart(); }
    }
    function _show(n, item) {
        if (!files[n]) return;
        const same = name === n && open;
        source = item; name = n;
        const c = item.mapToItem(root, item.width / 2, item.height / 2), a = vert ? c.y : c.x; target = Qt.point(c.x, c.y);
        if (!open) { at.jump(perch && vert ? c.y + (above ? -60 : 60) : a); if (vert) hh.jump(60); else ww.jump(60); }
        anchor = a;
        if (!same) stack.push(n); else stack.feed(stack.now);
        open = true;
    }
    // Мышь ушла с блока. Если за это время уже навели на другой, ничего не трогаем.
    function leave(item) {
        if (item && wait.running && wait.item !== item) return;
        if (item && !wait.running && source !== item) return;
        wait.stop(); if (!pinned) _bye();
    }
    // Открыли вложенное меню, карточка стала ниже и сама ушла из-под курсора: ждём, пока до неё доведут мышь
    function _bye() { closing.interval = shrunk.running ? 2500 : 240; closing.restart(); }
    property real _tall: 0
    onWantHChanged: { if (open && wantH < _tall - 4) shrunk.restart(); _tall = wantH; }
    Timer { id: shrunk; interval: 700 }
    function close() { wait.stop(); open = false; pinned = false; }
    Timer { id: wait; property string n; property Item item; interval: 90; onTriggered: root._show(n, item) }
    Timer { id: closing; interval: 240; onTriggered: if (!over.hovered && !root.stay) root.close() }
    onBarHoveredChanged: if (!barHovered) { pinned = false; _bye(); }

    onVertChanged: close()
    readonly property real wantH: Math.min(height - (vert ? 0 : bar.t + Place.edge) - Theme.s * 3, stack.contentH + footH + Theme.m * 2)
    readonly property real wantW: stack.contentW + Theme.m * 2
    Spring { id: grow; to: root.open ? 1 : 0; eps: 0.004; onSettled: if (!root.open) stack.clear() }
    readonly property bool grown: open && grow.value > 0.55
    readonly property real lim: vert ? height : width
    readonly property real half: (vert ? wantH : wantW) / 2
    Spring { id: at; to: Math.max(root.half + Theme.s, Math.min(root.lim - root.half - Theme.s, !root.perch || !root.vert ? root.anchor : root.anchor + (root.above ? -1 : 1) * (root.half + root.lift))); eps: 0.05 }
    Spring { id: hh; to: root.wantH; eps: 0.05 }
    Spring { id: ww; to: root.wantW; eps: 0.05 }

    Rectangle {
        id: card
        visible: grow.value > 0.01
        x: root.vert && root.perch ? Math.max(Theme.s, Math.min(root.width - width - Theme.s, root.target.x - width / 2)) : root.vert ? root.before ? root.strip.x - Theme.s - width : root.strip.x + root.strip.width + Theme.s : at.value - width / 2
        y: !root.vert ? root.before ? root.strip.y - Theme.s - height : root.strip.y + root.strip.height + Theme.s : at.value - height / 2
        width: Math.max(40, ww.value); height: Math.max(40, hh.value)
        radius: Theme.radiusL
        color: Theme.panel
        Finish {}
        border.width: Theme.lineW; border.color: Theme.line
        opacity: Math.max(0, Math.min(1, grow.value * 1.5))
        clip: true
        transform: Scale {
            readonly property real near: root.before ? (root.vert ? card.width : card.height) + Theme.s : -Theme.s
            origin.x: root.vert && root.perch ? root.target.x - card.x : root.vert ? near : root.anchor - card.x; origin.y: root.vert ? root.anchor - card.y : near; xScale: (root.vert ? 0.25 : 0.4) + (root.vert ? 0.75 : 0.6) * grow.value; yScale: (root.vert ? 0.4 : 0.25) + (root.vert ? 0.6 : 0.75) * grow.value
        }
        HoverHandler { id: over; onHoveredChanged: if (!hovered) root.leave(); else closing.stop() }
        Btn { // вход в правку там, где его ищут: под правой кнопкой
            visible: opacity > 0.01; opacity: root.foot ? 1 : 0; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.s; anchors.horizontalCenter: parent.horizontalCenter
            icon: "edit"; look: "ghost"; size: 32; text: L.t("Править панель"); onClicked: { root.close(); Ctl.editBar = true; }
            Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        }
        Item {
            id: stack
            anchors.fill: parent; anchors.margins: Theme.m; anchors.bottomMargin: Theme.m + root.footH
            property Loader now: a
            readonly property real contentW: (now.item as Item)?.implicitWidth ?? 200
            readonly property real contentH: (now.item as Item)?.implicitHeight ?? 60
            function push(n) {
                const next = now === a ? b : a; now = next;
                next.setSource("cards/" + root.files[n] + ".qml", { bar: root.bar, pop: root });
                feed(next);
            }
            function feed(page) { const it = page.item; if (it && it.hasOwnProperty("payload")) it["payload"] = root.data_; }
            function clear() { a.source = ""; b.source = ""; root.name = ""; }
            component Page: Loader {
                id: page
                readonly property bool on: stack.now === page
                width: root.wantW - Theme.m * 2
                opacity: on ? 1 : 0
                enabled: on
                transform: Translate { x: page.on ? 0 : -16; Behavior on x { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } } }
                Behavior on opacity { NumberAnimation { duration: Motion.ms(page.on ? Motion.normalMs : Motion.fastMs / 2) } }
                onOpacityChanged: if (opacity === 0 && !on) source = ""
            }
            Page { id: a }
            Page { id: b }
        }
    }
}
