import QtQuick
import QtQuick.Effects
import qs.core

// Картинка со скруглением. При смене новая проявляется поверх старой с лёгким наездом.
Item {
    id: root
    property url source: ""
    property real radius: Theme.radiusL
    property bool mono: false
    property bool play: false      // крутить gif
    property int fill: Image.PreserveAspectCrop
    property bool _a: true
    onSourceChanged: { const next = _a ? b : a; next.source = source; if (next.status === Image.Ready || String(source) === "") _a = !_a; }
    component Pic: Image {
        property bool on: false
        anchors.fill: parent; fillMode: root.fill; asynchronous: true; sourceSize.width: Math.max(64, root.width * 1.5); cache: false
        opacity: on ? 1 : 0; scale: on ? 1 : 1.12
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.slowMs) } }
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.slowMs * 1.4); easing.type: Easing.OutCubic } }
    }
    Item {
        id: both
        anchors.fill: parent; visible: false; layer.enabled: true; clip: true
        Pic { id: a; on: root._a; onStatusChanged: if (status === Image.Ready && !root._a && String(source) === String(root.source)) root._a = true }
        Pic { id: b; on: !root._a; onStatusChanged: if (status === Image.Ready && root._a && String(source) === String(root.source)) root._a = false }
        Loader { anchors.fill: parent; active: root.play; sourceComponent: AnimatedImage { source: root.source; fillMode: root.fill; cache: false } }
    }
    Item { id: shape; anchors.fill: parent; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: root.radius; color: Theme.text } }
    MultiEffect { anchors.fill: parent; source: both; maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1; saturation: root.mono ? -1 : 0; visible: String(root.source) !== ""; Behavior on saturation { NumberAnimation { duration: Motion.ms(Motion.slowMs) } } }
}
