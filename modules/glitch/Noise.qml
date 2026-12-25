import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// От чего бывают сбои, кроме открытия и нажатия: сменился трек, раскрылся островок, и изредка сами по себе.
Scope {
    id: root
    property bool _known: false      // первый трек после запуска не считается сменой
    Connections {
        target: Players
        function onTitleChanged() { if (root._known) { Glitch.hitTag("music", 0.9, 190); Glitch.hitTag("island", 0.7, 150); } root._known = true; }
    }
    // Сами по себе только там, где их видно: на пустом столе или в открытой панели. Под окнами покой
    readonly property bool seen: Ctl.panel !== "" || !Hypr.tiled(Hyprland.focusedWorkspace)
    readonly property var gaps: ({ rare: [40, 90], normal: [15, 40], often: [6, 15] })[Settings.v.look_glitchRate] ?? null
    function next() { if (gaps) { own.interval = (gaps[0] + Math.random() * (gaps[1] - gaps[0])) * 1000; own.restart(); } else own.stop(); }
    onGapsChanged: next()
    Component.onCompleted: { next(); if (Players.has) _known = true; }
    // Разрезы понемногу переезжают, пока на стол смотрят: мышь двигали недавно или открыта панель. Потом всё стоит
    readonly property bool watched: Glitch.lively && seen && gaps !== null && (Widgets.awake || Ctl.panel !== "")
    Timer { running: root.watched; repeat: true; triggeredOnStart: true; interval: 4600; onTriggered: Glitch.drift() }
    Timer { id: own; onTriggered: { if (Glitch.live && root.seen && !Ctl.editWidgets && !Ctl.editBar) Glitch.hitAny(0.75, 80 + Math.random() * 90); root.next(); } }
}
