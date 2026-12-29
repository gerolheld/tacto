import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "../../../core/schema.js" as Schema
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    property string edit: Perf.active
    readonly property var about: ({ full: L.t("Всё красиво"), balance: L.t("Легче окна и обои"), game: L.t("Ничего лишнего"), eco: L.t("Тихо и холодно") })
    Row {
        id: tiles
        width: parent.width; spacing: Theme.m
        Repeater {
            model: Schema.profiles
            Appear {
                id: ap
                required property var modelData
                required property int index
                readonly property bool on: Perf.active === modelData[0]
                order: index; width: (tiles.width - Theme.m * 3) / 4; height: 122
                TactileSurface {
                    width: parent.width; height: 122; radius: Theme.radiusL; color: ap.on ? Theme.solid : Theme.card; rippleColor: ap.on ? Theme.inkSolid : Theme.text
                    onClicked: { Settings.set("perf.profile", ap.modelData[0]); root.edit = ap.modelData[0]; }
                    Icon { x: Theme.l; y: Theme.l; name: Perf.icons[ap.modelData[0]]; size: 28; color: ap.on ? Theme.inkSolid : Theme.text }
                    Txt { x: Theme.l; y: 68; text: L.t(ap.modelData[1]); strong: true; color: ap.on ? Theme.inkSolid : Theme.text }
                    Txt { x: Theme.l; y: 90; width: parent.width - Theme.l; text: root.about[ap.modelData[0]]; font.pixelSize: Theme.tS; color: ap.on ? Theme.inkSolid : Theme.text2; opacity: 0.75 }
                }
            }
        }
    }
    Txt { visible: Perf.paused; text: L.t("Сейчас игра: ") + Perf.gameName + L.t(". Обои, виджеты и анимации на паузе, профиль прежний."); dim: true; leftPadding: Theme.s }
    Txt { text: L.t("Что делает профиль"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Choice { width: parent.width; fill: true; options: Schema.profiles; value: root.edit; onPicked: v => root.edit = v }
    Group {
        order: 2
        Repeater {
            model: Schema.perfRows
            Item {
                id: r
                required property var modelData
                required property int index
                readonly property string val: { const _ = Settings.revision; return Perf.get(root.edit, modelData.k); }
                readonly property bool mine: val !== Perf.rowDefault(root.edit, modelData.k)
                readonly property bool tight: nameRow.width + ch.width + 100 > width
                width: parent ? parent.width : 0; height: tight ? 92 : 56
                Rectangle { visible: r.index > 0; x: Theme.l; width: parent.width - Theme.l * 2; height: Theme.lineW; color: Theme.line; opacity: 0.7 }
                Row { id: nameRow; x: Theme.l; y: r.tight ? 12 : (r.height - height) / 2; spacing: Theme.s; Txt { text: L.t(r.modelData.n) } Cost { level: r.modelData.c; anchors.verticalCenter: parent.verticalCenter } }
                Btn { icon: "undo"; look: "ghost"; size: 30; anchors.right: ch.left; anchors.rightMargin: Theme.s; anchors.verticalCenter: ch.verticalCenter; scale: r.mine ? 1 : 0; visible: scale > 0.01; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } onClicked: Perf.set(root.edit, r.modelData.k, Perf.rowDefault(root.edit, r.modelData.k)) }
                Choice { id: ch; anchors.right: parent.right; anchors.rightMargin: Theme.l; y: r.tight ? r.height - height - 12 : (r.height - height) / 2; thick: 34; options: r.modelData.o; value: r.val; onPicked: v => Perf.set(root.edit, r.modelData.k, v) }
            }
        }
    }
    AutoPage { page: "perf"; skip: ["Профиль"]; base: 3 }
    Group {
        title: L.t("Свои игры"); order: 4; pad: Theme.s
        note: L.t("Игры Steam и gamescope узнаются сами. Сюда добавляй остальное: открой программу и выбери её.")
        Flow {
            width: parent.width; spacing: Theme.s
            Repeater { model: Settings.v.perf_apps; Btn { required property string modelData; text: Hypr.nameFor(modelData); icon: "close"; look: "solid"; onClicked: Settings.set("perf.apps", Settings.v.perf_apps.filter(a => a !== modelData)) } }
            Repeater {
                model: [...new Set(Hyprland.toplevels.values.map(t => t.lastIpcObject?.class).filter(c => c && c !== "tacto" && !Settings.v.perf_apps.includes(c)))]
                Btn { required property string modelData; text: Hypr.nameFor(modelData); icon: "plus"; onClicked: Settings.set("perf.apps", Settings.v.perf_apps.concat([modelData])) }
            }
        }
    }
}
