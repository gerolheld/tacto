import QtQuick
import qs.core
import qs.ui
import ".."

Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    Group {
        objectName: "row:look.lang"; title: L.t("Язык"); pad: Theme.m
        Choice { width: parent.width; fill: true; options: [["auto", L.t("Как в системе")]].concat(L.all); value: Settings.v.look_lang; onPicked: v => Settings.set("look.lang", v) }
    }
    AutoPage { page: "general"; base: 1 }
}
