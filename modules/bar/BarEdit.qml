import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../../core/phys.js" as Phys
import "../../core/schema.js" as Schema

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
        const o = bar.outside(x, y); if (o !== out) { out = o; Sfx.play(o ? "release" : "tick"); }
        if (out) { Bars.preview = Bars.saved.map(p => p.id === id ? Object.assign({}, p, { on: false }) : p); return; }
        // Примеряем модуль на каждое место и берём то, где его середина ближе всего к курсору.
        // Расстановки не зависят от того, где он сейчас, поэтому цель под курсором не скачет.
        let best = null, d = 1e9;
        Bars.zones.forEach(z => Bars.saved.filter(p => p.zone === z && p.id !== id && p.on).map(p => p.id).concat([""]).forEach(before => {
            const n = Bars.moved(id, z, before), q = bar.miss(n, id, x, y); if (q < d - 0.5) { d = q; best = n; } }));
        if (best && JSON.stringify(best) !== JSON.stringify(Bars.list)) { Bars.preview = best; Sfx.play("tick"); }
    }
    function drop() { const n = Bars.preview; bar.heldPart = ""; if (n) { Bars.put(n); Bars.preview = null; } Sfx.play(out ? "error" : "drop"); out = false; }
    function cancel() { bar.heldPart = ""; Bars.preview = null; out = false; }

    Rectangle { anchors.fill: parent; color: Theme.veil; opacity: 0.5 * Math.min(1, k.value) }
    MouseArea { anchors.fill: parent; enabled: root.edit; acceptedButtons: Qt.AllButtons; onClicked: Ctl.editBar = false }
    Item {
        id: keys
        Keys.onPressed: e => {
            const c = e.modifiers & Qt.ControlModifier, z = e.key === Qt.Key_Z || e.nativeScanCode === 52;
            if (e.key === Qt.Key_Escape) { if (root.bar.heldPart) { root.cancel(); Sfx.play("release"); } else Ctl.editBar = false; }
            else if (c && z && e.modifiers & Qt.ShiftModifier) Bars.redo(); else if (c && z) Bars.undo(); else return;
            e.accepted = true;
        }
    }

    Repeater { // края, к которым можно прилепить
        model: ["left", "top", "right", "bottom"]
        Rectangle {
            required property string modelData
            readonly property bool v: modelData === "left" || modelData === "right"
            readonly property bool hot: root.aim === modelData
            Spring { id: g; kind: Motion.snap; to: root.moving ? parent.hot ? Place.dial ? 132 : root.bar.t : Place.dial ? 48 : 10 : 0; eps: 0.1 }
            width: Place.dial ? g.value * 2 : v ? g.value : root.width - 160; height: Place.dial ? g.value * 2 : v ? root.height - 160 : g.value
            x: Place.dial ? (modelData === "top" || modelData === "right" ? root.width : 0) - g.value : modelData === "left" ? Theme.s : modelData === "right" ? root.width - width - Theme.s : 80; y: Place.dial ? (modelData === "right" || modelData === "bottom" ? root.height : 0) - g.value : modelData === "top" ? Theme.s : modelData === "bottom" ? root.height - height - Theme.s : 80
            radius: Place.dial ? g.value : Math.min(Theme.radiusM, g.value / 2); color: hot ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.text, 0.14); border.width: hot ? Theme.focusW : 0; border.color: Theme.accent
        }
    }
    // Рамка вокруг панели. За неё, свободное место или ручку панель переносят целиком
    Rectangle {
        id: frame
        // У «Дуги» это круг с серединой в углу экрана
        readonly property real ax: Place.dial && root.bar.cornerX > 0 ? 0 : 1
        readonly property real ay: Place.dial && root.bar.cornerY > 0 ? 0 : 1
        readonly property real big: Place.dial ? root.strip.width + 10 : 0
        x: Place.dial ? root.strip.x + (1 - ax) * root.strip.width - big : root.strip.x - 8; y: Place.dial ? root.strip.y + (1 - ay) * root.strip.height - big : root.strip.y - 8; width: Place.dial ? big * 2 : root.strip.width + 16; height: Place.dial ? big * 2 : root.strip.height + 16; radius: Place.dial ? big : Theme.radiusL; color: Theme.alpha(Theme.text, 0.05); border.width: Theme.focusW; border.color: root.moving ? Theme.accent : Theme.text3; opacity: k.value
        Rectangle {
            id: knob
            readonly property bool before: root.bar.vert ? frame.x + frame.width / 2 > root.width / 2 : frame.y + frame.height / 2 > root.height / 2
            width: 40; height: 40; radius: Theme.pill(40); color: Theme.solid; scale: grab.pressed ? 0.9 : grab.containsMouse ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.fastMs); easing.type: Easing.OutBack } }
            x: Place.dial ? frame.big + (frame.ax * 2 - 1) * frame.big * 0.71 - 20 : root.bar.vert ? before ? -32 : parent.width - 8 : (parent.width - 40) / 2; y: Place.dial ? frame.big + (frame.ay * 2 - 1) * frame.big * 0.71 - 20 : root.bar.vert ? (parent.height - 40) / 2 : before ? -32 : parent.height - 8
            Icon { anchors.centerIn: parent; name: "grip"; color: Theme.inkSolid; accent: false; size: 22 }
        }
        MouseArea {
            id: grab
            property point a: Qt.point(0, 0)
            anchors.fill: parent; anchors.margins: -34; enabled: root.edit; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: e => { a = mapToItem(root, e.x, e.y); root.moving = true; Sfx.play("lift"); }
            onPositionChanged: e => {
                if (!pressed) return; const q = mapToItem(root, e.x, e.y); root.bar.pull = Qt.point(q.x - a.x, q.y - a.y);
                if (Place.dial) { const c = q.x < root.width / 2 ? q.y < root.height / 2 ? "left" : "bottom" : q.y < root.height / 2 ? "top" : "right"; if (c !== root.aim) { root.aim = c; Sfx.play("tick"); } return; }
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
    Rectangle { // имя модуля рядом с курсором, пока его несут
        readonly property string who: root.bar.heldPart
        property string last: ""
        onWhoChanged: if (who) last = who
        readonly property bool far: root.bar.vert ? root.hold.x > root.width / 2 : root.hold.y > root.height / 2
        width: tag.implicitWidth + 24; height: 32; radius: Theme.pill(32); color: root.out ? Theme.warn : Theme.solid; z: 9
        x: Phys.clamp(root.bar.vert ? root.hold.x + (far ? -root.bar.t - width : root.bar.t) : root.hold.x - width / 2, 8, root.width - width - 8); y: root.bar.vert ? root.hold.y - height / 2 : root.hold.y + (far ? -root.bar.t - height : root.bar.t)
        opacity: who ? 1 : 0; scale: who ? 1 : 0.7; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        Txt { id: tag; anchors.centerIn: parent; strong: true; color: root.out ? Theme.inkWarn : Theme.inkSolid; text: root.out ? L.t("Убрать") : Bars.defs[parent.last]?.n ?? "" }
    }
    Card { // пульт
        id: desk
        // Верх пульта стоит на месте, пока его не закроют: добавили модуль, строк стало меньше, и по середине «Отменить» уезжало из-под курсора
        property real head: 0
        function settle() { head = (root.height - height) / 2; }
        Connections { target: root; function onEditChanged() { if (root.edit) desk.settle(); } function onHeightChanged() { desk.settle(); } }
        Component.onCompleted: settle()
        anchors.horizontalCenter: parent.horizontalCenter; y: Math.max(Theme.m, Math.min(head, root.height - height - Theme.m)); width: 620; height: col.implicitHeight + Theme.l * 2; radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; screws: true; inset: Theme.s
        opacity: root.moving || root.bar.heldPart ? 0.25 : Math.min(1, k.value * 1.3); scale: 0.9 + 0.1 * k.value
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.m
            Item { width: parent.width; height: 40; Head { anchors.verticalCenter: parent.verticalCenter; title: L.t("Панель"); font.pixelSize: Theme.tXl } Row { anchors.right: parent.right; spacing: Theme.s; Btn { icon: "undo"; look: "ghost"; enabled: Bars.past.length > 0; onClicked: Bars.undo() } Btn { icon: "redo"; look: "ghost"; enabled: Bars.future.length > 0; onClicked: Bars.redo() } Btn { icon: "settings"; look: "ghost"; onClicked: { Ctl.editBar = false; Ctl.openSettings("bar"); } } Btn { icon: "check"; text: L.t("Готово"); look: "accent"; onClicked: Ctl.editBar = false } } }
            Txt { width: parent.width; wrapMode: Text.Wrap; dim: true; text: root.out ? L.t("Отпусти, и модуль уберётся") : Place.dial ? L.t("Тащи дугу за белую ручку в любой угол. Модули переноси между серединой и кольцами, потянул наружу и отпустил: модуль убрался.") : Bars.drawers && Settings.v.bar_look !== "drawers" ? L.t("Тащи всю панель за белую ручку к любому краю. Модули переставляй по одному вдоль края, потянул вглубь экрана и отпустил: модуль убрался.") : Bars.drawers ? L.t("Тащи всю панель за белую ручку к любому краю. Ящики переставляй по одному вдоль края, потянул вглубь экрана и отпустил: ящик убрался.") : L.t("Тащи панель за белую ручку к любому краю или на свободное место. Модули переставляй по одному, вынос за край убирает модуль.") }
            Choice { width: parent.width; fill: true; options: Place.sides; value: Place.side; onPicked: v => Settings.set("bar.side", v) }
            Flow { // облик: состав и место при смене остаются
                width: parent.width; spacing: 6
                Repeater { model: Schema.get("bar.look").o; Btn { required property var modelData; text: L.t(modelData[1]); size: 34; look: Settings.v.bar_look === modelData[0] ? "solid" : "plain"; onClicked: Settings.set("bar.look", modelData[0]) } }
            }
            Row {
                spacing: Theme.s; visible: !Bars.drawers
                Choice { visible: !Place.free; options: [["full", L.t("Во весь край")], ["content", L.t("Короткая")]]; value: Settings.v.bar_length; onPicked: v => Settings.set("bar.length", v) }
                Choice { visible: Place.free; options: [[false, L.t("Строкой")], [true, L.t("Столбцом")]]; value: Settings.v.bar_freeVert; onPicked: v => Settings.set("bar.freeVert", v) }
            }
            Flow {
                width: parent.width; spacing: Theme.s; visible: off.count > 0
                Repeater { id: off; model: ScriptModel { values: Bars.list.filter(p => !p.on).map(p => p.id) } Btn { required property string modelData; icon: "plus"; text: Bars.defs[modelData]?.n ?? ""; onClicked: Bars.opt(modelData, "on", true) } }
            }
            Txt { text: L.t("Готовые наборы"); dim: true; font.pixelSize: Theme.tS }
            Flow {
                width: parent.width; spacing: Theme.s
                Repeater { model: Bars.builtin; Btn { required property var modelData; text: L.t(modelData.n); size: 34; onClicked: Bars.use(modelData.n) } }
                Repeater { model: Bars.sets; SetBtn { required property var modelData; name: modelData.n; now: Bars.current === modelData.n; size: 34; onUse: Bars.use(modelData.n); onForget: Bars.forget(modelData.n) } }
                Btn { visible: !root.naming; size: 34; icon: "plus"; text: L.t("Сохранить набор"); look: "ghost"; onClicked: { root.naming = true; nf.focusInput(); } }
                Field { id: nf; visible: root.naming; width: 200; thick: 34; hint: L.t("Название набора"); ownEscape: true; onCanceled: root.naming = false; onAccepted: t => { Bars.keepAs(t); text = ""; root.naming = false; keys.forceActiveFocus(); } }
            }
        }
    }
}
