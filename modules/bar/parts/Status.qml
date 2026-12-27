import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Состояние. В покое один значок: то, что сейчас важнее всего. Остальные выходят из него, когда на панель смотрят.
// В деталях вместо значка круглая ручка громкости.
Part {
    id: root
    readonly property var all: Settings.v.bar_status.filter(s => s[1]).map(s => s[0]).filter(k => k === "lock" ? Hypr.caps || Hypr.num : k === "bt" ? Bt.available : true).concat(Battery.has ? ["battery"] : [])
    readonly property bool knob: !slim && all.includes("volume")
    // Самое важное сейчас, иначе то, что выбрано в настройках
    readonly property string lead: Battery.low ? "battery" : Hypr.caps ? "lock" : Notifs.unread > 0 && !Notifs.dnd ? "bell" : !Net.online ? "net" : Audio.muted ? "volume" : Settings.v.bar_lead
    readonly property var line: { const l = all.filter(k => k !== lead); return knob ? all.filter(k => k !== "volume") : far ? l.concat([lead]) : [lead].concat(l); }
    readonly property bool wide: awake || !Settings.v.bar_calm       // покой выключен: раскрыто всегда, иначе от наведения всё прыгало бы
    want: wide ? most : slim ? cell : t; most: slim ? line.length * cell : t + (line.length ? 2 + box.len : 0)
    function icon(k) {
        return k === "volume" ? Audio.icon : k === "bell" ? "bellDot" : k === "mic" ? (Audio.micMuted ? "micOff" : "mic") : k === "net" ? Net.icon : k === "bt" ? "bluetooth" : k === "lock" ? (Hypr.caps ? "caps" : "num") : k === "perf" ? Perf.icon : k === "battery" ? Battery.icon : "";
    }
    component Chip: TactileSurface {
        id: st
        property string what: ""
        property real side: 24
        property real px: side * 0.66
        color: Theme.clear; hoverColor: Theme.control; radius: root.rad(Math.min(width, height))
        mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show(({ mic: "audio", volume: "audio", bell: "" })[what] ?? what, st) : root.bar.leave(st)
        onClicked: what === "layout" ? Hypr.nextLayout() : Ctl.toggle("quick")
        onSecondary: what === "mic" ? Audio.toggleMic() : what === "volume" ? Audio.toggleMute() : Ctl.openSettings(({ net: "net", bt: "bt", perf: "perf", battery: "perf", layout: "input", bell: "notif" })[what] || "bar")
        wheelable: what === "mic" || what === "layout" || what === "volume"
        onScrolled: n => { Sfx.play("tick"); kick(n * 3); if (what === "mic") Audio.setMic(Audio.micVolume + n * 0.05); else if (what === "volume") Audio.add(n * 0.05); else Hypr.nextLayout(); }
        Icon { visible: st.what !== "layout"; anchors.centerIn: parent; name: root.icon(st.what); size: Math.round(st.px); color: Theme.mix(root.ink, Theme.text, st.hoverAmount); opacity: st.what === "net" && !Net.online ? 0.5 : 1 }
        SwapTxt { visible: st.what === "layout"; anchors.centerIn: parent; width: parent.width; height: 18; align: Text.AlignHCenter; text: Hypr.layout === "us" ? "EN" : Hypr.layout.toUpperCase(); kind: "mono"; strong: true; pixelSize: Theme.tXs; color: Theme.mix(root.ink, Theme.text, st.hoverAmount) }
    }
    // Нитка: первый значок стоит у края и не двигается, остальные выходят из него внутрь панели
    Repeater {
        model: ScriptModel { values: root.slim ? root.line : [] }
        Chip {
            id: th
            required property string modelData
            readonly property int n: { const i = root.line.indexOf(modelData); return root.far ? root.line.length - 1 - i : i; }
            readonly property bool on: root.wide || n === 0
            readonly property real from: (root.far ? root.want - (n + 1) * root.cell : n * root.cell)
            what: modelData; side: root.cell
            Spring { id: p; to: th.on ? th.from : root.far ? root.want - root.cell : 0; eps: 0.05; Component.onCompleted: jump(to) }
            Spring { id: v; kind: Motion.snap; to: th.on ? 1 : 0; eps: 0.004; Component.onCompleted: start(0) }
            x: root.vert ? (root.t - width) / 2 : p.value; y: root.vert ? p.value : (root.t - height) / 2; width: root.cell; height: root.cell
            visible: v.value > 0.02; opacity: Math.max(0, Math.min(1, v.value)); scale: 0.4 + 0.6 * v.value; enabled: on
        }
    }
    TactileSurface {
        id: vol
        readonly property real off: root.far ? root.want - root.t : 0
        visible: root.knob; x: root.vert ? 0 : off; y: root.vert ? off : 0; width: root.t; height: root.t; radius: root.rad(root.t); color: root.bar.face; lineColor: root.bar.faceLine
        mouse.onContainsMouseChanged: mouse.containsMouse ? root.bar.show("audio", vol) : root.bar.leave(vol)
        onClicked: Ctl.toggle("quick")
        onSecondary: Audio.toggleMute()
        wheelable: true; onScrolled: n => { Sfx.play("tick"); kick(n * 3); Audio.add(n * 0.05); }
        Spring { id: lv; kind: Motion.snap; to: Audio.muted ? 0 : Audio.volume; eps: 0.002 }
        Repeater {
            model: root.knob ? 15 : 0
            Rectangle {
                required property int index
                readonly property real a: (-140 + index * 20) * Math.PI / 180
                readonly property bool lit: index / 14 <= lv.value + 0.001 && !Audio.muted
                readonly property real r: root.t / 2 - 5
                width: 2; height: 2; radius: Theme.pill(2); x: root.t / 2 + Math.sin(a) * r - 1; y: root.t / 2 - Math.cos(a) * r - 1
                color: lit ? Theme.mix(root.ink, Theme.text, vol.hoverAmount) : Theme.control
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
            }
        }
        Icon { anchors.centerIn: parent; name: Audio.icon; size: Math.round(root.t * 0.34); color: Theme.mix(root.ink, Theme.text, vol.hoverAmount) }
    }
    Sockets {
        id: box
        readonly property real off: root.far ? 0 : root.t + 2
        part: root
        x: root.vert ? 0 : off; y: root.vert ? off : 0
        visible: root.knob && opacity > 0.01 && count > 0; opacity: root.wide ? 1 : 0; count: root.knob ? root.line.length : 0
        Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } }
        Repeater {
            model: ScriptModel { values: root.knob ? root.line : [] }
            Chip {
                required property string modelData
                what: modelData; side: box.cell; width: box.cell; height: box.cell
                scale: 0; Component.onCompleted: scale = 1
                Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.slowMs); easing.type: Easing.OutBack } }
            }
        }
    }
}
