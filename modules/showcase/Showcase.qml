import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../../ui/icons.js" as Icons
import "../../ui/dots.js" as Dots

// Витрина: все базовые элементы в одном окне, чтобы потрогать.
FloatingWindow {
    id: win
    title: "tacto: витрина"
    color: Theme.panel
    implicitWidth: 1240
    implicitHeight: 860
    minimumSize: Qt.size(720, 480)
    onClosed: Ctl.showcase = false
    property real vol: 40
    property real bri: 70
    property int step4: 2
    property bool a: true
    property bool b: false
    property string mode: "mid"

    component Section: Column {
        id: sec
        property string title: ""
        default property alias items: flow.data
        width: parent.width; spacing: Theme.m
        Txt { text: sec.title; kind: "head"; font.pixelSize: Theme.tL; dim: true }
        Flow { id: flow; width: parent.width; spacing: Theme.m }
    }
    Scroller {
        anchors.fill: parent; anchors.margins: Theme.xl
        Column {
            width: parent.width - 16; spacing: Theme.xl
            Row {
                spacing: Theme.xl
                DotText { text: Qt.formatTime(clock.date, "HH:mm:ss"); cell: 9; showOff: true; pad: 1; redChars: ":" }
                Column {
                    spacing: Theme.m
                    Row {
                        spacing: Theme.m
                        Choice { options: [["dark", "Тёмная", "moon"], ["light", "Светлая", "sun"]]; value: Settings.v.look_mode; onPicked: v => Settings.set("look.mode", v) }
                        Choice { options: [["soft", "Мягко"], ["click", "Чётко"], ["rubber", "Резина"]]; value: Settings.v.motion_feel; onPicked: v => Settings.set("motion.feel", v) }
                    }
                    Row {
                        spacing: Theme.m
                        Slider { width: 250; from: 0.4; to: 2; step: 0.1; value: Settings.v.motion_speed; icon: "gauge"; onMoved: v => Settings.set("motion.speed", v) }
                        Slider { width: 250; from: 0; to: 2; step: 0.1; value: Settings.v.motion_bounce; icon: "motion"; onMoved: v => Settings.set("motion.bounce", v) }
                    }
                }
                SystemClock { id: clock; precision: SystemClock.Seconds }
            }
            Section {
                title: "Кнопки"
                Btn { text: "Главная"; look: "solid"; icon: "check" }
                Btn { text: "Обычная"; icon: "folder" }
                Btn { text: "Важная"; look: "accent" }
                Btn { text: "Тихая"; look: "ghost" }
                Btn { text: "Выключена"; enabled: false }
                Btn { icon: "play"; look: "solid"; size: 52 }
                Btn { icon: "next"; size: 52 }
                Btn { icon: "bellDot"; size: 52 }
                Btn { text: "Подержи меня"; icon: "timer"; holdable: true; onHeld: win.b = !win.b }
            }
            Section {
                title: "Тумблеры и выбор"
                Toggle { checked: win.a; onToggled: on => win.a = on }
                Toggle { checked: win.b; onToggled: on => win.b = on }
                Toggle { checked: true; enabled: false }
                Choice { options: [["low", "Низко"], ["mid", "Средне"], ["high", "Высоко"]]; value: win.mode; onPicked: v => win.mode = v }
                Field { hint: "Напиши что-нибудь"; icon: "search" }
                Field { id: err; hint: "Enter: ошибка"; onAccepted: shake() }
            }
            Section {
                title: "Ползунки и крутилка"
                Column {
                    spacing: Theme.m
                    Slider { width: 420; from: 0; to: 100; step: 5; value: win.vol; icon: "volume"; onMoved: v => win.vol = v }
                    Slider { width: 420; from: 0; to: 100; step: 10; value: win.bri; icon: "sun"; onMoved: v => win.bri = v }
                    Steps { width: 420; count: 4; value: win.step4; onMoved: v => win.step4 = v }
                }
                Slider { vertical: true; thick: 62; height: 180; from: 0; to: 100; step: 5; value: win.vol; icon: "volume"; onMoved: v => win.vol = v }
                Slider { vertical: true; thick: 62; height: 180; from: 0; to: 100; step: 10; value: win.bri; icon: "sun"; onMoved: v => win.bri = v }
                Knob { width: 180; height: 180; value: win.vol; step: 4; onMoved: v => win.vol = v }
                DotGrid {
                    circle: true; cell: 7.2; cols: 25; rows: 25
                    frame: { const g = Dots.grid(25, 25); Dots.ring(g, 25, 11, 2, win.vol / 100, 1, 0.12); Dots.centered(g, 25, 25, String(Math.round(win.vol)), 9, 1); Dots.put(g, 25, 25, 12, 19, 3); return g; }
                    duration: Motion.normalMs
                }
            }
            Section {
                title: "Плитки"
                Repeater {
                    model: [["wifi", "Сеть", "Кабель"], ["bluetooth", "Bluetooth", "Нет устройств"], ["bellOff", "Тишина", "Выключено"], ["cup", "Не спать", "До утра"], ["record", "Запись", "Готова"]]
                    TactileSurface {
                        id: tile
                        required property var modelData
                        required property int index
                        property bool on: index === 0
                        width: 200; height: 76; radius: Theme.radiusL
                        color: on ? Theme.solid : Theme.card
                        rippleColor: on ? Theme.inkSolid : Theme.text
                        onClicked: on = !on
                        Row {
                            anchors.fill: parent; anchors.margins: Theme.m; spacing: Theme.m
                            Rectangle { width: 50; height: 50; radius: Theme.pill(50); color: tile.on ? Theme.inkSolid : Theme.control; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } Icon { anchors.centerIn: parent; name: tile.modelData[0]; size: 24; color: tile.on ? Theme.solid : Theme.text } }
                            Column { anchors.verticalCenter: parent.verticalCenter; Txt { text: tile.modelData[1]; strong: true; color: tile.on ? Theme.inkSolid : Theme.text } Txt { text: tile.modelData[2]; font.pixelSize: Theme.tS; color: tile.on ? Theme.inkSolid : Theme.text2; opacity: 0.7 } }
                        }
                    }
                }
            }
            Section {
                title: "Иконки"
                Repeater {
                    model: Icons.names()
                    TactileSurface {
                        required property string modelData
                        width: 56; height: 56; radius: Theme.radiusM; color: Theme.card
                        Icon { anchors.centerIn: parent; name: modelData; size: 26 }
                    }
                }
            }
            Section {
                title: "Текст: АаБбЁё 0123"
                Txt { text: "Doto 12:45"; kind: "dot"; font.pixelSize: Theme.tXxl; font.weight: Font.Black }
                Txt { text: "Заголовок точками"; kind: "head"; font.pixelSize: Theme.tXl }
                Txt { text: "Обычный текст: съешь ещё этих мягких булок"; font.pixelSize: Theme.tL }
                Txt { text: "Geist Mono 1234 ёЁ"; kind: "mono" }
            }
        }
    }
}
