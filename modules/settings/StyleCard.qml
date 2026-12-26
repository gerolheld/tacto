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
    readonly property bool own: st.glass.on && !!Theme.glassTint || st.glitch.on && !!Theme.glitchTint
    property var p: own ? Theme.pal : Theme.dark ? st.dark : st.light
    property color mark: own ? Theme.accent : p.accent || st.accent
    readonly property real rr: st.round
    width: 252; height: (mini ? 42 : 66) + 112 * k; radius: Theme.radiusL
    color: Theme.card; lineColor: on ? Theme.text : Theme.clear
    Rectangle {
        x: 8; y: 8; width: 236; height: 112; scale: root.k; transformOrigin: Item.TopLeft; radius: Theme.radiusM; color: root.p.base; clip: true
        Rectangle { width: 24; height: parent.height; color: root.p.bar
            Column { x: 7; y: 10; spacing: 5; Repeater { model: 3; Rectangle { required property int index; width: 10; height: index === 1 ? 20 : 10; radius: 5 * root.rr; color: index === 1 ? root.p.solid : root.p.control } } }  // тема:ok форма образца
            Rectangle { x: 8; y: 94; width: 8; height: 8; radius: 4 * root.rr; color: root.mark }  // тема:ok форма образца
        }
        Rectangle {
            x: 38; y: 14; width: 112; height: 50; radius: root.st.radius.m * 0.7; color: root.p.card
            DotText { visible: root.st.bar.clock === "dots"; anchors.centerIn: parent; text: "12:45"; cell: 3; onColor: root.p.text; accentColor: root.mark; redChars: ":" }
            Text { visible: root.st.bar.clock !== "dots"; anchors.centerIn: parent; text: "12:45"; color: root.p.text; font.family: root.st.fonts.head; font.pixelSize: Theme.tL; font.bold: true }
        }
        Rectangle { x: 158; y: 14; width: 60; height: 50; radius: root.st.radius.m * 0.7; color: root.p.solid; Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8 * root.rr; color: root.mark } }  // тема:ok форма образца
        Rectangle { x: 38; y: 74; width: 112; height: 18; radius: 9 * root.rr; color: root.p.control; Rectangle { width: 66; height: 18; radius: 9 * root.rr; color: root.p.solid } }  // тема:ok форма образца
        Rectangle { x: 158; y: 74; width: 34; height: 18; radius: 9 * root.rr; color: root.p.solid; Rectangle { x: 18; y: 3; width: 12; height: 12; radius: 6 * root.rr; color: root.p.inkSolid } }  // тема:ok форма образца
    }
    Txt { x: root.pad; y: root.nameY; width: parent.width - root.pad * 2 - (root.tail ? root.tail + 6 : 22); text: L.t(root.info.name); strong: true }
    Txt { visible: !root.mini; x: root.pad; y: root.nameY + 20; width: parent.width - root.pad * 2; text: L.t(root.info.about); dim: true; font.pixelSize: Theme.tS }
    Icon { visible: !root.tail; x: parent.width - width - root.pad; y: root.nameY; name: "check"; size: 18; color: Theme.accent; scale: root.on ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
}
