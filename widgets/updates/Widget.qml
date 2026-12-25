import QtQuick
import qs.core
import qs.ui
import qs.services

// Обновления: каждый пакет это точка в коробке, красная значит ядро, после него нужна перезагрузка. Всё стоит: из точек складывается галочка.
Widget {
    id: root
    round: false
    readonly property real pad: mat === "air" ? 0 : Theme.l
    readonly property bool small: gw === 1
    readonly property bool tall: gh > 1
    readonly property var list: demo && !Updates.count ? Updates.pretend(24) : Updates.list
    readonly property int count: list.length
    readonly property bool known: demo || Updates.at > 0
    Watch { target: Updates; active: root.live && !root.demo }
    function core(p) { return /^linux(-(lts|zen|hardened|cachyos.*))?$/.test(p.n); }
    TactileSurface {
        id: box
        readonly property real side: root.small ? Math.min(root.width, root.height) - 24 : root.tall ? Math.min(140, root.height * 0.45) : root.height - root.pad * 2
        readonly property int n: 11
        x: root.small ? (root.width - side) / 2 : root.pad; y: root.small ? (root.height - side) / 2 : root.pad; width: side; height: side; radius: Theme.radiusS; color: Theme.clear; hoverColor: Theme.clear; rippleColor: root.ink
        onClicked: if (Updates.state === "tool") Sfx.play("stop"); else if (root.count) Updates.install(); else Updates.check(true)
        onSecondary: Updates.check(true)
        DotGrid { // стенки коробки
            cols: box.n; rows: box.n; cell: box.side / box.n; onColor: root.ink2; showOff: false; accentColor: root.mark; duration: Motion.slowMs
            frame: { const o = new Array(cols * rows).fill(0); if (!root.known || root.count) for (let i = 0; i < rows; i++) { if (i > 3) { o[i * cols] = 0.7; o[i * cols + cols - 1] = 0.7; } o[(rows - 1) * cols + i] = 0.7; } return o; }
        }
        Swarm {
            cols: box.n; rows: box.n; cell: box.side / box.n; alive: root.alive; ink: root.ink; accent: root.mark; reach: 46; force: 20; floor: height - cell * 0.7
            dots: {
                const o = [], n = Math.min(root.count, 63);
                if (!root.known) return o;
                if (!root.count) { for (const p of [[1, 5], [2, 6], [3, 7], [4, 8], [5, 7], [6, 6], [7, 5], [8, 4], [9, 3], [1, 6], [2, 7], [3, 8], [4, 9], [5, 8], [6, 7], [7, 6], [8, 5], [9, 4]]) o.push([p[0], p[1], p[0] === 9]); return o; }
                const red = root.list.filter(p => root.core(p)).length; for (let i = 0; i < n; i++) o.push([1 + i % 9, 9 - Math.floor(i / 9), i < red]); return o;
            }
            onPoked: box.clicked(null)
        }
        DotText { visible: root.small && root.known && root.count > 0 && root.count < 37; anchors.horizontalCenter: parent.horizontalCenter; y: box.side * 0.06; cell: box.side / 36; text: String(root.count); onColor: root.ink; duration: Motion.normalMs }
    }
    readonly property string said: Updates.state === "tool" ? L.t("Нужен пакет pacman-contrib") : Updates.busy ? L.t("Проверяю…") : Updates.state === "net" ? L.t("Не удалось проверить") : !known ? L.t("Щёлкни, чтобы проверить") : count ? L.plural(count, L.t("обновление"), L.t("обновления"), L.t("обновлений")) : L.t("Всё свежее")
    MouseArea { visible: !root.small && !root.demo; x: facts.x; y: facts.y; width: facts.width; height: facts.height - 26; cursorShape: Qt.PointingHandCursor; onClicked: box.clicked(null) }     // число нажимается так же, как коробка
    Column {
        id: facts
        visible: !root.small; x: box.x + box.width + Theme.l; width: root.width - x - root.pad; y: box.y + (box.height - height) / 2; spacing: 6
        DotText { visible: root.known && root.count > 0; text: String(root.count); cell: root.tall ? 6 : 5; onColor: root.ink; duration: Motion.normalMs }
        Txt { width: parent.width; text: root.said; color: root.known && root.count ? root.ink2 : root.ink; wrapMode: Text.Wrap; font.pixelSize: root.known && root.count ? Theme.tS : Theme.tM }
        TactileSurface {
            visible: !root.demo && Updates.state !== "tool"; width: again.implicitWidth + 40; height: 26; x: -8; radius: Theme.pill(26); color: Theme.clear; rippleColor: root.ink; onClicked: Updates.check(true)
            Icon { id: arrow; x: 8; size: 14; name: "refresh"; color: root.ink2; accent: false; anchors.verticalCenter: parent.verticalCenter; NumberAnimation on rotation { running: Updates.busy && root.live && Motion.on; from: 0; to: 360; duration: 900; loops: Animation.Infinite } } // тема:ok
            Txt { id: again; x: 28; anchors.verticalCenter: parent.verticalCenter; color: root.ink2; font.pixelSize: Theme.tS; text: Updates.at > 0 ? L.ago(Updates.at, clock_.now) : L.t("Проверить") }
        }
    }
    Timer { id: clock_; property real now: Date.now(); interval: 60000; repeat: true; triggeredOnStart: true; running: root.live; onTriggered: now = Date.now() }
    Connections { target: Updates; function onAtChanged() { clock_.now = Date.now(); } }
    ListView {
        visible: root.tall && root.count > 0; clip: true; x: root.pad; y: box.y + box.height + Theme.m; width: root.width - root.pad * 2; height: root.height - y - root.pad; model: root.list; spacing: 2; boundsBehavior: Flickable.DragOverBounds
        delegate: Item {
            required property var modelData
            width: ListView.view.width; height: 20
            Txt { width: parent.width - ver.width - Theme.s; height: 20; color: root.core(parent.modelData) ? root.mark : root.ink; font.pixelSize: Theme.tS; text: parent.modelData.n }
            Txt { id: ver; anchors.right: parent.right; height: 20; kind: "mono"; color: root.ink2; font.pixelSize: Theme.tS; text: parent.modelData.b.replace(/^\d+:/, ""); width: Math.min(implicitWidth, parent.width * 0.5); horizontalAlignment: Text.AlignRight }
        }
    }
}
