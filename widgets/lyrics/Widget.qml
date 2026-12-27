import QtQuick
import qs.core
import qs.ui
import qs.services

// Текст песни: строка, которую поют, крупнее и заливается по буквам. Без времени в тексте он просто едет вместе с песней.
Widget {
    id: root
    readonly property real pad: mat === "air" ? 0 : Theme.l
    readonly property bool sample: demo && !Lyrics.lines.length
    readonly property var lines: sample ? [L.t("За окном огни"), L.t("бегут по стеклу,"), L.t("и город из точек"), L.t("остался внизу.")].map(s => ({ at: 0, s: s })) : Lyrics.lines
    readonly property bool timed: sample || Lyrics.timed
    readonly property int line: sample ? 1 : Lyrics.line
    readonly property real big: (gh === 1 ? 20 : 22) * [0.82, 1, 1.3][Number(o.size ?? 1)]
    readonly property bool ready: lines.length > 0
    Watch { target: Lyrics; active: root.live }
    Watch { target: Players; active: root.live }
    // Колесом можно заглянуть вперёд, через четыре секунды текст вернётся
    property real peek: 0
    Timer { id: home; interval: 4000; onTriggered: root.peek = 0 }
    onLinesChanged: peek = 0
    Item {
        id: view
        anchors.fill: parent; anchors.margins: root.pad; clip: true
        readonly property real eye: root.gh === 1 ? height * 0.5 : height * 0.42      // где стоит звучащая строка
        Spring { id: roll; kind: Motion.space; eps: 0.2; to: { const it = root.timed ? rep.count > 0 ? rep.itemAt(Math.max(0, root.line)) : null : null; return (it ? view.eye - it.y - it.height / 2 : root.timed ? 0 : Math.min(0, view.height - list.height) * Players.progress) - root.peek; } }
        Column {
            id: list
            width: parent.width; y: roll.value; spacing: root.big * 0.42
            Repeater {
                id: rep
                model: root.lines
                Txt {
                    id: ln
                    required property var modelData
                    required property int index
                    readonly property bool cur: root.timed && index === root.line
                    readonly property int sung: cur ? Math.round(modelData.s.length * (root.sample ? 0.6 : root.life === "off" ? 1 : Lyrics.part)) : 0
                    readonly property real far: Math.abs(y + height / 2 + list.y - view.height / 2) / Math.max(1, view.height / 2)
                    function safe(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;"); }
                    width: view.width; wrapMode: Text.Wrap; strong: true; horizontalAlignment: root.o.mid ? Text.AlignHCenter : Text.AlignLeft; font.pixelSize: root.big
                    textFormat: cur ? Text.StyledText : Text.PlainText
                    color: cur ? root.ink2 : root.ink
                    text: modelData.s === "" ? "· · ·" : cur ? "<font color=\"" + root.ink + "\">" + safe(modelData.s.slice(0, sung)) + "</font>" + safe(modelData.s.slice(sung)) : modelData.s
                    opacity: (cur || !root.timed ? 1 : over.hovered && tap.containsMouse ? 0.85 : index < root.line ? 0.32 : 0.54) * Math.max(0, Math.min(1, (1.06 - far) * 3.2))
                    transformOrigin: root.o.mid ? Item.Center : Item.Left; scale: cur || !root.timed ? 1 : 0.88
                    Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
                    MouseArea { id: tap; anchors.fill: parent; anchors.topMargin: -list.spacing / 2 - ln.height * (1 - ln.scale) / 2; anchors.bottomMargin: anchors.topMargin; hoverEnabled: true; enabled: Lyrics.timed; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.peek = 0; Lyrics.jump(ln.index); Sfx.play("press"); } }
                }
            }
        }
        HoverHandler { id: over }
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; enabled: root.ready; onWheel: w => { root.peek = Math.max(-list.height, Math.min(list.height, root.peek - w.angleDelta.y * 0.5)); home.restart(); } }
    }
    Column {
        visible: opacity > 0.01; opacity: root.ready ? 0 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        anchors.verticalCenter: parent.verticalCenter; x: root.pad; width: parent.width - root.pad * 2; spacing: Theme.s
        Txt { width: parent.width; strong: true; color: root.ink; wrapMode: Text.Wrap; font.pixelSize: Theme.tL; text: !Lyrics.on ? L.t("Тексты песен выключены") : !Players.has ? L.t("Включи песню") : Lyrics.state === "wait" ? L.t("Ищу текст…") : Lyrics.state === "net" ? L.t("Нет связи с lrclib.net") : L.t("Текста этой песни нет") }
        Txt { visible: !Lyrics.on; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: root.gh === 1 ? 1 : 4; elide: Text.ElideRight; color: root.ink2; font.pixelSize: Theme.tS; text: L.t("Название песни и исполнитель уходят на сайт lrclib.net") }
        Btn { visible: !Lyrics.on || Lyrics.state === "net"; size: 36; look: "solid"; text: Lyrics.on ? L.t("Ещё раз") : L.t("Включить"); onClicked: if (Lyrics.on) Lyrics.retry(); else Settings.set("lyrics.on", true) }
    }
}
