import QtQuick
import qs.core
import qs.ui

// «Дополнительно»: точные числа спрятаны под одной строкой и раскрываются по щелчку.
Column {
    id: root
    property string title: L.t("Дополнительно")
    property string note: ""
    property bool open: false
    property var keys: []            // настройки (и части вида «@имя») внутри: переход к ним из поиска раскрывает строку
    function look() { if (Ctl.settingsKey && keys.includes(Ctl.settingsKey)) open = true; }
    Component.onCompleted: look()
    Connections { target: Ctl; function onSettingsKeyChanged() { root.look(); } }
    default property alias rows: body.data
    width: parent ? parent.width : 600
    TactileSurface {
        width: parent.width; height: 48; radius: Theme.radiusM; color: Theme.clear; hoverColor: Theme.card
        onClicked: root.open = !root.open
        Icon { id: arrow; x: Theme.m; anchors.verticalCenter: parent.verticalCenter; name: "right"; size: 18; color: Theme.text2; rotation: 90 * k.value }
        Txt { id: cap; x: Theme.m + 28; anchors.verticalCenter: parent.verticalCenter; text: root.title; strong: true }
        Txt { anchors.left: cap.right; anchors.leftMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: Theme.m; text: root.note; faint: true; font.pixelSize: Theme.tS; opacity: 1 - k.value }
    }
    Spring { id: k; to: root.open ? 1 : 0; eps: 0.002 }
    Item {
        width: parent.width; height: (body.implicitHeight + Theme.s) * Math.max(0, k.value); clip: k.value < 0.999; visible: k.value > 0.002; opacity: Math.min(1, Math.max(0, k.value))
        Column { id: body; y: Theme.s; width: parent.width; spacing: Theme.l }
    }
}
