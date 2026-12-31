import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services

// Рабочий стол с виджетами. Лежит под окнами, в режиме правки поднимается над ними.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property bool edit: Ctl.editWidgets
    readonly property var ws: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
    WlrLayershell.namespace: "tacto-widgets"
    WlrLayershell.layer: edit ? WlrLayer.Top : WlrLayer.Bottom
    // Клавиатуру стол берёт только ради заметки. Иначе новое окно на пустом столе остаётся без фокуса.
    // Сначала забираем её явно, потом держим мягко, чтобы щелчок по окну её вернул.
    readonly property bool typing: Widgets.typing > 0
    onTypingChanged: if (typing) grab.restart()
    Timer { id: grab; interval: 200 }
    readonly property int wins: ws?.toplevels?.values.length ?? 0
    onWinsChanged: if (typing) keys.forceActiveFocus()        // открылось окно: клавиатура ему
    WlrLayershell.keyboardFocus: edit ? WlrKeyboardFocus.Exclusive : !typing ? WlrKeyboardFocus.None : grab.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.clear
    // Пустое место ловит долгое нажатие и правую кнопку. Живым обоям с мышью его уступаем.
    readonly property bool whole: edit || !(Engine.showing && Settings.v.wall_engineMouse)
    mask: Region { item: win.whole ? all : null; regions: spots.instances }
    Variants { id: spots; model: win.whole ? [] : Widgets.list; Region { required property var modelData; x: grid.x + modelData.x * grid.step; y: grid.y + modelData.y * grid.step; width: grid.px(modelData.w); height: grid.px(modelData.h) } }
    Item { id: all; anchors.fill: parent }
    // Курсор над столом. Слушает само окно: соседние слои до отдельного элемента наведение не пропускают
    Eye { id: eye; parent: win.contentItem; Component.onCompleted: if (win.screen.name === "tacto-test") Probe.add("desk", win.contentItem) }
    // Пока кнопка зажата, наведение молчит: крутят громкость, а фон стоит и потом прыгает
    Item { anchors.fill: parent; z: 999; PointHandler { target: null; onPointChanged: if (active) Widgets.see(eye, point.position.x, point.position.y) } }
    readonly property real dock: Settings.v.dock_on && Settings.v.dock_hide !== "always" ? Settings.v.dock_size * 1.36 + 7 : 0     // док стоит на пустом столе
    readonly property bool busy: edit && (grid.dragging || !!Widgets.preview || field.boxing)     // тащат или тянут: кнопки уступают место
    property string opened: ""       // чей раскрыт список настроек
    onEditChanged: { opened = ""; naming = false; Widgets.preview = null; if (!edit) Widgets.picked = []; else { Widgets.past = []; Widgets.future = []; keys.forceActiveFocus(); } }
    property bool naming: false
    Spring { id: e_; to: win.edit ? 1 : 0; eps: 0.004 }
    Rectangle { anchors.fill: parent; color: Theme.veil; opacity: Math.min(1, e_.value * 1.25); visible: opacity > 0.01 }

    MouseArea { // пустое место: войти в правку, а в правке выделять рамкой
        id: field
        property point a: Qt.point(0, 0)
        property bool boxing: false
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; hoverEnabled: win.edit; pressAndHoldInterval: 420
        onPressed: e => { keys.forceActiveFocus(); a = Qt.point(e.x, e.y); boxing = false; if (win.edit && e.button === Qt.LeftButton) { win.opened = ""; tools.shut(); if (!(e.modifiers & Qt.ShiftModifier)) Widgets.picked = []; } }
        onPressAndHold: e => { if (!win.edit && e.button === Qt.LeftButton) { Ctl.editWidgets = true; Sfx.play("lift"); } }
        onClicked: e => { if (!win.edit && e.button === Qt.RightButton) { Ctl.editWidgets = true; Sfx.play("open"); } }
        onPositionChanged: e => {
            const g = mapToItem(grid, e.x, e.y); grid.cursor = Qt.vector2d(g.x, g.y);
            if (!win.edit || !(pressedButtons & Qt.LeftButton)) return; if (!boxing && Math.abs(e.x - a.x) + Math.abs(e.y - a.y) < 6) return; boxing = true;
            const p = mapToItem(grid, Math.min(a.x, e.x), Math.min(a.y, e.y)), q = mapToItem(grid, Math.max(a.x, e.x), Math.max(a.y, e.y)), r = { x: p.x / grid.step, y: p.y / grid.step, w: (q.x - p.x) / grid.step, h: (q.y - p.y) / grid.step };
            const l = Widgets.saved.filter(w => Widgets.hit(w, r)).map(w => w.id); if (l.join() !== Widgets.picked.join()) { Widgets.picked = l; Sfx.play("tick"); }
        }
        onReleased: boxing = false
        Rectangle { visible: field.boxing; x: Math.min(field.a.x, field.mouseX); y: Math.min(field.a.y, field.mouseY); width: Math.abs(field.mouseX - field.a.x); height: Math.abs(field.mouseY - field.a.y); radius: Theme.radiusS; color: Theme.alpha(Theme.text, 0.06); border.width: Theme.lineW; border.color: Theme.text2 }
    }
    Item {
        id: keys
        function act(ok) { Sfx.play(ok ? "tick" : "stop"); }
        // Буква по месту на клавиатуре, чтобы работало и в русской раскладке
        function is(e, key, code) { return e.key === key || e.nativeScanCode === code; }
        Keys.enabled: win.edit
        Keys.onEscapePressed: if (grid.dragging || Widgets.preview) grid.giveUp(); else if (win.opened) win.opened = ""; else if (tools.more) tools.shut(); else if (Widgets.picked.length) Widgets.picked = []; else Ctl.editWidgets = false
        Keys.onPressed: e => {
            if (grid.dragging || Widgets.preview) { if (e.modifiers & Qt.ControlModifier && is(e, Qt.Key_Z, 52)) grid.giveUp(); e.accepted = true; return; }      // виджет в руке: историю и выбор не трогаем
            const d = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key], p = Widgets.picked, ctrl = e.modifiers & Qt.ControlModifier, shift = e.modifiers & Qt.ShiftModifier;
            if (d) { if (!p.length) Widgets.picked = Widgets.ids.slice(0, 1); else act(shift ? Widgets.grow(p, d[0], d[1]) : Widgets.nudge(p, d[0], d[1])); }
            else if (ctrl && is(e, Qt.Key_Z, 52)) shift ? Widgets.redo() : Widgets.undo();      // Z в любой раскладке
            else if (ctrl && is(e, Qt.Key_A, 38)) Widgets.picked = Widgets.ids;                  // A
            else if (is(e, Qt.Key_L, 46) && p.length) Widgets.lock(p);                           // L
            else if ((e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) && p.length) { const l = p.filter(id => !Widgets.get(id)?.lock); if (l.length) Widgets.remove(l); else act(false); }      // запертое не удаляется, как и мышью
            else if (e.key === Qt.Key_Tab && Widgets.ids.length) Widgets.picked = [Widgets.ids[(Widgets.ids.indexOf(p[0]) + 1) % Widgets.ids.length]];
            else return;
            e.accepted = true;
        }
    }

    readonly property bool stage: !edit && Games.staged(ws)      // на игровом столе виджетов нет
    Item {
        id: grid
        opacity: win.stage ? 0 : 1; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        readonly property bool live: win.edit || !Hypr.tiled(win.ws) && !Perf.paused && Perf.woken > 0     // под плиткой окон виджеты не видны и молчат, в игре стоят на всех экранах
        onLiveChanged: if (live) Widgets.stir()
        readonly property real cell: Settings.v.widgets_cell
        readonly property real gap: Settings.v.widgets_gap
        readonly property real step: cell + gap
        // Сетка до самых краёв: виджет можно поставить и под панель, и под док
        readonly property real fw: win.width
        readonly property real fh: win.height
        // Мельче четверти ячейки сетка не бывает, поэтому начало от плотности не зависит
        readonly property real cols: Math.max(1, Math.floor((fw + gap) / step * 4) / 4)
        readonly property real rows: Math.max(1, Math.floor((fh + gap) / step * 4) / 4)
        function px(n) { return n * cell + (n - 1) * gap; }
        x: Math.round((fw - px(cols)) / 2); y: Math.round((fh - px(rows)) / 2); width: px(cols); height: px(rows)
        // Сколько четвертей ячейки у каждого края закрыто
        readonly property bool sized: win.width > 100 && win.height > 100
        function shut(n, off) { return Math.max(0, Math.ceil((n + gap * 0.4 - off) / step * 4) / 4); }
        Binding { target: Widgets; property: "edge"; when: grid.sized && grid.chief; value: ({ l: grid.shut(Place.left_, grid.x), t: grid.shut(Place.top_, grid.y), r: grid.shut(Place.right_, grid.x), b: grid.shut(Math.max(Place.bottom_, win.dock), grid.y), low: grid.shut(Place.bottom_, grid.y) }) }
        // Где начиналась прежняя сетка, поменьше
        // Расстановка на все экраны одна, поэтому место ей считает только самый большой
        readonly property bool chief: Quickshell.screens.reduce((a, c) => c.width * c.height > a.width * a.height ? c : a, Quickshell.screens[0] ?? win.modelData).name === win.modelData.name
        readonly property bool old: sized && chief && !Settings.v.widgets_whole
        onOldChanged: if (old) Qt.callLater(widen)
        function widen() { if (!old) return; const at = (a, b, all) => { const f = all - a - b - gap * 2, n = Math.max(1, Math.floor((f + gap) / step * 4) / 4); return a + gap + (f - px(n)) / 2; }; Widgets.cols = cols; Widgets.rows = rows; Widgets.widen((at(Place.left_, Place.right_, win.width) - x) / step, (at(Place.top_, Place.bottom_, win.height) - y) / step); }
        function lead() { if (sized && chief) { Widgets.cols = cols; Widgets.rows = rows; } }
        onColsChanged: lead()
        onRowsChanged: lead()
        onSizedChanged: lead()
        onChiefChanged: lead()
        Component.onCompleted: { lead(); if (old) Qt.callLater(widen); }

        // Перенос выбранных
        property bool dragging: false
        property real dx: 0
        property real dy: 0
        property real vel: 0
        property vector2d cursor: Qt.vector2d(-999, -999)
        function focusKeys() { keys.forceActiveFocus(); }
        function grab() { dx = 0; dy = 0; vel = 0; dragging = true; win.opened = ""; Widgets.preview = Widgets.shifted(Widgets.picked, 0, 0); Sfx.play("lift"); }
        function drag(x, y) {
            if (!dragging) return;
            vel = vel * 0.6 + (x - dx) * 24; dx = x; dy = y; calm.restart(); if (box) cursor = Qt.vector2d((box.x + box.w / 2) * step, (box.y + box.h / 2) * step);
            const p = Widgets.shifted(Widgets.picked, x / step, y / step); if (JSON.stringify(p) !== JSON.stringify(Widgets.preview)) { Widgets.preview = p; Sfx.play("tick"); }
        }
        // Виджет тянут прямо с полки: ставится под курсор и дальше едет, как любой другой
        property var fresh: null
        function fetch(type, p) { fresh = Widgets.fetch(type, p.x / step, p.y / step); if (!fresh) return false; grid.grab(); grid.carry(p); return true; }
        function carry(p) { if (fresh) drag(p.x - (fresh.x + fresh.w / 2) * step, p.y - (fresh.y + fresh.h / 2) * step); }
        // Esc посреди переноса: виджет возвращается, откуда взяли, а с полки не ставится
        function giveUp() { if (fresh) Widgets.land(true); Widgets.preview = null; fresh = null; dragging = false; vel = 0; Sfx.play("close"); }
        function drop() { if (!dragging) return; const ok = fresh ? Widgets.land() : Widgets.commit(); fresh = null; dragging = false; vel = 0; Sfx.play(ok ? "drop" : "error"); }
        Timer { id: calm; interval: 60; onTriggered: grid.vel = 0 }

        readonly property var box: { // общая рамка переносимых
            const p = Widgets.preview; if (!p) return null; const l = Object.values(p); if (!l.length) return null;
            const x = Math.min(...l.map(o => o.x)), y = Math.min(...l.map(o => o.y)); return { x: x, y: y, w: Math.max(...l.map(o => o.x + o.w)) - x, h: Math.max(...l.map(o => o.y + o.h)) - y };
        }
        // Линии выравнивания с соседями и с серединой стола
        readonly property var guides: {
            const b = box, moving = Widgets.preview, out = []; if (!b || !moving) return out;
            const at = (o, s, k) => k === 0 ? o[s] : k === 1 ? o[s] + (s === "x" ? o.w : o.h) / 2 : o[s] + (s === "x" ? o.w : o.h), pos = (v, k) => v * step - (k === 0 ? gap / 2 : k === 1 ? gap / 2 : gap / 2);
            const push = (v, p, a, z) => { const f = out.find(g => g.v === v && Math.abs(g.p - p) < 1); if (f) { f.a = Math.min(f.a, a); f.z = Math.max(f.z, z); } else out.push({ v: v, p: p, a: a, z: z }); };
            Widgets.list.filter(o => !moving[o.id]).forEach(o => [0, 1, 2].forEach(k => {
                if (Math.abs(at(b, "x", k) - at(o, "x", k)) < 0.01) push(true, pos(at(b, "x", k), k), Math.min(b.y, o.y) * step, Math.max(b.y + b.h, o.y + o.h) * step - gap);
                if (Math.abs(at(b, "y", k) - at(o, "y", k)) < 0.01) push(false, pos(at(b, "y", k), k), Math.min(b.x, o.x) * step, Math.max(b.x + b.w, o.x + o.w) * step - gap);
            }));
            if (Math.abs(b.x + b.w / 2 - cols / 2) < 0.13) push(true, width / 2, 0, height); if (Math.abs(b.y + b.h / 2 - rows / 2) < 0.13) push(false, height / 2, 0, width);
            return out;
        }

        Loader { // сетка живёт только в правке
            active: e_.value > 0.01; x: -grid.gap / 2; y: -grid.gap / 2; width: grid.width + grid.gap; height: grid.height + grid.gap; opacity: e_.value
            sourceComponent: ShaderEffect {
                property real unit: us.value
                property real major: grid.step
                property real gap: 0
                property real square: 1 - Theme.dots.round
                property real hot: hs.value
                property real reach: 120
                property real bad: Widgets.bad ? 1 : 0
                property vector2d px: Qt.vector2d(width, height)
                property vector2d cursor: Qt.vector2d(grid.cursor.x + grid.gap / 2, grid.cursor.y + grid.gap / 2)
                property vector4d goal: Qt.vector4d(gx.value, gy.value, gw.value, gh.value)
                property color ink: Theme.text
                property color accent: Theme.accent
                fragmentShader: Qt.resolvedUrl("../../ui/shaders/board.frag.qsb")
                property var last: ({ x: 0, y: 0, w: 1, h: 1 })
                readonly property var b: grid.box
                onBChanged: if (b) last = b
                Spring { id: us; kind: Motion.gentle; to: grid.step * Widgets.unit; eps: 0.1 }
                Spring { id: hs; kind: Motion.snap; to: grid.box ? 1 : 0; eps: 0.01 }
                Spring { id: gx; kind: Motion.snap; to: parent_.last.x * grid.step; eps: 0.2 }
                Spring { id: gy; kind: Motion.snap; to: parent_.last.y * grid.step; eps: 0.2 }
                Spring { id: gw; kind: Motion.snap; to: parent_.last.w * grid.step; eps: 0.2 }
                Spring { id: gh; kind: Motion.snap; to: parent_.last.h * grid.step; eps: 0.2 }
                id: parent_
            }
        }
        Repeater { model: ScriptModel { values: Widgets.ids } Frame { required property string modelData; wid: modelData; desk: grid; onOptions: win.opened = win.opened === wid ? "" : wid } }
        Repeater {
            model: win.edit ? grid.guides : []
            Rectangle { required property var modelData; z: 6; color: Widgets.bad ? Theme.text2 : Theme.accent; x: modelData.v ? modelData.p - 0.5 : modelData.a; y: modelData.v ? modelData.a : modelData.p - 0.5; width: modelData.v ? 1.5 : modelData.z - modelData.a; height: modelData.v ? modelData.z - modelData.a : 1.5; opacity: 0.8 }
        }
    }
    // Настройки одного виджета
    Card {
        id: opt
        readonly property var w: Widgets.get(win.opened)
        readonly property var t: Widgets.types[w?.type] ?? null
        property var keepT: null
        property string keepId: ""
        onTChanged: if (t) { keepT = t; keepId = win.opened; }
        visible: k.value > 0.01; z: 8; width: 320; height: col.implicitHeight + Theme.l * 2; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
        property real px: 0
        property real py: 0
        onWChanged: if (w) {
            const a = grid.mapToItem(null, w.x * grid.step, w.y * grid.step), b = grid.mapToItem(null, (w.x + w.w) * grid.step, 0);
            px = b.x + width + Theme.s < win.width ? b.x : Math.max(Theme.s, a.x - width - Theme.s); py = Math.max(Theme.m, Math.min(win.height - height - 120, a.y));
        }
        x: px; y: py; opacity: Math.min(1, k.value * 1.4); scale: 0.85 + 0.15 * k.value; transformOrigin: Item.Left
        Spring { id: k; to: win.opened && opt.t ? 1 : 0; eps: 0.004 }
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.xs
            Head { title: opt.keepT?.name ?? ""; font.pixelSize: Theme.tL }
            Btn { visible: opt.keepT?.id === "own"; width: parent.width; icon: "brush"; text: L.t("Собрать"); look: "accent"; onClicked: Ctl.open("craft", opt.keepId) }
            Repeater { model: (opt.keepT?.settings ?? []).concat(opt.keepT ? Widgets.common : []); OptRow { required property var modelData; it: modelData; visible: Widgets.fits(modelData, Widgets.opts(Widgets.get(opt.keepId))); val: Widgets.opts(Widgets.get(opt.keepId))[modelData.k]; onPut: v => Widgets.opt(opt.keepId, modelData.k, v) } }
        }
    }
    Shelf { id: tools; win: win; desk: grid; k: e_.value }
}
