pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core

// Запись экрана через gpu-screen-recorder. Что писать, решают настройки rec.*, папку при первом запуске ставит Care.
Singleton {
    id: root
    property bool on: false
    property real since: 0
    property string file: ""
    property bool withMic: false     // в эту запись идёт микрофон
    readonly property string dir: Env.expand(Settings.v.rec_dir).replace(/\/+$/, "") || Env.home + "/Videos"
    readonly property string where: L.t("В папку ") + dir.split("/").pop()
    // Коротко, что попадёт в запись: для плитки и меню
    readonly property string what: [Settings.v.rec_area === "region" ? L.t("Область") : L.t("Весь экран"), Settings.v.rec_sound ? L.t("звук") : "", Settings.v.rec_mic ? L.t("микрофон") : "", !Settings.v.rec_sound && !Settings.v.rec_mic ? L.t("без звука") : ""].filter(s => s).join(", ")
    function toggle() { if (on) stop(); else start(); }
    function start() { if (on || pick.running || soon.running) return; Ctl.close(); if (Settings.v.rec_area === "region") Hyprland.refreshToplevels(); soon.start(); }
    // Панель должна успеть уйти, иначе попадёт в начало записи
    Timer {
        id: soon; interval: 60 + Motion.ms(420)
        onTriggered: {
            if (Settings.v.rec_area !== "region") { root._go(["-w", Hyprland.focusedMonitor?.name ?? "screen"]); return; }
            const seen = Hyprland.monitors.values.map(m => m.activeWorkspace), boxes = Hyprland.toplevels.values.filter(t => seen.includes(t.workspace) && t.lastIpcObject?.size).map(t => { const o = t.lastIpcObject; return o.at[0] + "," + o.at[1] + " " + o.size[0] + "x" + o.size[1]; }).join("\n");
            const hex = c => { const s = String(c); return (s.length > 7 ? "#" + s.slice(3) + s.slice(1, 3) : s + "ff"); };
            pick.exec(["sh", "-c", "command -v slurp >/dev/null || exit 127; printf '%s\\n' \"$0\" | sed '/^$/d' | slurp -d -w 2 -b \"$1\" -c \"$2\" -f '%wx%h+%x+%y'", boxes, hex(Theme.alpha(Theme.base, 0.5)), hex(Theme.accent)]);
        }
    }
    // Щелчок по окну берёт его целиком, протянутая рамка берёт область
    Process { id: pick; property string got: ""; onStarted: got = ""; stdout: SplitParser { onRead: l => pick.got = l.trim() } onExited: code => { if (code === 127) root._say(L.t("Запись не получилась"), L.t("Нужна программа ") + "slurp", ""); else if (code === 0 && /^\d+x\d+\+/.test(pick.got)) root._go(["-w", "region", "-region", pick.got]); } }
    function command(target, file) {
        const v = Settings.v, a = [v.rec_sound ? "default_output" : "", v.rec_mic && Audio.source ? "default_input" : ""].filter(s => s), c = target.concat(["-f", v.rec_fps, "-q", v.rec_quality, "-k", v.rec_codec, "-cursor", v.rec_cursor ? "yes" : "no"]);
        (v.rec_tracks ? a : a.length ? [a.join("|")] : []).forEach(s => c.push("-a", s)); return c.concat(["-o", file]);
    }
    function _go(target) {
        file = dir + "/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4";
        since = Date.now(); on = true; withMic = Settings.v.rec_mic && !!Audio.source; const c = command(target, file);
        if (Env.sandbox) { console.info("песочница, пропущено: gpu-screen-recorder " + c.join(" ")); return; }
        rec.exec(["sh", "-c", "command -v gpu-screen-recorder >/dev/null || exit 127; mkdir -p \"$0\"; exec gpu-screen-recorder \"$@\"", dir].concat(c));
    }
    function stop() { if (rec.running) rec.signal(2); else on = false; }
    function _say(title, text, file) { Quickshell.execDetached(["notify-send", "-a", L.t("Запись экрана"), "-h", "string:x-tacto-file:" + file, title, text]); }
    Process { id: rec; onExited: code => { root.on = false; if (code === 0) root._say(L.t("Видео сохранено"), root.file.replace(Env.home, "~"), root.file); else root._say(L.t("Запись не получилась"), code === 127 ? L.t("Нужна программа ") + "gpu-screen-recorder" : L.t("Код ") + code, ""); } }
}
