import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/schema.js" as Schema

// Страница из схемы: группы и строки. skip убирает группы, которые страница рисует сама.
Column {
    id: root
    property string page: ""
    property string sub: ""          // вкладка части, пусто: все
    property var skip: []
    property var only: []            // если задано, только эти группы
    property var drop: []            // ключи, которых здесь не показывать
    property int base: 0
    property string note: ""
    property bool off: false
    property bool rare: false       // редкое, для «Дополнительно». Обычная страница его пропускает
    readonly property var groups: {
        const g = [];
        Schema.items.filter(i => i.p === page && (!sub || Schema.tabOf(i) === sub) && !i.hid && !drop.includes(i.k) && !!i.adv === rare && !skip.includes(i.g) && (!only.length || only.includes(i.g)) && !(i.old && Bars.drawers) && !(i.k === "bar.width" && Place.dial) && !((i.k === "wall.dir" || i.k === "wall.fill") && (Settings.v.wall_kind === "theme" || Settings.v.wall_kind === "dots"))).forEach(i => { let q = g.find(x => x.n === i.g); if (!q) g.push(q = { n: i.g, keys: [] }); q.keys.push(i.k); });
        return g;
    }
    width: parent ? parent.width : 600
    spacing: Theme.l
    Txt { visible: root.note !== ""; width: parent.width; text: root.note; dim: true; wrapMode: Text.Wrap; leftPadding: Theme.s }
    Repeater {
        model: root.groups
        Group {
            id: gr
            required property var modelData
            required property int index
            title: L.t(modelData.n); order: root.base + index
            Repeater {
                model: gr.modelData.keys
                Column {
                    required property string modelData
                    required property int index
                    width: parent ? parent.width : 0
                    Rectangle { visible: parent.index > 0; x: Theme.l; width: parent.width - Theme.l * 2; height: Theme.lineW; color: Theme.line; opacity: 0.7 }
                    SetRow { key: parent.modelData; objectName: "row:" + key; off: root.off || Settings.v.win_own && ["windows", "layout", "desks", "over"].includes(root.page) && !["win.own", "bar.wsCount", "desks.wheel", "desks.back", "desks.loop", "desks.skip", "desks.drift"].includes(key) }
                }
            }
        }
    }
}
