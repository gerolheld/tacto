import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../../core/schema.js" as Schema

Column {
    id: root
    property var bar
    property var pop
    width: 270; spacing: Theme.s
    Component.onCompleted: Sys.watchers++
    Component.onDestruction: Sys.watchers--
    CardHead { width: parent.width; title: L.t("Профиль"); sub: Perf.paused ? L.t("Пауза: ") + Perf.gameName : L.t("Сейчас: ") + Perf.title; page: "perf" }
    Repeater {
        model: Schema.profiles
        ListRow {
            required property var modelData
            width: root.width; thick: 42; active: Perf.active === modelData[0]
            icon: Perf.icons[modelData[0]]; title: modelData[1]
            onClicked: Settings.set("perf.profile", modelData[0])
        }
    }
    Row {
        spacing: Theme.s
        Repeater {
            model: [[L.t("ЦП"), Sys.cpu], [L.t("ОЗУ"), Sys.mem]]
            Card {
                id: m
                required property var modelData
                width: (root.width - Theme.s) / 2; height: 56; radius: Theme.radiusM; color: Theme.raised
                Txt { x: Theme.m; y: 8; text: m.modelData[0]; dim: true; font.pixelSize: Theme.tS }
                Txt { anchors.right: parent.right; anchors.rightMargin: Theme.m; y: 8; text: Math.round(m.modelData[1] * 100) + "%"; kind: "mono"; strong: true; font.pixelSize: Theme.tS }
                DotBar { x: Theme.m; y: 34; width: parent.width - Theme.m * 2; value: m.modelData[1] }
            }
        }
    }
}
