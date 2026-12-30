import QtQuick
import qs.core
import qs.ui
import qs.services
import "pages"

Column {
    id: root
    property var family
    width: parent ? parent.width : 600; spacing: Theme.l
    WallPage { width: parent.width; mine: root.family?.raw.walls ?? []; live_: Presets.style === root.family?.id }
    Fold { keys: ["wall.engineLibrary"]; AutoPage { page: "walls"; rare: true } }
}
