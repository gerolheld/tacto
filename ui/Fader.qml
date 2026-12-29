import QtQuick
import qs.core
import qs.services

// Одна строка микшера: программа, общая громкость (@out) или микрофон (@mic). Программа замолчала или закрылась:
// строка плавно складывается и просит себя убрать (gone), даже если ползунок в этот миг держат.
Item {
    id: root
    property string key: ""
    property string name: ""
    property string icon: ""         // картинка программы
    property string glyph: "volume"  // значок, если картинки нет
    property bool here: true         // программа ещё есть
    property real thick: 34
    readonly property real full: thick + 24
    property real gap: Theme.s
    signal gone()
    readonly property bool off: Audio.quiet(key)
    readonly property bool able: key === "@mic" ? !!Audio.source : key === "@out" ? Audio.ready : here
    readonly property real k: Math.max(0, s.value)
    implicitWidth: 240
    implicitHeight: (full + gap) * k
    opacity: Math.min(1, k * 1.2); clip: s.running
    Spring { id: s; to: root.here ? 1 : 0; eps: 0.003; onSettled: if (!root.here) Qt.callLater(root.gone); Component.onCompleted: start(0) }

    component Face: TactileSurface {
        id: face
        width: 28; height: 28; radius: Theme.radiusS; color: Theme.clear; onClicked: Audio.hush(root.key)
        Image { anchors.centerIn: parent; width: 22; height: 22; visible: root.icon !== ""; source: root.icon; sourceSize: Qt.size(44, 44); asynchronous: !String(source).startsWith("image:"); fillMode: Image.PreserveAspectFit; opacity: root.off ? 0.35 : 1; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
        Icon { anchors.centerIn: parent; visible: root.icon === ""; name: root.off ? (root.key === "@mic" ? "micOff" : "volumeMute") : root.glyph; size: 20 }
        Icon { visible: root.icon !== "" && opacity > 0.01; opacity: root.off ? 1 : 0; anchors.right: parent.right; anchors.bottom: parent.bottom; name: "volumeMute"; size: 14; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
    }
    component Knob_: Slider { objectName: "fader"; from: 0; to: 100; step: 5; ticks: false; enabled: root.able; thick: root.thick; value: Math.round(Audio.level(root.key) * 100); fill: root.off ? Theme.text3 : root.key === "@mic" ? Theme.text2 : Theme.solid; onMoved: v => Audio.setLevel(root.key, v / 100); Behavior on fill { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }

    Item {
        width: parent.width; height: root.full
        Face { id: f; anchors.bottom: parent.bottom; anchors.bottomMargin: (root.thick - height) / 2 }
        Txt { x: f.width + Theme.s + 4; width: parent.width - x - 44; height: 20; text: root.name; font.pixelSize: Theme.tS; dim: root.off }
        Txt { anchors.right: parent.right; anchors.rightMargin: 4; height: 20; text: root.able ? (root.off ? L.t("нет") : Math.round(Audio.level(root.key) * 100)) : ""; kind: "mono"; dim: true; font.pixelSize: Theme.tS }
        Knob_ { x: f.width + Theme.s; y: 22; width: parent.width - x }
    }
}
