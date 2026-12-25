import QtQuick
import qs.core

// Основа виджета. o: настройки из widget.json, gw и gh: размер в клетках, save: запомнить свою настройку.
// Цвета брать отсюда (ink, ink2, mark, off): материал подложки бывает тёмный, белый и красный.
Item {
    property var o: ({})
    property int gw: 1
    property int gh: 1
    property bool bare: false      // без подложки
    property bool round: gw === gh && gw === 1
    property bool demo: false      // показ в меню: рисуем пример, даже если показывать нечего
    property bool live: true       // стол на виду, можно обновляться
    property bool awake: true      // недавно двигали мышью по столу или только что на него пришли
    property string mat: "card"
    property real corner: Theme.radiusL
    readonly property string life: o.fx === false ? "off" : Settings.v.widgets_life
    readonly property bool alive: live && life !== "off" && Motion.on      // отзывается на курсор и события
    readonly property bool ambient: alive && life === "full" && Perf.widgets === "yes" && !Motion.brief   // движется и без курсора
    readonly property color ink: mat === "white" ? Theme.inkSolid : mat === "red" ? Theme.inkAccent : Theme.text
    readonly property color ink2: Theme.alpha(ink, mat === "air" ? 0.82 : 0.66)
    readonly property color ink3: Theme.alpha(ink, mat === "air" ? 0.6 : 0.42)
    readonly property color mark: mat === "red" ? Theme.inkAccent : Theme.accent
    readonly property color off: Theme.alpha(ink, mat === "air" ? 0.22 : 0.13)
    signal save(string k, var v)
}
