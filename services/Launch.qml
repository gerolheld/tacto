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

    function _boost(id) { const u = usage[id]; if (!u || !Settings.v.launcher_recent) return 0; const days = (Date.now() - u[1]) / 86400000; return Math.min(24, Math.log(u[0] + 1) * 7) / (1 + days / 14); }
    function used(id) { const u = Object.assign({}, usage), o = u[id] || [0, 0]; u[id] = [o[0] + 1, Date.now()]; usage = u; file.setText(JSON.stringify(u)); }
    function start(e) { used(e.id); if (uwsm) Quickshell.execDetached(["uwsm", "app", "--", e.id + ".desktop"]); else e.execute(); }
    // Первый поиск значков по темам идёт с диска. Делаем его заранее, по одному, чтобы лаунчер открылся без задержки
    property bool warm: false        // включает shell.qml вскоре после старта
    property int _warm: 0
    Timer { interval: 60; repeat: true; running: root.warm && root._warm < root.apps.length; onTriggered: { const e = root.apps[root._warm++]?.e; if (e?.icon) Quickshell.iconPath(e.icon, true); } }
    function _app(e, s) { return { id: "app:" + e.id, kind: L.t("Программа"), title: e.name, sub: e.genericName || e.comment || "", image: e.icon ? Quickshell.iconPath(e.icon, true) : "", icon: "apps", s: s, run: () => start(e), acts: e.actions || [] }; }
    function cmd(id, title, sub, icon, words, run, keep) { return { id: "cmd:" + id, kind: L.t("Команда"), title: title, sub: sub, icon: icon, image: "", keep: !!keep, words: Fuzzy.norm(words), run: run }; }

    readonly property var commands: {
        const c = [
            cmd("mode", Theme.dark ? L.t("Светлая тема") : L.t("Тёмная тема"), L.t("Сменить тему"), Theme.dark ? "sun" : "moon", L.t("тема светлая темная theme dark light"), () => Settings.set("look.mode", Theme.dark ? "light" : "dark"), true),
            cmd("wallnext", L.t("Следующие обои"), L.t("Сменить фон"), "image", L.t("обои фон wallpaper"), () => Ctl.nextWallpaper(), true),
            cmd("wall", L.t("Выбрать обои"), L.t("Галерея"), "image", L.t("обои фон галерея wallpaper"), () => Ctl.openSettings("wall")),
            cmd("widgets", L.t("Расставить виджеты"), L.t("Рабочий стол"), "widgets", L.t("виджеты рабочий стол widgets"), () => Ctl.editWidgets = true),
            cmd("bar", L.t("Переставить панель"), L.t("Место, порядок, облик"), "sidebar", L.t("панель перенести переставить модули bar"), () => Ctl.editBar = true),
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
    function find(q) {
        q = q.trim();
        if (q.startsWith(prefix)) {
            const w = q.slice(prefix.length).trim();
            const l = commands.map((c, i) => Object.assign({}, c, { s: (w ? Fuzzy.score(w, [[Fuzzy.norm(c.title), 1], [c.words, 0.9]]) : 50) - i * 0.001 })).filter(c => c.s > 25).sort((a, b) => b.s - a.s);
            if (w && !(l.length && l[0].s > 70)) l.push({ id: "sh", kind: L.t("Терминал"), title: w, sub: L.t("Выполнить как команду"), icon: "terminal", image: "", s: 0, run: () => Env.run(["sh", "-c", w]) });
            return l;
        }
        if (!q) return apps.map(a => _app(a.e, _boost(a.e.id))).sort((a, b) => b.s - a.s || a.title.localeCompare(b.title)).slice(0, 40);
        let out = [];
        const calc = Settings.v.launcher_calc ? Calc.solve(q) : null;
        if (calc) out.push({ id: "calc", kind: L.t("Скопировать"), title: calc.text, sub: L.t(calc.note), icon: "calc", image: "", s: 1000, calc: true, run: () => Quickshell.clipboardText = calc.value });
        apps.forEach(a => { const s = Fuzzy.score(q, a.f); if (s > 18) out.push(_app(a.e, s + _boost(a.e.id))); });
        Hyprland.toplevels.values.forEach(t => { const c = t.lastIpcObject?.class || "", s = Fuzzy.score(q, [[Fuzzy.norm(t.title), 0.8], [Fuzzy.norm(Hypr.nameFor(c)), 0.85]]); if (s > 40) out.push({ id: "win:" + t.address, kind: L.t("Окно"), title: t.title, sub: L.t("Перейти, стол ") + (t.workspace?.name ?? ""), icon: "window", image: Hypr.iconFor(c), s: s, run: () => Hypr.focusWindow(t) }); });
        if (q.length > 1) commands.forEach(c => { const s = Fuzzy.score(q, [[Fuzzy.norm(c.title), 0.75], [c.words, 0.7]]); if (s > 40) out.push(Object.assign({}, c, { s: s })); });
        if (q.length > 2) Schema.search(q, L.t).slice(0, 6).forEach((h, i) => out.push({ id: "set:" + h.page + h.k + h.n, kind: L.t("Настройка"), title: h.n, sub: h.sub, icon: "settings", image: "", s: 38 - i, run: () => Ctl.openSettings(h.page, h.k) }));
        return out.sort((a, b) => b.s - a.s).slice(0, 40);
    }
}
