import QtQuick
import qs.core
import qs.ui

// Маленький живой образец стиля: его цветами и формами. Размер всегда 236×112, крупнее делают через scale
Rectangle {
    id: root
    property var st
    property var p: Theme.dark ? st.dark : st.light
    property color mark: p.accent || st.accent
    readonly property real rr: st.round
    width: 236; height: 112; radius: Theme.radiusM; color: p.base; clip: true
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
