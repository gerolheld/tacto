import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

Column {
    id: root
    width: 436; spacing: Theme.m
    property string sort: "cpu"
    property string asked: ""        // кого собрались завершить
    Watch { target: Load; active: root.visible && root.enabled }
    Watch { target: Sensors; active: root.visible && root.enabled }
    Watch { target: Sys.fast; active: root.visible && root.enabled }
    // Пока курсор над списком, строки не меняются местами: иначе легко нажать не на ту
    property var list: []
    property var held: []
    onSortChanged: { held = []; asked = ""; pick(); }
    Connections { target: Load; function onAppsChanged() { root.pick(); } }
    Component.onCompleted: pick()
    function pick() {
        const top = Load.apps.slice().sort((a, b) => b[sort] - a[sort]);
        if (near.hovered && held.length) { const l = held.map(id => top.find(a => a.id === id)).filter(a => a); list = l.concat(top.filter(a => !held.includes(a.id))).slice(0, 5); }
        else list = top.slice(0, 5);
        held = list.map(a => a.id);
    }
    function gb(v) { return v.toFixed(1).replace(".", L.lang === "en" || L.lang === "zh" ? "." : ",") + L.t(" ГБ"); }

    Row {
        spacing: Theme.s
        Repeater {
            model: Sys.hasGpu ? ["cpu", "gpu"] : ["cpu"]
            Rectangle {
                id: box
                required property string modelData
                readonly property bool g: modelData === "gpu"
                readonly property real v: g ? Sys.gpu : Sys.cpu
                readonly property var hist: g ? Sys.gpuHist : Sys.cpuHist
                readonly property real heat: g ? Sys.gpuTemp : Sys.temp
                width: Sys.hasGpu ? (root.width - Theme.s) / 2 : root.width; height: 132; radius: Theme.radiusM; color: Theme.card
                Glass { follow: false }
                DotText { x: Theme.m; y: Theme.m; text: String(Math.round((graph.pointer.hovered ? graph.back : box.v) * 100)); cell: 4.4; duration: Motion.normalMs; onColor: box.v > 0.9 ? Theme.warn : Theme.text }
                Txt { anchors.right: parent.right; anchors.rightMargin: Theme.m; y: Theme.s; text: box.g ? L.t("Видеокарта") : L.t("Процессор"); dim: true; font.pixelSize: Theme.tS }
                Txt { visible: box.heat > 0; anchors.right: parent.right; anchors.rightMargin: Theme.m; y: Theme.s + 17; text: (box.g && Sensors.hasFan ? Math.round(Sensors.fan) + " " + L.t("об/мин") + "  " : "") + Math.round(box.heat) + "°"; kind: "mono"; color: box.heat >= (box.g ? Settings.v.load_hotGpu : Settings.v.load_hotCpu) ? Theme.warn : Theme.text2 }
                DotGrid {
                    id: graph
                    readonly property real back: box.hist[Math.max(0, box.hist.length - cols + Math.min(cols - 1, Math.floor(pointer.point.position.x / cell)))] ?? 0
                    x: Theme.m; anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.m; cols: Math.floor((box.width - Theme.m * 2) / 7); cell: (box.width - Theme.m * 2) / cols; rows: 9; touch: true; duration: Motion.normalMs
                    frame: { const f = new Array(cols * rows).fill(0), n = box.hist.length; for (let x = 0; x < cols; x++) { const v = box.hist[n - cols + x] ?? 0, h = Math.round(v * rows); for (let i = 0; i < h; i++) f[(rows - 1 - i) * cols + x] = x === cols - 1 && i === h - 1 ? 3 : 1; } return f; }
                }
            }
        }
    }
    Column {
        width: parent.width; spacing: 7
        Repeater {
            model: [[L.t("Память"), Sys.mem, root.gb(Sys.memUsed) + L.t(" из ") + Math.round(Sys.memTotal)]].concat(Sys.vramTotal > 0 ? [[L.t("Видеопамять"), Sys.vram / Sys.vramTotal, root.gb(Sys.vram) + L.t(" из ") + Math.round(Sys.vramTotal)]] : [])
            Item { required property var modelData; width: root.width; height: 16; Txt { width: 96; text: parent.modelData[0]; dim: true; font.pixelSize: Theme.tS } DotBar { x: 100; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 204; value: parent.modelData[1] } Txt { anchors.right: parent.right; text: parent.modelData[2]; kind: "mono"; font.pixelSize: Theme.tS } }
        }
    }
    Row {
        width: parent.width; spacing: Theme.s
        Repeater {
            model: [["down", Net.speed(Net.down), L.t("Сеть")], ["up", Net.speed(Net.up), ""], ["disk", Net.speed(Load.reading + Load.writing), L.t("Диск")]].concat(Sys.vramTotal > 0 || Load.vram <= 0 ? [] : [["display", root.gb(Load.vram), L.t("Видеопамять")]])
            Row { required property var modelData; spacing: 5; width: (root.width - Theme.s * 3) / 4; Icon { anchors.verticalCenter: parent.verticalCenter; name: parent.modelData[0]; size: 15; color: Theme.text2; accent: false } Txt { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; kind: "mono"; font.pixelSize: Theme.tS } }
        }
    }
    Choice { width: parent.width; fill: true; thick: 34; options: [["cpu", L.t("Процессор")], ["gpu", L.t("Видеокарта")], ["mem", L.t("Память")]].filter(o => o[0] !== "gpu" || Sys.hasGpu); value: root.sort; onPicked: v => root.sort = v }
    Item {
        width: parent.width; height: 5 * 36
        HoverHandler { id: near; onHoveredChanged: if (!hovered) root.pick() }
        Txt { anchors.centerIn: parent; visible: !root.list.length; text: L.t("Считаю…"); dim: true }
        Repeater {
            model: ScriptModel { values: root.list; objectProp: "id" }
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool ask: root.asked === modelData.id
                readonly property bool stuck: !!Load.stuck[modelData.id]
                readonly property bool going: Load.ending === modelData.id
                readonly property string src: Load.icon(modelData.id)
                width: root.width; height: 36; y: sy.value; opacity: going ? 0.5 : Math.min(1, born.value)
                Spring { id: sy; to: row.index * 36; eps: 0.1; Component.onCompleted: jump(to) }
                Spring { id: born; kind: Motion.gentle; to: 1; eps: 0.01; Component.onCompleted: start(0) }
                Rectangle { anchors.fill: parent; radius: Theme.radiusS; color: Theme.alpha(Theme.text, over.hovered || row.ask ? 0.07 : 0); Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } } }
                HoverHandler { id: over; onHoveredChanged: if (!hovered && row.ask) root.asked = "" }
                Image { id: pic; x: Theme.s; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; source: row.src; sourceSize: Qt.size(44, 44); visible: row.src !== "" }
                Icon { x: Theme.s + 2; anchors.verticalCenter: parent.verticalCenter; visible: row.src === ""; name: row.modelData.safe ? "terminal" : "settings"; size: 18; color: Theme.text2; accent: false }
                Column {
                    x: 40; width: parent.width - 40 - side.width - Theme.s * 2; anchors.verticalCenter: parent.verticalCenter
                    Txt { width: parent.width; elide: Text.ElideRight; text: Load.name(row.modelData.id) }
                    Txt { width: parent.width; elide: Text.ElideRight; visible: text !== ""; text: row.going ? L.t("Закрываю…") : row.stuck ? L.t("Не отвечает на просьбу закрыться") : row.ask ? L.t("Несохранённое пропадёт") : ""; dim: true; font.pixelSize: 11 }
                }
                Row {
                    id: side
                    anchors.right: parent.right; anchors.rightMargin: Theme.s; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Txt { visible: !row.ask; anchors.verticalCenter: parent.verticalCenter; kind: "mono"; text: root.sort === "mem" ? root.gb(row.modelData.mem / 1073741824) : (row.modelData[root.sort] * 100).toFixed(1).replace(".", L.lang === "en" || L.lang === "zh" ? "." : ",") + "%" }
                    // «Нет» встаёт туда, где был крестик: случайный двойной щелчок ничего не закроет
                    Btn { visible: row.ask; anchors.verticalCenter: parent.verticalCenter; size: 28; text: row.stuck ? L.t("Силой") : L.t("Завершить"); look: "accent"; onClicked: { root.asked = ""; Load.finish(row.modelData, row.stuck); } }
                    Btn { visible: row.modelData.safe && !row.going && (over.hovered || row.ask); anchors.verticalCenter: parent.verticalCenter; size: 28; icon: row.ask ? "" : "close"; text: row.ask ? L.t("Нет") : ""; look: row.ask ? "plain" : "ghost"; onClicked: root.asked = row.ask ? "" : row.modelData.id }
                }
            }
        }
    }
}
