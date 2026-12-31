pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.core

// Служба уведомлений. Держать её может одна оболочка, поэтому включается, только когда мы главные.
Singleton {
    id: root
    property var list: []                                            // от новых к старым
    readonly property var popups: list.filter(n => n.popup)
    readonly property int count: list.length
    readonly property int unread: list.filter(n => !n.seen).length
    readonly property bool dnd: Settings.v.notif_dnd
    readonly property var groups: {                                  // по программам, свежие выше
        const out = [], by = {};
        list.forEach(n => { if (n.closing) return; if (!by[n.app]) out.push(by[n.app] = { id: n.app, app: n.app, icon: n.icon, items: [] }); by[n.app].items.push(n); });
        return out;
    }
    signal arrived(var n)

    component Entry: QtObject {
        property string id
        property string app
        property string icon
        property string image
        property string desk                 // ярлык программы, если она его назвала
        property string file                 // что открыть по щелчку: так приходит готовая запись экрана
        property int pid: 0                  // кто прислал, после перезапуска неизвестно
        property string title
        property string body
        property real time
        property bool urgent
        property bool popup
        property bool seen
        property bool closing: false
        property int turn: 0                 // сколько раз программа его меняла, пока оно на экране
        property int life: 0                 // мс, 0: висит, пока не закроют
        property var ref: null               // живое уведомление, после перезапуска его нет
        readonly property var actions: ref ? ref.actions.filter(a => a.identifier !== "default" && a.text) : []
    }
    Component { id: maker; Entry {} }

    function _icon(n) {
        const i = (n.appIcon || "").replace("image://icon/", "");
        if (i.startsWith("/") || i.startsWith("file:")) return i.startsWith("/") ? "file://" + i : i;
        return (i && Quickshell.iconPath(i, true)) || Hypr.iconFor(n.desktopEntry || n.appName) || "";
    }
    // Картинка: файл из image-path приходит как image://icon//путь, это не значок
    function _fill(e, n) {
        const pic = n.image || "", asIcon = pic.startsWith("image://icon/"), named = asIcon ? pic.slice(13) : "", path = named.startsWith("file://") ? named : named.startsWith("/") ? "file://" + named.split("/").map(encodeURIComponent).join("/") : "";
        e.app = n.appName || L.t("Система"); e.icon = _icon(n) || (asIcon && !path ? Quickshell.iconPath(named, true) : ""); e.image = asIcon ? path : pic;
        if (path && (n.appIcon || "").replace("image://icon/", "").replace("file://", "") === named.replace("file://", "")) e.image = "";      // одна и та же картинка дважды ни к чему
        e.title = n.summary || n.appName; e.body = n.body || ""; e.time = Date.now(); e.ref = n; e.desk = n.desktopEntry || ""; e.pid = Number(n.hints?.["sender-pid"]) || 0; e.file = String(n.hints?.["x-tacto-file"] ?? "");
        e.urgent = n.urgency === NotificationUrgency.Critical;
        e.life = e.urgent ? 0 : n.expireTimeout > 0 ? Math.max(2000, n.expireTimeout) : Settings.v.notif_time * 1000;
    }
    // В игре решает «Уведомления в игре». «Только важные» это прежнее поведение: обычные придерживает пауза
    readonly property string game: Games.found ? Settings.v.notif_game : "urgent"
    function _lets(e) {
        const calm = !dnd && !Focus.quiet && Ctl.panel !== "quick";
        if (game === "urgent") return e.urgent ? Perf.notifs !== "none" : calm && Perf.notifs === "all";
        return game !== "none" && (e.urgent || calm && (game === "all" || Settings.v.notif_gameApps.includes(e.app)));
    }
    function _show(e) {
        const show = _lets(e);
        e.popup = show; e.seen = false; list = [e].concat(list.filter(x => x !== e)).slice(0, Settings.v.notif_keep);
        const vis = list.filter(x => x.popup && !x.urgent); if (vis.length > Settings.v.notif_max) vis.slice(Settings.v.notif_max).forEach(x => x.popup = false);
        if (show) { if (Settings.v.sfx_notify) Sfx.play("notify"); arrived(e); }
        list = list.slice(); save.restart();
    }
    function _add(n) {
        n.tracked = true;
        const e = maker.createObject(root, { id: String(n.id) + "-" + Date.now() }); _fill(e, n);
        n.closed.connect(() => { if (e && e.ref === n) { e.ref = null; if (e.image.startsWith("image://")) e.image = ""; if (n.transient) root.remove(e); } });
        // Программа заменила своё уведомление: Quickshell меняет поля у того же самого, нового не присылает
        const news = () => { if (!e || e.ref !== n || root._news.includes(e)) return; root._news.push(e); Qt.callLater(root._renew); };
        [n.summaryChanged, n.bodyChanged, n.imageChanged, n.appIconChanged, n.actionsChanged, n.urgencyChanged, n.expireTimeoutChanged].forEach(s => s.connect(news));
        _show(e);
    }
    property var _news: []
    // Поменялись одни числа (ход загрузки): правим на месте. Поменялись слова: это новость, показываем заново
    function _renew() {
        const l = _news; _news = [];
        l.forEach(e => {
            if (!e?.ref || !list.includes(e)) return;
            const words = () => (e.title + "\n" + e.body).replace(/\d+/g, ""), was = words(); _fill(e, e.ref);
            if (e.popup) e.turn++; else if (words() !== was) _show(e);
            list = list.slice(); save.restart();
        });
    }
    // Разметку не показываем, но «x<5 и y>3» это текст
    function plain(s) { return (s || "").replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(?:b|i|u|s|a|p|img|span|font|strong|em|small|big|sub|sup|tt|code)(?:\s[^<>]*)?\/?>/gi, ""); }
    function hide(e) { if (!e || !e.popup) return; e.popup = false; list = list.slice(); }
    function remove(e) { if (!e) return; e.popup = false; const r = e.ref; e.ref = null; if (r) r.dismiss(); list = list.filter(x => x !== e); save.restart(); e.destroy(5000); }
    function clear(app) { list.filter(e => !app || e.app === app).forEach(e => remove(e)); }
    function open(e) {                       // щелчок по уведомлению: действие по умолчанию и окно программы
        if (e.file) { Env.run(["xdg-open", Env.expand(e.file)]); Ctl.close(); remove(e); return; }
        const a = e.ref ? e.ref.actions.find(x => x.identifier === "default") : null;
        if (a) a.invoke(); _go(e, !a); remove(e);
    }
    // Кнопки, после которых человек остаётся, где был: «прочитано», «позже», «закрыть»
    readonly property var quiet: /\b(mark|mute|dismiss|close|snooze|later|skip|decline|ignore|cancel|delete|archive|copy)|прочит|заглуш|без звука|закры|закри|позже|пізніше|отлож|отклон|відхил|отмен|скас|пропуст|удал|видал|архив|копир|копію|przeczyt|wycisz|zamknij|później|odrzu|anuluj|usuń|kopiuj|已读|静音|关闭|稍后|拒绝|取消|删除|复制/i
    // Программа сама своё окно вперёд не выведет: Hyprland его только помечает (focus_on_activate), поэтому переходим к нему мы.
    // Окон несколько: чуть ждём, какое она пометит. Окна нет и просить некого: запускаем программу
    property var _wait: null
    function _go(e, alone) {
        const names = [e.desk, e.app, e.icon.startsWith("image://icon/") ? e.icon.slice(13) : ""], w = Hypr.appWindow(names, e.pid), cls = w?.lastIpcObject.class ?? "";
        Ctl.close(); const many = w && Hypr.windows.filter(t => t.lastIpcObject?.class === cls).length > 1;
        if (w && (alone || !many)) Hypr.focusWindow(w);
        else if (!w && alone) { const d = names.map(n => n ? DesktopEntries.byId(n.replace(/\.desktop$/, "")) ?? DesktopEntries.byId(n) ?? DesktopEntries.heuristicLookup(n) : null).find(x => x && !x.noDisplay); if (!d) return; if (Env.sandbox) console.info("запуск", d.id); else Launch.start(d); return; }
        _wait = { cls: cls, w: many && !alone ? w : null }; land.interval = many ? 350 : 1500; land.restart();
    }
    Timer { id: land; onTriggered: { const w = root._wait?.w; root._wait = null; if (w) Hypr.focusWindow(w); } }
    Connections {
        target: root._wait ? Hyprland : null
        function onRawEvent(ev) {
            const mine = c => !root._wait.cls || c === root._wait.cls;
            if (ev.name === "urgent") { const t = Hypr.windows.find(x => x.address.replace(/^0x/, "") === ev.data.replace(/^0x/, "")); if (t && mine(t.lastIpcObject?.class)) { land.stop(); root._wait = null; Hypr.focusWindow(t); } }
            else if (ev.name === "openwindow" && mine(ev.data.split(",")[2])) { land.stop(); root._wait = null; }        // новое окно и так получит клавиатуру
        }
    }
    function act(e, a) { const stay = quiet.test(a.identifier + " " + a.text); a.invoke(); if (!stay) _go(e, false); if (!e.ref || !e.ref.resident) remove(e); }
    function seen() { let c = false; list.forEach(n => { if (!n.seen) { n.seen = true; c = true; } }); if (c) list = list.slice(); }

    LazyLoader { active: Env.main; NotificationServer { keepOnReload: true; bodySupported: true; bodyMarkupSupported: false; imageSupported: true; actionsSupported: true; persistenceSupported: true; onNotification: n => root._add(n) } }
    FileView {
        id: file
        path: Env.stateDir + "/notifs.json"; printErrors: false; blockLoading: true
        onLoaded: { try { const a = JSON.parse(text()); root.list = root.list.concat(a.map(o => maker.createObject(root, Object.assign({ seen: true, popup: false }, o)))); } catch (e) {} }
    }
    Timer { id: save; interval: 800; onTriggered: file.setText(JSON.stringify(root.list.map(n => ({ id: n.id, app: n.app, icon: n.icon, image: n.image.startsWith("image://") ? "" : n.image, title: n.title, body: n.body, time: n.time, urgent: n.urgent, desk: n.desk, file: n.file })))) }
}
