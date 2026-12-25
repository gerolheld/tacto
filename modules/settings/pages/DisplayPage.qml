import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Display.refresh()
    Repeater {
        model: Display.monitors
        Group {
            id: g
            required property var modelData
            readonly property var modes: Display.list(modelData)
            readonly property string res: modelData.width + "×" + modelData.height
            property string pick: res
            title: modelData.description || modelData.name; pad: Theme.m
            note: Env.main ? L.t("Новый режим вернётся назад через 15 секунд, если его не подтвердить") : HyprConf.status
            Column {
                width: parent.width; spacing: Theme.m
                Txt { text: L.t("Сейчас ") + g.res + ", " + Math.round(g.modelData.refreshRate) + L.t(" Гц"); strong: true }
                Flow {
                    width: parent.width; spacing: Theme.s
                    Repeater { model: [...new Set(g.modes.map(m => m.res))].slice(0, 10); Btn { required property string modelData; text: modelData; size: 34; look: g.pick === modelData ? "solid" : "plain"; onClicked: g.pick = modelData } }
                }
                Flow {
                    width: parent.width; spacing: Theme.s
                    Repeater {
                        model: g.modes.filter(m => m.res === g.pick)
                        Btn { required property var modelData; readonly property bool now: g.res === modelData.res && Math.round(g.modelData.refreshRate) === modelData.hz; text: modelData.hz + L.t(" Гц"); size: 34; icon: now ? "check" : ""; look: now ? "solid" : "plain"; enabled: Env.main; onClicked: if (!now) Display.apply(g.modelData, modelData.mode) }
                    }
                }
            }
        }
    }
    Group {
        title: L.t("Яркость"); order: 1; pad: Theme.xs
        note: Bright.available ? "" : Bright.why || L.t("Спрашиваю монитор…")
        Slider { x: Theme.m; width: parent.width - Theme.m * 2; from: 0; to: 100; step: 5; icon: "sun"; value: Math.round(Bright.value * 100); enabled: Bright.available; onMoved: v => Bright.set(v / 100) }
        SetRow { key: "display.briStep"; objectName: "row:" + key }
    }
    AutoPage { page: "display"; skip: ["Яркость"]; base: 2 }
}
