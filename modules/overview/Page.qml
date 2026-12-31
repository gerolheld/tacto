import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "../../services/spread.js" as Spread

// Содержимое обзора на одном экране. Стол целиком отъезжает назад и становится карточкой, за ней ровный тёмный фон.
// Снизу вверх: фон, лента столов, карточка с окнами, поиск, то, что несут.
Item {
    id: page
    required property var screen
    required property var monitor
    readonly property bool main: Hyprland.focusedMonitor === monitor || Quickshell.screens.length < 2
    readonly property string cur: Survey.keyOf(monitor?.activeWorkspace)
    readonly property var paper: paper_
    property int flying: 0
    property bool ready: false           // картинки окон пришли, можно накрывать настоящие
    property bool awake: false           // мышью повели: до этого выбор клавишами она не сбивает
    property bool justDropped: false
    readonly property real k: back.value
    readonly property bool settled: ready && Survey.open && flying === 0 && k > 0.99
    readonly property bool gone: !Survey.open && k < 0.004 && flying === 0
    Spring { id: back; kind: Survey.open ? Motion.spring(200, 1) : Motion.spring(300, 1); to: page.ready && Survey.open ? 1 : 0; eps: 0.004; Component.onCompleted: jump(0) }

    function realOf(t) { const o = t?.lastIpcObject, m = t?.monitor ?? monitor; if (!o?.size) return { x: width * 0.3, y: height * 0.3, w: width * 0.4, h: height * 0.4 }; return { x: o.at[0] - (m?.x ?? 0), y: o.at[1] - (m?.y ?? 0), w: Math.max(1, o.size[0]), h: Math.max(1, o.size[1]) }; }

    // Размер экрана, на котором стоит окно: у соседнего он может быть другим
    // Свой экран меряем сами: сменили масштаб на ходу, а Quickshell ещё помнит прежний
    function areaOf(t) { const m = t?.monitor; return m?.width && Quickshell.screens.length > 1 && m.name !== page.screen.name ? { w: m.width / (m.scale || 1), h: m.height / (m.scale || 1) } : { w: width, h: height }; }
    // Во сколько раз этот экран ужать, чтобы он лёг в карточку w на h, и куда сдвинуть, чтобы встал посередине
    function lay(t, w, h) { const a = areaOf(t), q = Math.min(w / a.w, h / a.h); return { q: q, x: (w - a.w * q) / 2, y: (h - a.h * q) / 2 }; }
    // То же место, но для маленького стола: лента окон длиннее экрана, поэтому она ужимается целиком
    function fitOf(t) {
        const r = realOf(t), s = areaOf(t); let a = 0, b = s.w;
        Survey.on(Survey.keyOf(t?.workspace)).forEach(w => { if (w.lastIpcObject.floating) return; const q = realOf(w); a = Math.min(a, q.x - 12); b = Math.max(b, q.x + q.w + 12); });
        if (a > -30 && b < s.w + 30) return r;
        const q = s.w / (b - a); return { x: (r.x - a) * q, y: r.y * q + s.h * (1 - q) / 2, w: r.w * q, h: r.h * q };
    }

    // ---- картинки окон: одна на окно, её показывают и раскладка, и лента
    property var views: ({})
    property var pointed: null
    function view(t) { return t ? views[t.address] ?? null : null; }
    function hover(t, on) { if (on) pointed = t; else if (pointed === t) pointed = null; }
    Item {
        id: pool
        anchors.fill: parent; visible: false
        Repeater {
            id: shots
            model: ScriptModel { values: Survey.wins }
            ScreencopyView {
                id: shot
                required property var modelData
                readonly property var size: modelData.lastIpcObject?.size ?? [100, 100]
                readonly property string addr: modelData.address
                readonly property bool dying: Survey.dying.includes(addr)
                readonly property bool veiled: Gamebar.hushed(modelData)      // скрытое от показа Hyprland снять не даст и нам: в обзоре вместо копии значок
                width: size[0]; height: size[1]; captureSource: again || veiled ? null : modelData.wayland; paintCursor: false
                // Окно сменило размер или только что открылось: съёмка обрывается сама и сама не начинается
                property bool again: false
                Timer { running: Survey.open && !shot.hasContent && !shot.dying && !shot.veiled; interval: 350; repeat: true; onTriggered: { shot.again = true; shot.again = false; } }
                live: page.settled && !Survey.calm && !dying && (page.pointed === modelData || Settings.v.over_live === "all" || Settings.v.over_live === "desk" && Survey.view === "desk" && Survey.keyOf(modelData.workspace) === page.cur)
                layer.enabled: true; layer.smooth: true; layer.mipmap: true
                onHasContentChanged: page.check()
                Component.onCompleted: { page.views[addr] = shot; page.viewsChanged(); }
                Component.onDestruction: if (page.views && page.views[addr] === shot) { delete page.views[addr]; page.viewsChanged(); }
            }
        }
    }
    // Остальные обновляются по одному: каждый примерно раз в секунду
    Timer { property int n: 0; running: page.settled && !Survey.calm && shots.count > 0; repeat: true; interval: Math.max(60, 1000 / Math.max(1, shots.count)); onTriggered: { n = (n + 1) % shots.count; const v = shots.itemAt(n); if (v?.hasContent && !v.live && !v.dying) v.captureFrame(); } }
    function check() { if (ready) return; const l = Survey.on(cur); if (paper_.done && l.every(t => view(t)?.hasContent || Gamebar.hushed(t))) start_(); }
    function start_() { if (ready) return; ready = true; if (main) Survey.took = Date.now() - Survey.born; Survey.opened(); }
    Timer { running: true; interval: 90; onTriggered: page.start_() }     // чья-то картинка не пришла: вместо неё значок

    // ---- фон
    Paper { id: paper_; readonly property bool done: true; anchors.fill: parent; screenName: page.screen.name; visible: false; layer.enabled: true; layer.smooth: true; layer.mipmap: true }
    Repeater { // на местах окон фон непрозрачен сразу, иначе под копией мелькнёт само окно
        model: ScriptModel { values: page.ready ? Survey.on(page.cur) : [] }
        Item {
            required property var modelData
            readonly property var o: page.realOf(modelData)
            readonly property real b: Settings.v.win_border + 1         // вместе с рамкой
            readonly property var r: ({ x: o.x - b, y: o.y - b, w: o.w + 2 * b, h: o.h + 2 * b })
            x: Math.max(0, r.x); y: Math.max(0, r.y); width: Math.max(0, Math.min(page.width, r.x + r.w) - x); height: Math.max(0, Math.min(page.height, r.y + r.h) - y); clip: true
            ShaderEffect { property var source: paper_; x: -parent.x; y: -parent.y; width: page.width; height: page.height }
        }
    }
    // Настоящий стол с виджетами растворяется в первые мгновения, пока карточка ещё почти во весь экран, и так же возвращается
    readonly property real cover: Math.min(1, k * 4)
    Rectangle { anchors.fill: parent; color: Survey.back; opacity: page.cover; visible: opacity > 0 }
    readonly property var deck: { const a = room, w = Math.max(80, Math.min(a.w, a.h * ratio)), h = w / ratio; return { x: a.x + (a.w - w) / 2, y: a.y + (a.h - h) / 2, w: w, h: h }; }
    readonly property var table: { const d = deck, p = Math.round(d.h * 0.05); return { x: d.x + p, y: d.y + p, w: d.w - 2 * p, h: d.h - 2 * p }; }      // место под окна на карточке
    function atOf(r) { return [r.x + r.w / 2, r.y + r.h / 2, r.w / Math.max(1, width)]; }
    readonly property var whole: [width / 2, height / 2, 1]
    onWholeChanged: if (!ready) card.jump(whole)
    Flight { id: card; kind: Survey.open ? Motion.spring(230, 0.9) : Motion.spring(330, 1); to: !page.ready || !Survey.open ? page.whole : page.atOf(Survey.view === "all" ? page.slotOf(page.cur) : page.deck); onRunningChanged: page.flying += running ? 1 : -1 }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onClicked: Survey.hide(); onWheel: w => page.wheel(w) }
    HoverHandler { property point was: Qt.point(-1, -1); onPointChanged: { const p = point.position; if (was.x >= 0 && Math.hypot(p.x - was.x, p.y - was.y) > 3) page.awake = true; if (was.x < 0) was = Qt.point(p.x, p.y); } }

    property real _w: 0
    function wheel(w) { _w += w.angleDelta.y || -w.angleDelta.x; if (Math.abs(_w) < 110) return; const n = _w > 0 ? 1 : -1; _w = 0; Spaces.wheel(n); }

    // ---- лента и сетка столов
    readonly property string side: Place.free || Place.dial ? "left" : Place.side
    readonly property bool upright: side === "left" || side === "right"
    readonly property point away: side === "left" ? Qt.point(-280, 0) : side === "right" ? Qt.point(280, 0) : side === "top" ? Qt.point(0, -200) : Qt.point(0, 200)
    readonly property var keys: Survey.desks.concat(Survey.empty ? ["+"] : [])
    readonly property real ratio: width / Math.max(1, height)
    readonly property var strip: {
        // Лента показывает столько столов, чтобы их ещё было видно. Остальные ждут за краем и приезжают вслед за нынешним
        const cap = upright ? 12 : 10, at = Math.max(0, keys.indexOf(cur)), from = keys.length <= cap ? 0 : Math.max(0, Math.min(keys.length - cap, at - Math.floor(cap / 2)));
        const list = keys.slice(from, from + cap), n = list.length, g = 14, o = {}, pad = 26;
        let h = upright ? Math.min(122, (height - pad * 2 - g * (n - 1)) / n) : Math.min(210, (width - 80 - g * (n - 1)) / n) / ratio; const w = h * ratio, len = n * (upright ? h : w) + g * (n - 1);
        const x = side === "left" ? Math.max(Place.left_, 30) + 18 : side === "right" ? width - Math.max(Place.right_, 30) - 18 - w : 0, y = side === "top" ? Math.max(Place.top_, 30) + 16 : side === "bottom" ? height - Math.max(Place.bottom_, 30) - 16 - h : 0;
        keys.forEach((k, all) => { const i = Math.max(-1, Math.min(n, all - from)); o[k] = upright ? { x: x, y: (height - len) / 2 + i * (h + g), w: w, h: h } : { x: (width - len) / 2 + i * (w + g), y: y, w: w, h: h }; o[k].off = i < 0 || i >= n; });
        o.size = upright ? w : h; return o;
    }
    readonly property var board: {
        const n = keys.length, g = 26, a = { x: Math.max(Place.left_, 40) + 24, y: Math.max(Place.top_, 24) + 76 }, W = width - a.x - Math.max(Place.right_, 40) - 24, H = height - a.y - Math.max(Place.bottom_, 24) - 40, o = {};
        let best = 0, c = 1; for (let i = 1; i <= n; i++) { const w = Math.min((W - g * (i - 1)) / i, (H - g * (Math.ceil(n / i) - 1)) / Math.ceil(n / i) * ratio); if (w > best) { best = w; c = i; } }
        const h = best / ratio, rows = Math.ceil(n / c), top_ = a.y + (H - rows * h - (rows - 1) * g) / 2;
        keys.forEach((k, i) => { const r = Math.floor(i / c), m = Math.min(c, n - r * c); o[k] = { x: a.x + (W - m * best - (m - 1) * g) / 2 + (i % c) * (best + g), y: top_ + r * (h + g), w: best, h: h }; });
        o.cols = c; return o;
    }
    function slotOf(key) { return (Survey.view === "all" ? board : strip)[key] ?? { x: width / 2, y: height / 2, w: 10, h: 10 / ratio }; }
    function miniOf(t) { const s = slotOf(Survey.keyOf(t.workspace)), r = fitOf(t), l = lay(t, s.w, s.h), q = l.q; return { x: s.x + l.x + r.x * q, y: s.y + l.y + r.y * q, w: r.w * q, h: r.h * q }; }
    // Место под окна: всё, что осталось от ленты и поиска
    readonly property var room: {
        const s = strip.size + 18, l = Math.max(Place.left_, 30) + (side === "left" ? s : 0) + 34, r = Math.max(Place.right_, 30) + (side === "right" ? s : 0) + 34, t = Math.max(Place.top_, 14) + (side === "top" ? s + 14 : 0) + 78, b = Math.max(Place.bottom_, 14) + (side === "bottom" ? s : 0) + 22;
        return { x: l, y: t, w: width - l - r, h: height - t - b };
    }
    Repeater { id: minis; model: ScriptModel { values: page.keys } DeskMini { host: page; z: Survey.over === key ? 2 : 1 } }
    function openDesk(key) {
        if (Survey.view === "all") { const same = key === cur; if (!same) Survey.goDesk(key); Survey.hide(); }
        else if (key === cur) Survey.hide(); else Survey.goDesk(key);
    }

    // ---- окна стола. Сменили стол: прежние уезжают, новые приезжают
    property var last: ({})              // где окна были в последний миг: оттуда они и садятся, если стол сменился при закрытии
    ListModel { id: stages }
    readonly property int stacked: stages.count      // для проверок: в покое один
    readonly property bool passing: stages.count > 1 && Survey.open && Survey.view === "desk"
    property int _n: 0
    property int way: 0                  // куда едут столы: прежний должен узнать это раньше, чем перестанет быть нынешним
    function push(dir, how) { way = dir; stages.append({ sid: ++_n, key: cur, dir: dir, how: how }); }
    onReadyChanged: if (ready) push(0, "real")
    property string _cur: ""
    onCurChanged: {
        const was = _cur; _cur = cur; if (!ready || !was || was === cur) return;
        // На выходе Hyprland может на миг прыгнуть на прежний стол и вернуться: на экране этого быть не должно
        if (!Survey.open && (Survey.goal && cur !== Survey.goal || stages.count && stages.get(stages.count - 1).key === cur)) return;
        if (Survey.view === "all") card.jump(atOf(slotOf(cur)));      // в сетке ничего не едет: карточка сразу на месте нового стола, из неё он и вырастет
        const l = Spaces.keys, d = l.indexOf(cur) >= l.indexOf(was) ? 1 : -1; push(d, !Survey.open ? "land" : Survey.view === "all" ? "grid" : "side");
    }
    Component.onCompleted: { _cur = cur; Qt.callLater(check); }        // не раньше, чем пружины встанут на место
    function forget(sid) { for (let i = 0; i < stages.count; i++) if (stages.get(i).sid === sid) { stages.remove(i); return; } }
    readonly property bool stowed: Survey.view === "all" && Survey.open && flying === 0 && ready
    function covers(key) { return Survey.view === "all" && key === cur && !stowed; }
    Repeater {
        model: stages
        Item {
            id: stage
            required property int sid
            required property string key
            required property int dir
            required property string how
            readonly property bool now: sid === page._n
            readonly property var mine: Survey.on(key)
            readonly property var list: now && Survey.seeking ? mine.concat(Survey.hits.filter(t => !mine.includes(t)).slice(0, 24)) : mine
            readonly property var pos: { const l = now && Survey.seeking ? list.filter(t => Survey.hits.includes(t)) : list, a = page.table; return Spread.spread(l.map(t => { const r = page.realOf(t); return { id: t.address, x: r.x, y: r.y, w: r.w, h: r.h }; }), a, 34, 28, page.deck.w / page.width); }
            property int turn: 0         // куда уехать, когда стол сменится
            onNowChanged: { if (now) return; if (Survey.open && Survey.view === "all") { Qt.callLater(page.forget, sid); return; } turn = -(page.way || 1); if (!Motion.on || !Survey.open) leave.start(); }
            Spring { id: off; kind: Motion.spring(230, 0.9); to: stage.now ? 0 : stage.turn; eps: 0.002; Component.onCompleted: { if (stage.how === "side") start(stage.dir); else jump(0); } onSettled: if (!stage.now) page.forget(stage.sid) }
            Timer { id: leave; interval: Math.max(1, Motion.ms(Motion.normalMs)); onTriggered: page.forget(stage.sid) }
            readonly property real span: HyprConf.deskVert ? page.deck.h + 70 : page.deck.w + 70
            x: HyprConf.deskVert ? 0 : off.value * span; y: HyprConf.deskVert ? off.value * span : 0
            // Пока столы едут, они проходят под лентой, а не поверх неё
            width: page.width; height: page.height; z: page.passing ? 0 : 3
            // Едет плотным, гаснет только у самого края: сквозь новый стол не должен просвечивать прежний
            opacity: page.stowed ? 0 : !now && !Survey.open ? 0 : Math.max(0, Math.min(1, (1 - Math.abs(off.value)) * 5))
            enabled: opacity > 0.5
            onPosChanged: if (now) page.spots = pos
            Component.onCompleted: page.spots = pos
            RectangularShadow { anchors.fill: sheet; radius: sheet.radius; blur: 60; spread: 2; offset.y: 14; color: Theme.alpha(Survey.shade, 0.5); opacity: page.cover * Math.min(1, (1 - card.at[2]) * 8); visible: opacity > 0.01 }
            WinPic { // сам стол
                id: sheet
                of: paper_; width: page.width * card.at[2]; height: page.height * card.at[2]; x: card.at[0] - width / 2; y: card.at[1] - height / 2; opacity: page.cover
                radius: page.k * Math.min(Theme.radiusL, height * 0.12); fade: 0.1 * page.k
                Rectangle { anchors.fill: parent; radius: parent.radius; color: Theme.veil; opacity: stage.now && Survey.view === "desk" && (Survey.seeking || !stage.mine.length) ? page.k : 0; visible: opacity > 0.01; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
            }
            Repeater {
                model: ScriptModel { values: stage.list }
                WinCopy {
                    id: copy
                    required property var modelData
                    required property int index
                    host: page; win: modelData; z: (held || sel) && Survey.open ? 900 : index
                    out: stage.now && Survey.seeking && !Survey.hits.includes(win)
                    goal: !Survey.open ? null : Survey.view === "all" ? page.miniOf(win) : stage.pos[win.address] ?? null
                    Component.onCompleted: { const h = stage.born ? "mini" : stage.how; begin(h === "side" ? goal : h === "real" ? realOf_() : h === "land" ? page.last[win.address] ?? (Survey.view === "all" ? page.miniOf(win) : real) : page.miniOf(win)); go_(); }
                }
            }
            property bool born: false
            Timer { running: true; interval: 1; onTriggered: stage.born = true }
            Txt { visible: stage.now && !stage.mine.length && Survey.view === "desk" && !Survey.seeking; anchors.horizontalCenter: undefined; x: page.deck.x + (page.deck.w - width) / 2; y: page.deck.y + page.deck.h / 2 - 30; text: L.t("Пустой стол"); kind: "head"; font.pixelSize: Theme.tXl; opacity: page.k }
        }
    }
    property var spots: ({})

    // ---- перенос
    property var from_: null
    property bool homing: false
    function lift(t, r) { from_ = r; homing = false; justDropped = true; Survey.carry = t; const s = realOf(t); ghost.w = s.w; ghost.h = s.h; hand.jump([r.x + r.width / 2, r.y + r.height / 2, r.width / s.w]); Sfx.play("lift"); }
    function lead(p) {
        const s = Math.min(230 / ghost.w, 170 / ghost.h, from_.width / ghost.w); hand.to = [p.x, p.y, s]; let hit = "";
        for (const k of keys) { const q = slotOf(k); if (p.x > q.x - 7 && p.x < q.x + q.w + 7 && p.y > q.y - 7 && p.y < q.y + q.h + 7) hit = k; }
        if (hit !== Survey.over) { Survey.over = hit; if (hit) Sfx.play("tick"); }
    }
    function release() {
        const t = Survey.carry, k = Survey.over, ok = Survey.drop(t, k); Survey.over = ""; settle_.restart();
        if (ok) { const s = slotOf(k === "+" ? Survey.empty : k), r = realOf(t), l = lay(t, s.w, s.h), q = l.q; hand.to = [s.x + l.x + (r.x + r.w / 2) * q, s.y + l.y + (r.y + r.h / 2) * q, q]; }
        else { Sfx.play("release"); hand.to = [from_.x + from_.width / 2, from_.y + from_.height / 2, from_.width / ghost.w]; }
        homing = true; if (!hand.running) land();
    }
    function land() { if (!homing) return; homing = false; Survey.carry = null; }
    Timer { id: settle_; interval: 60; onTriggered: page.justDropped = false }
    Flight { id: hand; kind: page.homing ? Motion.spring(420, 0.95) : Motion.spring(700, 0.8); onLanded: page.land() }
    Item {
        id: ghost
        property real w: 100
        property real h: 100
        z: 20; visible: Survey.carry !== null; width: w * hand.at[2]; height: h * hand.at[2]; x: hand.at[0] - width / 2; y: hand.at[1] - height / 2
        rotation: page.homing ? 0 : Math.max(-7, Math.min(7, hand._v[0] * 0.004)); Behavior on rotation { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        WinPic { anchors.fill: parent; of: page.view(Survey.carry); visible: of?.hasContent ?? false; radius: Math.min(Theme.radiusM, 14); rim: Theme.focusW; line: Theme.accent }
        AppIcon { cls: Survey.carry?.lastIpcObject?.class ?? ""; size: 30; anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.bottom }
    }

    // ---- поиск и клавиши
    function arrow(dx, dy) {
        if (Survey.view === "all") {
            const l = keys, c = board.cols, i = Math.max(0, l.indexOf(Survey.desk)), n = i + dx + dy * c; if (n < 0 || n >= l.length) { Sfx.play("stop"); return; } Survey.desk = l[n]; Sfx.play("tick"); return;
        }
        const n = Spread.toward(spots, Survey.sel, dx, dy); if (n) { Survey.sel = n; Sfx.play("tick"); return; }
        // Дальше окон нет: в сторону столов это следующий стол
        if (!Survey.seeking && (HyprConf.deskVert ? dy : dx)) Spaces.step(HyprConf.deskVert ? dy : dx); else Sfx.play("stop");
    }
    function next(d) {
        if (Survey.view === "all") { const l = keys, i = l.indexOf(Survey.desk); Survey.desk = l[(i + d + l.length) % l.length]; Sfx.play("tick"); return; }
        const l = (Survey.seeking ? Survey.hits : Survey.on(cur).slice().reverse()).map(t => t.address); if (!l.length) return; Survey.sel = l[(l.indexOf(Survey.sel) + d + l.length) % l.length]; Sfx.play("tick");
    }
    function enter() {
        if (Survey.view === "all") { openDesk(Survey.desk); return; }
        if (Survey.offers.length) { const r = Survey.offers[Math.min(offer, Survey.offers.length - 1)]; Survey.leave(); Launch.go(r); return; }
        const t = Survey.byAddr(Survey.sel); if (t) Survey.pick(t); else if (Survey.seeking) find.shake(); else Survey.hide();
    }
    property int offer: 0
    Connections { target: Survey; function onOffersChanged() { page.offer = 0; } }
    Item {
        id: top_
        visible: page.main; z: 10; x: page.room.x + (page.room.w - width) / 2; y: page.room.y - 62 - (1 - page.k) * 60; width: Math.min(460, page.room.w); height: 44; opacity: Math.max(0, page.k * 1.5 - 0.5)
        readonly property real pull: Survey.view === "all" ? page.width / 2 - (page.room.x + page.room.w / 2) : 0
        transform: Translate { x: shift.value; Behavior on x { enabled: false; NumberAnimation {} } }
        // Вид сменили кнопкой: строка стоит, иначе кнопка уезжала из-под мыши, и второй щелчок закрывал обзор
        property real put: 0
        onPullChanged: if (!flip.hovered) put = pull
        Component.onCompleted: put = pull
        Spring { id: shift; to: top_.put; eps: 0.2; Component.onCompleted: jump(top_.pull) }
        Field {
            id: find
            width: parent.width - 52; thick: 44; icon: "search"; hint: L.t("Начни печатать: окно или программа"); color: Theme.panel; ownEscape: true
            onEdited: t => Survey.query = t
            onAccepted: page.enter()
            onCanceled: if (Survey.query !== "") { text = ""; Survey.query = ""; } else Survey.hide()
            input.Keys.onLeftPressed: e => { if (Survey.offers.length) page.offer = Math.max(0, page.offer - 1); else page.arrow(-1, 0); }
            input.Keys.onRightPressed: e => { if (Survey.offers.length) page.offer = Math.min(Survey.offers.length - 1, page.offer + 1); else page.arrow(1, 0); }
            input.Keys.onUpPressed: page.arrow(0, -1)
            input.Keys.onDownPressed: page.arrow(0, 1)
            input.Keys.onTabPressed: page.next(1)
            input.Keys.onBacktabPressed: page.next(-1)
            input.Keys.onPressed: e => {
                if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) { Spaces.step(e.key === Qt.Key_PageDown ? 1 : -1); e.accepted = true; }
                else if (e.key === Qt.Key_Delete && input.text === "" && Survey.view === "desk") { const t = Survey.byAddr(Survey.sel); Survey.shutWindow(t); e.accepted = true; }
            }
            Connections { target: Survey; function onQueryChanged() { if (Survey.query !== find.text) find.text = Survey.query; } }
        }
        Btn { id: flip; anchors.right: parent.right; size: 44; icon: Survey.view === "all" ? "window" : "tiles"; look: Survey.view === "all" ? "solid" : "plain"; color: look === "solid" ? Theme.solid : Theme.panel; focusable: false; onClicked: { Survey.query = ""; Survey.view = Survey.view === "all" ? "desk" : "all"; } }
    }
    function focusKeys() { find.focusInput(); }

    // Окон не нашлось: программы
    Column {
        z: 9; visible: opacity > 0.01; opacity: Survey.seeking && !Survey.hits.length ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        x: page.room.x + (page.room.w - width) / 2; y: page.room.y + page.room.h * 0.28; spacing: Theme.l
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Survey.offers.length ? L.t("Такого окна нет. Запустить?") : L.t("Ничего не нашлось"); font.pixelSize: Theme.tL; dim: true }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: Theme.m
            Repeater {
                model: ScriptModel { values: Survey.offers; objectProp: "id" }
                TactileSurface {
                    id: of
                    required property var modelData
                    required property int index
                    readonly property bool on: page.offer === index
                    width: 128; height: 128; radius: Theme.radiusL; color: on ? Theme.solid : Theme.panel; focusable: false; onHoveredChanged: if (hovered) page.offer = index
                    onClicked: { Survey.leave(); Launch.go(modelData); }
                    scale: 0.7; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
                    Image { anchors.horizontalCenter: parent.horizontalCenter; y: 22; width: 48; height: 48; source: of.modelData.image; sourceSize: Qt.size(96, 96); visible: source !== "" }
                    Txt { x: 10; width: parent.width - 20; y: 86; horizontalAlignment: Text.AlignHCenter; text: of.modelData.title; font.pixelSize: Theme.tS; color: of.on ? Theme.inkSolid : Theme.text }
                }
            }
        }
    }
}
