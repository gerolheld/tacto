import QtQuick
import qs.core
import qs.ui

// «Программы»: чем открывать файлы и что стартует вместе с сеансом.
Column {
    width: parent ? parent.width : 600; spacing: Theme.l
    Column {
        objectName: "row:@defaults"; width: parent.width; spacing: Theme.s
        Txt { text: L.t("Приложения по умолчанию"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
        DefaultsPage {}
    }
    AutostartPage { objectName: "row:@autostart" }
}
