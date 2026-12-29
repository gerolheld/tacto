pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/defaults.js" as Defaults

// Цвета текущего стиля для терминала и GTK. Пишутся только в ~/.config/tacto/generated,
// подключить их в kitty.conf и gtk.css нужно один раз при переходе на tacto.
Singleton {
    id: root
    readonly property bool on: Settings.v.look_syncApps && Env.main
    readonly property var pal: Theme.pal
    readonly property string accent: String(Theme.want.accent)
    readonly property string key: on ? JSON.stringify([pal, accent, Theme.dark, Theme.style.radius, Theme.style.fonts]) : ""
    onKeyChanged: if (key && !Settings.previewing) later.restart(); else later.stop()
    function hex(c) { const s = String(Qt.color(c)); return s.length === 9 ? "#" + s.slice(3) : s; }
    function mix(a, b, k) { return hex(Theme.mix(Qt.color(a), Qt.color(b), k)); }
    function kitty() {
        const p = pal, t = hex(p.text), b = hex(Theme.dark ? p.bar : p.card), a = hex(accent);
        // Восемь цветов терминала: приглушённые, чтобы вывод оставался читаемым в любом стиле
        const base = Theme.dark ? Defaults.term.dark : Defaults.term.light;
        const l = ["# Пишет tacto, руками не менять", "foreground " + t, "background " + b, "cursor " + a, "cursor_text_color " + b, "selection_foreground " + hex(p.inkSolid), "selection_background " + hex(p.solid), "url_color " + a,
            "active_border_color " + hex(p.text2), "inactive_border_color " + hex(p.line), "active_tab_foreground " + hex(p.inkSolid), "active_tab_background " + hex(p.solid), "inactive_tab_foreground " + hex(p.text2), "inactive_tab_background " + hex(p.raised)];
        l.push("color0 " + hex(p.control), "color8 " + hex(p.text3)); base.forEach((c, i) => l.push("color" + (i + 1) + " " + c, "color" + (i + 9) + " " + mix(c, p.text, 0.25))); l.push("color7 " + hex(p.text2), "color15 " + t);
        return l.join("\n") + "\n";
    }
    function gtk() {
        const p = pal, d = { window_bg_color: p.panel, window_fg_color: p.text, view_bg_color: p.card, view_fg_color: p.text, headerbar_bg_color: p.bar, headerbar_fg_color: p.text, headerbar_backdrop_color: p.panel, card_bg_color: p.raised, card_fg_color: p.text, popover_bg_color: p.panel, popover_fg_color: p.text, dialog_bg_color: p.panel, dialog_fg_color: p.text, sidebar_bg_color: p.bar, sidebar_fg_color: p.text,
            accent_bg_color: accent, accent_fg_color: Theme.want.inkAccent, accent_color: accent, destructive_bg_color: Theme.want.accent, destructive_fg_color: Theme.want.inkAccent, theme_bg_color: p.panel, theme_fg_color: p.text, theme_base_color: p.card, theme_text_color: p.text, theme_selected_bg_color: p.solid, theme_selected_fg_color: p.inkSolid, borders: p.line };
        return "/* Пишет tacto, руками не менять */\n" + Object.keys(d).map(k => "@define-color " + k + " " + hex(d[k]) + ";").join("\n") + "\n";
    }
    FileView { id: fk; path: Env.configDir + "/generated/kitty.conf"; printErrors: false; preload: false }
    FileView { id: fg; path: Env.configDir + "/generated/gtk.css"; printErrors: false; preload: false }
    Timer {
        id: later
        interval: 600
        onTriggered: {
            fk.setText(root.kitty()); fg.setText(root.gtk());
            if (Env.sandbox) return;       // ниже уже живая система
            // kitty перечитывает настройки по сигналу, GTK узнаёт только про светлое и тёмное. Что стояло до tacto, запоминается: вернёт uninstall.sh
            Quickshell.execDetached(["sh", "-c", "sleep 0.3; pkill -USR1 -x kitty; k='org.gnome.desktop.interface color-scheme'; old=$(gsettings get $k | tr -d \"'\"); [ \"$old\" = \"$0\" ] && exit; [ -s \"$1\" ] && old=$(head -1 \"$1\"); printf '%s\\n' \"$old\" \"$0\" > \"$1\"; gsettings set $k \"$0\"", Theme.dark ? "prefer-dark" : "prefer-light", Env.stateDir + "/color-scheme"]);
        }
    }
}
