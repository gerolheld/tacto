import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../notifs"
import "../../ui/dots.js" as Dots

// Быстрые настройки и уведомления. Выезжает от панели.
Overlay {
    id: root
    name: "quick"; shade: 0.45
    onOpenChanged: if (!open) Notifs.seen()
    content: Component {
        Item {
            id: page
            property bool edit: false
            readonly property bool atRight: Settings.v.quick_side === "right"
            readonly property real off: atRight ? Place.right_ : Place.left_
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Card {
                id: panel
                readonly property real w: Settings.v.quick_width
                width: w; height: parent.height - Place.top_ - Place.bottom_ - Theme.s * 2; y: Place.top_ + Theme.s
                x: (page.atRight ? parent.width - page.off - w - Theme.s : page.off + Theme.s) + (1 - root.k) * (page.atRight ? 1 : -1) * (w * 0.5)
                opacity: Math.max(0, Math.min(1, root.k * 1.5)); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; radius: Theme.radiusXl
                transform: Scale { origin.x: page.atRight ? panel.w : 0; origin.y: panel.height; xScale: 0.85 + 0.15 * root.k; yScale: 0.92 + 0.08 * root.k }
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: page.edit = false }
                Scroller { // на невысоком экране плитки с меню не помещаются: верх листается, уведомлениям остаётся своё место
                    id: roof
                    x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; clips: maxY > 1; bar: maxY > 1; aside: 14
                    contentHeight: top_.implicitHeight; height: Math.min(contentHeight, panel.height - Theme.l * 2 - (Notifs.count ? Theme.s + 120 : 0))
                Column {
                    id: top_
                    width: parent.width; spacing: Theme.m
                    Item {
                        width: parent.width; height: 40
                        Column { anchors.verticalCenter: parent.verticalCenter; Head { title: Qt.formatTime(clock.date, "HH:mm"); font.pixelSize: Theme.tXl } Txt { text: L.cap(L.full(clock.date)); dim: true; font.pixelSize: Theme.tS } }
                        Row {
                            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.xs
                            Btn { visible: Battery.has; icon: Battery.icon; text: Battery.percent; look: Battery.low ? "accent" : "ghost"; onClicked: Ctl.openSettings("perf") }
                            Btn { icon: page.edit ? "check" : "edit"; look: page.edit ? "accent" : "ghost"; onClicked: page.edit = !page.edit }
                            Btn { icon: "settings"; look: "ghost"; onClicked: Ctl.openSettings() }
                            Btn { icon: "power"; look: "ghost"; onClicked: Ctl.open("power") }
                        }
                    }
                    TileGrid { id: grid; width: parent.width; height: implicitHeight; items: Settings.v.quick_tiles; edit: page.edit; onChanged: i => Settings.set("quick.tiles", i); onEditing: page.edit = true }
                    Item { // меню записи раскрывается под плитками
                        width: parent.width; height: Math.max(0, mk.value) * rm.height; clip: mk.value < 0.999; visible: mk.value > 0.004; opacity: Math.min(1, Math.max(0, mk.value))
                        Spring { id: mk; to: Quick.menu === "record" && !page.edit ? 1 : 0; eps: 0.003 }
                        Connections { target: Quick; function onMenuChanged() { if (Quick.menu) look.restart(); } }
                        Timer { id: look; interval: Motion.ms(Motion.normalMs); onTriggered: roof.reveal(rm, 0) }
                        RecordMenu { id: rm; width: parent.width; scale: 0.96 + 0.04 * mk.value; transformOrigin: Item.Top }
                    }
                    Flickable { // стили и свои пресеты одной строкой, листаются колесом. Стоят над цветами: у других стилей цветов нет, и кнопки бы прыгали
                        id: looks
                        width: parent.width; height: 30; contentWidth: chips.width; clip: true; boundsBehavior: Flickable.StopAtBounds; flickableDirection: Flickable.HorizontalFlick
                        Behavior on contentX { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
                        WheelHandler { enabled: looks.contentWidth > looks.width; acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => looks.contentX = Math.max(0, Math.min(looks.contentWidth - looks.width, looks.contentX - (e.angleDelta.y || e.angleDelta.x))) }
                        Row {
                            id: chips
                            spacing: Theme.s
                            Repeater {
                                model: Presets.families.concat(Presets.saved.filter(p => p.path))
                                Btn { required property var modelData; size: 30; text: modelData.name; look: (modelData.raw ? Presets.style : Presets.current) === modelData.id ? "accent" : "soft"; onClicked: Presets.apply(modelData) }
                            }
                        }
                    }
                    Loader { // цвет стекла, только когда включено стекло
                        active: !!Theme.glassTint; visible: active; width: parent.width
                        sourceComponent: TintSwatches { width: top_.width; side: 32; onMore: Ctl.openSettings("look") }
                    }
                    Loader { // палитра глитча
                        active: !!Theme.glitchTint; visible: active; width: parent.width
                        sourceComponent: SplitSwatches { width: top_.width; side: 27; onMore: Ctl.openSettings("look") }
                    }
                    // Что ещё можно добавить
                    Item {
                        width: parent.width; height: addH.value; clip: true; visible: height > 1
                        readonly property var rest: Quick.ids.filter(id => !Settings.v.quick_tiles.some(t => t[0] === id))
                        id: adder
                        Spring { id: addH; to: page.edit && adder.rest.length ? fl.implicitHeight : 0; eps: 0.1 }
                        Flow { id: fl; width: parent.width; spacing: Theme.s; Repeater { model: adder.rest; Btn { required property string modelData; text: Quick.get(modelData)?.name ?? ""; icon: "plus"; size: 32; onClicked: Settings.set("quick.tiles", Settings.v.quick_tiles.concat([[modelData, 1]])) } } }
                    }
                    Flow { // без плеера ползунки лежат на всю ширину
                        id: mid
                        readonly property bool m: Settings.v.quick_media
                        readonly property bool s: Settings.v.quick_sliders
                        visible: m || s; width: parent.width; spacing: 10
                        Item { visible: mid.m; width: parent.width - (mid.s ? (62 + 10) * 2 : 0); height: 158; Sole { under: media } MediaCard { id: media; anchors.fill: parent } }
                        Slider { visible: mid.s; vertical: mid.m; thick: mid.m ? 62 : 56; width: mid.m ? 62 : mid.width; height: mid.m ? 158 : 56; from: 0; to: 100; step: 5; icon: Audio.icon; value: Math.round(Audio.volume * 100); onMoved: v => Audio.setVolume(v / 100) }
                        Slider { visible: mid.s; vertical: mid.m; thick: mid.m ? 62 : 56; width: mid.m ? 62 : mid.width; height: mid.m ? 158 : 56; from: 0; to: 100; step: 5; icon: "sun"; value: Math.round(Bright.value * 100); enabled: Bright.available; onMoved: v => Bright.set(v / 100) }
                    }
                    Item {
                        width: parent.width; height: 34
                        Txt { text: Notifs.count ? L.count(Notifs.count, L.t("уведомление"), L.t("уведомления"), L.t("уведомлений")) : L.t("Уведомления"); dim: true; anchors.verticalCenter: parent.verticalCenter }
                        Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; size: 30; text: L.t("Очистить"); icon: "trash"; look: "ghost"; scale: Notifs.count ? 1 : 0; visible: scale > 0.01; onClicked: { feed.sweeping = true; sweep.start(); }
                            Timer { id: sweep; interval: Motion.ms(520); onTriggered: { Notifs.clear(); feed.sweeping = false; } }
                            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                    }
                }
                }
                Scroller {
                    id: feed
                    property bool sweeping: false
                    anchors { top: roof.bottom; topMargin: Theme.s; bottom: parent.bottom; bottomMargin: Theme.l; left: parent.left; right: parent.right; leftMargin: Theme.l; rightMargin: Theme.l }
                    contentHeight: groups.height; bar: false
                    Column {
                        id: groups
                        width: feed.width; spacing: Theme.s
                        Repeater { model: ScriptModel { values: Notifs.groups.map(g => g.app) } NotifGroup { required property string modelData; required property int index; app: modelData; order: index; sweeping: feed.sweeping; now: clock.date.getTime(); width: groups.width; height: implicitHeight } }
                    }
                }
                Column {
                    anchors.centerIn: feed; spacing: Theme.m; opacity: Notifs.count || feed.height < 170 ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.slowMs) } }
                    DotGrid { anchors.horizontalCenter: parent.horizontalCenter; circle: true; cols: 25; rows: 25; cell: 4.4; frame: { const g = Dots.grid(25, 25); Dots.art(g, 25, 25, ["#####", "   # ", "  #  ", " #   ", "#####"], 6, 12); Dots.art(g, 25, 25, ["+++", " + ", "+++"], 13, 8); Dots.art(g, 25, 25, ["rr", "rr"], 18, 5); return g; } }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Пока тихо"); dim: true }
                }
            }
        }
    }
}
