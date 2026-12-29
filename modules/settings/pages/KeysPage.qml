import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// Горячие клавиши: найти, поменять, убрать, вернуть.
Column {
    id: root
    property string query: ""
    property bool onlyClash: false
    property string open: ""
    readonly property var words: query.toLowerCase().split(/\s+/).filter(w => w)
    function prog(cmd) { return cmd.replace(/^uwsm app -- /, "").split(" ")[0]; }
    function fits(b) { if (!b) return false; const t = (b.caps.map(L.t).join("+") + " " + b.caps.join("+") + " " + b.what + " " + prog(b.cmd)).toLowerCase(); return (!onlyClash || b.clash) && words.every(w => t.includes(w)); }
    readonly property bool none: Object.values(Binds.rows).every(b => !fits(b))
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Binds.refresh()
    Connections { target: Binds; function onClashesChanged() { if (!Binds.clashes) root.onlyClash = false; } }
    Row {
        width: parent.width; spacing: Theme.m
        Field { width: 320; icon: "search"; hint: L.t("Клавиша или действие"); onEdited: t => root.query = t }
        Btn { size: 40; text: Binds.clashes ? L.count(Binds.clashes, L.t("конфликт"), L.t("конфликта"), L.t("конфликтов")) : L.t("Конфликтов нет"); icon: Binds.clashes ? "info" : "check"; look: root.onlyClash ? "solid" : Binds.clashes ? "accent" : "ghost"; onClicked: if (Binds.clashes) root.onlyClash = !root.onlyClash }
    }
    Txt { visible: Binds.entries.length > 0 && !Binds.ready; width: parent.width; text: L.t("Менять сочетания можно будет после перезагрузки настроек Hyprland: hyprctl reload"); color: Theme.warn; wrapMode: Text.Wrap }
    HabitCard { visible: Binds.ready; opacity: root.query ? 0 : 1; height: root.query ? 0 : implicitHeight; clip: root.query !== ""; Behavior on height { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } } Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
    AutoPage { page: "keys"; visible: !root.query }
    Repeater {
        model: Binds.cats
        Group {
            id: g
            required property var modelData
            required property int index
            title: modelData.name; order: index; pad: Theme.xs
            visible: modelData.ids.some(i => root.fits(Binds.rows[i]))
            Repeater {
                model: g.modelData.ids
                KeyRow { required property string modelData; rid: modelData; open: root.open === modelData; match: root.fits(b); onToggled: root.open = open ? "" : modelData }
            }
        }
    }
    Txt { visible: root.none && Binds.entries.length > 0; text: L.t("Ничего не нашлось"); dim: true; height: 40; leftPadding: Theme.m }
    Txt { width: parent.width; text: L.t("Щёлкни строку и нажми новое сочетание. Раскладка не важна. Сочетания с мышью меняются только в файле ~/.config/hypr/config/binds.lua, сам файл оболочка не трогает."); faint: true; wrapMode: Text.Wrap; font.pixelSize: Theme.tS }
}
