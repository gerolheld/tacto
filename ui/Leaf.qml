import QtQuick
import qs.core

// Отрывной календарь. Колесо и щелчок листают, через несколько секунд возвращается к сегодня.
Item {
    id: root
    property date today: new Date()
    property bool alive: true
    property color ink: Theme.text
    property color ink2: Theme.text2
    property color accent: Theme.accent
    property color paper: Theme.card
    property real corner: Theme.radiusL
    property bool small: false
    property int shift: 0
    property int _was: 0
    function day(n) { return new Date(today.getFullYear(), today.getMonth(), today.getDate() + n); }
    function go(n) { if (n === shift) return; _was = shift; shift = n; Sfx.play("tick"); if (Motion.on) turn.start(0); else turn.jump(1); if (n) home.restart(); }
    Timer { id: home; interval: 6000; onTriggered: root.go(0) }
    Spring { id: turn; kind: Motion.gentle; to: 1; eps: 0.003 }
    readonly property bool fwd: shift > _was
    component Page: Item {
        id: pg
        property int n: 0
        readonly property date d: root.day(n)
        readonly property int week: { const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7), f = new Date(t.getFullYear(), 0, 4); return 1 + Math.round(((t - f) / 86400000 - 3 + (f.getDay() + 6) % 7) / 7); }
        width: root.width; height: root.height
        Txt { x: root.small ? 0 : Theme.l; width: root.small ? parent.width : implicitWidth; horizontalAlignment: root.small ? Text.AlignHCenter : Text.AlignLeft; y: root.small ? 20 : Theme.l; text: L.cap(root.small ? L.short[pg.d.getMonth()] : L.months[pg.d.getMonth()]); color: root.accent; strong: true; font.pixelSize: root.small ? Theme.tS : Theme.tL }
        Txt { visible: !root.small; anchors.right: parent.right; anchors.rightMargin: Theme.l; y: Theme.l + 1; text: L.days[pg.d.getDay()]; color: root.ink2; strong: true; font.pixelSize: Theme.tL }
        DotText { anchors.horizontalCenter: parent.horizontalCenter; y: root.small ? 42 : parent.height * 0.5 - height / 2 + 4; text: String(pg.d.getDate()); cell: root.small ? 6 : (root.width - Theme.xl * 2) / 13; onColor: root.ink; touch: root.alive }
        Txt { x: root.small ? 0 : Theme.l; width: parent.width - x * 2; horizontalAlignment: root.small ? Text.AlignHCenter : Text.AlignLeft; anchors.bottom: parent.bottom; anchors.bottomMargin: root.small ? 18 : Theme.l; color: root.ink2; font.pixelSize: Theme.tS; text: root.small ? L.days[pg.d.getDay()] : (pg.n === 0 ? L.t("Сегодня") : pg.n === 1 ? L.t("Завтра") : pg.n === -1 ? L.t("Вчера") : pg.n > 0 ? L.t("Через ") + L.count(pg.n, L.t("день"), L.t("дня"), L.t("дней")) : L.count(-pg.n, L.t("день"), L.t("дня"), L.t("дней")) + L.t(" назад")) + L.t(", неделя ") + pg.week }
    }
    // Нижний лист виден, пока верхний поднимается
    Page { n: root.fwd ? root.shift : root._was; visible: turn.running || !root.fwd }
    Item {
        anchors.fill: parent; visible: root.fwd ? turn.running && turn.value < 0.98 : true
        readonly property real k: root.fwd ? turn.value : 1 - turn.value
        transform: Rotation { origin.x: root.width / 2; origin.y: 0; axis { x: 1; y: 0; z: 0 } angle: Math.max(0, Math.min(1, parent_.k)) * 100 }
        id: parent_
        Rectangle { anchors.fill: parent; radius: root.corner; color: root.paper; visible: turn.running }
        Page { n: root.fwd ? root._was : root.shift }
    }
    Page { n: root.shift; visible: !turn.running && root.fwd }
    WheelHandler { onWheel: e => root.go(root.shift + (e.angleDelta.y > 0 ? -1 : 1)) }
    TapHandler { onTapped: root.go(root.shift + 1) }
}
