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
    readonly property string now: kind === "engine" ? "engine:" + Settings.v.wall_engineId : kind === "image" ? "image:" + path : kind === "theme" ? "theme:" + Settings.v.scene_kind : kind + ":"
    // Фоны tacto. Можно взять фон другого стиля: он не меняется, когда меняют стиль
    readonly property var scenes: ["eclipse", "balls", "slice", "clay"]
    readonly property string styleScene: ["slice", "eclipse", "balls", "clay"].includes(Theme.style.scene) ? Theme.style.scene : Theme.dark ? "eclipse" : "balls"
    readonly property string scene: Settings.v.scene_kind === "auto" ? styleScene : Settings.v.scene_kind
    readonly property string paint: Settings.v.scene_kind === "auto" ? "style" : Settings.v.scene_paint
    // Родные краски: из стиля, для которого фон нарисован. Пусто: брать нынешний стиль
    readonly property var homes: ({ eclipse: "nothing", balls: "nothing", slice: "glitch", clay: "clay" })
    function colors(name, how) {
        const h = homes[name], s = how === "own" && h ? Style.styles.find(x => x.id === h)?.raw : null; if (!s) return null;
        const m = Theme.dark ? "dark" : "light", p = s[m];      // светлый или тёмный фон решает тема, иначе часы и подписи на нём не читаются
        return { base: p.base, text: p.text, accent: p.accent || s.accent, solid: p.solid, card: p.card, splitA: p.splitA, splitB: p.splitB, square: 1 - s.dots.round, dark: m === "dark" };
    }
    // Чем подложить виджет, чтобы он читался и сам не был пятном: цветом фона, на котором лежит
    readonly property color air: {
        const c = kind === "theme" ? Qt.color(colors(scene, paint)?.base ?? Theme.base) : null;
        return c ? scene === "balls" && !Theme.dark ? Qt.hsla(Math.max(0, c.hslHue), c.hslSaturation * 0.6, 1 - (1 - c.hslLightness) * 0.5, 1) : c : Theme.dark ? Theme.base : Theme.inkSolid.hslLightness > 0.5 ? Theme.inkSolid : Theme.card;
    }
    // Сцена встаёт там, где меньше виджетов: считаем их площадь слева и справа, середина не в счёт
    readonly property bool left: {
        const way = Settings.v.scene_side; if (way !== "auto") return way === "left"; if (!Widgets.shown) return false;
        let s = 0; const mid = Widgets.cols / 2; for (const w of Widgets.saved) { const l = Math.max(0, Math.min(mid - 1, w.x + w.w) - w.x), r = Math.max(0, w.x + w.w - Math.max(mid + 1, w.x)); s += (Math.min(r, w.w) - Math.min(l, w.w)) * w.h; }
        return s > 1.5;
    }
    // Посередине что-то стоит, часы например: сцене надо отойти
    readonly property bool aside: Widgets.shown && Widgets.saved.some(w => w.x < Widgets.cols / 2 - 0.5 && w.x + w.w > Widgets.cols / 2 + 0.5)
    // Картинка под живыми обоями и вместо них
    readonly property string still: kind === "dots" ? "" : kind === "theme" ? "theme:" + scene + ":" + paint + (left ? ":left" : "") : path !== "" ? path : kind === "engine" ? Engine.info(Settings.v.wall_engineId)?.preview ?? "" : ""
    property var live: ({})          // экран -> живая сцена, с неё берёт кадр копия фона в обзоре
    function url(p) { return p && !p.startsWith("theme:") ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""; }
    function name(p) { return p.split("/").pop().replace(/\.\w+$/, "").replace(/[_-]+/g, " "); }
    function set(id, x, y) {
        const k = id.slice(0, id.indexOf(":")), v = id.slice(k.length + 1); origin = x === undefined ? Qt.point(-1, -1) : Qt.point(x, y);
        if (k === "theme" && v) Settings.set("scene.kind", v); else if (k === "image") Settings.set("wall.path", v); else if (k === "engine") Settings.set("wall.engineId", v); Settings.set("wall.kind", k);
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
