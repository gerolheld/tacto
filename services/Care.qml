pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Первый запуск и сохранность настроек.
// На чистом компьютере берём из Hyprland то, к чему человек привык (мышь, повтор клавиш, раскладка окон),
// и ставим в док его браузер, файлы и терминал. Пока это не сделано, HyprConf ничего не меняет.
Singleton {
    id: root
    property bool done: !Settings.fresh
    readonly property var files: ["org.kde.dolphin", "org.gnome.Nautilus", "thunar", "nemo", "pcmanfm-qt", "pcmanfm"]
    readonly property var terms: ["kitty", "com.mitchellh.ghostty", "Alacritty", "foot", "org.wezfurlong.wezterm", "org.kde.konsole", "org.gnome.Ptyxis", "org.gnome.Console", "org.gnome.Terminal", "xterm"]

    // Ответы установщика: { "ключ настройки": значение }. Файл читается один раз
    readonly property string answers: Env.configDir + "/first.json"
    Process {
        running: Settings.fresh
        command: ["sh", "-c", "cat \"$0\" 2>/dev/null; printf '\\036'; for m in x-scheme-handler/https inode/directory; do xdg-mime query default $m 2>/dev/null || true; echo; done; printf '\\036'; hyprctl repl \"$1\" 2>/dev/null; printf '\\036'; for d in PICTURES VIDEOS; do xdg-user-dir $d 2>/dev/null || true; echo; done; gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null || true; echo; timeout 2 powerprofilesctl get 2>/dev/null", root.answers,
            "local r = {} for _, k in ipairs({ 'input.sensitivity', 'input.accel_profile', 'input.natural_scroll', 'input.follow_mouse', 'input.repeat_rate', 'input.repeat_delay', 'input.numlock_by_default', 'general.layout', 'animations.enabled' }) do r[#r + 1] = k .. '=' .. tostring(hl.get_config(k)) end return table.concat(r, ';')"]
        stdout: StdioCollector { onStreamFinished: root._first(text) }
    }
    Timer { running: Settings.fresh && !root.done; interval: 5000; onTriggered: root._finish() }      // что-то не ответило: ждать вечно нельзя

    function _first(text) {
        if (done) return;
        const [said, apps, conf, sys] = text.split("\x1e"), leave = [];
        const h = {}; (conf ?? "").trim().split(";").forEach(l => { const i = l.indexOf("="); if (i > 0) h[l.slice(0, i)] = l.slice(i + 1); });
        const num = (k, key) => { const n = Math.round(Number(h[k]) * 1000) / 1000; if (!(k in h) || !isFinite(n) || n === Settings.def(key)) return; Settings.set(key, n); if (Settings.value(key) !== n) { Settings.reset(key); leave.push(key); } };
        const yes = (k, key) => { if (k in h && (h[k] === "true" || h[k] === "1") !== Settings.def(key)) Settings.set(key, !Settings.def(key)); };
        const one = (k, key, was) => { if (!(k in h) || h[k] === Settings.def(key)) return; if (!Settings.set(key, h[k] === "" || h[k] === "nil" ? was : h[k])) leave.push(key); };
        num("input.sensitivity", "input.sensitivity"); num("input.repeat_rate", "input.repeatRate"); num("input.repeat_delay", "input.repeatDelay");
        yes("input.natural_scroll", "input.natural"); yes("input.numlock_by_default", "input.numlock"); yes("animations.enabled", "win.anim");
        one("input.accel_profile", "input.accel", "adaptive"); one("general.layout", "win.layout", "dwindle");
        if (h["input.follow_mouse"] === "0") Settings.set("input.follow", false); else if (Number(h["input.follow_mouse"]) > 1) leave.push("input.follow");
        if (leave.length) Settings.set("win.leave", leave);

        // Сначала то, что выбрано в системе, иначе первое известное из установленного
        const seen = id => !!id && DesktopEntries.applications.values.some(e => e.id === id), said_ = (apps ?? "").split("\n").map(l => l.trim().replace(/\.desktop$/, ""));
        const pins = [seen(said_[0]) ? said_[0] : "", seen(said_[1]) ? said_[1] : files.find(seen), terms.find(seen)].filter((id, i, l) => id && l.indexOf(id) === i);
        if (pins.length) Settings.set("dock.pins", pins);

        // Папки человека, светлое или тёмное и профиль питания: берём как стоит в системе
        const [pics, vids, tone, power] = (sys ?? "").split("\n").map(l => l.trim()).filter((l, i, a) => l || a.length < 5);
        const own = d => d && d.startsWith(Env.home + "/") ? "~" + d.slice(Env.home.length) : "";
        if (own(pics)) Settings.set("shot.dir", own(pics) + "/Screenshots");
        if (own(vids)) Settings.set("rec.dir", own(vids));
        if ((tone ?? "").includes("prefer-light")) Settings.set("look.mode", "light");
        if (["performance", "balanced", "power-saver"].includes(power)) Perf.set(Perf.chosen, "power", power);

        try { const o = JSON.parse(said); for (const k in o) Settings.set(k, o[k]); } catch (e) {}
        _finish();
    }
    function _finish() {
        if (done) return;
        Settings.write(); done = true;
        Env.run(["rm", "-f", answers]);
    }

    // Файл настроек был сломан: сказать, что сделано и где лежит прежний текст
    Timer {
        running: Settings.rescue !== null; interval: 2500
        onTriggered: Env.run(["notify-send", "-a", "tacto", "-u", "critical", L.t("Файл настроек был повреждён"),
            (Settings.rescue.from === "good" ? L.t("Вернул последнюю удачную копию.") : L.t("Удачной копии нет, работают значения по умолчанию.")) + " " + L.t("Прежний текст сохранён: ") + Settings.rescue.copy.replace(Env.home, "~")])
    }
}
