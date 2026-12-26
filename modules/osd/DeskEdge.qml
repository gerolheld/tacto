import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// Дальше столов нет: край экрана коротко выгибается навстречу и возвращается. Окно есть, только пока он гнётся.
Scope {
    id: root
    property int dir: 1
    property bool side: false             // конец ленты окон: она всегда едет вбок
    readonly property bool vert: HyprConf.deskVert && !side
    property bool live: false
    Connections { target: Spaces; function onEdge(d, side) { if (!Motion.on || Motion.brief) return; root.side = side; root.dir = d; root.live = true; lip.kick(30); } }
    Spring { id: lip; to: 0; kind: Motion.spring(420, 0.55); eps: 0.01; onSettled: root.live = false }
    LazyLoader {
        active: root.live
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "tacto-desk-edge"; WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore; color: Theme.clear; mask: Region {}
            anchors { left: root.vert || root.dir < 0; right: root.vert || root.dir > 0; top: !root.vert || root.dir < 0; bottom: !root.vert || root.dir > 0 }
            implicitWidth: 60; implicitHeight: 60
            Shape { // рисуем дугу у верхнего края и поворачиваем к нужному
                id: arc
                readonly property real len: (root.vert ? parent.width : parent.height) * 0.36
                readonly property real h: Math.max(0, lip.value) * 26
                width: len; height: 60; anchors.centerIn: parent; preferredRendererType: Shape.CurveRenderer
                rotation: root.vert ? (root.dir < 0 ? 0 : 180) : root.dir < 0 ? -90 : 90
                ShapePath {
                    strokeWidth: -1; fillColor: Theme.accent
                    startX: 0; startY: 0
                    PathCubic { x: arc.len / 2; y: arc.h; control1X: arc.len * 0.25; control1Y: 0; control2X: arc.len * 0.3; control2Y: arc.h }
                    PathCubic { x: arc.len; y: 0; control1X: arc.len * 0.7; control1Y: arc.h; control2X: arc.len * 0.75; control2Y: 0 }
                }
            }
        }
    }
}
