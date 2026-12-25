pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Discord без входа: разговор виден по потокам звука, непрочитанное по уведомлениям.
// К самому Discord оболочка не подключается, сообщений не читает и не отправляет.
Singleton {
    id: root
    readonly property bool on: Settings.v.discord_on
    readonly property var names: /discord|vesktop|equibop|legcord/i
    readonly property var entry: DesktopEntries.applications.values.length ? ["discord", "com.discordapp.Discord", "vesktop", "equibop", "legcord"].map(i => DesktopEntries.byId(i)).find(e => e) ?? null : null
    readonly property bool installed: !!entry
    function mine(n) { const p = n.properties ?? {}; return names.test([p["application.process.binary"], p["application.name"], p["application.id"], n.name].join(" ")); }
    readonly property var capture: on ? Audio.recorders.filter(n => mine(n)) : []
    readonly property var voices: on ? Audio.streams.filter(n => mine(n)) : []
    readonly property bool talking: capture.length > 0
    readonly property bool micOff: capture.length > 0 && capture.every(n => n.audio.muted)
    readonly property var window: on ? Hypr.windows.find(t => names.test(t.lastIpcObject?.class ?? "")) ?? null : null
    readonly property bool running: !!window || talking || voices.length > 0
    function own(n) { return on && !!n && names.test(n.app); }
    readonly property var notes: Notifs.list.filter(n => own(n))
    readonly property int unread: notes.filter(n => !n.seen).length
    property real since: 0
    readonly property string state: !on ? L.t("Выключен в настройках") : talking ? (micOff ? L.t("Разговор, микрофон заглушён") : L.t("Идёт разговор")) : running ? L.t("Разговора нет") : installed ? L.t("Discord закрыт") : L.t("Discord не установлен")
    function open() { if (window) { Hypr.focusWindow(window); return; } if (Env.sandbox) console.info("запуск Discord"); else if (entry) Launch.start(entry); }

    // Глушится поток записи самого Discord: собеседники не слышат, но значок внутри Discord не меняется.
    // Система запоминает заглушённый поток, поэтому помним, что заглушили мы, и в новом разговоре возвращаем звук.
    property bool ours: false
    property real lost: 0
    FileView { id: mark; path: Env.stateDir + "/discord.json"; printErrors: false; blockLoading: true; onLoaded: { try { root.ours = JSON.parse(text()).muted === true; } catch (e) {} } }
    function _own(v) { if (ours === v) return; ours = v; mark.setText(JSON.stringify({ muted: v })); }
    function toggleMic() { if (!talking) return; const v = !micOff; capture.forEach(n => n.audio.muted = v); _own(v); Sfx.play(v ? "off" : "on"); }
    onTalkingChanged: { if (talking) { since = Date.now(); if (ours) settle.restart(); } else lost = Date.now(); }
    // Поток пересоздался посреди разговора (сменили устройство): остаёмся заглушёнными
    Timer { id: settle; interval: 250; onTriggered: { const same = root.lost > 0 && root.since - root.lost < 10000; root.capture.forEach(n => n.audio.muted = same); if (!same) root._own(false); } }
}
