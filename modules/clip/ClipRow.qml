import QtQuick
import qs.core
import qs.ui
import qs.services

// Запись буфера: одна на панель Super+V и игровой оверлей. Щелчок отдаёт tapped, бросок вбок убирает.
Swipe {
    id: row
    required property var modelData
    required property int index
    property bool on: false
    property bool closable: true
    readonly property color ink: on ? Theme.inkSolid : Theme.text
    height: modelData.img ? 112 : Math.min(76, 24 + tx.implicitHeight)
    Component.onCompleted: Clip.need(modelData)
    onSwiped: Clip.remove(modelData)
    Icon { visible: row.modelData.kind !== "color"; x: 14; anchors.verticalCenter: parent.verticalCenter; name: row.modelData.kind; size: 20; color: row.ink }
    Rectangle { visible: row.modelData.kind === "color"; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; radius: Theme.pill(24); color: visible ? row.modelData.text : Theme.clear; border.width: Theme.lineW; border.color: Theme.line }
    Txt { id: tx; visible: !row.modelData.img; x: 48; width: row.width - x - 40; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text; color: row.ink; wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText }
    Photo { visible: row.modelData.img; x: 48; y: 8; height: 96; width: Math.min(300, row.width - 96, height * row.modelData.w / Math.max(1, row.modelData.h)); radius: Theme.radiusM * 0.7; source: Clip.pics[row.modelData.id] ? "file://" + Clip.pics[row.modelData.id] : ""; fill: Image.PreserveAspectFit }
    Txt { visible: row.modelData.img && row.width > 480; anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text; color: row.ink; opacity: 0.7; font.pixelSize: Theme.tS }
    Btn { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; size: 28; icon: "close"; look: "ghost"; ink: row.ink; visible: row.closable && row.on; onClicked: row.leave(1) }
}
