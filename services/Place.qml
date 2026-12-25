pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Где стоит панель и сколько места она занимает. Все соседи спрашивают отсюда.
Singleton {
    readonly property bool stuck: Settings.v.bar_look === "drawers"      // ящики живут только у края
    readonly property string side: stuck && Settings.v.bar_side === "free" ? "left" : Settings.v.bar_side
    readonly property bool free: side === "free"
    readonly property bool vert: free ? Settings.v.bar_freeVert : side === "left" || side === "right"
    readonly property real t: Settings.v.bar_width
    readonly property real edge: stuck ? 0 : Settings.v.bar_gap
    // Место у окон панель отнимает, только если стоит у края и не прячется
    readonly property bool solid: !free && Settings.v.bar_hide === "never"
    readonly property real thick: solid ? t + edge : 0
    readonly property real left_: side === "left" ? thick : 0
    readonly property real right_: side === "right" ? thick : 0
    readonly property real top_: side === "top" ? thick : 0
    readonly property real bottom_: side === "bottom" ? thick : 0
}
