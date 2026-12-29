import QtQuick
import qs.core
import qs.ui
import qs.services

// Часть оверлея: заголовок и содержимое по имени (mix, cross, clip, pin). k: насколько появилась, dx: откуда едет.
Item {
    id: root
    property string part: ""
    property real k: 1
    property real dx: 0
    readonly property var names: ({ mix: [L.t("Громкость"), "volume"], cross: [L.t("Прицел"), "aim"], clip: [L.t("Буфер обмена"), "clipboard"], pin: [L.t("Окно поверх"), "mini"] })
    readonly property real pad: Theme.l
    readonly property real head: 44
    readonly property real natural: head + pad * 2 + ((body.item as Item)?.implicitHeight ?? 0)
    implicitHeight: natural
    opacity: Math.max(0, Math.min(1, k * 1.4)); visible: opacity > 0.003
    transform: Translate { x: (1 - root.k) * root.dx }
    Sole { under: back }
    Card { id: back; anchors.fill: parent; radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons } }
    Item {
        x: root.pad; y: root.pad; width: parent.width - root.pad * 2; height: 32
        Icon { id: ic; anchors.verticalCenter: parent.verticalCenter; name: root.names[root.part]?.[1] ?? ""; size: 20 }
        Head { x: 30; width: parent.width - x - 60; anchors.verticalCenter: parent.verticalCenter; title: root.names[root.part]?.[0] ?? ""; font.pixelSize: Theme.tL }
        Loader { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; active: root.part === "cross"; sourceComponent: Toggle { checked: Settings.v.cross_on; onToggled: on => Settings.set("cross.on", on) } }
        KeyHint { visible: root.part === "pin" && caps.length > 0; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; caps: Binds.rows["tacto:mini"]?.caps ?? [] }
    }
    Loader {
        id: body
        x: root.pad; y: root.pad + root.head; width: parent.width - root.pad * 2; height: parent.height - y - root.pad
        sourceComponent: ({ mix: mix_, cross: cross_, clip: clip_, pin: pin_ })[root.part] ?? null
    }
    Component { id: mix_; MixBox {} }
    Component { id: cross_; CrossBox {} }
    Component { id: clip_; ClipBox {} }
    Component { id: pin_; PinBox {} }
}
