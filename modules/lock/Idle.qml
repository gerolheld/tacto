import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// Бездействие: погасить экран, заблокировать, усыпить. Работает, только когда мы главная оболочка.
Scope {
    id: root
    readonly property bool may: Env.main && !(Settings.v.idle_media && Players.playing)
    component Watcher: IdleMonitor { property int min: 0; enabled: root.may && min > 0; timeout: Math.max(1, min) * 60; respectInhibitors: true }
    property bool dark: false
    Watcher { min: Settings.v.idle_screen; onIsIdleChanged: if (isIdle) { root.dark = true; Session.screen(false); } else root.wake() }
    Watcher { min: Settings.v.idle_lock; onIsIdleChanged: if (isIdle) Ctl.locked = true }
    Watcher { min: Settings.v.idle_sleep; onIsIdleChanged: if (isIdle) { if (Settings.v.idle_lock > 0) Ctl.locked = true; sleep.start(); } }
    Timer { id: sleep; interval: 1500; onTriggered: Session.run("sleep") }
    function wake() { if (dark) { dark = false; Session.screen(true); } }
}
