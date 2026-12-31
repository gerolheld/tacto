import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "parts"
import "../../core/phys.js" as Phys

// Панель из отдельных модулей. У каждого модуля свои пружины места, поэтому при смене стороны
// детали сами перелетают из столбца в строку. Место у окон занимает второе, пустое окно.
Scope {
    id: root
    required property var modelData
    PanelWindow {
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
        WlrLayershell.namespace: "tacto-bar"
        WlrLayershell.layer: edit || under_ || Ctl.overview && !Hypr.filled(ws) ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: edit ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { left: true; right: true; top: true; bottom: true }
        color: Theme.clear
        Eye { parent: win.contentItem }
        mask: Region { item: win.under_ || win.stage ? null : win.edit ? full : strip; Region { item: pop.open ? pop.hit : null } Region { item: win.hides ? lip : null } }

        readonly property bool edit: Ctl.editBar
        // Пока расставляют виджеты, панель лежит поверх них полупрозрачной и мышь пропускает
        readonly property bool under_: Ctl.editWidgets
        onUnder_Changed: if (under_) pop.close()
        readonly property bool stage: Games.staged(ws) && !Ctl.overview      // на игровом столе панели нет совсем
        onStageChanged: if (stage) pop.close()
        Spring { id: ghost; to: win.stage ? 0 : win.under_ ? 0.6 : 1; eps: 0.004; Component.onCompleted: jump(1) }
        Binding { target: win.contentItem; property: "opacity"; value: ghost.value }
        readonly property string look: Settings.v.bar_look
        readonly property bool vert: Place.vert
        readonly property real t: Place.t
        readonly property real body: look === "thread" ? Math.round(t * 0.8) : look === "board" ? t - 8 : t
        readonly property bool slim: look === "edge" || look === "caps"      // детали без своих подложек, значки в одну нитку
        readonly property color face: look === "board" || slim ? Theme.clear : Theme.alpha(look === "thread" ? Theme.base : Theme.bar, Settings.v.bar_opacity)
        readonly property color faceLine: look === "board" || slim || !Settings.v.bar_lines ? Theme.clear : Theme.line
        // В покое значки приглушены и видно только главное. Мышь мелькнула мимо: не просыпаемся
        property bool awake: false
        property color ink: awake ? Theme.text : Theme.text2
        Behavior on ink { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
        readonly property bool looked: inside || edit
        onLookedChanged: if (looked) { doze.stop(); if (edit || hides) awake = true; else wake.start(); } else { wake.stop(); doze.start(); }
        Timer { id: wake; interval: 80; onTriggered: { win.grip(); win.awake = true; } }
        Timer { id: doze; interval: 550; onTriggered: win.awake = false }
        property var pings: ({})         // модули, которым есть что сказать
        function ping(id, on) { if (!!pings[id] === on) return; const o = Object.assign({}, pings); o[id] = on; pings = o; }
        function shows(p) { return awake || !!pings[p.id] || Bars.calm(p); }
        readonly property real space: look === "board" ? Math.max(9, Settings.v.bar_space) : Settings.v.bar_space
        readonly property var ws: Hyprland.monitorFor(screen)?.activeWorkspace ?? null

        // Карточка: модуль зовёт show при наведении, press при щелчке
        function show(name, item, data) { if (Settings.v.bar_popouts && !edit) { pop.data_ = data ?? null; pop.request(name, item, false); } }
        function press(name, item, data) { if (!edit) { pop.data_ = data ?? null; pop.request(name, item, true); } }
        function leave(item) { pop.leave(item); }

        // Прятки
        property bool peek: false
        readonly property bool hides: !Place.free && !edit && !under_ && (Settings.v.bar_hide === "always" || Settings.v.bar_hide === "windows" && Hypr.tiled(ws))
        readonly property bool inside: over.hovered || lipOver.hovered || pop.open
        onInsideChanged: if (inside) { gone.stop(); peek = true; } else gone.restart()
        Timer { id: gone; interval: Settings.v.bar_hideMs; onTriggered: win.peek = false }
        Spring { id: hid; to: win.hides && !win.peek ? 1 : 0; eps: 0.002; Component.onCompleted: start(1) }

        // Раскладка вдоль панели
        // Длина названия окна лежит отдельно: она сама зависит от длины остальных
        property var wants: ({})
        property real titleWant: 0
        property var mosts: ({})
        function most(id) { return id === "title" ? titleWant : Math.max(want(id), mosts[id] || 0); }
        function full(id, n) { if (mosts[id] === n) return; const o = Object.assign({}, mosts); o[id] = n; mosts = o; }
        function want(id) { return id === "title" ? titleWant : wants[id] || 0; }
        function report(id, n) { if (id === "title") { titleWant = n; return; } if (wants[id] === n) return; const o = Object.assign({}, wants); o[id] = n; wants = o; }
        readonly property real room: (vert ? height : width) - Place.edge * 2
        readonly property var laid: lay(Bars.list)
        readonly property real titleRoom: { // сколько достаётся названию окна
            const p = Bars.get("title"); if (!p) return 0; const sum = z => Bars.list.filter(q => q.on && q.zone === z && q.id !== "title" && wants[q.id] > 0).reduce((s, q) => s + most(q.id) + _gap(q), 0);
            const c = sum("center"); if (p.zone === "center" || !c || Settings.v.bar_length === "content" || Place.free) return Math.max(t, room - sum("start") - c - sum("end") - 60);
            // Середина уходит от центра, если с другой стороны тесно или рядом островок: название уступает и там
            const far = sum(p.zone === "start" ? "end" : "start"), edge = look === "board" ? 22 : 0, isle = p.zone === "start" && Isle.nearBar && Isle.width > 0 ? Isle.width + space * 2 : 0;
            return Math.max(t, (isle ? (room - isle) / 2 - c : Math.min((room - c) / 2, room - c - far - space * 1.5 - edge)) - sum(p.zone) - space * 3);
        }
        function _gap(p) { return (p.join && !slim ? 2 : space) + (p.gap ?? 0); }
        readonly property real pad: look === "caps" ? Math.round(t * 0.24) : 0        // запас капсулы по краям
        function lay(list) {
            const out = {}, zone = {}, turn = {}, tight = Place.free || Settings.v.bar_length === "content", isle = Isle.nearBar && Isle.width > 0 ? Isle.width + space * 2 : 0;    // место островка: модули центра встают слева от него
            // Короткую панель островок режет пополам: начало и столы прижаты к нему слева, конец справа
            const split = tight && isle > 0 && Settings.v.bar_align === "center"; let used = [];
            Bars.zones.forEach(z => {
                let n = 0; const all = list.filter(p => p.on && p.zone === z && want(p.id) > 0), l = [], calm = all.map(p => Bars.calm(p));
                all.forEach((p, i) => {
                    const up = shows(p);
                    // Спрятанный снаружи от видимого держит своё место, иначе видимое убегало бы из-под курсора. Остальные места не занимают
                    const hold = !up && (split || !tight) && (split ? z === "end" ? calm.indexOf(true, i) >= 0 : z === "start" && calm.lastIndexOf(true, i) >= 0 : z === "end" ? calm.lastIndexOf(true, i) >= 0 : z === "start" && calm.indexOf(true, i) >= 0);
                    turn[p.id] = Math.max(0, Math.min(...calm.map((c, j) => c ? Math.abs(i - j) : 99)) - 1) % 90;
                    if (up || hold) { if (n) n += _gap(p); const more = split && z === "end" && up ? most(p.id) - want(p.id) : 0; out[p.id] = n + more; n += want(p.id) + more; if (up) l.push(p); } else out[p.id] = n;
                });
                zone[z] = { l: l, n: n, all: all.reduce((s, p, i) => s + (i ? _gap(p) : 0) + most(p.id), 0) }; if (n) used.push(z);
            });
            const pad = look === "caps" ? win.pad : look === "edge" ? 14 : look !== "board" ? 0 : tight ? 8 : 22, big = look === "caps" ? win.pad * 2 + 8 : space * 1.5; let from = 0, to = room, mid = -1;
            const base = {}, s = zone.start.n, c = zone.center.n, e = zone.end.n, sa = zone.start.all, ea = zone.end.all;      // sa и ea: сколько займут, когда раскроются. Столы встают с этим запасом и потом не двигаются
            if (split) {
                const w = look === "caps" ? win.pad : 0, out_ = Math.max(0, pad - ((room - isle) / 2 - w - c - (s ? (c ? big : 0) + s : 0)));
                base.center = (room - isle) / 2 - w - c + out_; base.start = base.center - (c ? big : 0) - s; base.end = (room + isle) / 2 + w;
                from = (s ? base.start : c ? base.center : e ? base.end : room / 2) - pad; to = (e ? base.end + e : c ? base.center + c : s ? base.start + s : room / 2) + pad;
            }
            else if (tight) { let p = pad; used.forEach((z, i) => { if (i) p += big; base[z] = p; p += zone[z].n; }); p += pad; const pos = Place.free ? Phys.clamp(vert ? Settings.v.bar_freeY : Settings.v.bar_freeX, 0, 1) : Settings.v.bar_align === "start" ? 0 : Settings.v.bar_align === "end" ? 1 : 0.5, m = used.includes("center") ? base.center + c / 2 : -1;
                // Раскрылась: то, к чему подвели мышь, стоит на месте (не нашлось, так столы), остальное растёт в стороны
                const g = awake && !edit && anchor ? Bars.zones.find(z => zone[z].l.some(p => p.id === anchor.id)) : null;
                const a = Phys.clamp(g ? anchor.at - base[g] - out[anchor.id] - root_(anchor.id) : awake && !edit && still >= 0 && m >= 0 ? still - m : pos * (room - p), 0, Math.max(0, room - p)); mid = m + a; used.forEach(z => base[z] += a); from = a; to = a + p; }
            else if (isle) { base.start = pad; base.end = room - e - pad; base.center = Math.max(s ? sa + big + pad : pad, (room - isle) / 2 - c - (look === "caps" ? win.pad : 0)); }
            else { base.start = pad; base.end = room - e - pad; base.center = Math.max(s ? sa + big + pad : pad, Math.min(room - c - (ea ? ea + big : 0) - pad, (room - c) / 2)); }
            Bars.zones.forEach(z => zone[z].l.forEach(p => out[p.id] += base[z]));
            return { at: out, from: from, to: to, base: base, zone: zone, turn: turn, mid: mid };
        }
        // Середины модулей на экране, для проверок
        function spy() { const o = {}; Bars.zones.forEach(z => laid.zone[z].l.forEach(p => { const a = laid.at[p.id] + want(p.id) / 2; o[p.id] = vert ? [org.x + t / 2, org.y + a] : [org.x + a, org.y + t / 2]; })); return o; }
        Component.onCompleted: { Bars.spies[screen.name] = spy; if (screen.name !== "WAYLAND-1") Probe.add("bar", win.contentItem); }
        property real still: -1          // середина короткой панели в покое
        property var calmly: ({})        // середины модулей в покое, вдоль панели
        property var anchor: null        // модуль под мышью в миг, когда панель проснулась
        onLaidChanged: if (!awake && !edit) { still = laid.mid; const o = {}; Bars.zones.forEach(z => laid.zone[z].l.forEach(p => o[p.id] = laid.at[p.id] + want(p.id) / 2)); calmly = o; }
        function grip() {
            const at = (vert ? over.point.position.y : over.point.position.x) + laid.from; let best = null, d = t;
            for (const id in calmly) { const n = Math.abs(calmly[id] - at) - want(id) / 2; if (n < d) { d = n; best = id; } }
            anchor = over.hovered && best ? { id: best, at: laid.at[best] + root_(best) } : null;
        }
        function root_(id) { return Bars.get(id)?.zone === "end" ? want(id) : 0; }        // край, от которого модуль растёт: у конца панели он дальний
        function miss(list, id, x, y) { return Math.abs(lay(list).at[id] + want(id) / 2 - (vert ? y - org.y : x - org.x)); }
        function outside(x, y) { return Math.abs(vert ? x - strip.x - strip.width / 2 : y - strip.y - strip.height / 2) > t * 1.7; }
        readonly property real size: laid.to - laid.from
        // Начало панели в окне
        readonly property point org: {
            const e = Place.edge, s = Place.side, m = vert ? room : t, n = vert ? t : room;
            if (Place.free) return Qt.point(Phys.clamp(Settings.v.bar_freeX, 0, 1) * (width - n - e * 2) + e, Phys.clamp(Settings.v.bar_freeY, 0, 1) * (height - m - e * 2) + e);
            const h = (t + e + 6) * hid.value; return Qt.point(s === "left" ? e - h : s === "right" ? width - e - t + h : e, s === "top" ? e - h : s === "bottom" ? height - e - t + h : e);
        }
        property point pull: Qt.point(0, 0)      // сдвиг, пока панель несут
        property string heldPart: ""
        property string hotPart: ""

        Item { id: full; anchors.fill: parent }
        Item { id: tip; width: 1; height: 1 }      // где нажали правой кнопкой: отсюда растёт меню панели
        Item { // край, который вытаскивает спрятанную панель
            id: lip
            readonly property real a: Place.edge + win.laid.from
            x: win.vert ? Place.side === "left" ? 0 : win.width - 2 : a; y: win.vert ? a : Place.side === "top" ? 0 : win.height - 2; width: win.vert ? 2 : win.size; height: win.vert ? win.size : 2
            HoverHandler { id: lipOver; enabled: win.hides }
        }
        Rectangle { // точки обоев под панелью гасим: рядом с мелкими значками они рябят
            readonly property real d: win.t + Place.edge + Math.max(8, Place.edge)
            visible: opacity > 0.01; opacity: Wall.kind === "dots" && !Settings.v.bar_dots && Place.solid ? 1 : 0; color: Theme.base
            Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
            x: Place.side === "right" ? win.width - width : 0; y: Place.side === "bottom" ? win.height - height : 0; width: win.vert ? d : win.width; height: win.vert ? win.height : d
        }
        BarEdit { id: editor; anchors.fill: parent; bar: win; strip: strip }
        Item {
            id: strip
            x: win.org.x + (win.vert ? 0 : win.laid.from) + win.pull.x; y: win.org.y + (win.vert ? win.laid.from : 0) + win.pull.y; width: win.vert ? win.t : win.size; height: win.vert ? win.size : win.t
            HoverHandler { id: over }
            MouseArea { // колесо по свободному месту: в первой половине громкость, во второй яркость
                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; pressAndHoldInterval: 450; enabled: !win.edit
                onPressAndHold: { Ctl.editBar = true; Sfx.play("lift"); }
                onClicked: e => { if (e.button !== Qt.RightButton) return; const q = mapToItem(full, e.x, e.y); tip.x = q.x; tip.y = q.y; win.press("menu", tip); }
                onWheel: w => {
                    const d = w.angleDelta.y > 0 ? 1 : -1;
                    if (win.vert ? w.y < height / 2 : w.x < width / 2) { if (Settings.v.bar_volScroll) Audio.add(d * 0.05); }
                    else if (Settings.v.bar_briScroll) Bright.add(d * Bright.step);
                    Sfx.play("tick");
                }
            }
            Item { // дальше координаты окна
                x: -strip.x; y: -strip.y; width: win.width; height: win.height
                Repeater { // капсулы: одна мягкая подложка на группу, растёт вместе с ней
                    model: Bars.zones
                    Rectangle {
                        id: caps
                        required property string modelData
                        readonly property real n: win.laid.zone[modelData]?.n ?? 0
                        readonly property bool on: win.look === "caps" && n > 0
                        readonly property real from: (win.vert ? win.org.y + win.pull.y : win.org.x + win.pull.x) + (win.laid.base[modelData] ?? 0) - win.pad
                        readonly property real side: win.vert ? win.org.x + win.pull.x : win.org.y + win.pull.y
                        Spring { id: ca; kind: Motion.snap; to: caps.from; eps: 0.05 }
                        Spring { id: cb; kind: Motion.snap; to: caps.from + caps.n + win.pad * 2; eps: 0.05 }
                        Spring { id: cs; to: caps.side; eps: 0.05 }
                        Spring { id: ck; to: caps.on ? 1 : 0; eps: 0.004 }
                        visible: ck.value > 0.01; opacity: Math.max(0, Math.min(1, ck.value))
                        x: win.vert ? cs.value : ca.value; y: win.vert ? ca.value : cs.value; width: win.vert ? win.t : Math.max(0, cb.value - ca.value); height: win.vert ? Math.max(0, cb.value - ca.value) : win.t
                        radius: Theme.pill(win.t) * Settings.v.bar_round / 100; color: Theme.alpha(Theme.bar, Settings.v.bar_opacity); border.width: Settings.v.bar_lines ? Theme.lineW : 0; border.color: Theme.line
                        Finish {}
                    }
                }
                Rectangle { // плата, кромка или нить под модулями
                    id: plate
                    readonly property bool flat: win.look === "edge"
                    readonly property real c: win.look === "board" || flat ? win.t : win.look === "thread" ? 2 : 0
                    Spring { id: px_; to: strip.x; eps: 0.1 }
                    Spring { id: py_; to: strip.y; eps: 0.1 }
                    Spring { id: pw; to: win.vert ? plate.c : strip.width; eps: 0.1 }
                    Spring { id: ph; to: win.vert ? strip.height : plate.c; eps: 0.1 }
                    visible: opacity > 0.01; opacity: win.look === "parts" || win.look === "caps" ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
                    x: px_.value + (win.vert ? (win.t - width) / 2 : 0); y: py_.value + (win.vert ? 0 : (win.t - height) / 2); width: Math.max(0, pw.value); height: Math.max(0, ph.value)
                    radius: flat && Place.edge < 1 && !Place.free ? 0 : Math.min(Theme.radiusL, Math.min(width, height) / 2) * Settings.v.bar_round / 100
                    color: win.look === "thread" ? Theme.line : flat ? Theme.alpha(Theme.base, Settings.v.bar_opacity) : Theme.alpha(Theme.bar, Settings.v.bar_opacity); border.width: win.look === "board" || flat && Settings.v.bar_lines ? Theme.lineW : 0; border.color: Theme.line
                    Finish {}
                }
                Repeater { // сцепки и швы
                    model: win.slim ? [] : Bars.list.filter(p => p.on && win.want(p.id) > 0)
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property var prev: { const l = win.laid.zone[modelData.zone]?.l ?? []; return l[l.findIndex(p => p.id === modelData.id) - 1] ?? null; }
                        readonly property Item a: prev ? slots.itemAt(Bars.ids.indexOf(prev.id)) : null
                        readonly property Item b: slots.itemAt(Bars.ids.indexOf(modelData.id))
                        readonly property bool neck: win.look === "parts"
                        readonly property real p0: !a ? 0 : win.vert ? a.y + a.height : a.x + a.width
                        readonly property real p1: !b ? 0 : win.vert ? b.y : b.x
                        readonly property real gap: p1 - p0
                        readonly property real thin: neck ? win.t * 0.44 * Math.max(0, 1 - Math.max(0, gap - 2) / 12) : win.t - 16
                        visible: !!a && !!b && a.visible && b.visible && a.opacity > 0.6 && b.opacity > 0.6 && win.look !== "thread" && (neck ? !!modelData.join && gap < 14 : gap < 40)
                        readonly property real len: neck ? gap + 12 : 1
                        readonly property real at: neck ? p0 - 6 : (p0 + p1) / 2
                        readonly property real mid: !b ? 0 : win.vert ? b.x + b.width / 2 : b.y + b.height / 2
                        x: win.vert ? mid - thin / 2 : at; y: win.vert ? at : mid - thin / 2; width: win.vert ? thin : len; height: win.vert ? len : thin; color: neck ? win.face : Theme.line
                    }
                }
                Repeater { // винты по концам платы
                    model: win.look === "board" && Theme.hardware && Settings.v.bar_length === "full" && !Place.free ? 2 : 0
                    Screw { required property int index; turn: 30 + index * 50; size: 8; x: win.vert ? plate.x + plate.width / 2 - 4 : index ? plate.x + plate.width - 15 : plate.x + 7; y: win.vert ? index ? plate.y + plate.height - 15 : plate.y + 7 : plate.y + plate.height / 2 - 4 }
                }
                Repeater {
                    id: slots
                    model: Bars.ids
                    Item {
                        id: slot
                        required property string modelData
                        required property int index
                        readonly property Part part: ld.item as Part
                        readonly property var conf: Bars.get(modelData)
                        readonly property bool goal: (conf?.on ?? false) && (part?.want ?? 0) > 0 && win.shows(conf)
                        property bool on: false      // модули выходят по очереди от видимых соседей
                        onGoalChanged: { lag.stop(); if (goal && win.awake && Motion.staggerMs > 0) { lag.interval = 1 + (win.laid.turn[modelData] ?? 0) * Motion.staggerMs * 1.4; lag.start(); } else on = goal; }
                        Timer { id: lag; onTriggered: slot.on = slot.goal }
                        readonly property bool held: win.heldPart === modelData
                        readonly property real along: win.laid.at[modelData] ?? 0
                        // Сосед под курсором отодвигает сцепленные с ним детали, сам он стоит на месте
                        readonly property real shove: {
                            if (!win.hotPart || win.hotPart === modelData || win.look !== "parts") return 0; const l = win.laid.zone[Bars.get(modelData)?.zone]?.l ?? [], i = l.findIndex(p => p.id === modelData), h = l.findIndex(p => p.id === win.hotPart); if (i < 0 || h < 0) return 0;
                            return i === h - 1 && l[h].join ? -5 : i === h + 1 && l[i].join ? 5 : 0;
                        }
                        readonly property real len: part?.want ?? 0
                        readonly property real tx: win.org.x + win.pull.x + (win.vert ? (win.t - win.body) / 2 : along + shove)
                        readonly property real ty: win.org.y + win.pull.y + (win.vert ? along + shove : (win.t - win.body) / 2)
                        Spring { id: sx; kind: slot.index % 2 ? Motion.space : Motion.snap; to: slot.held ? editor.hold.x - slot.width / 2 : slot.tx; eps: 0.05 }
                        Spring { id: sy; kind: slot.index % 2 ? Motion.space : Motion.snap; to: slot.held ? editor.hold.y - slot.height / 2 : slot.ty; eps: 0.05 }
                        Spring { id: sw; kind: Motion.snap; to: win.vert ? win.body : slot.len; eps: 0.05 }
                        Spring { id: sh; kind: Motion.snap; to: win.vert ? slot.len : win.body; eps: 0.05 }
                        Spring { id: vis; to: slot.on || slot.held ? 1 : 0; eps: 0.004 }
                        Component.onCompleted: { on = goal; if (win.width > 100) { sx.jump(tx); sy.jump(ty); } }
                        x: sx.value; y: sy.value; width: Math.max(1, sw.value); height: Math.max(1, sh.value); z: held ? 5 : hov.hovered ? 1 : 0
                        visible: vis.value > 0.01; opacity: Math.max(0, Math.min(1, vis.value * 1.3)) * (held && editor.out ? 0.45 : 1); scale: (0.5 + 0.5 * vis.value) * (held ? 1.08 : 1); rotation: held && editor.out ? 6 : 0
                        Behavior on rotation { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
                        HoverHandler { id: hov; enabled: !win.edit; onHoveredChanged: if (hovered) { cool.stop(); win.hotPart = slot.modelData; } else cool.restart() }
                        Timer { id: cool; interval: 140; onTriggered: if (win.hotPart === slot.modelData && !hov.hovered) win.hotPart = "" }
                        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: w => { const n = w.angleDelta.y > 0 ? 1 : -1, a = Bars.get(slot.modelData)?.wheel; if (a && a !== "own") Acts.turn(a, n); else if (!slot.part?.wheel(n)) w.accepted = false; } }
                        Loader {
                            id: ld
                            anchors.fill: parent
                            Component.onCompleted: { const d = Bars.partDefs[slot.modelData]; if (d) setSource("parts/" + d.file + ".qml", { bar: win, pid: slot.modelData }); }     // в миг смены облика список ещё от ящиков
                            onLoaded: { const p = item as Part; if (!p) return; p.hot = Qt.binding(() => win.hotPart === slot.modelData && !win.edit); win.full(slot.modelData, p.most); win.report(slot.modelData, p.want); win.ping(slot.modelData, p.ping); }
                        }
                        Connections { target: slot.part; function onWantChanged() { win.report(slot.modelData, slot.part.want); } function onMostChanged() { win.full(slot.modelData, slot.part.most); } function onPingChanged() { win.ping(slot.modelData, slot.part.ping); } }
                        MouseArea { // правка: модуль берётся и переставляется
                            anchors.fill: parent; enabled: win.edit; visible: win.edit; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: e => { const q = mapToItem(full, e.x, e.y); editor.lift(slot.modelData, q.x, q.y); }
                            onPositionChanged: e => { const q = mapToItem(full, e.x, e.y); editor.carry(q.x, q.y); }
                            onReleased: editor.drop()
                            onCanceled: editor.cancel()
                        }
                    }
                }
            }
        }
        Popout { id: pop; anchors.fill: parent; bar: win; barHovered: over.hovered; strip: strip }
    }
}
