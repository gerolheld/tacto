pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Быстрые переключатели: одни и те же в панели и на рабочем столе.
Singleton {
    id: root
    readonly property var ids: ["net", "bt", "sound", "mic", "dnd", "mode", "perf", "tape", "awake", "record", "shot", "picker", "wall", "lock", "settings"]
    property bool awake: false
    property string menu: ""         // раскрытое меню плитки в быстрых настройках
    Connections { target: Ctl; function onPanelChanged() { if (Ctl.panel !== "quick") root.menu = ""; } }
    component Tile: QtObject {
        property string name
        property string sub: ""
        property string icon
        property string page: ""      // куда ведёт долгое нажатие и правая кнопка
        property bool on: false
        property bool ok: true
        property bool shuts: false    // закрыть панель после нажатия
        signal act()
    }
    function get(id) { return map[id] ?? null; }
    function press(id) { const t = get(id); if (!t || !t.ok) return; if (t.shuts) Ctl.close(); t.act(); }
    function more(id) { const t = get(id); if (t && t.page) Ctl.openSettings(t.page); }
    readonly property var map: ({ net: net, bt: bt, sound: sound, mic: mic, dnd: dnd, mode: mode, perf: perf, tape: tape, awake: awake_, record: record, shot: shot, picker: picker, wall: wall, lock: lock, settings: settings })
    Tile { id: net; name: L.t("Интернет"); icon: Net.icon; sub: Net.title; on: Net.online; page: "net"; onAct: Ctl.openSettings("net") }
    Tile { id: bt; name: "Bluetooth"; icon: "bluetooth"; sub: Bt.title; on: Bt.on; ok: Bt.available; page: "bt"; onAct: Bt.toggle() }
    Tile { id: sound; name: L.t("Звук"); icon: Audio.icon; sub: Audio.title(Audio.sink); on: Audio.ready && !Audio.muted; page: "audio"; onAct: Audio.toggleMute() }
    Tile { id: mic; name: L.t("Микрофон"); icon: Audio.micMuted ? "micOff" : "mic"; sub: Audio.micMuted ? L.t("Выключен") : L.t("Слышно"); on: !!Audio.source && !Audio.micMuted; ok: !!Audio.source; page: "audio"; onAct: Audio.toggleMic() }
    Tile { id: dnd; name: L.t("Не беспокоить"); icon: Settings.v.notif_dnd ? "bellOff" : "bell"; sub: Settings.v.notif_dnd ? L.t("Только важные") : L.t("Выключено"); on: Settings.v.notif_dnd; page: "notif"; onAct: Settings.toggle("notif.dnd") }
    Tile { id: mode; name: Theme.dark ? L.t("Тёмная тема") : L.t("Светлая тема"); icon: Theme.dark ? "moon" : "sun"; sub: Theme.style.name; on: !Theme.dark; page: "look"; onAct: Settings.set("look.mode", Theme.dark ? "light" : "dark") }
    Tile {
        id: perf; name: L.t("Производительность"); icon: Perf.icons.game; sub: Perf.active === "game" ? L.t("Лишнее выключено") : L.t("Сейчас: ") + Perf.title.toLowerCase(); on: Perf.active === "game"; page: "perf"
        onAct: Perf.toggle()
    }
    Tile { id: tape; name: L.t("Лента окон"); icon: "tiles"; sub: Tape.on ? L.t("Листаются вбок") : L.t("Выключено"); on: Tape.on; ok: Tape.ok; page: "windows"; onAct: Tape.toggle() }
    Tile { id: awake_; name: L.t("Не спать"); icon: "cup"; sub: root.awake ? L.t("Экран не гаснет") : L.t("Выключено"); on: root.awake; page: "idle"; onAct: root.awake = !root.awake }
    Tile { id: record; name: Recorder.on ? L.t("Идёт запись") : L.t("Запись экрана"); icon: "record"; sub: Recorder.on ? L.t("Нажми, чтобы закончить") : Recorder.what; on: Recorder.on; page: "rec"; shuts: Recorder.on; onAct: { if (Recorder.on) Recorder.stop(); else if (Ctl.panel === "quick") root.menu = root.menu === "record" ? "" : "record"; else { Ctl.open("quick"); root.menu = "record"; } } }
    Tile { id: shot; name: L.t("Снимок"); icon: "crop"; sub: L.t("Выбрать область"); page: "rec"; shuts: true; onAct: Ctl.shot("area") }
    Tile { id: picker; name: L.t("Пипетка"); icon: "brush"; sub: L.t("Цвет с экрана"); shuts: true; onAct: { drop.interval = Ctl.leaving(); drop.restart(); } }
    Timer { id: drop; onTriggered: Env.run(["hyprpicker", "-a"]) }
    Tile { id: wall; name: L.t("Обои"); icon: "image"; sub: L.t("Следующие"); page: "wall"; onAct: Ctl.nextWallpaper() }
    Tile { id: lock; name: L.t("Блокировка"); icon: "lock"; sub: L.t("Закрыть экран"); page: "idle"; shuts: true; onAct: Ctl.locked = true }
    Tile { id: settings; name: L.t("Настройки"); icon: "settings"; sub: L.t("Окно настроек"); page: "home"; shuts: true; onAct: Ctl.openSettings() }
}
