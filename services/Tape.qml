pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Лента окон: окна стола стоят в ряд и листаются вбок. Раскладку делает Hyprland, шаг и края знает hypr/spaces.lua.
Singleton {
    id: root
    readonly property bool on: Settings.v.win_layout === "scrolling"
    readonly property bool ok: !Settings.v.win_own          // облик окон оставлен за своим конфигом: раскладка тоже его
    function toggle() {
        if (!ok) { Sfx.play("error"); return; }
        if (on) Settings.set("win.layout", Settings.v.tape_back === "master" ? "master" : "dwindle");
        else { Settings.set("tape.back", Settings.v.win_layout); Settings.set("win.layout", "scrolling"); }
        Sfx.play(on ? "on" : "off");
    }
    // Hyprland берёт новую ширину только для новых окон, поэтому нынешним говорим отдельно
    readonly property string wide: Settings.v.tape_width
    onWideChanged: if (on && ok && Env.main && Care.done && !Settings.previewing) Hypr.evalLua("if tacto_spaces then tacto_spaces.even(" + wide + ") end")
}
