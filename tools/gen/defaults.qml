import QtQuick
import "../../core/schema.js" as Schema
import "../../core/defaults.js" as Defaults

// Снимок умолчаний и проверки к нему. Запускает tools/defaults.sh: первым идёт режим (print или check), дальше файлы.
QtObject {
    function read(p) { const x = new XMLHttpRequest(); x.open("GET", "file://" + p, false); x.send(); return x.responseText; }
    function snap(files) {
        const o = { version: Schema.VERSION, set: {}, style: {}, widget: {}, perf: {} };
        Schema.items.forEach(i => o.set[i.k] = i.d);
        files.forEach(f => {
            const name = f.split("/").slice(-2)[0], j = JSON.parse(read(f));
            if (f.endsWith("/style.json")) {
                const st = Defaults.merge(Defaults.style, j, "", []), m = o.style[name] = {};
                Schema.items.forEach(i => { if (i.s) { const v = i.s.split(".").reduce((a, p) => a?.[p], st); if (v !== undefined) m[i.k] = v; } });
            } else { const m = o.widget[name] = {}; (j.settings ?? []).forEach(s => m[s.k] = s.d); }
        });
        Schema.profiles.forEach((p, n) => { const m = o.perf[p[0]] = {}; Schema.perfRows.forEach(r => m[r.k] = r.d[n]); });
        return o;
    }
    // Каждое изменившееся умолчание должно лежать в was с прежним значением
    function check(old, now) {
        const bad = [], same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
        const kept = (part, a, b, v) => { for (let n = old.version + 1; n <= Schema.VERSION; n++) { let m = Schema.was[n]?.[part]; if (a) m = m?.[a]; if (m && b in m) return same(m[b], v); } return false; };
        const moved = Object.keys(Schema.migrations).some(n => n > old.version && n <= Schema.VERSION);
        const pass = (part, a, was, is) => { for (const k in was) { if (!is || !(k in is)) { if (!moved) bad.push([part, a, k].filter(x => x).join(" ") + " пропало"); } else if (!same(was[k], is[k]) && !kept(part, a, k, was[k])) bad.push([part, a, k].filter(x => x).join(" ") + ": было " + JSON.stringify(was[k])); } };
        pass("set", "", old.set, now.set);
        for (const part of ["style", "widget", "perf"]) for (const a in old[part]) pass(part, a, old[part][a], now[part][a]);
        return bad;
    }
    // Поведение migrate на примерах
    function test() {
        const bad = [], is = (what, a, b) => { if (JSON.stringify(a) !== JSON.stringify(b)) bad.push("migrate, " + what + ": " + JSON.stringify(a) + " вместо " + JSON.stringify(b)); };
        const keepV = Schema.VERSION, keepW = Schema.was, keepM = Schema.migrations;
        is("файл без номера считается нынешним", Schema.migrate({ "look.lang": "pl" }), { "look.lang": "pl", version: keepV });
        is("пустой файл", Schema.migrate({}), { version: keepV });
        is("файл новее нас", Schema.migrate({ version: 99, "x.y": 1 }), { version: 99, "x.y": 1 });
        const g = Schema.migrate({ version: 3, "look.style": "glass", "look.glass": "#118833", "motion.speed": 0.8, "motion.bounce": 0.5, "win.gapsOut": 17, "look.presetLayout": { "motion.speed": { was: 1.3, put: 0.8 }, "motion.bounce": { was: null, put: 0.6 } }, "look.presetPrev": { set: { "look.style": "glitch", "look.glitchPal": "ash" }, held: {} } });
        is("«Стекло» стало «Точкой»", g, { version: keepV, "look.style": "nothing", "motion.speed": 1.3, "motion.bounce": 0.5, "win.gapsOut": 17, "look.presetLayout": {}, "look.presetPrev": { set: { "look.style": "nothing" }, held: {} }, "game.desk": false });
        const r = Schema.migrate({ version: 3, "look.style": "glitch", "wall.kind": "theme" }); is("обои «Глитча» остались", [r["look.style"], r["scene.kind"], r["scene.paint"]], ["nothing", "slice", "own"]);
        is("чужой стиль не тронут", Schema.migrate({ version: 3, "look.style": "clay", "scene.kind": "balls" }), { version: keepV, "look.style": "clay", "scene.kind": "balls", "game.desk": false });
        Schema.VERSION = 5;
        Schema.was = { 3: { set: { "widgets.cell": 132 }, style: { nothing: { "win.rounding": 16 }, glass: { "win.rounding": 20 } }, widget: { clock: { face: "digits", grain: "1" } }, perf: { eco: { wall: "still" } } },
            4: { set: { "widgets.cell": 140, "widgets.layout": [{ id: "a", type: "clock", o: { grain: "2" } }] } } };
        Schema.migrations = { 5: o => { o["new.name"] = o["old.name"]; delete o["old.name"]; return o; } };
        const o = Schema.migrate({ version: 2, "old.name": 7, "widgets.sets": [{ n: "моя", l: [{ type: "clock" }, { type: "note" }] }], "perf.matrix": { eco: { sounds: "no" } } });
        is("прежнее умолчание, а не промежуточное", o["widgets.cell"], 132);
        is("стиль по умолчанию", o["win.rounding"], 16);
        is("расстановка той версии", o["widgets.layout"], [{ id: "a", type: "clock", o: { grain: "2", face: "digits" } }]);
        is("свои раскладки", o["widgets.sets"][0].l, [{ type: "clock", o: { face: "digits", grain: "1" } }, { type: "note" }]);
        is("профили", o["perf.matrix"], { eco: { sounds: "no", wall: "still" } });
        is("переименование", [o["new.name"], "old.name" in o, o.version], [7, false, 5]);
        is("другой стиль", Schema.migrate({ version: 2, "look.style": "glass" })["win.rounding"], 20);
        Schema.VERSION = keepV; Schema.was = keepW; Schema.migrations = keepM;
        return bad;
    }
    Component.onCompleted: {
        const a = Qt.application.arguments, at = a.indexOf("--"), mode = a[at + 1], now = snap(a.slice(at + (mode === "check" ? 3 : 2)));
        let out = [];
        try { out = mode === "check" ? check(JSON.parse(read(a[at + 2])), now).concat(test()) : [JSON.stringify(now, null, 1)]; } catch (e) { out = ["снимок не прочитан: " + e.message]; }
        out.forEach(l => console.log("@" + l.replace(/\n/g, "\n@")));
        Qt.exit(mode === "check" && out.length ? 1 : 0);
    }
}
