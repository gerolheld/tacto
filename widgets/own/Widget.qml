import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Виджет, собранный пользователем. Рисунок лежит в настройке d, что в нём бывает, описано в services/craft.js.
// Спит как остальные: пока стол не видно, ни звук, ни датчики не просит.
Widget {
    id: root
    readonly property var d: Craft.tidy(o.d)
    readonly property var need: Craft.needs(d)
    readonly property var by: { const m = {}; d.l.forEach(l => m[l.id] = l); return m; }
    round: false
    Watch { target: Cava; active: root.live && !!root.need.cava && Motion.on }
    Watch { target: Levels; active: root.live && !!root.need.levels && Motion.on }
    Watch { target: Sys; active: root.live && (!!root.need.sys || !!root.need.gpu) }
    Watch { target: Sys.video; active: root.live && !!root.need.gpu }
    Watch { target: Net; active: root.live && !!root.need.net }
    Watch { target: Players; active: root.live && !!root.need.players }
    Watch { target: Weather; active: root.live && !!root.need.weather }
    Watch { target: Craft.mins; active: root.live && !!root.need.min }
    Watch { target: Craft.secs; active: root.live && !!root.need.sec }
    function paint(c) { return c === "ink" ? ink : c === "ink2" ? ink2 : c === "mark" ? mark : c === "off" ? off : /^#[0-9a-fA-F]{6}$/.test(c) ? Qt.color(c) : Theme.clear; }
    // Одна вертушка на всех, кто крутится с музыкой
    property real angle: 0
    readonly property bool rolls: root.ambient && (Players.playing || root.demo && Craft.faking) && root.d.l.some(l => l.roll && !l.hide)
    readonly property bool tuned: !!need.cava && (Cava.want || Craft.faking)       // рядом рисуется звук: крутимся в его кадрах, а не в своих
    function spin(dt) { angle = (angle + dt * 32) % 360; }
    Pace { running: root.rolls && !root.tuned; onStep: dt => root.spin(dt) }
    Connections { target: Craft; enabled: root.rolls && root.tuned; function onPulse(dt) { root.spin(dt); } }
    WheelHandler { enabled: root.d.wheel !== "" && !root.demo; acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => Acts.turn(root.d.wheel, e.angleDelta.y / 120) }
    ScriptModel { id: ids; values: root.d.l.map(l => l.id + ":" + l.k) }
    Repeater { model: ids; Layer { required property string modelData; w: root; l: root.by[modelData.split(":")[0]] ?? l; z: root.d.l.findIndex(x => x.id === l?.id) } }
}
