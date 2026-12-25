pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Живые обои. Служба движка работает, только пока они выбраны. Упала: сразу картинка, два перезапуска, потом сообщение.
Singleton {
    id: root
    readonly property string home: Quickshell.env("TACTO_ENGINE_DIR") || Env.configDir + "/engine"
    readonly property string script: Env.shellDir + "/scripts/engine.py"
    readonly property string steam: Env.expand(Settings.v.wall_engineLibrary)
    property bool looked: false      // уже искали движок
    property bool found: false
    property bool plugin: false
    property bool failed: false
    property int crashes: 0
    property string state: ""        // что сказать человеку, пусто: всё хорошо
    property bool showing: false     // обои на экране, картинку можно убрать
    property string shown: ""
    property string wid: ""
    property int pid: 0
    property var items: []
    property bool loading: false
    readonly property string dir: Settings.v.wall_engineId
    readonly property bool want: Settings.v.wall_kind === "engine" && dir !== "" && found && !failed && Perf.wall !== "still"
    readonly property bool hold: Perf.wall === "stop" || Ctl.locked || Perf.paused || Perf.woken < 3 || Games.covered
    property int fps: 60
    readonly property string conf: [fps, Settings.v.wall_engineVolume, Settings.v.wall_engineMouse, steam].join("|")
    property string _conf: ""
    property bool _mine: false       // останавливаем сами, это не падение

    Component.onCompleted: { rate(); find.running = true; }
    Connections { target: Perf; function onWallChanged() { root.rate(); } }
    function rate() { if (Perf.wall === "60" || Perf.wall === "30") fps = Number(Perf.wall); }
    onWantChanged: { if (!want) { showing = false; shown = ""; } later.interval = want ? 60 : 900; later.restart(); }
    onConfChanged: if (want) { later.interval = 900; later.restart(); }
    onDirChanged: { failed = false; crashes = 0; if (want) { later.interval = 60; later.restart(); } }
    onHoldChanged: _hold()
    // Именно stop и start: после pause и resume сцены не оживают. Последний кадр остаётся на экране, рисовальщик выгружается
    // и отдаёт видеопамять игре, возврат занимает около секунды
    property real _woke: 0
    function _hold() { if (!showing) return; if (!hold) _woke = Date.now(); ctl([hold ? "stop" : "start"]); }
    // Когда окно на весь экран закрывают, обои под ним замирают. Один экран продолжает сам (hold), при нескольких их надо подтолкнуть
    Connections { target: Games; function onVeiledChanged() { if (!Games.veiled) nudge.restart(); } }
    Timer { id: nudge; interval: 400; onTriggered: if (root.showing && !root.hold && Date.now() - root._woke > 1500) root.ctl(["nudge"]) }
    function ctl(args) { Quickshell.execDetached([script, "ctl", home].concat(args)); }
    function retry() { failed = false; crashes = 0; state = ""; find.running = true; later.restart(); }

    Timer { id: later; onTriggered: root.sync() }
    function sync() {
        if (!want) { if (service.running) { _mine = true; service.running = false; } return; }
        if (service.running && _conf !== conf) { showing = false; shown = ""; _mine = true; service.running = false; return; }   // запустится заново из onExited
        if (!service.running) { _conf = conf; service.command = [script, "run", home, steam, String(fps), String(Settings.v.wall_engineVolume), Settings.v.wall_engineMouse ? "1" : "0"]; service.running = true; }
        if (shown !== dir) { if (!state) state = L.t("Запускаю"); show.exec([script, "apply", home, dir, JSON.stringify(sent(dir))]); }
    }
    Process { id: find; command: [root.script, "find", root.home]; stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text); root.found = j.bin !== ""; root.plugin = j.plugin; } catch (e) {} root.looked = true; } } }
    Process {
        id: service
        stdout: SplitParser { onRead: l => root.heard(l) }
        stderr: SplitParser { onRead: l => root.heard(l) }
        onExited: code => { const mine = root._mine; root._mine = false; if (mine) { if (root.want) { again.interval = 150; again.restart(); } } else if (root.want) root.crash(L.t("Движок закрылся")); }
    }
    function heard(l) {
        if (/evicting/.test(l) && showing && Date.now() - _at > 1500) { crash(L.t("Обои остановились")); return; }
        if (/ERROR|panick/.test(l)) _err = l.slice(0, 200);
    }
    property string _err: ""
    property real _at: 0
    Timer { id: again; interval: 200; onTriggered: root.sync() }
    Timer { id: calm; interval: 120000; onTriggered: root.crashes = 0 }
    function crash(why) {
        showing = false; shown = ""; crashes++; calm.stop(); console.warn("живые обои:", why, _err);
        if (crashes <= 2) { state = why + L.t(", запускаю снова"); again.interval = crashes * 1200; again.restart(); }
        else { failed = true; state = why + L.t(". Пока показываю картинку."); Env.run(["notify-send", "-a", L.t("Обои"), "-i", "preferences-desktop-wallpaper", L.t("Живые обои не работают"), why + L.t(" три раза подряд. На экране обычная картинка.")]); }
    }
    Process {
        id: show
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim() || !root.want) return; let j; try { j = JSON.parse(text); } catch (e) { return; }
                root._at = Date.now();
                if (j.ok) { root.wid = j.id; root.pid = j.pid; root.shown = root.dir; root.showing = true; root.state = ""; calm.restart(); root._hold(); }
                else { root.showing = false; root.state = L.t(j.error); }
            }
        }
    }

    // Список обоев
    function scan() { loading = true; lister.exec([script, "list", steam]); }
    Process { id: lister; stdout: StdioCollector { onStreamFinished: { try { root.items = JSON.parse(text); } catch (e) {} root.loading = false; } } }
    function info(d) { return items.find(i => i.dir === d) ?? null; }
    function usable(i) { return ["scene", "video", "web"].includes(i.type); }

    // Свойства выбранных обоев
    property var props: []
    property string propsOf: ""
    function readProps(d) { if (propsOf === d) return; propsOf = d; props = []; if (d) reader.exec([script, "props", steam, d, L.lang]); }
    Process { id: reader; stdout: StdioCollector { onStreamFinished: { try { root.props = JSON.parse(text); } catch (e) {} } } }
    readonly property var mine: Settings.v.wall_engineProps[dir] ?? {}
    function value(k) { const p = props.find(x => x.k === k); return mine[k] !== undefined ? mine[k] : p?.d; }
    function raw(v) { if (typeof v === "string" && /^#[0-9a-f]{6}$/i.test(v)) return [1, 3, 5].map(i => (parseInt(v.substr(i, 2), 16) / 255).toFixed(4)).join(" "); return String(v); }
    function sent(d) { const o = {}, m = Settings.v.wall_engineProps[d] ?? {}; for (const k in m) o[k] = raw(m[k]); return o; }
    function setProp(k, v) { const all = Object.assign({}, Settings.v.wall_engineProps), m = Object.assign({}, all[dir]); m[k] = v; all[dir] = m; Settings.set("wall.engineProps", all); _queue[k] = v; push.start(); }
    function resetProps() { const all = Object.assign({}, Settings.v.wall_engineProps); Object.keys(all[dir] ?? {}).forEach(k => { if (showing) ctl(["property", "reset", wid, k]); }); delete all[dir]; Settings.set("wall.engineProps", all); }
    property var _queue: ({})
    Timer { id: push; interval: 90; onTriggered: { const q = root._queue; root._queue = {}; if (root.showing) for (const k in q) root.ctl(["property", "set", root.wid, k, root.raw(q[k])]); } }
    // Условие показа свойства: «имя.value == что-то», связки && и ||. Непонятное условие не прячет строку.
    function visible(cond) {
        if (!cond) return true;
        return cond.split("||").some(a => a.split("&&").every(t => {
            const m = t.trim().replace(/^\(+|\)+$/g, "").match(/^(!?)\s*([\w-]+)\.value\s*(?:(===?|!==?|>=?|<=?)\s*(.+))?$/); if (!m) return true;
            const v = value(m[2]); if (v === undefined) return true; if (!m[3]) return m[1] ? !v || v === "false" : !!v && v !== "false";
            const w = m[4].trim().replace(/^['"]|['"]$/g, ""), eq = String(v) === w || Number(v) === Number(w); return m[3][0] === "=" ? eq : m[3][0] === "!" ? !eq : m[3] === ">" ? v > Number(w) : m[3] === "<" ? v < Number(w) : m[3] === ">=" ? v >= Number(w) : v <= Number(w);
        }));
    }
}
