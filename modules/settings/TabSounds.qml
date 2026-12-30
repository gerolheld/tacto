import QtQuick
import qs.core
import qs.ui

Column {
    objectName: "row:@sound"
    property var family
    width: parent ? parent.width : 600; spacing: Theme.l
    SoundShelf { order: 0 }
    AutoPage { page: "sounds"; base: 1 }
    Fold { keys: ["sfx.hover"]; AutoPage { page: "sounds"; rare: true } }
}
