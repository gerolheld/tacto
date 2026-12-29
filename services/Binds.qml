pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "keys.js" as K

// Горячие клавиши: список, смена сочетаний, конфликты.
// Действия знает hypr/keys.lua, он и назначает клавиши. Здесь хранится только то, что поменял пользователь:
// keys.map, слева исходное сочетание, справа новое, пустая строка значит «без клавиш».
Singleton {
    id: root
    property bool ready: false        // список от keys.lua получен, сочетания можно менять
    property var entries: []          // неизменная часть: [{ id, kind, cmd, what, cat, fixed, series, members: [{ id, keys }] }]
    property string _raw: ""
    readonly property var map: Settings.v.keys_map
    readonly property var cats: K.cats.map(c => ({ id: c[0], name: L.t(c[1]), ids: entries.filter(e => e.cat === c[0]).map(e => e.id) })).filter(c => c.ids.length)
    // Строки по именам: что стоит сейчас
    readonly property var rows: {
        const out = {}, at = {};
        entries.forEach(e => {
            const now = e.members.map(m => K.parse(m.id in map ? map[m.id] : m.keys)), home = K.parse(e.members[0].keys);
            const r = { id: e.id, what: _say(e.what), cmd: e.cmd, fixed: e.fixed, series: e.series, caps: K.caps(now[0], e.series), home: K.caps(home, e.series), mine: e.members.some(m => m.id in map), tokens: now.filter(p => p).map(p => p.token), clash: false };
            r.tokens.forEach(t => (at[t] = at[t] || []).push(r)); out[e.id] = r;
        });
        for (const t in at) if (at[t].length > 1) at[t].forEach(r => r.clash = true);
        return out;
    }
    readonly property int clashes: Object.values(rows).filter(r => r.clash).length

    function _say(w) { const m = w.match(/^(.+ стол |Стол )(\d+)$/); return m ? L.t(m[1]) + m[2] : L.t(w); }
    function entry(id) { return entries.find(e => e.id === id); }
    function names(ids) { return ids.map(i => "«" + rows[i].what + "»").join(", "); }

    // Можно ли поставить: why нельзя, busy кто занял, soft можно, но с оговоркой
    function check(id, mask, code) {
        const e = entry(id), r = { why: "", busy: [], soft: "", same: false, swap: false }, digit = code >= 10 && code <= 19;
        if (K.bare(code)) { r.why = L.t("Эту клавишу назначить нельзя"); return r; }
        if (e.series && !digit) { r.why = L.t("Нужна любая цифра: поменяются все десять сразу"); return r; }
        if (!(mask & ~1) && !K.solo(code)) { r.why = L.t("Добавь Super, Ctrl или Alt, иначе эта клавиша перестанет печатать"); return r; }
        const want = (e.series ? e.members.map(m => K.parse(m.keys).code) : [code]).map(c => mask + ":" + c);
        r.same = want.every((t, i) => rows[id].tokens[i] === t);
        r.busy = Object.keys(rows).filter(i => i !== id && rows[i].tokens.some(t => want.includes(t)));
        if (r.busy.some(i => rows[i].fixed)) r.why = L.t("Занято в файлах Hyprland: ") + names(r.busy);
        else if (!e.series && r.busy.some(i => rows[i].series)) r.why = L.t("Занято цифрами столов: ") + names(r.busy);
        r.swap = r.busy.length === 1 && rows[id].tokens.length > 0 && rows[r.busy[0]].series === e.series;
        if (!(mask & 64) && !K.solo(code)) r.soft = K.caps(K.make(mask, "code:" + code), e.series).map(L.t).join("+") + L.t(" перестанет работать внутри программ");
        return r;
    }
    function assign(id, mask, code, swap) {
        const c = check(id, mask, code); if (c.why) return false;
        const e = entry(id), from = K.parse(_now(e.members[0])), put = {};
        c.busy.forEach(i => entry(i).members.forEach(m => put[m.id] = swap && c.swap && from ? _text(entry(i), m, from) : ""));
        e.members.forEach(m => put[m.id] = _text(e, m, { mask: mask, code: code }));
        _commit(put); return true;
    }
    function clear(id) { const put = {}; entry(id).members.forEach(m => put[m.id] = ""); _commit(put); }
    // Вернуть как было. Кто занял эти клавиши, тоже возвращается на своё место
    function restore(id) {
        const put = {}, seen = [], go = i => {
            if (seen.includes(i)) return; seen.push(i);
            const e = entry(i), home = e.members.map(m => m.keys ? K.parse(m.keys).token : "");
            e.members.forEach(m => put[m.id] = m.keys);
            Object.keys(rows).forEach(o => { if (o !== i && rows[o].mine && rows[o].tokens.some(t => home.includes(t))) go(o); });
        };
        go(id); _commit(put);
    }
    function _now(m) { return m.id in map ? map[m.id] : m.keys; }
    function _text(e, m, p) { return e.series ? K.text(p.mask, K.parse(m.keys).code) : p.code ? K.text(p.mask, p.code) : p.name; }
    function _commit(put) {
        const m = Object.assign({}, map), home = {};
        entries.forEach(e => e.members.forEach(x => home[x.id] = x.keys));
        for (const i in put) { const a = K.parse(put[i]), b = K.parse(home[i]); if ((a ? a.token : "") === (b ? b.token : "")) delete m[i]; else m[i] = put[i]; }
        if (Object.keys(m).length) Settings.set("keys.map", m); else Settings.reset("keys.map");
    }

    // Своё в файл для следующего запуска и сразу в Hyprland
    readonly property string lua: "{ " + Object.keys(map).sort().map(k => "[" + JSON.stringify(k) + "] = " + (map[k] ? JSON.stringify(map[k]) : "false")).concat(old ? ["[\"@layout\"] = \"old\""] : [], Settings.v.keys_tap ? [] : ["[\"@tap\"] = false"]).join(", ") + " }"
    // Раскладка: как в других конфигах Hyprland или та, что была до 0.13. Правки человека (keys.map) держатся в обеих
    readonly property bool old: Settings.v.keys_layout === "old"
    function layout(v) { Settings.set("keys.layout", v); }
    onLuaChanged: soon.restart()
    Connections { target: Env; function onLinkedChanged() { soon.restart(); } }
    Timer {
        id: soon
        interval: 60; running: true
        onTriggered: {
            const t = "-- Создаёт tacto из окна настроек, страница «Горячие клавиши». Руками не править: перезапишется.\nreturn " + root.lua + "\n";
            if (file.text() !== t) file.setText(t);
            if (Env.main) Hypr.evalLua("if tacto_keys then tacto_keys.apply(" + root.lua + ") end");
            if (root.entries.length) again.restart();        // со сменой раскладки у действий другие исходные клавиши
        }
    }
    Timer { id: again; interval: 200; onTriggered: root.refresh() }
    FileView { id: file; path: Env.configDir + "/keys.lua"; blockLoading: true; atomicWrites: true; printErrors: false }

    function refresh() { q.running = true; }
    Process {
        id: q
        command: ["sh", "-c", "hyprctl repl \"return tacto_keys and tacto_keys.dump() or ''\"; printf '\\036'; hyprctl binds -j"]
        stdout: StdioCollector { onStreamFinished: { if (text !== root._raw) { root._raw = text; root._read(text); } } }
    }
    function _read(t) {
        const [dump, json] = t.split("\x1e"), out = [], tens = {}, mine = {};
        let live; try { live = JSON.parse(json); } catch (e) { return; }
        const lines = dump.split("\n").map(l => l.split("\t")).filter(l => l.length === 6);
        const add = (id, keys, kind, cmd, desc, fixed) => {
            const p = K.parse(keys), k = K.known[id];
            const e = { id: id, kind: kind, cmd: cmd, what: desc || (k && k[0] === kind ? k[1] : "") || K.kinds[kind] || kind, cat: fixed ? "other" : K.catOf(id, kind), fixed: fixed || !!p && /^mouse/.test(p.name), series: false, members: [{ id: id, keys: keys }] };
            // Цифры собираются в одну строку
            if (p && !fixed && p.code >= 10 && p.code <= 19 && K.series[p.mask] && (kind === "focus" || kind === "move")) {
                if (tens[p.mask]) { tens[p.mask].members.push(e.members[0]); return; }
                tens[p.mask] = Object.assign(e, { id: "tens:" + p.mask, what: K.series[p.mask], cat: "desk", series: true });
            }
            out.push(e);
        };
        lines.forEach(l => { if (l[1]) mine[K.parse(l[1]).token] = true; if (l[3] !== "1") add(l[0], l[1], l[2], l[4], l[5], false); });
        // Назначенное мимо нашего списка: видно, но менять нельзя
        for (const i in map) if (map[i]) mine[K.parse(map[i]).token] = true;
        live.forEach(b => {
            const p = K.make(b.modmask, b.key || "code:" + b.keycode); if (mine[p.token] || b.non_consuming) return;
            add("live:" + p.token, K.modCaps(p.mask).concat([p.name]).join(" + "), String(b.dispatcher).replace(/^HL\.Dispatcher\((.*)\)$/, "$1").replace(/^function.*/, "function"), "", b.description, true);
        });
        ready = lines.length > 0; entries = Object.keys(tens).sort().map(m => tens[m]).concat(out.filter(e => !e.series));
    }
}
