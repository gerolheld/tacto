import QtQuick
import qs.core

// Крупный заголовок. В «Глитче» у букв расходится цвет, а во время сбоя часть их ломается. В других стилях это обычный Txt.
Txt {
    id: root
    property string title: ""
    kind: "head"
    readonly property bool hurt: Glitch.on && kind === "head"
    text: hurt && Glitch.big && visible ? Glitch.broken(title, Glitch.seed) : run.running ? Glitch.wave(title, k) : title
    property real k: 1               // волна при появлении и смене
    property real _last: 0
    function sweep() { const now = Date.now(); if (!hurt || !visible || !Glitch.lively || title.length < 3 || now - _last < 2500) return; _last = now; run.restart(); }
    onTitleChanged: sweep()
    onVisibleChanged: sweep()
    Component.onCompleted: sweep()
    NumberAnimation { id: run; target: root; property: "k"; from: 0; to: 1; duration: Motion.ms(Math.min(520, 160 + root.title.length * 30)) }
    component Ghost: Text {
        z: -1; width: root.width; height: root.height; text: root.text; font: root.font; elide: root.elide; wrapMode: root.wrapMode; textFormat: Text.PlainText
        horizontalAlignment: root.horizontalAlignment; verticalAlignment: root.verticalAlignment
    }
    Loader {
        active: root.hurt; z: -1
        sourceComponent: Item {
            readonly property real d: Math.max(1, root.font.pixelSize * 0.055) * Math.min(1.5, Glitch.power)
            Ghost { x: -parent.d; color: Theme.alpha(Theme.splitA, 0.8) }
            Ghost { x: parent.d; color: Theme.alpha(Theme.splitB, 0.8) }
        }
    }
}
