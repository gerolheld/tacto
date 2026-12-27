pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/fuzzy.js" as Fuzzy

// Эмодзи с русскими названиями и недавние.
Singleton {
    id: root
    property var groups: []
    property var recent: []
    FileView { path: Env.shellDir + "/assets/emoji.json"; onLoaded: try { root.groups = JSON.parse(text()); } catch (e) {} }
    FileView { id: keep; path: Env.stateDir + "/emoji.json"; printErrors: false; onLoaded: try { root.recent = JSON.parse(text()); } catch (e) {} }
    // Забыли переключить язык: «rjn» тоже находит кота
    function find(q) { const l = _find(q); return l.length ? l : _find(Fuzzy.swap(q.toLowerCase())); }
    function _find(q) {
        q = q.toLowerCase().trim(); const s = [], a = [], b = [];
        groups.forEach(g => g.l.forEach(e => { if (e[1].toLowerCase().startsWith(q)) s.push(e); else if ((" " + e[1].toLowerCase()).includes(" " + q)) a.push(e); else if ((" " + e[2]).includes(" " + q)) b.push(e); }));
        return s.sort((x, y) => x[1].length - y[1].length).concat(a, b);
    }
    // Терминалы вставляют по Ctrl+Shift+V, остальные по Ctrl+V
    readonly property var shells: ["kitty", "alacritty", "foot", "footclient", "ghostty", "konsole", "wezterm", "xterm", "terminal", "ptyxis", "console", "kgx", "tilix", "terminator", "rio", "yakuake", "blackbox", "guake"]
    function _shell(cls) { const c = (cls || "").toLowerCase(), l = c.split("."), n = l[l.length - 1]; return shells.some(s => n === s || n.endsWith("-" + s) || n.startsWith(s + "-")); }
    // В буфер и сразу в окно, которое было активно. Нажимает сам Hyprland, своей клавишей: виртуальная клавиатура (wtype)
    // приносит чужую раскладку, и после неё сбивались язык и его значок
    function use(e, type) {
        recent = [e].concat(recent.filter(x => x[0] !== e[0])).slice(0, 27); keep.setText(JSON.stringify(recent));
        Env.run(["sh", "-c", "printf %s \"$0\" | wl-copy" + (type ? "; sleep 0.18; hyprctl eval \"local w = hl.get_active_window(); if w then hl.dispatch(hl.dsp.send_shortcut({ mods = '$1', key = 'code:55', window = 'activewindow' })) end\"; [ \"$3\" -lt 1 ] || hyprctl --batch \"switchxkblayout $2 next ; switchxkblayout $2 $3\"" : ""), e[0], _shell(Hypr.active?.lastIpcObject?.class) ? "CTRL SHIFT" : "CTRL", Hypr._main, String(Hypr.layouts.indexOf(Hypr.layout))]);
    }
}
