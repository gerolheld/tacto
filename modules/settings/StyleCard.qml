import QtQuick
import qs.core
import qs.ui

// Маленький живой образец стиля: рисуется его же цветами и формами.
TactileSurface {
    id: root
    property var info: ({})
    property bool on: false
    property bool mini: false        // мелкий образец без описания, для «Главного»
    property real tail: 0            // место в строке имени справа: там кружки видов
    // Размеры свои, а не из темы: при смене стиля карточка и кружки на ней остаются на месте
    readonly property int pad: 12
    readonly property real k: (width - 16) / 236
    readonly property real nameY: 14 + 112 * k
    readonly property var st: info.raw
    property var p: Theme.dark ? st.dark : st.light
    property color mark: p.accent || st.accent
    readonly property real rr: st.round
    width: 252; height: (mini ? 42 : 66) + 112 * k; radius: Theme.radiusL
    color: Theme.card; lineColor: on ? Theme.text : Theme.clear
    StylePreview { x: 8; y: 8; scale: root.k; transformOrigin: Item.TopLeft; st: root.st; p: root.p; mark: root.mark }
    Txt { x: root.pad; y: root.nameY; width: parent.width - root.pad * 2 - (root.tail ? root.tail + 6 : 22); text: L.t(root.info.name); strong: true }
    Txt { visible: !root.mini; x: root.pad; y: root.nameY + 20; width: parent.width - root.pad * 2; text: L.t(root.info.about); dim: true; font.pixelSize: Theme.tS }
    Icon { visible: !root.tail; x: parent.width - width - root.pad; y: root.nameY; name: "check"; size: 18; color: Theme.accent; scale: root.on ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
}
