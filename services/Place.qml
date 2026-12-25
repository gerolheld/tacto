pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Где стоит панель и сколько места она занимает. Все соседи спрашивают отсюда.
Singleton {
    readonly property bool stuck: ["drawers", "wire", "mercury", "dial"].includes(Settings.v.bar_look)      // ящики и их родня: живут только у края, состав у них общий
    readonly property bool dial: Settings.v.bar_look === "dial"          // стоит в углу, а не вдоль края
    readonly property string side: stuck && Settings.v.bar_side === "free" ? "left" : Settings.v.bar_side
    readonly property var sides: dial ? [["left", L.t("Слева сверху")], ["top", L.t("Справа сверху")], ["bottom", L.t("Слева снизу")], ["right", L.t("Справа снизу")]] : [["left", L.t("Слева")], ["top", L.t("Сверху")], ["right", L.t("Справа")], ["bottom", L.t("Снизу")]].concat(stuck ? [] : [["free", L.t("Свободно")]])
    readonly property bool free: side === "free"
    readonly property bool vert: free ? Settings.v.bar_freeVert : side === "left" || side === "right"
    readonly property real t: Settings.v.bar_width
    readonly property real edge: stuck ? 0 : Settings.v.bar_gap
    // Место у окон панель отнимает, только если стоит у края и не прячется
    readonly property bool solid: !free && !dial && Settings.v.bar_hide === "never"
    readonly property real thick: solid ? t + edge : 0
    readonly property real left_: side === "left" ? thick : 0
    readonly property real right_: side === "right" ? thick : 0
    readonly property real top_: side === "top" ? thick : 0
    readonly property real bottom_: side === "bottom" ? thick : 0
}
