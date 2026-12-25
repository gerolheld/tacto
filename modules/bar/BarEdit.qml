import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../../core/phys.js" as Phys

// Правка панели на экране: всю панель тащат к любому краю или в свободное место, модули переставляют по одному.
Item {
    id: root
    property var bar
    property Item strip
    property point hold: Qt.point(0, 0)      // где курсор держит модуль
    property bool out: false                 // модуль вынесли, отпускание его выключит
    property string aim: ""                  // край, к которому прилипнет панель
    property bool naming: false
    property bool moving: false
    readonly property bool edit: Ctl.editBar
    visible: k.value > 0.01
    Spring { id: k; to: root.edit ? 1 : 0; eps: 0.004 }
    onEditChanged: { naming = false; Bars.preview = null; bar.heldPart = ""; if (edit) { bar.hotPart = ""; keys.forceActiveFocus(); } }

    // Перенос модуля
    function lift(id, x, y) { bar.heldPart = id; hold = Qt.point(x, y); out = false; Sfx.play("lift"); }
    function carry(x, y) {
        const id = bar.heldPart; if (!id) return; hold = Qt.point(x, y);
        const c = bar.vert ? x - strip.x - strip.width / 2 : y - strip.y - strip.height / 2, o = Math.abs(c) > bar.t * 1.7; if (o !== out) { out = o; Sfx.play(o ? "release" : "tick"); }
        if (out) { Bars.preview = Bars.saved.map(p => p.id === id ? Object.assign({}, p, { on: false }) : p); return; }
        // Встаём перед первым, чья середина дальше курсора. Часть панели берём у ближайшего соседа.
        const a = (bar.vert ? y : x) - (bar.vert ? bar.org.y : bar.org.x), l = [];
        Bars.zones.forEach(z => (bar.laid.zone[z]?.l ?? []).forEach(p => { if (p.id !== id) l.push({ id: p.id, zone: z, a: bar.laid.at[p.id], b: bar.laid.at[p.id] + bar.want(p.id) }); }));
        const i = l.findIndex(p => (p.a + p.b) / 2 > a), next = i < 0 ? null : l[i], prev = i < 0 ? l[l.length - 1] : l[i - 1], dn = next ? Math.abs(next.a - a) : 1e9, dp = prev ? Math.abs(a - prev.b) : 1e9, far = Math.min(dn, dp) > 130;
        const zone = far ? a < bar.room / 3 ? "start" : a > bar.room * 2 / 3 ? "end" : "center" : dn < dp ? next.zone : prev.zone, before = next && next.zone === zone ? next.id : "";
        const n = Bars.moved(id, zone, before); if (JSON.stringify(n) !== JSON.stringify(Bars.list)) { Bars.preview = n; Sfx.play("tick"); }
    }
    function drop() { const n = Bars.preview; bar.heldPart = ""; if (n) { Bars.put(n); Bars.preview = null; } Sfx.play(out ? "error" : "drop"); out = false; }
    function cancel() { bar.heldPart = ""; Bars.preview = null; out = false; }

    Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: 0.5 * Math.min(1, k.value) }
    MouseArea { anchors.fill: parent; enabled: root.edit; acceptedButtons: Qt.AllButtons; onClicked: Ctl.editBar = false }
    Item { id: keys; Keys.onEscapePressed: Ctl.editBar = false }

    Repeater { // края, к которым можно прилепить
        model: ["left", "top", "right", "bottom"]
        Rectangle {
            required property string modelData
            readonly property bool v: modelData === "left" || modelData === "right"
            readonly property bool hot: root.aim === modelData
            Spring { id: g; kind: Motion.snap; to: root.moving ? parent.hot ? root.bar.t : 10 : 0; eps: 0.1 }
            width: v ? g.value : root.width - 160; height: v ? root.height - 160 : g.value
            x: modelData === "left" ? Theme.s : modelData === "right" ? root.width - width - Theme.s : 80; y: modelData === "top" ? Theme.s : modelData === "bottom" ? root.height - height - Theme.s : 80
            radius: Math.min(Theme.radiusM, g.value / 2); color: hot ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.text, 0.14); border.width: hot ? Theme.focusW : 0; border.color: Theme.accent
        }
    }
    // Рамка вокруг панели. За неё, свободное место или ручку панель переносят целиком
    Rectangle {
        id: frame
        x: root.strip.x - 8; y: root.strip.y - 8; width: root.strip.width + 16; height: root.strip.height + 16; radius: Theme.radiusL; color: Theme.alpha(Theme.text, 0.05); border.width: Theme.focusW; border.color: root.moving ? Theme.accent : Theme.text3; opacity: k.value
        Rectangle {
            id: knob
            readonly property bool before: root.bar.vert ? frame.x + frame.width / 2 > root.width / 2 : frame.y + frame.height / 2 > root.height / 2
            width: 40; height: 40; radius: Theme.pill(40); color: Theme.solid; scale: grab.pressed ? 0.9 : grab.containsMouse ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
            x: root.bar.vert ? before ? -32 : parent.width - 8 : (parent.width - 40) / 2; y: root.bar.vert ? (parent.height - 40) / 2 : before ? -32 : parent.height - 8
            Icon { anchors.centerIn: parent; name: "grip"; color: Theme.inkSolid; accent: false; size: 22 }
        }
        MouseArea {
            id: grab
            property point a: Qt.point(0, 0)
            anchors.fill: parent; anchors.margins: -34; enabled: root.edit; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: e => { a = mapToItem(root, e.x, e.y); root.moving = true; Sfx.play("lift"); }
            onPositionChanged: e => {
                if (!pressed) return; const q = mapToItem(root, e.x, e.y); root.bar.pull = Qt.point(q.x - a.x, q.y - a.y);
                const d = [["left", q.x], ["right", root.width - q.x], ["top", q.y], ["bottom", root.height - q.y]].sort((m, n) => m[1] - n[1])[0], s = d[1] < 150 ? d[0] : ""; if (s !== root.aim) { root.aim = s; Sfx.play("tick"); }
            }
            onReleased: r => {
                if (Bars.drawers && !root.aim) root.aim = Place.side; const q = mapToItem(root, r.x, r.y), s = root.strip, e = Place.edge, w = root.width - s.width - e * 2, h = root.height - s.height - e * 2, x = Phys.clamp((s.x - e) / Math.max(1, w), 0, 1), y = Phys.clamp((s.y - e) / Math.max(1, h), 0, 1), aim = root.aim, still = Math.abs(root.bar.pull.x) + Math.abs(root.bar.pull.y) < 6;
                root.moving = false; root.aim = ""; root.bar.pull = Qt.point(0, 0); if (still) return;
                if (aim) Settings.set("bar.side", aim);
                else { // во всю длину плавать негде, поэтому ставим серединой под курсор
                    if (!Place.free) { Settings.set("bar.freeVert", Place.vert); Settings.set("bar.side", "free"); const n = root.bar.size, m = root.bar.t, vw = Place.vert ? m : n, vh = Place.vert ? n : m; Settings.set("bar.freeX", Phys.clamp((q.x - vw / 2 - e) / Math.max(1, root.width - vw - e * 2), 0, 1)); Settings.set("bar.freeY", Phys.clamp((q.y - vh / 2 - e) / Math.max(1, root.height - vh - e * 2), 0, 1)); }
                    else { Settings.set("bar.freeX", x); Settings.set("bar.freeY", y); }
                }
                Sfx.play("drop");
            }
            onCanceled: { root.moving = false; root.aim = ""; root.bar.pull = Qt.point(0, 0); }
        }
    }
    Card { // пульт
        id: desk
        anchors.centerIn: parent; width: 620; height: col.implicitHeight + Theme.l * 2; radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; screws: true; inset: Theme.s
        opacity: root.moving || root.bar.heldPart ? 0.25 : Math.min(1, k.value * 1.3); scale: 0.9 + 0.1 * k.value
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.m
            Item { width: parent.width; height: 40; Txt { anchors.verticalCenter: parent.verticalCenter; text: L.t("Панель"); kind: "head"; font.pixelSize: Theme.tXl } Row { anchors.right: parent.right; spacing: Theme.s; Btn { icon: "settings"; look: "ghost"; onClicked: { Ctl.editBar = false; Ctl.openSettings("bar"); } } Btn { icon: "check"; text: L.t("Готово"); look: "accent"; onClicked: Ctl.editBar = false } } }
            Txt { width: parent.width; wrapMode: Text.Wrap; dim: true; text: root.out ? L.t("Отпусти, и модуль уберётся") : Bars.drawers ? L.t("Тащи всю панель за белую ручку к любому краю. Ящики переставляй по одному вдоль края, потянул вглубь экрана и отпустил: ящик убрался.") : L.t("Тащи панель за белую ручку к любому краю или на свободное место. Модули переставляй по одному, вынос за край убирает модуль.") }
            Choice { width: parent.width; fill: true; options: [["left", L.t("Слева")], ["top", L.t("Сверху")], ["right", L.t("Справа")], ["bottom", L.t("Снизу")]].concat(Bars.drawers ? [] : [["free", L.t("Свободно")]]); value: Place.side; onPicked: v => Settings.set("bar.side", v) }
            Row {
                spacing: Theme.s; visible: !Bars.drawers
                Choice { options: [["edge", L.t("Кромка")], ["caps", L.t("Капсулы")], ["parts", L.t("Детали")], ["board", L.t("Плата")], ["thread", L.t("Нить")]]; value: Settings.v.bar_look; onPicked: v => Settings.set("bar.look", v) }
                Choice { visible: !Place.free; options: [["full", L.t("Во весь край")], ["content", L.t("Короткая")]]; value: Settings.v.bar_length; onPicked: v => Settings.set("bar.length", v) }
                Choice { visible: Place.free; options: [[false, L.t("Строкой")], [true, L.t("Столбцом")]]; value: Settings.v.bar_freeVert; onPicked: v => Settings.set("bar.freeVert", v) }
            }
            Flow {
                width: parent.width; spacing: Theme.s; visible: off.count > 0
                Repeater { id: off; model: ScriptModel { values: Bars.list.filter(p => !p.on).map(p => p.id) } Btn { required property string modelData; icon: "plus"; text: Bars.defs[modelData]?.n ?? ""; onClicked: Bars.opt(modelData, "on", true) } }
            }
            Flow {
                width: parent.width; spacing: Theme.s
                Repeater { model: Bars.builtin; Btn { required property var modelData; text: L.t(modelData.n); size: 34; onClicked: Bars.use(modelData.n) } }
                Repeater { model: Bars.sets; Btn { required property var modelData; text: L.t(modelData.n); size: 34; look: "solid"; onClicked: Bars.use(modelData.n); onSecondary: Bars.forget(modelData.n) } }
                Btn { visible: !root.naming; size: 34; icon: "plus"; text: L.t("Сохранить набор"); look: "ghost"; onClicked: { root.naming = true; nf.focusInput(); } }
                Field { id: nf; visible: root.naming; width: 200; thick: 34; hint: L.t("Название набора"); ownEscape: true; onCanceled: root.naming = false; onAccepted: t => { Bars.keepAs(t); text = ""; root.naming = false; keys.forceActiveFocus(); } }
            }
        }
    }
}
