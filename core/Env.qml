pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Пути и режим песочницы. В песочнице ничего системного не меняем, только пишем в журнал.
Singleton {
    id: root
    readonly property bool sandbox: Quickshell.env("TACTO_SANDBOX") === "1"
    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: Quickshell.env("TACTO_CONFIG_DIR") || home + "/.config/tacto"
    readonly property string stateDir: Quickshell.env("TACTO_STATE_DIR") || home + "/.local/state/tacto"
    readonly property string cacheDir: Quickshell.env("TACTO_CACHE_DIR") || home + "/.cache/tacto"
    readonly property string autostartDir: sandbox ? stateDir + "/autostart" : home + "/.config/autostart"
    readonly property string shellDir: Quickshell.shellDir
    property var skipped: []
    // Главная ли мы оболочка: наш файл подключён в hyprland.lua. Пока нет, системные настройки не трогаем.
    property bool linked: false
    readonly property bool main: sandbox || linked
    Process { running: !root.sandbox; command: ["grep", "-qsE", "^[^-]*tacto/hypr", root.home + "/.config/hypr/hyprland.lua"]; onExited: code => root.linked = code === 0 }

    function expand(p) { return p.startsWith("~") ? home + p.slice(1) : p; }
    function asset(p) { return Qt.resolvedUrl(shellDir + "/assets/" + p); }

    // Обычная команда: запускается всегда.
    function run(cmd) { Quickshell.execDetached(cmd); }

    // Команда, которая меняет систему: питание, яркость, сон, файлы программ.
    function system(cmd, why) {
        if (sandbox) {
            console.info("песочница, пропущено:", why || "", cmd.join(" "));
            skipped = skipped.concat([cmd.join(" ")]).slice(-20);
            return false;
        }
        if (!main) { console.info("не главная оболочка, пропущено:", why || "", cmd.join(" ")); return false; }
        Quickshell.execDetached(cmd);
        return true;
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", configDir + "/generated", configDir + "/styles", configDir + "/backups", stateDir, cacheDir])
}
