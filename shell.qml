//@ pragma AppId tacto
//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import qs.services
import "modules/showcase"
import "modules/bar"
import "modules/settings"
import "modules/notifs"
import "modules/osd"
import "modules/quick"
import "modules/launcher"
import "modules/widgets"
import "modules/dash"
import "modules/wall"
import "modules/clip"
import "modules/emoji"
import "modules/shot"
import "modules/power"
import "modules/lock"
import "modules/island"
import "modules/dock"
import "modules/overview"
import "modules/game"
import "modules/news"
import "modules/craft"
import "core/phys.js" as Phys

ShellRoot {
    settings.watchFiles: true
    Connections { target: Quickshell; function onReloadCompleted() { Quickshell.inhibitReloadPopup(); } }
    Variants { model: Quickshell.screens; Backdrop {} }
    LazyLoader { active: !Bars.drawers; Variants { model: Quickshell.screens; Bar {} } }
    LazyLoader { active: Bars.drawers; Variants { model: Quickshell.screens; Drawers {} } }
    LazyLoader { active: Widgets.shown; Variants { model: Quickshell.screens; Desk {} } }
    LazyLoader { active: Ctl.showcase; Showcase {} }
    LazyLoader { active: Env.sandbox; Pick {} }
    LazyLoader { active: Ctl.settings; SettingsWindow {} }
    // Сменили облик панели: её новое окно легло поверх дока и островка и закрыло от мыши край. Док и островок открываются заново, уже над ней
    Item { id: order; property bool on: true; readonly property bool kind: Bars.drawers; onKindChanged: { on = false; again.restart(); } Timer { id: again; interval: 350; onTriggered: order.on = true } }
    LazyLoader { active: Isle.on && order.on; Island {} }
    LazyLoader { active: Settings.v.dock_on && order.on; Dock {} }
    Variants { model: Quickshell.screens; Overview {} }
    LazyLoader { active: Settings.v.over_corner !== "off" && order.on; Variants { model: Quickshell.screens; Corner {} } }
    Toasts {}
    GameNote {}
    Osd {}
    DeskEdge {}
    QuickPanel {}
    Launcher { id: launcher }
    Dash {}
    ClipPanel {}
    GameBar {}
    Cross {}
    KillHint {}
    NewsPanel {}
    CraftPanel {}
    EmojiPanel {}
    PowerPanel {}
    Shot {}
    Lock {}
    Idle {}
    LazyLoader { active: Display.pending !== ""; ModeConfirm {} }
    // После закрытия панели возвращаем память
    Timer { interval: 4000; running: Ctl.panel === "" && !Ctl.settings; onTriggered: gc() }
    Component.onCompleted: { Power.applied; Bright.available; Care.done; HyprConf.path; Games.want; Notifs.count; AppTheme.key; Battery.has; Helpers.seen; Binds.lua; Focus.quiet; News.version; }

    // Горячие клавиши живут здесь, а не в синглтонах: иначе Quickshell падает при выходе
    component Key: GlobalShortcut { appid: "tacto" }
    Key { name: "dock"; description: "Показать док"; onPressed: Ctl.dock() }
    Key { name: "game"; description: "Игровой оверлей"; onPressed: Gamebar.toggle() }
    Key { name: "record"; description: "Запись экрана"; onPressed: Recorder.toggle() }
    // Одно нажатие Super. На весь экран молчит: игру не узнать наверняка, а лаунчер посреди боя дороже
    // Приходит событием, а не сочетанием: на отпускании клавиши Hyprland передаёт сочетанию только «отпущено»
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "custom" && e.data === "tacto-tap" && !Isle.full && !Ctl.locked) Ctl.toggle("launcher"); } }
    Key { name: "overview"; description: "Обзор окон"; onPressed: Survey.toggle() }
    Key { name: "tape"; description: "Лента окон"; onPressed: Tape.toggle() }
    Key { name: "perf"; description: "Режим производительности"; onPressed: Perf.toggle() }
    Key { name: "island"; description: "Раскрыть островок"; onPressed: Isle.toggle() }
    Key { name: "locks"; description: "Обновить Caps Lock и Num Lock"; onPressed: Hypr.refreshKeys(); onReleased: Hypr.refreshKeys() }
    Key { name: "settings"; description: "Окно настроек"; onPressed: Ctl.toggleSettings() }
    Key { name: "launcher"; description: "Лаунчер"; onPressed: Ctl.toggle("launcher") }
    Key { name: "quick"; description: "Быстрые настройки и уведомления"; onPressed: Ctl.toggle("quick") }
    Key { name: "dash"; description: "Дашборд"; onPressed: Ctl.toggle("dash") }
    Key { name: "clipboard"; description: "Буфер обмена"; onPressed: Ctl.toggle("clip") }
    Key { name: "emoji"; description: "Эмодзи"; onPressed: Ctl.toggle("emoji") }
    Key { name: "power"; description: "Меню питания"; onPressed: Ctl.toggle("power") }
    Key { name: "lock"; description: "Заблокировать экран"; onPressed: Ctl.locked = true }
    Key { name: "shotArea"; description: "Снимок области"; onPressed: Ctl.shot("area") }
    Key { name: "shotScreen"; description: "Снимок экрана"; onPressed: Ctl.shot("screen") }
    Key { name: "wallpaper"; description: "Сменить обои"; onPressed: Ctl.nextWallpaper() }
    Key { name: "playPause"; description: "Пауза плеера"; onPressed: Players.toggle() }
    Key { name: "playNext"; description: "Следующий трек"; onPressed: Players.next() }
    Key { name: "playPrev"; description: "Предыдущий трек"; onPressed: Players.prev() }
    Key { name: "brightUp"; description: "Ярче"; onPressed: Bright.add(Bright.step) }
    Key { name: "brightDown"; description: "Темнее"; onPressed: Bright.add(-Bright.step) }

    Timer { running: true; interval: 2500; onTriggered: { Launch.warm = true; Sfx.wake(); } }
    Timer { running: true; interval: 6000; onTriggered: if (Perf.paused || Ctl.panel) restart(); else launcher.warm() }        // служба лаунчера и значки готовы до первого открытия

    // Замер плавности: qs ipc call tacto probe, подвигать, qs ipc call tacto probed
    FrameAnimation { id: meter; running: false; property var list: []; onTriggered: if (frameTime > 0) list.push(frameTime * 1000) }

    IpcHandler {
        target: "tacto"
        function sounded(): string { return Sfx.played + " " + Sfx.last + " " + Sfx.when; }      // сколько звуков, последний и когда, мс
        function preset(name: string): void { const p = Presets.list.find(x => x.id === name || x.name === name); if (p) Presets.apply(p); }
        function styles(): string { return JSON.stringify(Presets.families.map(f => ({ id: f.id, kinds: f.kinds.map(k => k.id) }))); }
        function style(): string { return Presets.style + " " + Presets.kind; }
        function wall(): string { return Wall.scene + " " + Wall.paint; }
        function presetfile(path: string): void { Presets.load(path); }
        function presetnote(): string { return Presets.note; }
        function music(): string { return Players.has ? Players.active.identity + (Players.playing ? " играет" : " пауза") + " из " + Players.list.length : "нет"; }
        function probe(): void { meter.list = []; meter.start(); }
        function probed(): string {
            meter.stop();
            const l = meter.list.slice(3).sort((a, b) => a - b), n = l.length; if (!n) return L.t("нет кадров");
            const at = k => l[Math.min(n - 1, Math.floor(n * k))].toFixed(1);
            return L.t("кадров ") + n + L.t(", середина ") + at(0.5) + L.t(" мс, 95% ") + at(0.95) + L.t(" мс, 99% ") + at(0.99) + L.t(" мс, хуже всего ") + at(1) + L.t(" мс, дольше 15 мс: ") + l.filter(x => x > 15).length;
        }
        function timer(secs: int): void { Countdown.reset(); Countdown.total = secs; Countdown.left = secs; Countdown.toggle(); }
        function dock(): void { Ctl.dock(); }
        function overview(): void { Survey.toggle(); }
        function desks(): string { return JSON.stringify({ keys: Spaces.keys, shown: Spaces.shown, now: Spaces.current, next: Survey.next }); }
        function plus(): void { if (Survey.open) Survey.goDesk("+"); Survey.hide(); }
        function cut(key: string): void { Survey.cutDesk(key); }
        function lock(): void { if (Env.sandbox) Ctl.locked = true; }      // только в песочнице
        function surveyed(): string { return JSON.stringify({ open: Survey.open, calm: Survey.page ? Survey.page.settled : !Survey.open, view: Survey.view, query: Survey.query, sel: Survey.sel, title: Survey.byAddr(Survey.sel)?.title ?? "", hits: Survey.hits.map(t => t.title), offers: Survey.offers.map(o => o.title), desk: Survey.desk, took: Survey.took, stages: Survey.page?.stacked ?? 0, minis: Survey.page ? Survey.wins.reduce((o, t) => { o[t.address] = Survey.page.miniOf(t); return o; }, {}) : {}, spots: Survey.page?.spots ?? {}, desks: (Survey.page?.keys ?? []).reduce((o, k) => { o[k] = Survey.page.slotOf(k); return o; }, {}) }); }
        function seen(where: string, kind: string): string { return Probe.dump(where, kind); }
        function lookup(q: string): string { return JSON.stringify(Launch.settingsFor(q).slice(0, 40).map(h => ({ n: h.n, page: h.page, k: h.k }))); }
        function perf(): string { Perf.toggle(); return Perf.title; }
        function paused(): string { return (Perf.paused ? L.t("пауза: ") + Perf.gameName : L.t("без паузы")) + L.t(", профиль ") + Perf.title + L.t(", обои ") + (Engine.showing ? Engine.hold ? L.t("стоят") : L.t("идут") : Wall.kind) + L.t(", анимации ") + (Motion.on ? L.t("есть") : L.t("стоят")); }
        function language(): string { return Hypr.layout + " " + Hypr.keymapName; }
        function emoji(q: string): string { return Emoji.find(q).slice(0, 3).map(e => e[0]).join(""); }
        function island(): void { Isle.toggle(); }
        function load(): void { Isle.show("load"); }
        function trouble(kind: string): void { if (Env.sandbox) Load.tell(kind); }      // показать предупреждение, только для проверки
        function news(): string { return JSON.stringify({ version: News.version, from: News.from, seen: News.seen, due: News.due, open: Ctl.panel === "news", lang: News.lang, parts: News.parts.map(p => p.v) }); }
        function minis(): string { return JSON.stringify(Gamebar.minis.map(t => t.title)); }
        function mixer(): string { return JSON.stringify(Audio.apps.map(a => ({ key: a.key, name: a.name, live: a.live, v: Audio.level(a.key), off: Audio.quiet(a.key) }))); }
        function isle(): string { return Isle.state; }
        function isletabs(): string { return Isle.tabs.join(" "); }
        function isleflip(d: int): void { Isle.flip(d); }
        function busy(): string { return [...Phys.busy].filter(s => { try { return s.toString(); } catch (e) { Phys.busy.delete(s); return false; } }).map(s => s.toString() + " " + s.value.toFixed(3) + " → " + Number(s.to).toFixed(3) + " v " + s.velocity.toFixed(3)).join("\n") || L.t("всё спит"); }
        function open(name: string): void { Ctl.open(name); }
        function toggle(name: string): void { Ctl.toggle(name); }
        function close(): void { Ctl.close(); }
        function settings(page: string): void { Ctl.openSettings(page); }
        function bar(): void { Ctl.editBar = !Ctl.editBar; }
        function barspy(screen: string): string { return Bars.spy(screen); }
        function barset(name: string): void { Bars.use(name); }
        function layout(name: string): void { Widgets.apply(name); }
        function craft(wid: string): void { Ctl.open("craft", wid); }
        function craftview(v: string): void { if (Craft.page) Craft.page.view = v; }
        function guests(): string { return JSON.stringify({ ids: Guest.ids, found: Guest.found ? { id: Guest.found.id, name: Guest.found.meta.name, risks: Guest.found.risks.map(r => r[0]) } : null, said: Guest.said, error: Guest.error, fresh: Guest.fresh, gone: Guest.gone?.id ?? "" }); }
        function crafted(): string { const p = Craft.page; return JSON.stringify(p ? { sel: p.sel, l: p.d.l, n: p.d.n, mat: p.mat, size: p.size, past: p.past.length, tries: p.tries.length, said: p.said, wid: p.wid, box: p.now ? p.frame() : null } : null); }
        function crafting(): string { return Craft.asks(); }
        function widgets(): void { Ctl.editWidgets = !Ctl.editWidgets; }
        function showcase(): void { Ctl.showcase = !Ctl.showcase; }
        function get(key: string): string { return JSON.stringify(Settings.value(key)); }
        function set(key: string, json: string): string { let v; try { v = JSON.parse(json); } catch (e) { v = json; } return Settings.set(key, v) ? "ok" : L.t("нет"); }
        function reset(key: string): void { Settings.reset(key); }
        function problems(): string { return JSON.stringify([Settings.problems, Style.problems]); }
        function sounds(): string { return Sfx.played + " " + Sfx.last; }
    }
}
