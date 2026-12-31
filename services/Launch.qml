pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "../core/schema.js" as Schema
import "../core/calc.js" as Calc
import "../core/fuzzy.js" as Fuzzy

// Всё, что умеет строка лаунчера: программы, окна, команды, настройки, счёт.
Singleton {
    id: root
    property var usage: ({})         // id -> [раз, когда]
    property bool uwsm: false
    readonly property string prefix: Settings.v.launcher_prefix || ">"
    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({ e: e, f: [[Fuzzy.norm(e.name), 1], [Fuzzy.norm(e.genericName), 0.75], [Fuzzy.norm((e.keywords || []).join(" ")), 0.6], [Fuzzy.norm(e.id), 0.7]] }))
    FileView { id: file; path: Env.stateDir + "/usage.json"; printErrors: false; onLoaded: { try { root.usage = JSON.parse(text()); } catch (e) {} } }
    Process { running: !Env.sandbox; command: ["uwsm", "check", "is-active"]; onExited: code => root.uwsm = code === 0 }

    readonly property string sort: Settings.v.launcher_sort
    readonly property var groups: [["all", "Всё"], ["app", "Программы"], ["win", "Окна"], ["cmd", "Команды"], ["set", "Настройки"]]
    readonly property var heads: ({ app: L.t("Программы"), win: L.t("Окна"), cmd: L.t("Команды"), set: L.t("Настройки"), song: "Spotify" })
    readonly property var caps: ({ app: 8, win: 6, cmd: 5, set: 6, song: 5 })      // сколько строк группы показывать во «Всём»
    // Насколько поднять то, чем пользуются: чаще или недавно, по настройке
    function _boost(id) {
        const u = usage[id]; if (!u || sort === "abc") return 0;
        const days = Math.max(0, Date.now() - u[1]) / 86400000;
        return sort === "recent" ? 24 / (1 + days) : Math.min(24, Math.log(u[0] + 1) * 7) / (1 + days / 14);
    }
    function used(id) { const u = Object.assign({}, usage), o = u[id] || [0, 0]; u[id] = [o[0] + 1, Date.now()]; usage = u; file.setText(JSON.stringify(u)); }
    function start(e) { used(e.id); if (uwsm) Quickshell.execDetached(["uwsm", "app", "--", e.id + ".desktop"]); else e.execute(); }
    // Первый поиск значков по темам идёт с диска. Делаем его заранее, по одному, чтобы лаунчер открылся без задержки
    property bool warm: false        // включает shell.qml вскоре после старта
    property int _warm: 0
    Timer { interval: 60; repeat: true; running: root.warm && root._warm < root.apps.length; onTriggered: { const e = root.apps[root._warm++]?.e; if (e?.icon) Quickshell.iconPath(e.icon, true); } }
    function _app(e, s) { return { id: "app:" + e.id, kind: L.t("Программа"), title: e.name, sub: e.genericName || e.comment || "", image: e.icon ? Quickshell.iconPath(e.icon, true) : "", icon: "apps", s: s, g: "app", app: e.id, more: true, run: () => start(e) }; }
    // Лаунчер отпускает клавиатуру, и Hyprland отдаёт её окну под курсором. Если выбранное лежит под плавающим, называем его ещё раз
    property var _aim: null
    function goTo(t) { _aim = t; Hypr.focusWindow(t); sure.restart(); }
    Timer { id: sure; interval: 200; onTriggered: { const t = root._aim; root._aim = null; if (Hyprland.toplevels.values.includes(t) && Hypr.active !== t) Hypr.focusStill(t); } }
    function _win(t, s) { const c = t.lastIpcObject?.class || ""; return { id: "win:" + t.address, kind: L.t("Окно"), title: t.title || Hypr.nameFor(c), sub: L.t("Перейти: ") + Spaces.title(t.workspace?.name ?? ""), icon: "window", image: Hypr.iconFor(c), s: s, g: "win", more: true, run: () => goTo(t) }; }
    function _set(h, s) { return { id: "set:" + h.id, kind: L.t("Настройка"), title: h.n, sub: h.sub, icon: h.id.startsWith("page:") ? Schema.page(h.page).i : "settings", image: "", s: s, g: "set", more: true, run: () => Ctl.openSettings(h.page, h.k) }; }
    function cmd(id, title, sub, icon, words, run, keep) { return { id: "cmd:" + id, kind: L.t("Команда"), title: title, sub: sub, icon: icon, image: "", g: "cmd", more: true, keep: !!keep, words: Fuzzy.norm(words), f: [[Fuzzy.norm(title), 0.85], [Fuzzy.norm(words), 0.75]], run: run }; }

    readonly property var commands: {
        const c = [
            cmd("mode", Theme.dark ? L.t("Светлая тема") : L.t("Тёмная тема"), L.t("Сменить тему"), Theme.dark ? "sun" : "moon", L.t("тема светлая темная theme dark light"), () => Settings.set("look.mode", Theme.dark ? "light" : "dark"), true),
            cmd("wallnext", L.t("Следующие обои"), L.t("Сменить фон"), "image", L.t("обои фон wallpaper"), () => Ctl.nextWallpaper(), true),
            cmd("wall", L.t("Выбрать обои"), L.t("Галерея"), "image", L.t("обои фон галерея wallpaper"), () => Ctl.openSettings("wall")),
            cmd("widgets", L.t("Расставить виджеты"), L.t("Рабочий стол"), "widgets", L.t("виджеты рабочий стол widgets"), () => Ctl.editWidgets = true),
            cmd("craft", L.t("Собрать свой виджет"), L.t("Рабочий стол"), "brush", L.t("конструктор виджет собрать свой widget craft"), () => Ctl.open("craft", "")),
            cmd("bar", L.t("Переставить панель"), L.t("Место, порядок, облик"), "sidebar", L.t("панель перенести переставить модули bar"), () => Ctl.editBar = true),
            cmd("tape", Tape.on ? L.t("Выключить ленту окон") : L.t("Лента окон"), L.t("Окна в ряд, листаются вбок"), "tiles", L.t("лента окна раскладка вбок scrolling"), () => Tape.toggle()),
            cmd("overview", L.t("Обзор окон"), L.t("Все окна стола"), "window", L.t("обзор окна столы overview"), () => Survey.toggle()),
            cmd("dnd", Settings.v.notif_dnd ? L.t("Вернуть уведомления") : L.t("Не беспокоить"), L.t("Уведомления"), "bellOff", L.t("не беспокоить тихо dnd"), () => Settings.toggle("notif.dnd"), true),
            cmd("shot", L.t("Снимок области"), L.t("Скриншот"), "crop", L.t("снимок скриншот область screenshot"), () => Ctl.shot("area")),
            cmd("shotfull", L.t("Снимок экрана"), L.t("Скриншот"), "display", L.t("снимок скриншот экран screenshot"), () => Ctl.shot("screen")),
            cmd("record", Recorder.on ? L.t("Закончить запись") : L.t("Запись экрана"), Recorder.what, "record", L.t("запись видео record"), () => Recorder.toggle()),
            cmd("clip", L.t("Буфер обмена"), L.t("Что копировал"), "clipboard", L.t("буфер копировать clipboard"), () => Ctl.open("clip")),
            cmd("emoji", L.t("Эмодзи"), L.t("Вставить смайлик"), "emoji", L.t("эмодзи смайлик emoji"), () => Ctl.open("emoji")),
            cmd("lock", L.t("Заблокировать экран"), L.t("Питание"), "lock", L.t("блокировка замок lock"), () => Ctl.locked = true),
            cmd("power", L.t("Выключить или перезагрузить"), L.t("Меню питания"), "power", L.t("выключить перезагрузить сон выйти питание shutdown reboot"), () => Ctl.open("power")),
            cmd("settings", L.t("Настройки"), L.t("Окно настроек"), "settings", L.t("настройки параметры settings"), () => Ctl.openSettings())
        ];
        Presets.list.forEach(p => c.push(cmd("preset:" + p.id, L.t("Пресет «") + p.name + L.t("»"), p.about, "brush", L.t("пресет облик тема preset ") + p.name, () => Presets.apply(p), true)));
        Style.styles.forEach(s => c.push(cmd("style:" + s.id, L.t("Стиль «") + L.t(s.name) + L.t("»"), Settings.v.look_style === s.id ? L.t("Сейчас включён") : L.t("Сменить стиль"), "brush", L.t("стиль style ") + s.name, () => Settings.set("look.style", s.id), true)));
        Bars.builtin.concat(Bars.sets).forEach(s => c.push(cmd("bar:" + s.n, L.t("Панель «") + L.t(s.n) + L.t("»"), L.t("Готовый набор"), "sidebar", L.t("панель набор ") + s.n, () => Bars.use(s.n), true)));
        Schema.profiles.forEach(p => c.push(cmd("perf:" + p[0], L.t("Профиль «") + L.t(p[1]) + L.t("»"), Perf.chosen === p[0] ? L.t("Сейчас включён") : L.t("Производительность"), "gauge", L.t("профиль производительность ") + p[1], () => Settings.set("perf.profile", p[0]), true)));
        return c;
    }
    // Настройки по запросу, без строк, которых при нынешнем облике нет на странице
    function settingsFor(q, strict) { return Schema.search(q, L.t, strict).filter(h => { const it = Schema.get(h.k); return !(it && (it.old && Bars.drawers)); }); }
    // Закреплённое: имена вида app:firefox, cmd:lock, set:look.mode. Чего больше нет, то не показываем, но и не забываем
    readonly property var pins: Settings.v.launcher_pins
    function byId(id) {
        if (id.startsWith("app:")) { const a = apps.find(x => "app:" + x.e.id === id); return a ? _app(a.e, 0) : null; }
        if (id.startsWith("cmd:")) return commands.find(c => c.id === id) ?? null;
        if (id.startsWith("set:")) { const h = Schema.book(L.t).find(x => "set:" + x.id === id); return h ? _set(h, 0) : null; }
        return null;
    }
    function canPin(r) { return !!r && /^(app|cmd|set):/.test(r.id); }
    function pin(id) { const on = !pins.includes(id); Settings.set("launcher.pins", on ? pins.concat([id]) : pins.filter(p => p !== id)); Sfx.play(on ? "drop" : "tick"); }
    // Запустить строку и запомнить это для порядка
    function go(r) { if (r.g === "cmd" || r.g === "set") used(r.id); r.run(); }

    function _head(id, text) { return { id: "#" + id, head: text }; }
    function _sorted() {
        const by = sort === "recent" ? e => usage[e.id]?.[1] ?? 0 : e => _boost(e.id);
        return apps.map(a => _app(a.e, by(a.e))).sort((a, b) => b.s - a.s || a.title.localeCompare(b.title));
    }
    function _windows() { return Hyprland.toplevels.values.filter(t => t.workspace).sort((a, b) => (a.lastIpcObject?.focusHistoryID ?? 99) - (b.lastIpcObject?.focusHistoryID ?? 99)).map(t => _win(t, 0)); }
    // Пустая строка: закреплённое и всё остальное по выбранному порядку
    function _idle(tab, pinned) {
        if (tab === "win") return _windows();
        const top = pinned.map(byId).filter(r => r && (tab === "all" || r.g === tab)).map(r => Object.assign({}, r, { pin: true }));
        const rest = (tab === "cmd" ? commands : tab === "set" ? Schema.pages.map(p => _set({ id: "page:" + p.id, n: L.t(p.n), sub: L.t(p.h), page: p.id, k: "" }, 0)) : _sorted()).filter(r => !pinned.includes(r.id));
        if (!top.length) return rest;
        return [_head("pins", L.t("Закреплённые")), ...top, _head("rest", tab === "cmd" || tab === "set" ? L.t("Остальные") : ({ often: L.t("Частые"), recent: L.t("Недавние"), abc: L.t("По алфавиту") })[sort]), ...rest];
    }
    // rate считает сходство: обычное или с опечатками
    function _match(q, tab, rate, low) {
        const out = [], any = tab === "all";
        if (any || tab === "app") apps.forEach(a => { const s = rate(q, a.f); if (s > low) out.push(_app(a.e, s + _boost(a.e.id))); });
        if (any || tab === "win") Hyprland.toplevels.values.forEach(t => { const s = rate(q, [[Fuzzy.norm(t.title), 0.8], [Fuzzy.norm(Hypr.nameFor(t.lastIpcObject?.class || "")), 0.85]]); if (s > (any ? 40 : low)) out.push(_win(t, s)); });
        if (any && q.length > 1 || tab === "cmd") commands.forEach(c => { const s = rate(q, c.f); if (s > (any ? 40 : low)) out.push(Object.assign({}, c, { s: s + _boost(c.id) * 0.6 })); });
        return out;
    }
    // Список для строки поиска. Заголовки это строки с head, лучший результат помечен big.
    function list(q, tab, pinned, songs) {
        q = q.trim();
        const sh = q.startsWith(prefix);
        if (sh) { q = q.slice(prefix.length).trim(); tab = "cmd"; }
        if (!q) return _idle(tab, pinned);
        let out = [];
        const any = tab === "all", sets = (strict, k) => { if (any && q.length > 1 || tab === "set") settingsFor(q, strict).slice(0, any ? 12 : 60).forEach(h => out.push(_set(h, h.s * k + _boost("set:" + h.id) * 0.6))); };
        out = _match(q, tab, Fuzzy.score, 18); sets(true, 0.8);
        const calc = any && Settings.v.launcher_calc ? Calc.solve(q) : null;
        if (calc) out.push({ id: "calc", kind: L.t("Скопировать"), title: calc.text, sub: L.t(calc.note), icon: "calc", image: "", s: 1000, g: "calc", calc: true, run: () => Quickshell.clipboardText = calc.value });
        // Хорошего нет: может, опечатка
        if (q.length > 3 && !out.some(r => r.s > 40)) { const seen = new Set(out.map(r => r.id)); out = out.concat(_match(q, tab, Fuzzy.loose, 18).filter(r => !seen.has(r.id))); if (!out.some(r => r.g === "set")) sets(false, 0.8); }
        if (any) out = out.concat(songs);
        out.sort((a, b) => b.s - a.s);
        if (sh && !(out.length && out[0].s > 70)) out.push({ id: "sh", kind: L.t("Терминал"), title: q, sub: L.t("Выполнить как команду"), icon: "terminal", image: "", s: 0, g: "sh", run: () => Env.run(["sh", "-c", q]) });
        if (!out.length) return out;
        out = out.map(r => pins.includes(r.id) ? Object.assign({}, r, { pin: true }) : r);
        out[0] = Object.assign({}, out[0], { big: true });
        if (!any) return out;
        const res = [out[0]], by = {}, order = [];
        out.slice(1).forEach(r => { if (!by[r.g]) { by[r.g] = []; order.push(r.g); } if (by[r.g].length < (caps[r.g] ?? 5)) by[r.g].push(r); });
        order.forEach(g => { if (heads[g]) res.push(_head(g, heads[g])); by[g].forEach(r => res.push(r)); });
        return res;
    }
    // Что ещё можно сделать со строкой: стрелка вправо
    function acts(r) {
        const it = (id, title, icon, run, keep) => ({ id: "act:" + id, title: title, sub: "", icon: icon, image: "", g: "act", keep: !!keep, run: run });
        const out = [_head("acts", r.title)];
        if (r.g === "win") {
            const t = Hyprland.toplevels.values.find(x => "win:" + x.address === r.id); if (!t) return out;
            return out.concat([it("go", L.t("Перейти к окну"), "window", () => goTo(t)), it("here", L.t("Перенести сюда"), "down", () => Hypr.bring(t)), it("close", L.t("Закрыть окно"), "close", () => Hypr.closeWindow(t))]);
        }
        out.push(it("run", r.g === "cmd" ? L.t("Выполнить") : L.t("Открыть"), r.icon, () => go(r), r.keep));
        const e = r.g === "app" ? apps.find(a => a.e.id === r.app)?.e : null;
        (e?.actions ?? []).forEach(a => out.push(it("do:" + a.id, a.name, "right", () => { used(e.id); if (uwsm) Quickshell.execDetached(["uwsm", "app", "--", e.id + ".desktop:" + a.id]); else a.execute(); })));
        out.push(it("pin", pins.includes(r.id) ? L.t("Открепить") : L.t("Закрепить"), "pin", () => pin(r.id), true));
        return out;
    }
}
