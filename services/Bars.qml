pragma Singleton
import QtQuick
import Quickshell
import qs.core
import "../core/schema.js" as Schema

// Состав панели: порядок модулей, части панели, сцепки, сохранённые наборы.
Singleton {
    id: root
    readonly property bool drawers: Settings.v.bar_look === "drawers"       // панель из ящиков, у неё свой состав
    // Ящики: в покое только время, столы и состояние. Остальное живёт в островке, доке и быстрых настройках, сюда включается по желанию.
    // smart: может показываться, только когда есть что сказать
    readonly property var keyDefs: ({
        logo: { n: L.t("Лаунчер"), i: "logo", click: true, wheel: true }, clock: { n: L.t("Время"), i: "clock", click: true, wheel: true }, desks: { n: L.t("Рабочие столы"), i: "wait" },
        volume: { n: L.t("Громкость"), i: "volume", click: true, wheel: true, smart: L.t("Виден, когда звук выключен") }, net: { n: L.t("Сеть"), i: "ethernet", click: true, wheel: true, smart: L.t("Виден, когда сети нет") },
        spotify: { n: "Spotify", i: "note", click: true, wheel: true, smart: L.t("Виден, когда играет музыка") }, discord: { n: "Discord", i: "headphones", click: true, wheel: true, smart: L.t("Виден в разговоре и при новых сообщениях") },
        power: { n: L.t("Питание"), i: "power", click: true, wheel: true }, status: { n: L.t("Состояние и трей"), i: "bell", click: true, wheel: true }
    })
    readonly property var calmly: Schema.get("bar.drawers").d
    // click и wheel: можно ли назначить своё действие. calm: виден и в покое, остальные выходят при наведении или событии
    readonly property var defs: drawers ? keyDefs : partDefs
    readonly property var partDefs: ({
        clock: { n: L.t("Часы"), i: "clock", file: "Clock", calm: true, click: true, wheel: true }, desks: { n: L.t("Рабочие столы"), i: "wait", file: "Desks", calm: true, wheel: true },
        title: { n: L.t("Активное окно"), i: "window", file: "Title", click: true, wheel: true }, tray: { n: L.t("Трей"), i: "apps", file: "Tray" },
        spotify: { n: "Spotify", i: "note", file: "SpotifyPart", click: true, wheel: true }, discord: { n: "Discord", i: "headphones", file: "DiscordPart", click: true },
        status: { n: L.t("Статусы"), i: "volume", file: "Status", calm: true }, logo: { n: L.t("Лаунчер"), i: "logo", file: "Logo", click: true, wheel: true }, power: { n: L.t("Питание"), i: "power", file: "Power", click: true, wheel: true }
    })
    readonly property var ids: Object.keys(defs)
    property var preview: null       // порядок, пока модуль тянут
    // Модуль, появившийся в новой версии, добавляется в конец выключенным
    readonly property var saved: { const l = (drawers ? Settings.v.bar_drawers : Settings.v.bar_parts).filter(p => defs[p.id]); return l.concat(ids.filter(i => !l.some(p => p.id === i)).map(i => ({ id: i, on: false, zone: "end" }))); }
    readonly property var list: preview ?? saved
    readonly property var zones: ["start", "center", "end"]
    function get(id) { return list.find(p => p.id === id) ?? null; }
    function calm(p) { return !Settings.v.bar_calm || (p.show ? p.show === "always" : !!defs[p.id].calm); }
    function put(l) { Settings.set(drawers ? "bar.drawers" : "bar.parts", l); }
    function opt(id, k, v) { put(saved.map(p => p.id === id ? Object.assign({}, p, { [k]: v }) : p)); }
    // Новое место: зона и сосед, перед которым встать
    function moved(id, zone, before) {
        const me = Object.assign({}, saved.find(p => p.id === id), { on: true, zone: zone, join: false }), l = saved.filter(p => p.id !== id);
        let at = before ? l.findIndex(p => p.id === before) : -1; if (at < 0) { at = l.length; for (let i = l.length - 1; i >= 0; i--) if (l[i].on && l[i].zone === zone) { at = i + 1; break; } }
        l.splice(at, 0, me); return l;
    }
    readonly property var keys: ["look", "side", "length", "align", "width", "gap", "space", "round", "opacity", "lines", "wsLook", "lead", "calm", "hide", "freeX", "freeY", "freeVert", "parts", "drawers", "status", "clock", "date"]
    // Состав тихих наборов: спрятанное стоит ближе к середине, поэтому видимое не сдвигается
    readonly property var quiet: ["clock", "title", "desks", "spotify", "discord", "tray", "logo", "power", "status"].map(i => ({ id: i, on: true, zone: i === "clock" || i === "title" ? "start" : i === "desks" ? "center" : "end" }))
    readonly property var builtin: [
        { n: "Ящики", v: { look: "drawers", side: "left", hide: "never", width: 26, gap: 0, drawers: calmly } },
        { n: "Ящики со всем", v: { look: "drawers", side: "left", hide: "never", width: 26, gap: 0, drawers: calmly.map(p => Object.assign({}, p, { on: true })) } },
        { n: "Тихая", v: { look: "edge", side: "left", length: "full", width: 34, gap: 0, space: 6, round: 100, opacity: 1, clock: "text", wsLook: "dots", lead: "layout", calm: true, lines: false, parts: quiet } },
        { n: "Капсулы", v: { look: "caps", side: "left", length: "full", width: 40, gap: 8, space: 4, round: 100, opacity: 1, clock: "dots", wsLook: "dots", lead: "layout", calm: true, lines: false, parts: quiet } },
        { n: "Лёгкие детали", v: { look: "parts", side: "left", length: "full", width: 44, gap: 8, space: 6, round: 100, opacity: 1, clock: "dots", wsLook: "lens", lead: "layout", calm: true, lines: false, parts: quiet.map(p => p.id === "discord" || p.id === "status" ? Object.assign({}, p, { join: true }) : p) } },
        { n: "Плата сверху", v: { look: "board", side: "top", length: "full", width: 44, gap: 8 } },
        { n: "Нить справа", v: { look: "thread", side: "right", length: "content", align: "center", width: 52, gap: 6 } },
        { n: "Плавающая", v: { look: "board", side: "free", length: "content", width: 48, freeVert: false, freeX: 0.5, freeY: 0.94 } }
    ]
    readonly property var sets: Settings.v.bar_sets
    function snapshot() { const v = {}; keys.forEach(k => v[k] = Settings.v["bar_" + k]); return v; }
    function keepAs(n) { n = n.trim(); if (n) Settings.set("bar.sets", sets.filter(s => s.n !== n).concat([{ n: n, v: snapshot() }])); }
    function use(n) { const s = sets.find(x => x.n === n) ?? builtin.find(x => x.n === n); if (s) for (const k in s.v) Settings.set("bar." + k, s.v[k]); }
    function forget(n) { Settings.set("bar.sets", sets.filter(s => s.n !== n)); }
}
