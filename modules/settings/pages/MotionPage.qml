import QtQuick
import qs.core
import qs.ui
import "../../../core/schema.js" as Schema
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    // Проба: сразу чувствуется, что меняют ползунки
    Card {
        width: parent.width; height: 150; screws: true
        Row {
            anchors.centerIn: parent; spacing: Theme.l
            TactileSurface { width: 150; height: 92; radius: Theme.radiusL; color: Theme.raised; Column { anchors.centerIn: parent; spacing: 6; Icon { name: "motion"; size: 26; anchors.horizontalCenter: parent.horizontalCenter } Txt { text: L.t("Нажми меня"); dim: true } } }
            TactileSurface { id: t; property bool on: false; width: 92; height: 92; radius: Theme.pill(92); color: on ? Theme.solid : Theme.raised; onClicked: on = !on; Icon { anchors.centerIn: parent; name: t.on ? "moon" : "sun"; size: 30; color: t.on ? Theme.inkSolid : Theme.text } }
            Item {
                width: 200; height: 92; id: lane
                property bool far: false
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: Theme.lineW; color: Theme.line }
                Spring { id: ball; to: lane.far ? lane.width - 44 : 0; eps: 0.05 }
                Rectangle { x: ball.value; anchors.verticalCenter: parent.verticalCenter; width: 44 + Math.min(30, Math.abs(ball.velocity) * 0.02); height: 44; radius: Theme.pill(44); color: Theme.accent }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: { lane.far = !lane.far; Sfx.play("press"); } }
            }
        }
    }
    AutoPage { page: "motion"; base: 1; skip: ["Звуки"] }
    Group {
        id: shelf; objectName: "row:sfx.set"; title: L.t("Набор звуков"); order: 3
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
    AutoPage { objectName: "row:@sound"; page: "motion"; base: 4; only: ["Звуки"] }
}
