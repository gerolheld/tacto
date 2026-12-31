pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Игровой оверлей: открыть, вернуть фокус игре, окна поверх всего, прицел. Рисует modules/game.
// В саму игру ничего не встраивается: это обычные окна оболочки поверх.
Singleton {
    id: root
    readonly property bool open: Ctl.panel === "game"
    function toggle() { if (!Ctl.locked) Ctl.toggle("game"); }

    // Hyprland, забрав клавиатуру у оверлея, отдаёт её окну под курсором. Там может лежать маленькое окно, поэтому игру называем сами
    property var was: null
    onOpenChanged: { if (open) { was = Hypr.active; Clip.refresh(); } else if (Ctl.panel === "") back.restart(); }
    Timer { id: back; interval: 40; onTriggered: { const t = root.was; root.was = null; if (t && Ctl.panel === "" && !Ctl.overview && Hypr.windows.includes(t) && t.workspace?.active && Hypr.active !== t) Hypr.focusStill(t); } }

    // Окна поверх. Метку ставит hypr/mini.lua, она живёт на самом окне
    function _tag(t, tag) { return Array.from(t?.lastIpcObject?.tags ?? []).some(x => String(x).replace("*", "") === tag); }
    function mini(t) { return _tag(t, "tacto-mini"); }
    function hushed(t) { return _tag(t, "tacto-hush"); }        // зрители показа экрана его не видят
    readonly property var minis: Hypr.windows.filter(t => mini(t))
    // Что можно закрепить: всё, кроме самой оболочки и того, что сейчас на весь экран
    readonly property var windows: Hypr.windows.filter(t => t.lastIpcObject?.class && t.lastIpcObject.class !== "tacto" && (mini(t) || !(t.lastIpcObject.fullscreen >= 2 && t.workspace?.active)))
        .sort((a, b) => mini(b) - mini(a) || (a.lastIpcObject.focusHistoryID ?? 99) - (b.lastIpcObject.focusHistoryID ?? 99))
    function pin(t) { Sfx.play("drop"); Hypr.evalLua("if tacto_mini then tacto_mini.toggle('0x" + t.address.replace(/^0x/, "") + "', true) end"); again.interval = 250; again.restart(); }
    function veil(t) { Sfx.play(hushed(t) ? "on" : "off"); Hypr.evalLua("if tacto_mini then tacto_mini.veil('0x" + t.address.replace(/^0x/, "") + "') end"); again.interval = 60; again.restart(); }
    Timer { id: again; interval: 250; onTriggered: Hypr.refresh() }

    readonly property bool cross: Settings.v.cross_on && !Ctl.overview && !Ctl.locked && (Settings.v.cross_where === "always" || Isle.full || open)
    readonly property var colors: ["#3BE37A", "#22D3EE", "#FFFFFF", "#FFD60A", "#FF453A", "#FF4FD8"]  // тема:ok это сами цвета прицела на выбор
}
