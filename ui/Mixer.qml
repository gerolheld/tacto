import QtQuick
import Quickshell
import qs.core
import qs.services

// Громкость программ. Один на оверлей и карточку островка. main: сверху общая громкость и микрофон.
// Ушедшая программа остаётся в списке, пока её строка складывается.
Item {
    id: root
    property bool main: false
    property bool live: false        // только те, кто сейчас звучит
    property real thick: 34
    property bool hint: true         // сказать, что никто не играет
    readonly property var now: Audio.apps.filter(a => !live || a.live)
    readonly property int count: now.length
    property var rows: []
    onNowChanged: _sync()
    Component.onCompleted: _sync()
    function _sync() { const add = now.filter(a => !rows.some(r => r.key === a.key)); const next = rows.map(r => now.find(a => a.key === r.key) ?? r).concat(add); rows = next.map(a => ({ key: a.key, name: a.name, icon: a.icon })); }
    function _drop(key) { if (!now.some(a => a.key === key)) rows = rows.filter(r => r.key !== key); }
    implicitWidth: 300
    implicitHeight: line.implicitHeight
    Column {
        id: line
        width: root.width
        Repeater {
            model: root.main ? [["@out", L.t("Общая"), "volume"], ["@mic", L.t("Микрофон"), "mic"]] : []
            Fader { required property var modelData; key: modelData[0]; name: modelData[0] === "@mic" && !Audio.source ? L.t("Нет микрофона") : modelData[1]; glyph: modelData[2]; thick: root.thick; width: root.width }
        }
        Repeater {
            model: ScriptModel { values: root.rows.map(r => r.key) }
            Fader {
                required property string modelData
                readonly property var it: root.rows.find(r => r.key === modelData) ?? null
                key: modelData; name: it?.name ?? ""; icon: it?.icon ?? ""; here: root.now.some(a => a.key === modelData); thick: root.thick
                width: root.width
                onGone: root._drop(modelData)
            }
        }
        Txt { visible: root.hint && root.rows.length === 0; width: root.width; height: 34; text: L.t("Сейчас никто не играет"); faint: true; font.pixelSize: Theme.tS }
    }
}
