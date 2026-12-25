import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    width: parent ? parent.width : 600; spacing: Theme.m
    property string open: ""
    id: root
    Component.onCompleted: Apps.refresh()
    Repeater {
        model: Apps.kinds
        Appear {
            id: ap
            required property var modelData
            required property int index
            readonly property string type: modelData[2][0]
            readonly property string cur: Apps.current[type] || ""
            readonly property bool open: root.open === type
            order: index; width: root.width; height: box.height
            Card {
                id: box
                width: root.width; height: hh.value; clip: true
                Spring { id: hh; to: 64 + (ap.open ? (Apps.choices[ap.type] || []).length * 48 + Theme.s : 0); eps: 0.05 }
                ListRow { x: 4; y: 4; width: parent.width - 8; thick: 56; color: Theme.clear; radius: Theme.radiusL; icon: ap.modelData[1]; title: ap.modelData[0]; sub: Apps.name(ap.cur); onClicked: root.open = ap.open ? "" : ap.type; trailing: Icon { name: "down"; size: 18; anchors.verticalCenter: parent.verticalCenter; rotation: ap.open ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } } }
                Column {
                    x: Theme.s; y: 64; width: parent.width - Theme.s * 2; spacing: 4
                    Repeater { model: ap.open ? Apps.choices[ap.type] || [] : []; ListRow { required property string modelData; width: parent.width; thick: 44; image: Apps.icon(modelData); title: Apps.name(modelData); active: modelData === ap.cur; onClicked: Apps.use(ap.modelData[2], modelData) } }
                }
            }
        }
    }
}
