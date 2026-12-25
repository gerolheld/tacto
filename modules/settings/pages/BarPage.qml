import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    property string sel: "clock"
    readonly property var cur: Bars.get(sel) ?? ({})
    readonly property var def: Bars.defs[sel] ?? ({})
    width: parent ? parent.width : 600; spacing: Theme.l
    Group {
        order: 0; pad: Theme.m
        Item {
            width: parent.width; height: 44
            Txt { anchors.verticalCenter: parent.verticalCenter; width: parent.width - go.width - Theme.m; text: Bars.drawers ? L.t("Ящики можно переставить мышью, а всю панель перенести к другому краю") : L.t("Панель можно взять мышью и поставить куда угодно"); dim: true; wrapMode: Text.Wrap }
            Btn { id: go; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icon: "edit"; text: L.t("Править на экране"); look: "solid"; onClicked: { Ctl.settings = false; Ctl.editBar = true; } }
        }
        Flow {
            width: parent.width; spacing: Theme.s
            Repeater { model: Bars.builtin.concat(Bars.sets); Btn { required property var modelData; text: L.t(modelData.n); size: 34; onClicked: Bars.use(modelData.n) } }
        }
    }
    Group {
        title: Bars.drawers ? L.t("Ящики: потяни, чтобы переставить") : L.t("Модули: потяни, чтобы переставить"); order: 1; pad: Theme.s
        Reorder {
            width: parent.width; items: Bars.saved.map(p => [p.id, p.on]); onChanged: l => Bars.put(l.map(i => Object.assign({}, Bars.saved.find(p => p.id === i[0]), { on: i[1] })))
            labels: { const o = {}; Bars.ids.forEach(i => o[i] = Bars.defs[i].n); return o; }
            icons: { const o = {}; Bars.ids.forEach(i => o[i] = Bars.defs[i].i); return o; }
        }
    }
    Group {
        title: Bars.drawers ? L.t("Один ящик") : L.t("Один модуль"); order: 2; pad: Theme.m
        Flow { width: parent.width; spacing: 6; Repeater { model: Bars.ids; Btn { required property string modelData; size: 34; icon: Bars.defs[modelData].i; text: root.sel === modelData ? Bars.defs[modelData].n : ""; look: root.sel === modelData ? "solid" : "plain"; onClicked: root.sel = modelData } } }
        OptRow { it: ({ t: "enum", n: L.t("Где на панели"), o: [["start", L.t("В начале")], ["center", L.t("В центре")], ["end", L.t("В конце")]] }); val: root.cur.zone; onPut: v => Bars.opt(root.sel, "zone", v) }
        OptRow { visible: Bars.drawers && !!root.def.smart; it: ({ t: "enum", n: L.t("Когда виден"), h: root.def.smart ?? "", o: [["always", L.t("Всегда")], ["smart", L.t("По делу")]] }); val: root.cur.show ?? "always"; onPut: v => Bars.opt(root.sel, "show", v) }
        Txt { visible: Bars.drawers && !!root.def.smart; text: L.t("По делу: ") + (root.def.smart ?? "").toLowerCase(); faint: true; font.pixelSize: Theme.tS }
        OptRow { visible: !Bars.drawers; enabled: Settings.v.bar_calm; it: ({ t: "enum", n: L.t("Когда виден"), h: L.t("По делу: курсор на панели или модулю есть что сказать"), o: [["always", L.t("Всегда")], ["smart", L.t("По делу")]] }); val: root.cur.show ?? (root.def.calm ? "always" : "smart"); onPut: v => Bars.opt(root.sel, "show", v) }
        OptRow { visible: !Bars.drawers; it: ({ t: "bool", n: L.t("Сцеплен с предыдущим") }); val: !!root.cur.join; onPut: v => Bars.opt(root.sel, "join", v) }
        OptRow { it: ({ t: "int", n: L.t("Добавочный отступ перед ним"), min: 0, max: 60, step: 2 }); val: root.cur.gap ?? 0; onPut: v => Bars.opt(root.sel, "gap", v) }
        OptRow { visible: !!root.def.click; it: ({ t: "enum", n: L.t("Щелчок"), o: Acts.clicks }); val: root.cur.click ?? "own"; onPut: v => Bars.opt(root.sel, "click", v) }
        OptRow { visible: !!root.def.wheel; it: ({ t: "enum", n: L.t("Колесо"), o: Acts.wheels }); val: root.cur.wheel ?? "own"; onPut: v => Bars.opt(root.sel, "wheel", v) }
    }
    Group {
        title: L.t("Значки статуса"); order: 3; pad: Theme.s; visible: !Bars.drawers
        Reorder {
            width: parent.width; items: Settings.v.bar_status; onChanged: i => Settings.set("bar.status", i)
            labels: ({ lock: L.t("Caps Lock и Num Lock"), volume: L.t("Громкость"), mic: L.t("Микрофон"), layout: L.t("Раскладка"), net: L.t("Сеть"), bt: "Bluetooth", perf: L.t("Профиль") })
            icons: ({ lock: "caps", volume: "volume", mic: "mic", layout: "keyboard", net: "ethernet", bt: "bluetooth", perf: "gauge" })
        }
    }
    AutoPage { page: "bar"; base: 4 }
}
