pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core

// Пауза во время игры. Когда игра на весь экран, живые обои, виджеты и анимации оболочки стоят, после выхода идут дальше.
// Профиль производительности при этом не меняется: его выбирает только пользователь.
Singleton {
    id: root
    readonly property var mine: Settings.v.perf_apps
    // Игры Steam, gamescope, всё из Wine и Proton (класс вида game.exe), Minecraft и то, что само назвалось игрой
    function isGame(o) { return !!o && !Settings.v.perf_notGames.includes(o.class) && (o.contentType === "game" || /^(steam_app_.*|gamescope|minecraft.*)$|\.exe$/i.test(o.class || "") || mine.includes(o.class)); }
    // Игра на весь экран на видимом столе. Развёрнутое окно (1) не в счёт: панель и док при нём на виду и должны работать
    readonly property var found: Hyprland.toplevels.values.find(t => t.lastIpcObject && (t.lastIpcObject.fullscreen >= 2 || Spaces.gaming(t.workspace?.name)) && t.workspace?.active && isGame(t.lastIpcObject)) ?? null
    // На игровом столе идёт игра, хоть бы и в окне: панель, островок, док и виджеты там не нужны
    function staged(ws) { return !!ws && Spaces.gaming(ws.name) && Hyprland.toplevels.values.some(t => t.workspace === ws && isGame(t.lastIpcObject)); }
    readonly property bool want: Settings.v.perf_pause && !!found
    // Обои встают сразу, даже если паузы ещё нет: иначе при быстрых прыжках рисовальщик стартует посреди переезда, и это главный рывок
    onWantChanged: { if (want) Perf.woken = Math.min(Perf.woken, 2); wait.stop(); next(); if (want !== Perf.paused) { wait.interval = Math.max(1, want ? Settings.v.perf_enterMs : Settings.v.perf_exitMs); wait.start(); } }
    // Игра запущена, хоть и на другом столе. Она и там занимает видеокарту, поэтому обои ждут, пока человек побудет на столе:
    // прыжок туда и обратно ничего не запускает
    readonly property bool running: Hyprland.toplevels.values.some(t => isGame(t.lastIpcObject))
    onFoundChanged: if (found) Perf.gameName = found.title || found.lastIpcObject.class
    Timer { id: wait; onTriggered: { Perf.paused = root.want; if (root.want) Perf.woken = 0; root.next(); } }
    function next() { step.stop(); if (want || Perf.paused || Perf.woken >= 3) return; step.interval = Perf.woken === 2 && running ? Math.max(350, Settings.v.perf_wallMs) : 350; step.start(); }
    Timer { id: step; onTriggered: { Perf.woken++; root.next(); } }
    onRunningChanged: if (!running) next()       // игру закрыли: ждать больше нечего
    Connections { target: Hyprland; function onFocusedWorkspaceChanged() { if (root.running) root.next(); } }     // листают столы: отсчёт заново
    // Все экраны закрыты окнами на весь экран: обоев не видно, кто бы их ни закрыл
    readonly property bool veiled: Hyprland.monitors.values.some(m => Hypr.filled(m.activeWorkspace))      // хотя бы один экран
    readonly property bool covered: Hyprland.monitors.values.length > 0 && Hyprland.monitors.values.every(m => Hypr.filled(m.activeWorkspace))
}
