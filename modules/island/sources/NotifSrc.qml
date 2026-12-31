import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../../notifs"
import ".."

// Уведомление: одна строка, по нажатию целиком с действиями. Сдвиг вбок убирает.
Source {
    id: root
    property bool dc: false              // показывать только уведомления Discord
    readonly property var list: Notifs.popups.filter(x => (Isle.takes("discord") && Discord.own(x)) === dc)
    sid: dc ? "discordmsg" : "notif"; rid: dc ? "discord" : "notif"; icon: "bell"; holds: true; tab: on || past.length > 0
    readonly property var n: list[0] ?? null
    readonly property var past: dc ? [] : Notifs.list.filter(x => !x.popup && !x.closing)      // во вкладке видно и то, что уже ушло
    property var keep: null              // пока форма закрывается, текст ещё виден
    onNChanged: if (n) keep = n
    alert: keep?.urgent ?? false
    on: list.length > 0
    wideMs: keep?.life || 3600000
    Connections { target: root.keep; function onTurnChanged() { root.poke(); } }
    Connections { target: Notifs; function onArrived(e) { if ((Isle.takes("discord") && Discord.own(e)) === root.dc) root.poke(); } }
    function closed() { if (!reading) list.filter(x => x.life > 0).forEach(x => Notifs.hide(x)); }        // время идёт заново с каждым новым, поэтому уходят все. Важные ждут
    function swiped(d) { if (n) Notifs.remove(n); return true; }
    function middle() { if (n) Notifs.remove(n); }
    // Низкой капсуле две строки не по росту: в ней одна
    readonly property real cap: Isle.inBar ? Math.min(Settings.v.island_size, Place.t) : Settings.v.island_size
    small: cap < 37 ? low : null
    property Component low: Component {
        Row {
            spacing: Theme.s; leftPadding: Theme.xs; rightPadding: Theme.s
            Icon { anchors.verticalCenter: parent.verticalCenter; name: root.keep?.urgent ? "info" : "bell"; size: 18; color: root.keep?.urgent ? Theme.warn : Theme.text }
            Txt { anchors.verticalCenter: parent.verticalCenter; width: Math.min(260, implicitWidth); text: root.keep?.title ?? ""; strong: true; font.pixelSize: Theme.tS }
            Txt { visible: root.list.length > 1; anchors.verticalCenter: parent.verticalCenter; text: "+" + (root.list.length - 1); kind: "mono"; dim: true; font.pixelSize: Theme.tS }
        }
    }
    wide: Component {
        Row {
            spacing: Theme.m; rightPadding: Theme.s
            Item {
                width: 36; height: 36; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: Theme.pill(36); color: root.keep?.urgent ? Theme.warn : Theme.control }
                Image { id: im; anchors.centerIn: parent; width: 22; height: 22; source: root.keep?.icon ?? ""; sourceSize: Qt.size(44, 44); visible: status === Image.Ready }
                Icon { anchors.centerIn: parent; visible: !im.visible; name: root.keep?.urgent ? "info" : "bell"; size: 20; color: root.keep?.urgent ? Theme.inkWarn : Theme.text; accent: !root.keep?.urgent }
            }
            Column { anchors.verticalCenter: parent.verticalCenter; width: Math.min(320, Math.max(t.implicitWidth, b.implicitWidth)); Txt { id: t; width: parent.width; text: root.keep?.title ?? ""; strong: true } Txt { id: b; visible: text !== ""; width: parent.width; text: Notifs.plain(root.keep?.body).split("\n")[0]; dim: true; font.pixelSize: Theme.tS } }
            Txt { visible: root.list.length > 1; anchors.verticalCenter: parent.verticalCenter; text: "+" + (root.list.length - 1); kind: "mono"; dim: true }
        }
    }
    card: Component {
        Column {
            width: 400; spacing: Theme.m
            Repeater {
                model: ScriptModel { values: root.list.length ? root.list.slice(0, 3) : root.past.length ? root.past.slice(0, 3) : root.keep ? [root.keep] : [] }
                Column {
                    id: one
                    required property var modelData
                    required property int index
                    width: 400; spacing: Theme.m
                    Rectangle { visible: parent.index > 0; width: parent.width; height: Theme.lineW; color: Theme.line }
                    NotifBody { n: parent.modelData; width: parent.width; lines: root.list.length ? 5 : 2 }
                    Row { spacing: Theme.s; Btn { size: 34; text: L.t("Открыть"); look: "solid"; onClicked: Notifs.open(one.modelData) } Btn { size: 34; text: L.t("Убрать"); onClicked: Notifs.remove(one.modelData) } }
                }
            }
        }
    }
}
