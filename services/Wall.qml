pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Обои: что показывать, список картинок, плейлист.
Singleton {
    id: root
    readonly property string kind: Settings.v.wall_kind
    readonly property string path: Env.expand(Settings.v.wall_path)
    property var images: []
    property point origin: Qt.point(-1, -1)      // откуда разойдётся новая картинка
    readonly property var playlist: Settings.v.wall_playlist
    readonly property string now: kind === "engine" ? "engine:" + Settings.v.wall_engineId : kind === "image" ? "image:" + path : "dots:"
    // Картинка под живыми обоями и вместо них
    readonly property string still: kind === "dots" ? "" : path !== "" ? path : kind === "engine" ? Engine.info(Settings.v.wall_engineId)?.preview ?? "" : ""
    function url(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""; }
    function name(p) { return p.split("/").pop().replace(/\.\w+$/, "").replace(/[_-]+/g, " "); }
    function set(id, x, y) {
        const k = id.slice(0, id.indexOf(":")), v = id.slice(k.length + 1); origin = x === undefined ? Qt.point(-1, -1) : Qt.point(x, y);
        if (k === "image") Settings.set("wall.path", v); else if (k === "engine") Settings.set("wall.engineId", v); Settings.set("wall.kind", k);
    }
    function next() {
        const l = playlist.length ? playlist : kind === "engine" ? Engine.items.filter(Engine.usable).map(i => "engine:" + i.dir) : images.map(p => "image:" + p);
        if (!l.length) { if (!_pending) { _pending = true; scan(); Engine.scan(); } return; }
        _pending = false; set(l[(l.indexOf(now) + 1) % l.length]);
    }
    property bool _pending: false        // список ещё читается, сменим, как прочтём
    onImagesChanged: if (_pending && images.length) next()
    function listed(id) { return playlist.includes(id); }
    function mark(id) { Settings.set("wall.playlist", listed(id) ? playlist.filter(x => x !== id) : playlist.concat([id])); }
    Connections { target: Ctl; function onNextWallpaper() { root.next(); } }
    Timer { interval: Math.max(1, Settings.v.wall_shuffleMin) * 60000; repeat: true; running: Settings.v.wall_shuffleMin > 0 && !Perf.paused && !Ctl.locked; onTriggered: root.next() }
    readonly property string dir: Env.expand(Settings.v.wall_dir)
    onDirChanged: if (images.length) scan()
    function scan() { finder.exec(["find", "-L", dir, "-maxdepth", "4", "-type", "f", "-size", "+8k", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]); }
    Process { id: finder; stdout: StdioCollector { onStreamFinished: root.images = text.split("\n").filter(x => x).sort().slice(0, 2000) } }
    Component.onCompleted: if (kind === "engine") Engine.scan()
}
