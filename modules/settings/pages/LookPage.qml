import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Style.rescan()
    Txt { text: L.t("Язык"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Choice { width: parent.width; fill: true; options: [["auto", L.t("Как в системе")]].concat(L.all); value: Settings.v.look_lang; onPicked: v => Settings.set("look.lang", v) }
    Txt { text: L.t("Пресеты"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    PresetShelf { width: parent.width }
    Txt { text: L.t("Стиль"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Flow {
        width: parent.width; spacing: Theme.m
        Repeater {
            model: Style.styles
            Appear {
                id: ap
                required property var modelData
                required property int index
                order: index; width: 252; height: 178
                StyleCard { info: ap.modelData; on: Settings.v.look_style === ap.modelData.id; onClicked: { Settings.set("look.style", ap.modelData.id); Wall.adopt(); } }
            }
        }
    }
    Repeater {
        model: Style.problems
        ListRow { required property var modelData; width: root.width; icon: "info"; title: L.t("Ошибка в стиле: ") + modelData.k; sub: L.why(modelData.why) + L.t(". Взято значение по умолчанию"); interactive: false }
    }
    Txt { visible: !!Theme.glassTint; text: L.t("Стекло"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Loader { active: !!Theme.glassTint; visible: active; width: parent.width; sourceComponent: TintEditor { width: root.width } }
    Txt { visible: !!Theme.glitchTint; text: L.t("Цвета глитча"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
    Loader { active: !!Theme.glitchTint; visible: active; width: parent.width; sourceComponent: SplitEditor { width: root.width } }
    Group {
        readonly property bool on: Settings.v.wall_kind === "theme"
        id: scene; title: L.t("Фон темы"); order: 2
        Item {
            width: parent.width; height: 64
            Column {
                x: Theme.l; width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Txt { text: L.t("Живой фон") }
                Txt { width: parent.width; dim: true; font.pixelSize: Theme.tS; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: Wall.scene === "slice" ? L.t("«Срез»: ломти ездят, под курсором сходятся") : Wall.scene === "balls" ? L.t("«Шары»: катятся от курсора и при смене стола") : Wall.scene === "clay" ? L.t("«Комки»: слипаются и делятся, курсор оставляет ямку") : L.t("«Затмение»: корона дышит под музыку, луч смотрит на курсор") }
            }
            Toggle { anchors.right: parent.right; anchors.rightMargin: Theme.l; anchors.verticalCenter: parent.verticalCenter; checked: scene.on; onToggled: on => { Settings.set("scene.off", !on); Wall.set(on ? "theme:" : Settings.v.wall_path ? "image:" + Settings.v.wall_path : "dots:"); } }
        }
        Repeater {
            model: ["scene.move", "scene.side", "scene.react", "scene.music"]
            SetRow { required property string modelData; key: modelData; objectName: "row:" + key; off: !scene.on }
        }
    }
    AutoPage { page: "look"; skip: ["Стекло", "Пресеты", "Язык", "Фон темы"]; base: 3 }
}
