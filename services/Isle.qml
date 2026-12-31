pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core

// Живой островок: что он берёт на себя и сколько места просит у верхней панели.
Singleton {
    id: root
    readonly property var defs: ({ notif: [L.t("Уведомления"), "bell"], osd: [L.t("Громкость и яркость"), "volume"], record: [L.t("Запись экрана"), "record"], timer: [L.t("Таймер"), "timer"], load: [L.t("Нагрузка ПК"), "gauge"], discord: ["Discord", "headphones"], mic: [L.t("Включённый микрофон"), "mic"], music: [L.t("Музыка"), "note"], layout: [L.t("Раскладка"), "keyboard"], desk: [L.t("Рабочий стол"), "wait"], perf: [L.t("Профиль"), "gauge"] })
    readonly property var order: { const l = Settings.v.island_order.filter(i => defs[i[0]]); return l.concat(Object.keys(defs).filter(k => !l.some(i => i[0] === k)).map(k => [k, true])); }
    readonly property bool on: Settings.v.island_on
    // В полном экране и в игре островка нет, тогда громкость и важное показывают обычные окна
    readonly property var ws: Hyprland.focusedMonitor?.activeWorkspace ?? null
    readonly property bool full: Hypr.filled(ws)
    readonly property bool gaming: on && !!Games.found     // поверх игры уведомления показывает маленькая капсула, GameNote
    readonly property bool away: full || Perf.paused || Ctl.overview
    function takes(id) { return on && !away && (order.find(i => i[0] === id)?.[1] ?? false); }
    function rank(id) { return order.findIndex(i => i[0] === id); }
    // Панель сверху держит для островка место в середине
    readonly property bool inBar: on && Place.side === "top" && Place.solid
    // А эта, даже если прячется, раздвигается: выехала бы прямо под него
    readonly property bool nearBar: on && Place.side === "top" && !Place.dial
    property real width: 0          // текущая ширина капсулы
    property string state: ""       // для проверок: вид и что показано
    // Вкладки раскрытой карточки: какие бывают, порядок и что человек оставил. Что из них сейчас есть, решает Island
    readonly property var tabKeys: ["music", "load", "timer", "notif", "discord", "mic", "record"]
    readonly property var tabOrder: { const l = Settings.v.island_tabs.filter(i => tabKeys.includes(i[0])); return l.concat(tabKeys.filter(k => !l.some(i => i[0] === k)).map(k => [k, true])); }
    function tabIcon(id) { return id === "discord" && Discord.micOff || id === "mic" && Audio.micMuted ? "micOff" : defs[id][1]; }
    property var tabs: []           // для проверок: что в ряду сейчас
    signal flip(int d)              // соседняя вкладка
    signal toggle()
    signal show(string id)          // раскрыть карточку этого источника
}
