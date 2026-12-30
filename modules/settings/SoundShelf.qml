import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../core/schema.js" as Schema

// Наборы звуков карточками
Group {
    objectName: "row:sfx.set"; title: L.t("Набор звуков"); order: 3
    Flow {
        x: Theme.m; width: parent.width - Theme.m * 2; topPadding: Theme.m; bottomPadding: Theme.m; spacing: Theme.s
        id: kinds
        readonly property int cols: width > 640 ? 4 : width > 460 ? 3 : 2
        Repeater {
            model: [["auto", L.t("Как в теме"), ""], ["dot", L.t("Точка"), L.t("Сухой щелчок прибора")], ["glass", L.t("Стекло"), L.t("Ноготь по бокалу")], ["water", L.t("Вода"), L.t("Пузырёк и капля")], ["ceramic", L.t("Керамика"), L.t("Чашка о блюдце")], ["mech", L.t("Механика"), L.t("Клавиша и реле")], ["clay", L.t("Пластилин"), L.t("Мягкий чпок")], ["", L.t("Тишина"), L.t("Ни звука")]]
            SoundCard {
                required property var modelData
                readonly property bool auto_: modelData[0] === "auto"
                width: (kinds.width - Theme.s * (kinds.cols - 1)) / kinds.cols - 0.5
                set: auto_ ? Style.data.sounds : modelData[0]; name: modelData[1]; about: auto_ ? L.t("Сейчас: ") + L.t(Schema.get("sfx.set").o.find(o => o[0] === Sfx.sets.find(s => s === Style.data.sounds))?.[1] ?? "Точка") : modelData[2]
                on: mute ? !Settings.v.sfx_on : Settings.v.sfx_on && Settings.v.sfx_set === modelData[0]
                onListen: Sfx.listen(set)
                onClicked: { if (mute) { Settings.set("sfx.on", false); return; } if (!Settings.v.sfx_on) Settings.set("sfx.on", true); Settings.set("sfx.set", modelData[0]); Sfx.listen(set); }
            }
        }
    }
}
