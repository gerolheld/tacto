import QtQuick
import qs.core

// «Программы»: чем открывать файлы и что стартует вместе с сеансом.
Column {
    id: root
    property string sub: "defaults"
    width: parent ? parent.width : 600; spacing: Theme.l
    Loader { width: parent.width; sourceComponent: root.sub === "autostart" ? autostart : defaults }
    Component { id: defaults; DefaultsPage { objectName: "row:@defaults" } }
    Component { id: autostart; AutostartPage { objectName: "row:@autostart" } }
}
