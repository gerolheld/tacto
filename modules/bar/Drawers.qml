import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.ui
import qs.services
import "drawers"
import "faces"

// Панель из ящиков: общей полосы нет, у края экрана только язычки. Под курсором выезжает один, остальные стоят на месте.
// Здесь окно, места язычков, мышь и карточки. Сам язычок рисует drawers/Drawer.qml, его содержимое drawers/Readout.qml.
// Всё считается вдоль края (along) и вглубь экрана (depth), поэтому одинаково работает на всех четырёх сторонах.
Scope {
    id: root
    required property var modelData
    PanelWindow { // место у окон держит отдельное пустое окно
        screen: root.modelData; visible: Place.solid; color: Theme.clear
        WlrLayershell.namespace: "tacto-bar-space"; WlrLayershell.layer: WlrLayer.Top
        anchors { left: Place.side !== "right"; right: Place.side !== "left"; top: Place.side !== "bottom"; bottom: Place.side !== "top" }
        implicitWidth: 1; implicitHeight: 1; exclusiveZone: Place.thick
        mask: Region {}
    }
    PanelWindow {
        id: win
        IdleInhibitor { window: win; enabled: Quick.awake }
        screen: root.modelData
        WlrLayershell.namespace: "tacto-bar"; WlrLayershell.layer: edit || under_ || Ctl.overview && !Hypr.filled(ws) ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: edit ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { left: true; right: true; top: true; bottom: true }
        color: Theme.clear
        Eye { parent: win.contentItem }
        // Нажатое тянут и за пределы полосы, поэтому на время нажатия окно ловит мышь целиком
        mask: Region { item: win.under_ || win.stage ? null : win.edit || touch.pressed ? full : strip; Region { item: win.open && win.slab ? win.slab : null } Region { item: pop.open ? pop.hit : null } }

        readonly property bool edit: Ctl.editBar
        // Пока расставляют виджеты, панель лежит поверх них полупрозрачной и мышь пропускает: видно, что под неё попадёт
        readonly property bool under_: Ctl.editWidgets
        onUnder_Changed: if (under_) { hot = ""; pop.close(); }
        readonly property bool stage: Games.staged(ws) && !Ctl.overview      // на игровом столе панели нет совсем
        onStageChanged: if (stage) { hot = ""; pop.close(); }
        Spring { id: ghost; to: win.stage ? 0 : win.under_ ? 0.6 : 1; eps: 0.004; Component.onCompleted: jump(1) }
        Binding { target: win.contentItem; property: "opacity"; value: ghost.value }
        readonly property string side: Place.side
        readonly property bool vert: Place.vert
        readonly property bool far: side === "right" || side === "bottom"
        readonly property real t: Place.t
        readonly property real room: vert ? height : width
        readonly property real step: Math.round(t * 1.3)     // шаг столов вдоль края
        readonly property var ws: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
        onEditChanged: { hot = ""; pop.close(); }
        readonly property string look: Settings.v.bar_look
        onLookChanged: { hot = ""; over = 0; spot = null; slab = null; pop.close(); }      // прежний облик ушёл вместе со своим наведением
        onSideChanged: { hot = ""; pop.close(); wave = -1; out.start(0); }

        // Места вдоль края. Каждый модуль это один язычок, столы это язычок на каждый стол
        function span(id) { return id === "desks" ? Spaces.shown.length * step : id === "clock" ? 58 : step; }
        function shows(p) { return p.on && (edit || p.show !== "smart" || talks(p.id)); }
        function talks(id) { return id === "spotify" ? Spotify.playing : id === "discord" ? Discord.talking || Discord.unread > 0 : id === "net" ? !Net.online : id === "volume" ? Audio.muted : true; }
        readonly property var laid: lay(Bars.list)
        function lay(list) {
            if (dial) return layDial(list);
            const at = {}, zone = {}, big = 16, pad = 14;
            Bars.zones.forEach(z => { let n = 0; const l = list.filter(p => p.zone === z && shows(p)); l.forEach(p => { if (n) n += 6; n += p.gap ?? 0; at[p.id] = n; n += span(p.id); }); zone[z] = { l: l, n: n }; });
            const s = zone.start.n, c = zone.center.n, e = zone.end.n, first = pad + (s ? s + big : 0);
            // Сверху посередине живёт островок, снизу док, поэтому на лежачей панели середина стоит сразу после начала
            const base = { start: pad, end: room - pad - e, center: vert ? Math.max(first, Math.min(room - pad - (e ? e + big : 0) - c, (room - c) / 2)) : first };
            Bars.zones.forEach(z => zone[z].l.forEach(p => at[p.id] += base[z]));
            return { at: at, zone: zone };
        }
        // Середины модулей на экране, для проверок
        function spy() { if (dial) return laid.at; const o = {}, c = side === "left" ? t / 2 : side === "right" ? width - t / 2 : side === "top" ? t / 2 : height - t / 2; for (const id in laid.at) { const a = laid.at[id] + span(id) / 2; o[id] = vert ? [c, a] : [a, c]; } return o; }
        Component.onCompleted: Bars.spies[screen.name] = spy
        readonly property var marks: {
            if (dial) return laid.marks; const l = []; Bars.zones.forEach(z => laid.zone[z].l.forEach(p => { const a = laid.at[p.id];
                if (p.id === "desks") Spaces.shown.forEach((k, i) => l.push({ id: k, part: "desks", pos: a + (i + 0.5) * step, len: step })); else l.push({ id: "@" + p.id, part: p.id, pos: a + span(p.id) / 2, len: span(p.id) }); }));
            // Крайние язычки ловят мышь и в самом углу экрана
            if (l.length) { l[0].corner = l[0].pos < room / 4; l[l.length - 1].corner = l[l.length - 1].pos > room * 3 / 4; } return l;
        }
        // Язычок убранного модуля живёт дальше, чтобы было кому уехать за край
        readonly property var ids: Bars.ids.filter(i => i !== "desks").map(i => "@" + i).concat(Spaces.shown)

        // Что под курсором. Пока мышь на выехавшем ящике, цель не меняется
        property real my: 0
        property string hot: ""
        property var spot: null          // последняя цель, остаётся на время ухода
        property Item slab: null         // выехавший ящик
        property int over: 0
        readonly property bool held: over > 0
        readonly property bool open: hot !== ""
        readonly property bool told: open && (!pop.open || pop.name === "tray")      // подробности уступают большой карточке, но не меню трея
        function find(a) { let best = null, d = 1e9; marks.forEach(m => { const q = Math.abs(a - m.pos) - m.len / 2 - (m.corner ? 20 : 0); if (q < d) { d = q; best = m; } }); return d < 12 ? best : null; }
        function aim(a) {
            my = a; const m = dial ? findDial(touch.mouseX + strip.x, touch.mouseY + strip.y) : find(a); if (!m || Survey.open && m.corner) return; away.stop();      // угол занят обзором
            if (m.id === hot) return;
            if (hot !== "") Sfx.play("tick"); hot = m.id; spot = m;
            if (pop.open) { if (pop.name === "tray") pop.close(); else Qt.callLater(wide, false); }      // открытая карточка едет следом
        }
        onUnderChanged: if (!under) away.restart()
        Connections { target: Survey; function onOpenChanged() { if (Survey.open && win.spot?.corner && !pop.open) win.hot = ""; } }
        onHeldChanged: if (held) away.stop(); else if (!under) away.restart()
        Timer { id: away; interval: 260; onTriggered: if (!win.held && !win.under && !pop.open) win.hot = "" }
        Connections { target: pop; function onOpenChanged() { if (!pop.open) away.restart(); } }

        // Прятки. Язычки уходят за край волной от курсора; событие и смена стола показываются и у спрятанной панели
        property bool peek: false
        readonly property bool hides: !edit && !under_ && (Settings.v.bar_hide === "always" || Settings.v.bar_hide === "windows" && Hypr.tiled(ws))
        readonly property bool inside: under || held || pop.open || touch.pressed
        onInsideChanged: if (inside) { gone.stop(); if (!peek) wave = my; peek = true; } else gone.restart()
        Timer { id: gone; interval: Math.max(60, Settings.v.bar_hideMs); onTriggered: win.peek = false }
        property real wave: -1           // откуда идёт волна, -1 от середины
        Spring { id: out; kind: Motion.gentle; to: win.hides && !win.peek ? 0 : 1; eps: 0.002; Component.onCompleted: start(0) }
        function shown(a) { const f = Math.min(1, Math.abs(a - (wave < 0 ? room / 2 : wave)) / room); return Math.max(0, Math.min(1.1, out.value * 1.7 - f * 0.7)); }
        property bool moved: false       // стол только что сменился
        Connections { target: Spaces; function onCurrentChanged() { if (win.hides) { win.moved = true; seen.restart(); } } }
        Timer { id: seen; interval: 1100; onTriggered: win.moved = false }

        // Состояние: в покое один знак, самый важный сейчас, иначе выбранный в настройках
        readonly property var signs: [Battery.low ? "battery" : "", Notifs.unread > 0 ? "bell" : "", Hypr.caps ? "caps" : "", !Net.online ? "net" : "", Audio.muted ? "volume" : "", Settings.v.bar_lead, "layout", Battery.has ? "battery" : ""].filter((s, i, l) => s && l.indexOf(s) === i)
        readonly property string lead: signs[0]
        // Служба трея должна работать всегда, а не с первого наведения: программы записываются в неё при своём запуске
        readonly property var tray: SystemTray.items.values.filter(i => !Settings.v.bar_trayHidden.includes(i.id))
        readonly property string layoutCode: Hypr.layout === "us" ? "EN" : Hypr.layout.toUpperCase()
        readonly property string layoutName: ({ us: L.t("Английская"), ru: L.t("Русская") })[Hypr.layout] ?? layoutCode
        function signIcon(k) { return ({ bell: "bellDot", caps: "caps", net: Net.icon, volume: Audio.icon, perf: Perf.icon, battery: Battery.icon })[k] ?? ""; }
        function signName(k) { return ({ layout: layoutName, bell: L.count(Notifs.unread, L.t("новое"), L.t("новых"), L.t("новых")), caps: "Caps Lock", net: Net.title, volume: Audio.muted ? L.t("Звук выключен") : Math.round(Audio.volume * 100) + "%", perf: Perf.title, battery: Battery.percent })[k] ?? ""; }
        function tapSign(k) { if (k === "layout") Hypr.nextLayout(); else if (k === "volume") Audio.toggleMute(); else if (k === "bell") Ctl.toggle("quick"); else if (k === "perf" || k === "battery") Ctl.openSettings("perf"); else if (k === "net") Ctl.openSettings("net"); }
        property bool news: false        // только что пришло уведомление
        Connections { target: Notifs; function onArrived() { win.news = true; calm.restart(); } }
        Timer { id: calm; interval: 3200; onTriggered: win.news = false }

        // Что делают щелчок, колесо и правая кнопка
        function tap(m) {
            const a = Bars.get(m.part)?.click ?? "own"; if (a !== "own" && m.part !== "desks") { Acts.run(a); return; }
            switch (m.part) {
            case "desks": Spaces.go(m.id); break; case "clock": Ctl.toggle("dash"); break; case "status": Ctl.toggle("quick"); break; case "volume": Audio.toggleMute(); break; case "net": wide(true); break;
            case "spotify": Spotify.toggle(); break; case "discord": Discord.talking ? Discord.toggleMic() : Discord.open(); break; case "logo": Ctl.toggle("launcher"); break; case "power": Ctl.toggle("power"); break;
            }
        }
        function turn(m, n) {
            const a = m && Bars.get(m.part)?.wheel; if (a && a !== "own" && m.part !== "desks") { Acts.turn(a, n); return; }
            const k = m?.part; if (k === "status" || k === "volume") { Audio.add(n * 0.05); Sfx.play("tick", Audio.volume); } else if (k === "clock") { Bright.add(n * Bright.step); Sfx.play("tick"); }
            else if (k === "spotify" && Spotify.hasVolume) { Spotify.setVolume(Spotify.volume + n * 0.05); Sfx.play("tick"); } else if (Settings.v.bar_wsScroll) Spaces.wheel(n);
        }
        readonly property var cards: ({ clock: "clock", desks: "desks", status: "audio", volume: "audio", net: "net", spotify: "spotify", discord: "discord" })
        function card(name, item, data) { pop.perch = name === "tray" ? item : null; pop.data_ = data ?? null; pop.request(name, item, true); }
        // Большая карточка: правая кнопка или потянуть от края
        function wide(click) { const n = spot && (cards[spot.part] ?? (click ? "menu" : "")); if (!n || !slab) { pop.close(); return; } pop.perch = null; pop.data_ = spot.part === "desks" ? spot.id : null; pop.request(n, slab, click); }
        // Нужны карточкам и Popout
        function show() {}
        function press(name, item, data) { card(name, item, data); }
        function leave(item) { pop.leave(item); }

        // Правка на экране: BarEdit общий с прежними обликами
        readonly property point org: Qt.point(0, 0)
        function want(id) { return span(id); }
        readonly property real size: room
        property point pull: Qt.point(0, 0)      // сдвиг, пока панель несут
        property string heldPart: ""
        property string hotPart: ""
        readonly property point hold: editor.hold
        readonly property BarEdit editor_: editor

        property real tug: 0             // насколько тянут от края
        Spring { id: down; kind: Motion.press; to: touch.pressed ? 1 : 0; eps: 0.004 }
        readonly property real press_: down.value
        readonly property real out_: Math.max(0, out.value)

        // «Дуга»: место это угол экрана. Последний из начала стоит в самой середине, центр это внутреннее кольцо,
        // остальное начало и конец это внешнее. Столы занимают всё, что в их кольце осталось свободным
        readonly property bool dial: Place.dial
        readonly property real cornerX: side === "top" || side === "right" ? width : 0
        readonly property real cornerY: side === "right" || side === "bottom" ? height : 0
        readonly property var radii: [26, 80, 110]
        readonly property bool wide_: dial && (edit || under || held || open)
        readonly property real dialR: laid.outer ? 132 : 98
        function onDial(ang, r) { return Qt.point(Math.abs(cornerX - Math.cos(ang) * r), Math.abs(cornerY - Math.sin(ang) * r)); }
        function layDial(list) {
            const at = {}, zone = {}, l = [], keys = Spaces.shown; Bars.zones.forEach(z => zone[z] = { l: list.filter(p => p.zone === z && shows(p)), n: 0 });
            const heads = zone.start.l.filter(p => p.id !== "desks"), core = heads[heads.length - 1] ?? null;
            const inner = zone.start.l.filter(p => p.id === "desks").concat(zone.center.l), outer = heads.slice(0, -1).concat(zone.end.l);
            function put(p, ring, ang, half) { const r = radii[ring], q = onDial(ang, r); at[p.id] = [q.x, q.y]; l.push({ id: "@" + p.id, part: p.id, ring: ring, ang: ang, half: half, r: r, pos: vert ? q.y : q.x, len: 30 }); }
            if (core) put(core, 0, Math.PI / 4, Math.PI / 4);
            [inner, outer].forEach((ring, n) => {
                const r = radii[n + 1], room = Math.PI / 2 - 0.1, has = ring.some(p => p.id === "desks"), mods = ring.length - (has ? 1 : 0), one = Math.min(30 / r, (has ? room * 0.6 : room) / Math.max(1, mods));
                const rest = has ? Math.min(room - one * mods, keys.length * 30 / r) : 0; let a = (Math.PI / 2 - one * mods - rest) / 2;
                ring.forEach(p => {
                    if (p.id !== "desks") { put(p, n + 1, a + one / 2, one / 2); a += one; return; }
                    const q = onDial(a + rest / 2, r), c = rest / keys.length; at.desks = [q.x, q.y];
                    keys.forEach((k, i) => { const g = a + c * (i + 0.5), w = onDial(g, r); l.push({ id: k, part: "desks", ring: n + 1, ang: g, half: c / 2, r: r, pos: vert ? w.y : w.x, len: 20 }); }); a += rest;
                });
            });
            return { at: at, zone: zone, marks: l, outer: outer.length > 0 };
        }
        function findDial(x, y) {
            const dx = Math.abs(x - cornerX), dy = Math.abs(y - cornerY), r = Math.hypot(dx, dy), a = Math.atan2(dy, dx); if (r > dialR + 4) return null;
            let ring = r < 56 ? 0 : r < 95 ? 1 : 2; if (!marks.some(m => m.ring === ring)) ring = ring === 2 ? 1 : 2; let best = null, d = 1e9;
            marks.forEach(m => { const q = Math.abs(m.ang - a) - m.half; if (m.ring === ring && q < d) { d = q; best = m; } }); return d * r < 14 ? best : null;
        }
        // Правке: насколько далеко от курсора встанет модуль при такой расстановке и вынесли ли его совсем
        function miss(list, id, x, y) {
            if (!dial) return Math.abs(lay(list).at[id] + span(id) / 2 - (vert ? y : x));
            if (id === "desks" && list.find(p => p.id === id)?.zone === "start") return 1e6;      // кольцу столов в середине не место
            const q = lay(list).at[id]; return q ? Math.hypot(q[0] - x, q[1] - y) : 1e6;
        }
        function outside(x, y) { return dial ? Math.hypot(x - cornerX, y - cornerY) > 190 : Math.abs(vert ? x - strip_.x - strip_.width / 2 : y - strip_.y - strip_.height / 2) > t * 1.7; }
        readonly property Item strip_: body

        // Курсор на самой панели. touch.containsMouse одному верить нельзя: после щелчка выехавший ящик забирает наведение,
        // MouseArea не узнаёт, что мышь ушла, и ящик оставался выдвинутым
        HoverHandler { id: here }
        readonly property bool under: touch.containsMouse && here.hovered

        Item { id: full; anchors.fill: parent }
        Item { id: tip; width: 1; height: 1 }      // где нажали правой кнопкой: отсюда растёт меню панели
        BarEdit { id: editor; anchors.fill: parent; bar: win; strip: body }
        Item { id: body; width: win.dial ? win.dialR : win.vert ? win.t : win.width; height: win.dial ? win.dialR : win.vert ? win.height : win.t; x: (win.side === "right" || win.cornerX > 0 && win.dial ? win.width - width : 0) + win.pull.x; y: (win.side === "bottom" || win.cornerY > 0 && win.dial ? win.height - height : 0) + win.pull.y }
        Item {
            id: strip
            readonly property real d: win.hides && !win.peek ? 2 : win.dial ? win.wide_ ? win.dialR + 4 : 68 : win.t + 6
            width: win.vert || win.dial ? d : win.width; height: win.vert && !win.dial ? win.height : d; x: win.dial && win.cornerX > 0 || win.side === "right" ? win.width - width : 0; y: win.dial && win.cornerY > 0 || win.side === "bottom" ? win.height - height : 0
            MouseArea {
                id: touch
                anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; preventStealing: true; enabled: !win.edit; pressAndHoldInterval: 520
                cursorShape: win.open ? Qt.PointingHandCursor : Qt.ArrowCursor
                property real from: 0
                property bool pulled: false
                function along(e) { return win.vert ? e.y : e.x; }
                function depth(e) { return (win.vert ? e.x : e.y) * (win.far ? -1 : 1); }
                onPositionChanged: e => {
                    if (!pressed) { win.aim(along(e)); return; }
                    win.tug = Math.max(0, depth(e) - from) * (win.dial ? 0 : 1); if (!pulled && win.tug > 46 && win.open) { pulled = true; Sfx.play("lift"); win.wide(true); }
                }
                onEntered: win.aim(win.vert ? mouseY : mouseX)
                onExited: if (!pressed) away.restart()
                onPressed: e => { from = depth(e); pulled = false; win.aim(along(e)); Sfx.play("press"); }
                onPressAndHold: e => { if (!pulled && win.tug < 10 && e.button === Qt.LeftButton) { pulled = true; Sfx.play("lift"); Ctl.editBar = true; } }
                onReleased: { win.tug = 0; if (pulled) loose.restart(); Sfx.play("release"); if (!win.under) away.restart(); }
                onCanceled: win.tug = 0
                onClicked: e => {
                    if (pulled) return; const m = win.dial ? win.findDial(e.x + strip.x, e.y + strip.y) : win.find(along(e)); if (!m) { if (e.button === Qt.RightButton) { const q = mapToItem(full, e.x, e.y); tip.x = q.x; tip.y = q.y; win.hot = ""; pop.perch = null; pop.data_ = null; pop.request("menu", tip, true); } return; }
                    if (e.button === Qt.RightButton) win.wide(true); else win.tap(m);
                }
                onWheel: w => win.turn(win.dial ? win.spot : win.find(along(w)), w.angleDelta.y > 0 ? 1 : -1)
            }
        }
        Timer { id: loose; interval: 500; onTriggered: { pop.pinned = false; if (!pop.stay) pop.leave(); } }      // вытянутую карточку отпустили: дальше живёт как обычная
        Item { // язычки. Пока панель несут мышью, едут вместе с ней
            id: kit
            x: win.pull.x; y: win.pull.y; width: win.width; height: win.height
            Repeater { model: ScriptModel { values: Settings.v.bar_look === "drawers" ? win.ids : [] } Drawer { bar: win } }
            Loader {
                anchors.fill: parent; active: Settings.v.bar_look !== "drawers"
                sourceComponent: ({ wire: wireC, mercury: mercuryC, dial: dialC })[Settings.v.bar_look] ?? null
                Component { id: wireC; Wire { bar: win } }
                Component { id: mercuryC; Mercury { bar: win } }
                Component { id: dialC; Dial { bar: win } }
            }
        }
        Item { id: reach; readonly property real d: (win.dial ? win.dialR + 6 : win.told && !win.vert && win.slab ? Settings.v.bar_look === "drawers" ? win.slab.height : win.t + 56 : win.t + 10); width: win.vert ? d : win.width; height: win.vert ? win.height : d; x: win.side === "right" ? win.width - width : 0; y: win.side === "bottom" ? win.height - height : 0 }     // от чего отступает большая карточка
        Popout { id: pop; anchors.fill: parent; bar: win; barHovered: win.under || win.held; stay: barHovered && win.spot?.id === win.hot; strip: reach }
    }
}
