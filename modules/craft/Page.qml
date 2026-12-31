import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../services/craft.js" as C

// Всё окно сборки: слева блоки и заготовки, в середине живой виджет, справа настройки выбранного блока.
FocusScope {
    id: root
    property real k: 0
    property bool open: true
    property string wid: ""                  // пусто: новый
    property var d: C.tidy(null)
    property string mat: "auto"
    property string shape: "auto"
    property var size: [2, 2]
    property var own: null                   // размер, который у виджета на столе
    property string sel: ""
    property string said: ""
    property var tries: []                   // «Перемешать»: шесть вариантов
    property bool dirty: false
    property string view: "build"            // build или guest: сборка из блоков и сторонние
    Spring { id: vw; to: root.view === "guest" ? 1 : 0; eps: 0.003 }
    readonly property real kb: k * (1 - Math.max(0, Math.min(1, vw.value)))
    onViewChanged: { sel = ""; tries = []; forceActiveFocus(); }
    Connections { target: Guest; function onDesign(d) { root.keep(); root._put({ d: C.tidy(d), mat: root.mat, shape: root.shape }); root.view = "build"; root.said = Guest.said; } }
    readonly property var now: d.l.find(l => l.id === sel) ?? null
    readonly property var o: ({ d: d, mat: mat, shape: shape })
    onSelChanged: Sfx.play("tick")

    Component.onCompleted: {
        wid = Ctl.mode; Craft.page = root; Craft.rehearse = true; const k = Craft.draft;
        _first(); if (k && k.wid === wid && k.base === base) { _put(k); size = k.size; dirty = resumed = true; said = L.t("Здесь твоя незаконченная правка"); }
    }
    readonly property string base: JSON.stringify(Widgets.get(wid)?.o ?? null)      // виджет с тех пор изменили или номер занял другой: черновик не к месту
    property bool resumed: false             // продолжаем черновик: можно начать заново
    function again() { keep(); _first(); sel = ""; tries = []; resumed = false; Sfx.play("drop"); }
    function _first() {
        const w = Widgets.get(wid); if (w) { _put({ d: C.tidy(w.o?.d), mat: w.o?.mat ?? "auto", shape: w.o?.shape ?? "auto" }); size = own = [w.w, w.h]; } else { const r = C.ready[0]; _put({ d: C.tidy(r.d), mat: r.mat, shape: r.shape ?? "auto" }); size = r.s; }
    }
    Component.onDestruction: { if (Craft.page === root) Craft.page = null; Craft.rehearse = false; Craft.hand = ""; }
    // Закрыли без «Готово»: правка ждёт до следующего раза, пока жива оболочка
    onOpenChanged: if (!open) { Craft.rehearse = false; Craft.draft = dirty ? Object.assign(_shot(), { wid: wid, size: size, base: base }) : null; }

    // История
    property var past: []
    property var future: []
    property string _tag: ""
    Timer { id: calm; interval: 1200; onTriggered: root._tag = "" }
    function _shot() { return { d: d, mat: mat, shape: shape }; }
    function _put(s) { d = s.d; mat = s.mat; shape = s.shape; if (sel && !d.l.some(l => l.id === sel)) sel = ""; }
    // tag: движение ползунка или мыши это один шаг
    function keep(tag) { if (!tag || tag !== _tag) { past = past.concat([_shot()]).slice(-80); future = []; } _tag = tag ?? ""; if (tag) calm.restart(); dirty = true; said = ""; }
    function undo() { if (!past.length) { Sfx.play("stop"); return; } const s = past[past.length - 1]; future = future.concat([_shot()]); past = past.slice(0, -1); _tag = ""; _put(s); Sfx.play("tick"); }
    function redo() { if (!future.length) { Sfx.play("stop"); return; } const s = future[future.length - 1]; past = past.concat([_shot()]); future = future.slice(0, -1); _tag = ""; _put(s); Sfx.play("tick"); }

    function layers(l) { d = Object.assign({}, d, { l: l }); }
    function put(id, o, tag) { keep(tag); layers(d.l.map(l => l.id === id ? Object.assign({}, l, o) : l)); }
    function add(kind) {
        if (d.l.length >= C.MOST) { said = L.t("Больше восьми блоков нельзя: виджет станет тяжёлым"); Sfx.play("error"); return; }
        keep(); const id = C.fresh(d.l), n = C.layer({ id: id, k: kind }); layers(d.l.concat([n])); sel = id; Sfx.play("drop");
    }
    function twin(id) { const l = d.l.find(x => x.id === id); if (!l) return; if (d.l.length >= C.MOST) { add(""); return; } keep(); const n = Object.assign({}, l, { id: C.fresh(d.l), x: Math.min(1, l.x + 0.05), y: Math.min(1, l.y + 0.05) }); layers(d.l.concat([n])); sel = n.id; Sfx.play("drop"); }
    function drop(id) { keep(); layers(d.l.filter(l => l.id !== id)); if (sel === id) sel = ""; Sfx.play("release"); }
    function shift(id, n) { const i = d.l.findIndex(l => l.id === id), j = i + n; if (i < 0 || j < 0 || j >= d.l.length) { Sfx.play("stop"); return; } keep(); const l = d.l.slice(); l.splice(j, 0, l.splice(i, 1)[0]); layers(l); Sfx.play("tick"); }
    function use(r) { keep(); _put({ d: Object.assign(C.tidy(r.d), { n: d.n }), mat: r.mat ?? "auto", shape: r.shape ?? "auto" }); if (!own) size = r.s ?? size; sel = ""; tries = []; Sfx.play("drop"); }
    function roll() { if (!d.l.length) { Sfx.play("stop"); return; } const b = d; tries = [0, 1, 2, 3, 4, 5].map(() => C.mix(b)); Sfx.play("lift"); }
    function mine() {
        const n = d.n.trim() || L.t("Мой виджет"), had = Settings.v.widgets_mine.filter(m => m.n !== n);
        Settings.set("widgets.mine", had.concat([{ n: n, d: C.slim(d), mat: mat, shape: shape, s: size }])); said = L.t("Сохранено в «Мои»: ") + n; Sfx.play("on");
    }
    function done() {
        if (!d.l.length) { said = L.t("Добавь хотя бы один блок"); Sfx.play("error"); return; }
        const o = { d: C.slim(d), mat: mat, shape: shape };
        if (own) { Widgets.rig(wid, o); if (size[0] !== own[0] || size[1] !== own[1]) Widgets.resize(wid, size[0], size[1]); } else if (!Widgets.add("own", size, o)) { said = L.t("На столе нет места такого размера"); Sfx.play("error"); return; }
        dirty = false; Sfx.play("drop"); Ctl.close("craft");
    }
    function frame() { return stage.frame(); }
    function is(e, key, code) { return e.key === key || e.nativeScanCode === code; }
    focus: true
    Keys.onEscapePressed: if (tries.length) tries = []; else if (sel) sel = ""; else Ctl.close("craft")
    Keys.onPressed: e => {
        if (view === "guest") return; const a = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key], ctrl = e.modifiers & Qt.ControlModifier, big = e.modifiers & Qt.ShiftModifier;
        if (a && now) stage.nudge(a[0], a[1], big);
        else if (ctrl && is(e, Qt.Key_Z, 52)) big ? redo() : undo(); else if (ctrl && is(e, Qt.Key_D, 40)) twin(sel); else if ((e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) && now) drop(sel);
        else if (e.key === Qt.Key_Tab && d.l.length) sel = d.l[(d.l.findIndex(l => l.id === sel) + 1) % d.l.length].id; else return;
        e.accepted = true;
    }
    Rectangle { anchors.fill: parent; color: Theme.panel; opacity: Math.max(0, Math.min(1, root.k * 1.2)) }
    MouseArea { anchors.fill: parent; onPressed: { root.forceActiveFocus(); root.sel = ""; } }

    readonly property real top_: 66 + Theme.l
    component Side: Card { color: Theme.card; border.width: Theme.lineW; border.color: Theme.line; radius: Theme.radiusXl; y: root.top_; height: root.height - y - Theme.l; opacity: Math.max(0, Math.min(1, root.kb * 1.5 - 0.3)); visible: root.kb > 0.01; MouseArea { anchors.fill: parent; onPressed: root.forceActiveFocus() } }
    Item {
        id: head
        x: Theme.l; y: Theme.m - (1 - root.k) * 60; width: parent.width - Theme.l * 2; height: 54; opacity: Math.max(0, Math.min(1, root.k * 1.4))
        Head { id: cap; anchors.verticalCenter: parent.verticalCenter; title: L.t("Свой виджет"); font.pixelSize: Theme.tXl }
        Choice { id: views; x: cap.width + Theme.l; anchors.verticalCenter: parent.verticalCenter; options: [["build", L.t("Из блоков")], ["guest", L.t("Сторонний")]]; value: root.view; onPicked: v => root.view = v }
        Field { id: name; visible: opacity > 0.01; opacity: 1 - vw.value; x: views.x + views.width + Theme.l; anchors.verticalCenter: parent.verticalCenter; width: 200; hint: L.t("Как назвать"); ownEscape: true; text: root.d.n; onCanceled: root.forceActiveFocus(); onAccepted: root.forceActiveFocus(); onEdited: t => { root.keep("name"); root.d = Object.assign({}, root.d, { n: t.slice(0, 40) }); } }
        SwapTxt { visible: root.view === "build"; x: name.x + name.width + Theme.l; width: Math.max(0, acts.x - x - Theme.m); height: 24; anchors.verticalCenter: parent.verticalCenter; text: root.said; dim: true; pixelSize: Theme.tS }
        Row {
            id: acts
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
            Btn { visible: root.resumed && root.view === "build"; icon: "refresh"; text: L.t("Начать заново"); onClicked: root.again() }
            Btn { visible: root.view === "build"; icon: "undo"; enabled: root.past.length > 0; opacity: enabled ? 1 : 0.35; onClicked: root.undo() }
            Btn { visible: root.view === "build"; icon: "undo"; enabled: root.future.length > 0; opacity: enabled ? 1 : 0.35; transform: Scale { origin.x: 19; xScale: -1 } onClicked: root.redo() }
            Btn { visible: root.view === "build"; icon: "star"; text: L.t("В мои"); onClicked: root.mine() }
            Btn { icon: "close"; text: L.t("Закрыть"); onClicked: Ctl.close("craft") }
            Btn { visible: root.view === "build"; icon: "check"; text: root.own ? L.t("Готово") : L.t("Поставить на стол"); look: "accent"; onClicked: root.done() }
        }
    }
    Side { id: lside; x: Theme.l - (1 - root.kb) * 120; width: 330; Blocks { page: root; anchors.fill: parent; anchors.margins: Theme.l } }
    Side { id: rside; x: root.width - width - Theme.l + (1 - root.kb) * 120; width: 340; Knobs { page: root; anchors.fill: parent; anchors.margins: Theme.l } }
    Stage { id: stage; page: root; x: lside.width + Theme.l * 2; y: root.top_; width: root.width - x - rside.width - Theme.l * 2; height: root.height - y - Theme.l; opacity: Math.max(0, Math.min(1, root.kb * 1.3)); visible: root.kb > 0.01; scale: 0.94 + 0.06 * root.kb }
    Loader { active: vw.value > 0.01; x: Theme.l; y: root.top_; width: root.width - Theme.l * 2; height: root.height - y - Theme.l; sourceComponent: Outside { page: root; k: vw.value * root.k } }
}
