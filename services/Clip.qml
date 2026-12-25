pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// История буфера обмена через cliphist. Записывает её автозапуск пользователя, а если там этого нет, то служба Helpers.
Singleton {
    id: root
    readonly property string db: Env.sandbox ? Env.stateDir + "/clip.db" : (Quickshell.env("XDG_CACHE_HOME") || Env.home + "/.cache") + "/cliphist/db"
    readonly property string thumbs: Env.cacheDir + "/clip"
    readonly property var tool: ["cliphist", "-db-path", db]
    property var items: []          // { id, text, img, w, h, kind }
    property var pics: ({})         // id -> файл с картинкой
    function refresh() { lister.exec(tool.concat(["-preview-width", "400", "list"])); }
    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l).slice(0, Settings.v.clip_max).map(l => {
                const t = l.indexOf("\t"), id = l.slice(0, t), s = l.slice(t + 1), m = s.match(/^\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]$/);
                if (m) return { id: id, text: m[2].toUpperCase() + ", " + m[3] + " × " + m[4] + ", " + m[1], img: true, w: +m[3], h: +m[4], kind: "image" };
                const c = s.trim(); return { id: id, text: c, img: false, w: 0, h: 0, kind: /^#[0-9a-f]{6}$/i.test(c) ? "color" : /^https?:\/\/\S+$/.test(c) ? "link" : /^(\/|~\/|file:)/.test(c) ? "folder" : "text" };
            })
        }
    }
    function copy(it) { Env.run(["sh", "-c", "cliphist -db-path \"$0\" decode \"$1\" | wl-copy", db, it.id]); }
    function remove(it) { items = items.filter(x => x !== it); Env.run(["sh", "-c", "printf '%s\\t' \"$1\" | cliphist -db-path \"$0\" delete", db, it.id]); }
    function wipe() { items = []; Env.run(tool.concat(["wipe"])); Env.run(["rm", "-rf", "--", thumbs]); }
    // Картинку достаём, только когда строка появилась
    function need(it) { if (!it.img || pics[it.id] || _wait.includes(it.id)) return; _wait.push(it.id); if (!grab.running) _next(); }
    property var _wait: []
    function _next() { if (!_wait.length) return; grab.id = _wait[0]; grab.exec(["sh", "-c", "mkdir -p \"$2\" && f=\"$2/$1\" && { [ -s \"$f\" ] || cliphist -db-path \"$0\" decode \"$1\" > \"$f\"; } && echo \"$f\"", db, grab.id, thumbs]); }
    Process { id: grab; property string id: ""; stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) root.pics = Object.assign({}, root.pics, { [grab.id]: f }); root._wait = root._wait.slice(1); root._next(); } } }
}
