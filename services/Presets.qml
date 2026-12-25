pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/schema.js" as Schema
import "../core/tint.js" as Tint

// Пресет это весь облик сразу. Файл с данными, без кода: { name, about, set: { ключ настройки: значение } }.
// Расстановку виджетов, закрепления, громкость и прочее личное пресет не трогает.
Singleton {
    id: root
    // Облик: чего нет в пресете, то возвращается к умолчанию стиля, иначе от прежнего облика остаются хвосты
    readonly property var look: ["look.style", "sfx.set", "look.mode", "look.accent", "look.glass", "look.glassDensity", "look.glitch", "look.glitchPal", "look.glitchPower", "look.glitchRate", "look.glitchLife", "look.radius", "look.dotHeads", "look.hardware",
        "bar.clock", "bar.round", "bar.opacity", "bar.lines", "bar.wsLook", "widgets.look", "widgets.life", "widgets.shade", "widgets.opacity",
        "motion.speed", "motion.bounce", "motion.feel", "motion.tilt", "motion.magnet", "motion.ripple",
        "win.gapsIn", "win.gapsOut", "win.rounding", "win.border", "win.activeOpacity", "win.inactiveOpacity", "win.blur", "win.shadow"]
    // Расстановка: меняется, только если пресет прямо это называет
    readonly property var layout: ["bar.side", "bar.hide", "bar.width", "island.on", "dock.size", "dock.zoom", "dock.mono", "widgets.cell", "widgets.gap"]
    readonly property var walls: ["wall.kind", "wall.path", "wall.engineId"]
    // Двигают окна и саму карточку под курсором: при предпросмотре не трогаем
    readonly property var still: ["bar.side", "bar.hide", "bar.width", "win.gapsIn", "win.gapsOut", "win.border", "island.on", "dock.size", "dock.zoom", "widgets.cell", "widgets.gap"].concat(walls)

    readonly property string dir: Env.configDir + "/presets"
    property var builtin: []
    property var own: []
    property string note: ""
    property string downloads: Env.home + "/Downloads"
    Process { running: true; command: ["xdg-user-dir", "DOWNLOAD"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) root.downloads = text.trim() } }
    readonly property var mine: Object.keys(Settings.v.look_presetMine).length ? { id: "mine", name: L.t("Мой прежний"), about: L.t("Облик, который был до первого пресета"), exact: Settings.v.look_presetMine } : null
    readonly property var list: builtin.map(p => Object.assign({}, p, { name: L.t(p.name), about: L.t(p.about) })).concat(mine ? [mine] : [], own.map(p => Object.assign({}, p, { about: L.t(p.about) })))
    readonly property bool canBack: !!Settings.v.look_presetPrev.set
    readonly property string current: { const _ = Settings.revision; if (Settings.previewing) return _last; return list.find(p => _matches(p))?.id ?? ""; }
    property string _last: ""

    function _value(k) { return Settings.value(k); }
    function _matches(p) {
        if (p.exact) return look.every(k => Settings.isUser(k) ? p.exact[k] === _value(k) : p.exact[k] === null || p.exact[k] === undefined);
        return look.every(k => _value(k) === (k in p.set ? p.set[k] : Settings.def(k))) && Object.keys(p.set).every(k => k === "wall.kind" && p.set[k] === "theme" || _value(k) === p.set[k]);
    }
    // Фон темы: свои обои и того, кто живой фон выключил сам, пресет не трогает
    function _spare(k, v) { return k === "wall.kind" && v === "theme" && !Wall.free; }
    // Что пресет сделает: { ключ: значение или null («по умолчанию») }
    function plan(p) {
        if (p.exact) return p.exact;
        const m = {};
        look.forEach(k => m[k] = k in p.set ? p.set[k] : null);
        for (const k in p.set) if (!_spare(k, p.set[k])) m[k] = p.set[k];
        return m;
    }
    function _now(keys) { const m = {}; keys.forEach(k => m[k] = Settings.isUser(k) ? Settings.user[k] : null); return m; }
    function _put(m) { for (const k in m) if (m[k] === null) Settings.reset(k); else Settings.set(k, m[k]); }

    // Расстановку, которую поменял прошлый пресет, возвращаем, если с тех пор её не трогали руками
    function _undo(m) {
        const held = Settings.v.look_presetLayout;
        for (const k in held) if (!(k in m) && _value(k) === held[k].put) m[k] = held[k].was;
        return m;
    }
    function apply(p) {
        leave();
        const m = _undo(Object.assign({}, plan(p))), held = Settings.v.look_presetLayout, next = {};
        if (!mine) Settings.set("look.presetMine", _now(look.concat(layout)));      // самый первый раз: запомнить, как было
        Settings.set("look.presetPrev", { set: _now(Object.keys(m)), held: held });
        if (!p.exact) layout.concat("wall.kind").forEach(k => { if (k in p.set && (k !== "wall.kind" || p.set[k] === "theme" && !_spare(k, p.set[k]))) next[k] = { was: k in held && _value(k) === held[k].put ? held[k].was : _now([k])[k], put: p.set[k] }; });
        Settings.set("look.presetLayout", next);
        _put(m);
    }
    function back() {
        if (!canBack) return;
        const prev = Settings.v.look_presetPrev, now = { set: _now(Object.keys(prev.set)), held: Settings.v.look_presetLayout };
        _put(prev.set);
        Settings.set("look.presetLayout", prev.held);
        Settings.set("look.presetPrev", now);       // ещё раз «назад» вернёт обратно
    }

    // Наведение: смотрим после паузы, уход возвращает как было
    property var _want: null
    function hover(p) { _want = p; off.stop(); on.restart(); }
    function unhover() { on.stop(); off.restart(); }
    function leave() { on.stop(); off.stop(); if (Settings.previewing) Settings.preview({}); }
    Timer {
        id: on
        interval: 350
        onTriggered: {
            if (!Settings.previewing) root._last = root.current;
            const m = root._undo(Object.assign({}, root.plan(root._want))), out = {};
            for (const k in m) if (!root.still.includes(k)) out[k] = m[k];
            Settings.preview(out);
        }
    }
    Timer { id: off; interval: 160; onTriggered: root.leave() }

    // Проверка чужого файла: только известные ключи и допустимые значения
    function clean(o, foreign) {
        if (!o || typeof o !== "object" || !o.set || typeof o.set !== "object") return null;
        const set = {}, bad = [];
        for (const k in o.set) {
            const it = Schema.get(k), known = look.includes(k) || layout.includes(k) || !foreign && walls.includes(k);
            if (!it || !known) { bad.push(k); continue; }
            const c = Schema.coerce(it, o.set[k]);
            if (!c.ok || k === "look.style" && !Style.styles.some(s => s.id === c.v) || k === "look.glass" && !Tint.bases.some(b => b.id === c.v) && !/^#[0-9a-fA-F]{6}$/.test(c.v) || k === "look.glitchPal" && !Tint.hasPair(c.v)) { bad.push(k); continue; }
            set[k] = c.v;
        }
        if (!set["look.style"]) return null;
        const text = (s, n) => String(s ?? "").replace(/[\u0000-\u001f]/g, " ").trim().slice(0, n);
        return { name: text(o.name, 40) || "Без имени", about: text(o.about, 80), set: set, bad: bad };
    }

    // Свои пресеты
    function _file(name) { return (name.toLowerCase().replace(/[^a-zа-яё0-9]+/gi, "-").replace(/^-|-$/g, "") || "preset").slice(0, 40); }
    function _write(path, o) { writer.path = path; writer.setText(JSON.stringify({ name: o.name, about: o.about, set: o.set }, null, 2) + "\n"); reread.restart(); }
    function save(name, withWall) {
        name = name.trim(); if (!name) return;
        const set = { "look.style": Settings.v.look_style };
        look.concat(layout).forEach(k => { if (Settings.isUser(k)) set[k] = _value(k); });
        if (withWall) walls.forEach(k => set[k] = _value(k));
        let id = _file(name); while (own.some(p => p.id === "own:" + id)) id += "-2";
        _write(dir + "/" + id + ".json", { name: name.slice(0, 40), about: withWall ? "Свой, вместе с обоями" : "Свой", set: set });
    }
    function rename(p, name) { name = name.trim(); if (name && p.path) _write(p.path, { name: name.slice(0, 40), about: p.about, set: p.set }); }
    function remove(p) { if (!p.path || !p.path.startsWith(dir + "/")) return; Env.run(["rm", "--", p.path]); reread.restart(); }
    // Поделиться: копия файла в «Загрузки»
    function share(p) {
        const to = (Env.sandbox ? Env.stateDir : downloads) + "/" + _file(p.name) + ".tacto.json";
        _write(to, p.exact ? { name: p.name, about: p.about, set: Object.fromEntries(Object.entries(p.exact).filter(e => e[1] !== null).concat([["look.style", p.exact["look.style"] ?? "nothing"]])) } : p);
        note = L.t("Сохранено: ") + to.replace(Env.home, "~");
    }
    function load(path) { if (!path.trim()) return; note = ""; reader.from = Env.expand(path.trim()); reader.running = true; }
    Process {
        id: reader
        property string from: ""
        command: ["head", "-c", "65536", "--", from]
        stdout: StdioCollector {
            onStreamFinished: {
                let o = null; try { o = JSON.parse(text); } catch (e) {}
                const c = root.clean(o, true);
                if (!c) { root.note = L.t("Это не файл пресета"); return; }
                let id = root._file(c.name); while (root.own.some(p => p.id === "own:" + id)) id += "-2";
                root._write(root.dir + "/" + id + ".json", c);
                root.note = L.t("Добавлен «") + c.name + L.t("»") + (c.bad.length ? L.t(", пропущено настроек: ") + c.bad.length : "");
            }
        }
    }
    FileView { id: writer; printErrors: false; preload: false; atomicWrites: true; blockWrites: true }

    function scan() { files.running = false; files.running = true; }
    Timer { id: reread; interval: 250; onTriggered: root.scan() }
    Connections { target: Style; function onStylesChanged() { root.scan(); } }
    Component.onCompleted: { Quickshell.execDetached(["mkdir", "-p", dir]); Style.rescan(); scan(); }
    Process {
        id: files
        command: ["sh", "-c", "for d in \"$0\" \"$1\"; do for f in \"$d\"/*.json; do [ -f \"$f\" ] && printf '\\001%s\\n' \"$f\" && head -c 65536 \"$f\"; done; done", Env.shellDir + "/presets", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!Style.styles.length) return;
                const b = [], u = [];
                text.split("\u0001").filter(x => x).forEach(x => {
                    if (!x.slice(x.indexOf("\n") + 1).trim()) return;       // чтение оборвала перезагрузка
                    const n = x.indexOf("\n"), path = x.slice(0, n), id = path.split("/").pop().replace(/\.json$/, ""), mineDir = path.startsWith(root.dir + "/");
                    let o = null; try { o = JSON.parse(x.slice(n)); } catch (e) {}
                    const c = root.clean(o, false);
                    if (!c) { console.warn("пресет не читается:", path); return; }
                    if (mineDir) u.push({ id: "own:" + id, name: c.name, about: c.about, set: c.set, path: path });
                    else b.push({ id: id, name: c.name, about: c.about, set: c.set, order: o.order ?? 99 });
                });
                root.builtin = b.sort((a, z) => a.order - z.order); root.own = u;
            }
        }
    }
}
