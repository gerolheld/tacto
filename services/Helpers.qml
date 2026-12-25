pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Помощники, без которых часть оболочки молчит: запись истории буфера и окно с запросом пароля администратора.
// Обычно их запускает автозапуск Hyprland. Смотрим, есть ли они, и включаем только то, чего нет.
Singleton {
    id: root
    property bool seen: false        // уже посмотрели
    property bool clipHere: false    // историю пишем мы
    readonly property bool clip: clipHere && Settings.v.clip_watch
    Timer { interval: 4000; running: Env.main && !Env.sandbox && !root.seen; onTriggered: look.running = true }      // автозапуск пользователя успевает раньше
    Process {
        id: look
        command: ["sh", "-c", "u=$(id -u); pgrep -u \"$u\" -f '^([^ ]*/)?wl-paste .*cliphist' >/dev/null || ! command -v wl-paste >/dev/null || ! command -v cliphist >/dev/null || echo clip; "
            + "pgrep -u \"$u\" -f '^([^ ]*/)?(polkit-(gnome|kde|mate|dumb)|hyprpolkitagent|lxqt-policykit|lxpolkit|xfce-polkit|soteria|cmd-polkit)' >/dev/null || { systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP 2>/dev/null; systemctl --user start hyprpolkitagent 2>/dev/null || { [ -x /usr/lib/hyprpolkitagent/hyprpolkitagent ] && setsid /usr/lib/hyprpolkitagent/hyprpolkitagent >/dev/null 2>&1 & }; }"]
        stdout: StdioCollector { onStreamFinished: { root.clipHere = text.includes("clip"); root.seen = true; } }
    }
    component Keeper: Process {
        property string kind: ""
        running: root.clip
        command: ["wl-paste", "--type", kind, "--watch"].concat(Clip.tool, ["store"])
    }
    Keeper { kind: "text" }
    Keeper { kind: "image" }
}
