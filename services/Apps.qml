pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Программы по умолчанию и автозапуск.
Singleton {
    id: root
    readonly property var kinds: [[L.t("Браузер"), "globe", ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"]], [L.t("Файлы"), "folder", ["inode/directory"]], [L.t("Текст"), "text", ["text/plain"]], [L.t("Картинки"), "image", ["image/png", "image/jpeg", "image/webp", "image/gif"]], [L.t("Видео"), "play", ["video/mp4", "video/x-matroska", "video/webm"]], [L.t("Музыка"), "note", ["audio/mpeg", "audio/flac", "audio/ogg"]], ["PDF", "info", ["application/pdf"]], [L.t("Архивы"), "copy", ["application/zip", "application/x-7z-compressed", "application/x-tar"]]]
    property var current: ({})     // тип -> desktop id
    property var choices: ({})     // тип -> [desktop id]
    property var auto_: []         // [{ file, name, icon, on, sys }]
    function entry(id) { return DesktopEntries.byId((id || "").replace(/\.desktop$/, "")); }
    function name(id) { const e = entry(id); return e ? e.name : (id || "").replace(/\.desktop$/, "") || L.t("Не выбрано"); }
    function icon(id) { const e = entry(id); return e && e.icon ? Quickshell.iconPath(e.icon, true) : ""; }
    function refresh() { mime.running = true; auto1.running = true; }
    function use(types, id) {
        const c = Object.assign({}, current); types.forEach(t => c[t] = id); current = c;
        Env.system(["xdg-mime", "default", id].concat(types), L.t("программа по умолчанию"));
    }
    Process {
        id: mime
        command: ["sh", "-c", "for t in " + root.kinds.map(k => k[2][0]).join(" ") + "; do echo \"= $t $(xdg-mime query default $t)\"; gio mime $t 2>/dev/null | grep -oE '[^[:space:]]+\\.desktop' | sort -u | sed \"s|^|+ $t |\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = {}, h = {};
                text.split("\n").forEach(l => { const p = l.split(" "); if (p[0] === "=") { c[p[1]] = p[2] || ""; h[p[1]] = h[p[1]] || []; } else if (p[0] === "+" && root.entry(p[2])) h[p[1]].push(p[2]); });
                for (const t in c) if (c[t] && !h[t].includes(c[t])) h[t].unshift(c[t]);
                root.current = c; root.choices = h;
            }
        }
    }
    Process {
        id: auto1
        command: ["sh", "-c", "mkdir -p \"$0\"; for d in \"$0\" /etc/xdg/autostart; do for f in \"$d\"/*.desktop; do [ -f \"$f\" ] || continue; printf '%s\\t%s\\t%s\\t%s\\t%s\\n' \"$f\" \"$(grep -m1 \"^Name\\[$1\\]=\" \"$f\" | cut -d= -f2-)\" \"$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-)\" \"$(grep -m1 '^Icon=' \"$f\" | cut -d= -f2-)\" \"$(grep -m1 '^Hidden=' \"$f\" | cut -d= -f2-)\"; done; done", Env.autostartDir, L.lang]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}, out = [];      // выключенный системный пункт лежит копией у пользователя, но остаётся системным
                text.split("\n").filter(l => l).forEach(l => { const p = l.split("\t"), id = p[0].split("/").pop(); const sys = p[0].startsWith("/etc/"); if (seen[id]) { if (sys) seen[id].sys = true; return; } out.push(seen[id] = { file: p[0], id: id, name: p[1] || p[2] || id, icon: p[3], on: p[4] !== "true", sys: sys }); });
                root.auto_ = out;
            }
        }
    }
    // Правки только в папке пользователя: системный файл перекрывается своей копией
    function setAuto(it, on) { Quickshell.execDetached(["sh", "-c", "d=\"$0\"; f=\"$1\"; t=\"$d/$(basename \"$f\")\"; [ \"$f\" = \"$t\" ] || cp \"$f\" \"$t\"; sed -i '/^Hidden=/d' \"$t\"; [ \"$2\" = 1 ] || sed -i '0,/^\\[Desktop Entry\\]/s//[Desktop Entry]\\nHidden=true/' \"$t\"", Env.autostartDir, it.file, on ? "1" : "0"]); auto_ = auto_.map(a => a.id === it.id ? Object.assign({}, a, { on: on }) : a); later.restart(); }
    function addAuto(e) { Quickshell.execDetached(["sh", "-c", "for d in \"$HOME/.local/share/applications\" /usr/share/applications; do [ -f \"$d/$1\" ] && cp \"$d/$1\" \"$0/\" && break; done", Env.autostartDir, e.id + ".desktop"]); later.restart(); }
    function removeAuto(it) { Quickshell.execDetached(["rm", "-f", Env.autostartDir + "/" + it.id]); later.restart(); }
    Timer { id: later; interval: 400; onTriggered: auto1.running = true }
}
