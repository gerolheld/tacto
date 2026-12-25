import QtQuick
import QtQuick.Effects
import qs.core
import qs.ui
import qs.services

// Активное окно: значок и мелкая гравировка вдоль корпуса. Значок в покое без цвета, под курсором оживает.
Part {
    id: root
    readonly property bool has: Hypr.hasWindow
    readonly property real room: Math.min(Settings.v.bar_titleMax, bar.titleRoom - t)
    readonly property real textLen: room < 40 || !Hypr.activeTitle ? 0 : Math.min(room, label.implicitWidth + 14)
    want: has ? t + textLen : bar.edit ? t : 0       // в правке виден и без окна, иначе его не взять
    TactileSurface {
        id: s
        anchors.fill: parent; radius: root.rad(root.t); color: Theme.clear; hoverColor: root.slim ? Theme.clear : root.bar.face; depth: 0.5; magnet: 0.4; ripple: !root.slim
        mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("window", s) : root.bar.leave(s)
        onClicked: root.tap(() => root.bar.press("window", s))
        Rectangle { visible: root.bar.look === "thread"; anchors.fill: parent; radius: root.rad(root.t); color: root.bar.face; border.width: Theme.lineW; border.color: root.bar.faceLine }
        // Столбцом гравировка читается снизу вверх, значок у её начала
        Rectangle {
            x: 0; y: root.vert ? parent.height - height : 0; width: root.t; height: root.t; radius: root.rad(root.t); color: root.bar.face; border.width: root.bar.faceLine.a > 0 ? Theme.lineW : 0; border.color: root.bar.faceLine
            AppIcon {
                id: ic
                anchors.centerIn: parent; size: Math.round(root.t * 0.46); cls: Hypr.activeClass
                layer.enabled: Settings.v.bar_trayMono; layer.effect: MultiEffect { saturation: -1 + s.hoverAmount }
                onClsChanged: pop.restart()
                visible: root.has
                NumberAnimation { id: pop; target: ic; property: "scale"; from: 0.4; to: 1; duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutBack }
            }
        }
        Icon { visible: !root.has; x: (root.t - width) / 2; y: (root.t - height) / 2 + (root.vert ? parent.height - root.t : 0); name: "window"; size: Math.round(root.t * 0.46); color: root.ink }
        SwapTxt {
            id: label
            readonly property real len: (root.vert ? parent.height : parent.width) - root.t - 12
            visible: root.textLen > 0 && len > 8; width: len; height: 20; rotation: root.vert ? -90 : 0
            x: root.vert ? (root.t - width) / 2 : root.t + 5; y: root.vert ? (parent.height - root.t - 12) / 2 - height / 2 + 5 : (root.t - height) / 2
            text: Hypr.activeTitle; kind: "mono"; color: Theme.mix(Theme.text3, Theme.text, 0.3 + s.hoverAmount * 0.5); pixelSize: root.slim ? Theme.tXs : Theme.tS
        }
    }
}
