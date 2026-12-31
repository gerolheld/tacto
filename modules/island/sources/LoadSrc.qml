import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// Нагрузка ПК: два числа в капсуле, графики и тяжёлые программы в карточке, предупреждения.
Source {
    id: root
    property bool alone: false       // островок больше ничем не занят
    property bool under: false       // его закрывают окна
    readonly property string way: Settings.v.load_show
    sid: "load"; icon: "gauge"; tab: true; wideMs: 7000; holds: true
    on: way === "always" || Load.busy || Load.trouble !== "" || way === "auto" && alone && !under
    alert: Load.trouble !== ""; level: Load.level; strip: Load.level
    Watch { target: Sys; active: root.looking || root.reading }
    Watch { target: Sys.video; active: root.looking || root.reading }
    Watch { target: Net; active: root.reading || root.looking && Load.chosen.includes("net") }
    Connections { target: Load; function onWarned() { root.poke(); Sfx.play("notify"); } }
    small: Component {
        Row {
            spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s
            Repeater {
                model: Load.chosen
                Row {
                    id: one
                    required property string modelData
                    readonly property var it: Load.items[modelData]
                    readonly property bool hot: it[1] > 0.9
                    spacing: 6
                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2; Repeater { model: 4; Rectangle { required property int index; width: 4; height: 4; radius: Theme.pill(4); color: one.it[1] * 4 > 3 - index + 0.08 ? one.hot && index === 0 ? Theme.warn : Theme.text : Theme.dotOff; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.slowMs) } } } } }
                    Txt { anchors.verticalCenter: parent.verticalCenter; text: one.it[0]; dim: true; font.pixelSize: Theme.tS }
                    Txt { anchors.verticalCenter: parent.verticalCenter; text: one.it[2]; kind: "mono"; strong: true; width: Math.max(implicitWidth, one.modelData === "net" ? 74 : 34); horizontalAlignment: Text.AlignRight }
                }
            }
        }
    }
    wide: Component {
        Row {
            spacing: Theme.m; leftPadding: Theme.s
            readonly property var it: Load.words[Load.said] ?? ["gauge", L.t("Нагрузка ПК")]
            Icon { anchors.verticalCenter: parent.verticalCenter; name: parent.it[0]; size: 24; color: Theme.warn }
            Txt { anchors.verticalCenter: parent.verticalCenter; text: parent.it[1]; strong: true }
            Btn { anchors.verticalCenter: parent.verticalCenter; size: 34; text: L.t("Показать"); onClicked: Isle.show("load") }
        }
    }
    card: Component { LoadCard {} }
}
