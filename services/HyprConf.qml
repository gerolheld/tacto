pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Настройки Hyprland: свой файл ~/.config/tacto/hypr.lua и те же значения на лету.
// Профиль накладывается поверх. Перед наложением запоминается то, что стояло на самом деле,
// и потом возвращается именно оно, вместе с тем, что пользователь менял руками.
Singleton {
    id: root
    readonly property string path: Env.configDir + "/hypr.lua"
    readonly property var v: Settings.v
    readonly property var st: Style.data.hypr
    property string status: Env.main ? "" : L.t("Заработает после перехода на tacto: сейчас окнами управляет прежний конфиг")

    // ключ Hyprland -> значение Lua по настройкам пользователя
    readonly property var base: {
        const o = Object.assign({}, _all), _ = Settings.revision;
        for (const k in o) if (k.startsWith("scrolling.") && v.win_layout !== "scrolling" || v.win_own && /^(general|decoration|animations|scrolling)\./.test(k) || k in _keys && v.win_leave.includes(_keys[k]) && !Settings.isUser(_keys[k])) delete o[k];
        return o;
    }
    // Чего в настройках не выразить (своя раскладка из плагина, особый режим фокуса), то при первом запуске попадает в win.leave
    readonly property var _keys: ({ "general.layout": "win.layout", "scrolling.column_width": "win.layout", "scrolling.focus_fit_method": "win.layout", "animations.enabled": "win.anim", "input.sensitivity": "input.sensitivity", "input.accel_profile": "input.accel", "input.natural_scroll": "input.natural",
        "input.follow_mouse": "input.follow", "input.repeat_rate": "input.repeatRate", "input.repeat_delay": "input.repeatDelay", "input.numlock_by_default": "input.numlock" })
    readonly property var _all: ({
        "general.gaps_in": String(v.win_gapsIn), "general.gaps_out": String(v.win_gapsOut), "general.border_size": String(v.win_border),
        "general.col.active_border": _col(st.active), "general.col.inactive_border": _col(st.inactive), "general.layout": "'" + v.win_layout + "'",
        "scrolling.column_width": v.tape_width, "scrolling.focus_fit_method": v.tape_center ? "0" : "1",
        "decoration.rounding": String(v.win_rounding), "decoration.active_opacity": _n(v.win_activeOpacity), "decoration.inactive_opacity": _n(v.win_inactiveOpacity),
        "decoration.blur.enabled": String(v.win_blur), "decoration.blur.size": String(v.win_blurSize), "decoration.blur.passes": String(v.win_blurPasses),
        "decoration.shadow.enabled": String(v.win_shadow), "animations.enabled": String(v.win_anim),
        "input.sensitivity": _n(v.input_sensitivity), "input.accel_profile": "'" + v.input_accel + "'", "input.natural_scroll": String(v.input_natural),
        "input.follow_mouse": v.input_follow ? "1" : "0", "input.repeat_rate": String(v.input_repeatRate), "input.repeat_delay": String(v.input_repeatDelay), "input.numlock_by_default": String(v.input_numlock),
        "binds.workspace_back_and_forth": String(v.desks_back), "binds.scroll_event_delay": "90", "animations.workspace_wraparound": String(v.desks_loop)
    })
    readonly property color rimOn: st.active
    readonly property color rimOff: st.inactive
    // что накладывает профиль
    readonly property var over: {
        const o = {};
        if (Perf.winFx === "none") { o["animations.enabled"] = "false"; o["decoration.blur.enabled"] = "false"; o["decoration.shadow.enabled"] = "false"; }
        else if (Perf.winFx === "light") { o["decoration.blur.passes"] = "1"; o["decoration.shadow.enabled"] = "false"; }
        if (Perf.gaps === "no") { o["general.gaps_in"] = "0"; o["general.gaps_out"] = "0"; o["decoration.rounding"] = "0"; }
        return o;
    }
    // Постоянные столы: пустые не исчезают, поэтому их можно листать. Правило одно на стол, новое заменяет прежнее.
    // tacto_desks помнит, сколько правил уже написано: столов стало меньше, и лишние перестают быть постоянными. Окна на них остаются.
    // В песочнице два экрана, столы держим на том, который проверяем. В окне просмотра экран один, его называет TACTO_SCREEN.
    readonly property string desks: "tacto_desks = math.max(tacto_desks or 10, " + v.bar_wsCount + ") for i = 1, tacto_desks do hl.workspace_rule({ workspace = tostring(i), " + (Env.sandbox ? "monitor = '" + (Quickshell.env("TACTO_SCREEN") || "tacto-test") + "', " : "") + "persistent = i <= " + v.bar_wsCount + " }) end"
    property string _desks: ""
    // Листание столов: как едет экран и что делать на краю. Порядок столов знает hypr/spaces.lua
    readonly property bool deskVert: v.desks_way === "auto" ? Place.vert : v.desks_way === "vert"
    readonly property string turn: "if tacto_spaces then tacto_spaces.set({ count = " + v.bar_wsCount + ", loop = " + v.desks_loop + ", skip = " + v.desks_skip + ", wrap = " + v.tape_loop + ", wheel = " + (v.desks_wheel === "down" ? 1 : -1) + ", vert = " + deskVert + ", bounce = " + (!v.win_own && v.win_anim && v.motion_on && !v.motion_reduced) + " }) end" + (v.win_own ? "" : "; " + _dress)
    readonly property string mini: "if tacto_mini then tacto_mini.set({ size = " + _n(v.mini_size / 100) + ", corner = '" + v.mini_corner + "', hush = " + v.mini_hush + " }) end"
    property string _mini: ""
    function _list(l) { return "{ " + Array.from(l).map(s => "'" + String(s).replace(/[\\']/g, "\\$&").replace(/\n/g, " ") + "'").join(", ") + " }"; }
    readonly property string play: "if tacto_game then tacto_game.set({ on = " + v.game_desk + ", show = " + v.game_deskShow + ", full = " + v.game_deskFull + ", tear = " + v.game_tear + ", apps = " + _list(v.perf_apps) + ", nots = " + _list(v.perf_notGames) + " }) end"
    property string _play: ""
    onPlayChanged: soon.restart()
    readonly property string _dress: {
        const look = v.motion_reduced && v.desks_look !== "none" ? "fade" : v.desks_look, s = v.desks_speed * (v.motion_reduced ? 1.8 : 1), k = 210 * s * s, side = look === "slide" || look === "mix", bouncy = v.desks_spring && side && !v.motion_reduced;
        const style = look === "slide" ? (deskVert ? "slidevert" : "slide") : look === "mix" ? (deskVert ? "slidefadevert 30%" : "slidefade 30%") : "fade";
        return "hl.curve('tactoDesk', { type = 'bezier', points = { { 0.22, 1 }, { 0.36, 1 } } }); hl.curve('tactoDeskSpring', { type = 'spring', mass = 1, stiffness = " + _n(k) + ", dampening = " + _n(2 * 0.8 * Math.sqrt(k)) + " }); "
            + "local o = { leaf = 'workspaces', enabled = " + (v.motion_on && look !== "none") + ", speed = " + _n(4.2 / s) + ", " + (bouncy ? "spring = 'tactoDeskSpring'" : "bezier = 'tactoDesk'") + ", style = '" + style + "' }; "
            + "if tacto_spaces then o.side = " + (side && look === "slide") + "; tacto_spaces.dress(o) else hl.animation(o) end";
    }
    property string _turn: ""
    property var _was: ({})      // снимок живых значений под наложением
    property var _live: ({})     // что мы сами выставили последним
    property var _touched: ({})  // изменено в настройках, пока действовало наложение

    function _n(x) { return (Math.round(x * 1000) / 1000).toString(); }
    function _col(c) { const s = String(c).replace("#", ""); return "'rgba(" + (s.length === 8 ? s.slice(2) + s.slice(0, 2) : s + "ff") + ")'"; }
    // { "a.b.c": x } -> вложенная таблица Lua
    function lua(map) {
        const t = {};
        for (const k in map) { const p = k.split("."); let o = t; for (let i = 0; i < p.length - 1; i++) o = o[p[i]] = o[p[i]] || {}; o[p[p.length - 1]] = map[k]; }
        const w = o => "{ " + Object.keys(o).map(k => k + " = " + (typeof o[k] === "object" ? w(o[k]) : o[k])).join(", ") + " }";
        return w(t);
    }
    function _send(map) { if (Env.main && Object.keys(map).length) Hypr.evalLua("hl.config(" + lua(map) + ")"); }

    onBaseChanged: soon.restart()
    onOverChanged: soon.restart()
    onDesksChanged: soon.restart()
    onTurnChanged: soon.restart()
    onMiniChanged: soon.restart()
    readonly property string modes: Display.saved
    onModesChanged: soon.restart()
    Timer { id: soon; interval: 40; onTriggered: { interval = 40; root._sync(); } }
    Connections { target: Env; function onLinkedChanged() { soon.restart(); } }
    readonly property bool cared: Care.done
    onCaredChanged: soon.restart()
    // Вернуть облик из чужого конфига можно только его перечитыванием. После него накладываем своё заново
    readonly property bool own: v.win_own
    onOwnChanged: if (own && Care.done && Env.main) reread.restart()
    Timer { id: reread; interval: 300; onTriggered: { root._live = {}; root._was = {}; root._desks = ""; root._turn = ""; root._mini = ""; root._play = ""; Quickshell.execDetached(["hyprctl", "reload"]); soon.interval = 600; soon.restart(); } }

    Connections { target: Settings; function onPreviewingChanged() { if (!Settings.previewing) soon.restart(); } }

    function _sync() {
        if (Settings.previewing || !Care.done) return;       // пока только смотрят пресет или идёт первый запуск, окна не трогаем
        _write();
        if (!Env.main) return;
        if (_desks !== desks) { _desks = desks; Hypr.evalLua(desks); }
        if (_mini !== mini) { _mini = mini; Hypr.evalLua(mini); }
        if (_play !== play) { _play = play; Hypr.evalLua(play); }
        if (_turn !== turn) { _turn = turn; Hypr.evalLua(turn); }
        const fresh = Object.keys(over).filter(k => !(k in _was));
        if (fresh.length) { snap.keys = fresh; snap.running = false; snap.running = true; return; }
        _apply();
    }
    // Прочитать живые значения перед наложением
    Process {
        id: snap
        property var keys: []
        command: ["hyprctl", "repl", "local r = {} for _, k in ipairs({" + keys.map(k => "'" + k + "'").join(",") + "}) do local v = hl.get_config(k) if type(v) == 'table' then v = '{ top = ' .. v.top .. ', right = ' .. v.right .. ', bottom = ' .. v.bottom .. ', left = ' .. v.left .. ' }' end r[#r + 1] = k .. '=' .. tostring(v) end return table.concat(r, ';')"]
        stdout: StdioCollector {
            onStreamFinished: {
                const w = Object.assign({}, root._was);
                text.trim().split(";").forEach(l => { const i = l.indexOf("="); if (i > 0) w[l.slice(0, i)] = l.slice(i + 1); });
                snap.keys.forEach(k => { if (!(k in w)) w[k] = root._all[k]; });
                root._was = w; root._apply();
            }
        }
    }
    function _apply() {
        const out = {}, live = Object.assign({}, _live), was = Object.assign({}, _was);
        for (const k in Object.assign({}, base, over, _was)) {
            if (k in over) { if (live[k] !== over[k]) out[k] = over[k]; if (k in _seen && k in base && _seen[k] !== base[k]) was[k] = base[k]; }
            else if (k in was) { out[k] = was[k]; delete was[k]; }        // наложение снято: вернуть, как было
            else if (k in base && _seen[k] !== base[k]) out[k] = base[k];             // изменили настройку
        }
        for (const k in out) live[k] = out[k];
        _live = live; _was = was; _seen = Object.assign({}, base);
        _send(out);
    }
    property var _seen: ({})

    function _write() {
        const t = "-- Создаёт tacto из окна настроек. Руками не править: перезапишется.\nhl.config(" + lua(base) + ")\n" + desks + "\n" + turn + "\n" + mini + "\n" + play + "\n" + (Display.saved ? Display.saved + "\n" : "");
        if (file.text() !== t) file.setText(t);
    }
    FileView { id: file; path: root.path; blockLoading: true; atomicWrites: true; printErrors: false }
    Component.onCompleted: soon.restart()
}
