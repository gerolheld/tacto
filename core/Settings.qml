pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "schema.js" as Schema

// Настройки. Значения живут в v: ключ "bar.width" это Settings.v.bar_width.
// В файле лежит только то, что пользователь поменял. Что при обновлении бывает с остальным, см. was в schema.js.
// Файл не читается: он не затирается молча. Сломанный текст уходит в backups/broken-….json,
// значения берутся из backups/last-good.json, а пользователю об этом говорит служба Care.
Singleton {
    id: root
    property var v: null
    property bool ready: false
    property var user: ({})          // заданное пользователем
    property var styleDefaults: ({}) // значения по умолчанию из стиля
    property var problems: []        // что не так в файле
    property int revision: 0
    readonly property string path: Env.configDir + "/settings.json"
    property bool fresh: false       // файла не было: tacto запущена впервые
    property var rescue: null        // что случилось со сломанным файлом: { copy, from: "good" или "defaults" }
    property string _written: ""
    property int _version: Schema.VERSION
    property var _unknown: ({})      // настройки, которых эта версия не знает
    property var _refused: ({})      // значения, которые эта версия не понимает: в файле остаются как были
    signal changed(string key)

    // Предпросмотр: значения поверх настроек, в файл не пишутся. null значит «по умолчанию»
    property var over: ({})
    readonly property bool previewing: Object.keys(over).length > 0
    function effective(key) { if (key in over) return over[key] === null ? def(key) : over[key]; return key in user ? user[key] : def(key); }
    function preview(map) {
        const touched = Object.keys(Object.assign({}, over, map));
        over = map;
        touched.forEach(k => _apply(k, effective(k)));
    }

    function def(key) { return key in styleDefaults ? styleDefaults[key] : Schema.get(key).d; }
    function value(key) { return v[Schema.prop(key)]; }
    function isUser(key) { return key in user; }

    function set(key, val) {
        const it = Schema.get(key);
        if (!it) { console.warn("нет такой настройки:", key); return false; }
        const c = Schema.coerce(it, val);
        if (!c.ok && it.t !== "int" && it.t !== "real") { console.warn("настройка", key, c.why); return false; }
        if (previewing) preview({});
        const u = Object.assign({}, user);
        u[key] = c.v;
        user = u;
        delete _refused[key];
        _apply(key, c.v);
        save.restart();
        return true;
    }
    function reset(key) {
        if (previewing) preview({});
        const u = Object.assign({}, user);
        delete u[key];
        user = u;
        delete _refused[key];
        _apply(key, def(key));
        save.restart();
    }
    function resetPage(page) { Schema.items.filter(i => i.p === page && isUser(i.k)).forEach(i => reset(i.k)); }
    function resetAll() { Object.keys(Object.assign({}, _refused, user)).forEach(k => reset(k)); }
    function toggle(key) { set(key, !value(key)); }

    function setStyleDefaults(map) {
        const m = {};
        Schema.items.forEach(it => {
            if (!it.s) return;
            const val = it.s.split(".").reduce((o, p) => o === undefined || o === null ? undefined : o[p], map);
            if (val !== undefined) { const c = Schema.coerce(it, val); if (c.ok) m[it.k] = c.v; }
        });
        styleDefaults = m;
        Schema.items.forEach(it => { if (it.s && (!isUser(it.k) || it.k in over)) _apply(it.k, effective(it.k)); });
    }

    function _apply(key, val) {
        const p = Schema.prop(key);
        const same = typeof val === "object" ? JSON.stringify(v[p]) === JSON.stringify(val) : v[p] === val;
        if (same) return;
        v[p] = val;
        revision++;
        changed(key);
    }

    function _parse(text) {
        let o;
        try { o = JSON.parse(text); } catch (e) { return { why: e.message }; }
        return Schema.isMap(o) ? { o: o } : { why: "внутри не настройки" };
    }
    // Правка руками, которую не прочитать: работают прежние значения, текст сохраняем, потому что следующая запись его заменит
    function _broken(text, why) {
        problems = [{ k: "settings.json", why: "файл не читается, работают прежние значения: " + why }];
        return _keep("broken-" + Qt.md5(text).slice(0, 8), text);
    }
    function _load(obj) {
        const bad = [];
        obj = Schema.migrate(obj);
        _version = obj.version;
        const u = {}, unk = {}, ref = {};
        for (const k in obj) {
            if (k === "version") continue;
            const it = Schema.get(k);
            if (!it) { unk[k] = obj[k]; bad.push({ k: k, why: "такой настройки нет" }); continue; }
            const c = Schema.coerce(it, obj[k]);
            if (!c.ok) { bad.push({ k: k, why: c.why }); ref[k] = obj[k]; }
            if (c.ok || c.near) u[k] = c.v;
        }
        user = u; _unknown = unk; _refused = ref; problems = bad;
        Schema.items.forEach(it => _apply(it.k, effective(it.k)));
        good.restart();
    }
    function _text() {
        const o = { version: _version };
        Schema.items.forEach(it => { if (it.k in _refused) o[it.k] = _refused[it.k]; else if (it.k in user) o[it.k] = user[it.k]; });
        return JSON.stringify(Object.assign(o, _unknown), null, 2) + "\n";
    }

    Timer {
        id: save
        interval: 250
        onTriggered: root.write()
    }
    function write() { save.stop(); _written = _text(); file.setText(_written); good.restart(); }
    // Копии рядом с настройками. Последняя удачная пишется не сразу: чтобы сбой питания не испортил оба файла разом
    Component {
        id: copier
        FileView {
            printErrors: false; preload: false; atomicWrites: true
            // Папка копий закрыта для записи: кладём рядом с настройками, лишь бы текст не пропал
            property string kept: ""
            onSaveFailed: { const p = String(path), q = p.replace("/backups/", "/copy-"); if (q !== p) copier.createObject(root, { path: q, kept: kept }).setText(kept); }
        }
    }
    property var _copies: ({})
    function _keep(name, text) {
        const f = _copies[name] ?? (_copies[name] = copier.createObject(root, { path: Env.configDir + "/backups/" + name + ".json" }));
        f.kept = text; f.setText(text);
        return f.path;
    }
    Timer { id: good; interval: 20000; onTriggered: root._keep("last-good", root._text()) }
    FileView {
        id: file
        path: root.path
        blockLoading: true
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onFileChanged: reload()
        // Редактор сначала очищает файл, потом пишет. Пустой или недописанный файл читаем ещё раз чуть позже,
        // иначе всё на миг сбросится, а правка может потеряться.
        onLoaded: {
            const t = text();
            if (root.ready && !root._again && !root._whole(t)) { again.restart(); return; }
            root._again = false; again.stop();
            if (!root.ready || t === root._written) return;
            const p = root._parse(t), bare = !!p.o && !("version" in p.o);
            if (p.o) root._load(p.o); else root._broken(t, p.why);
            if (bare) save.restart();       // файл написан руками: без номера версии следующее обновление не узнает, какие умолчания были
        }
        onLoadFailed: error => root._missing = error === FileViewError.FileNotFound
        onSaved: if (root._missing) { root._missing = false; reload(); }      // за файлом, которого не было, Quickshell сам следить не начинает
    }
    property bool _missing: false
    property bool _again: false
    function _whole(t) { return !!_parse(t).o; }
    Timer { id: again; interval: 400; onTriggered: { root._again = true; file.reload(); } }
    Component.onCompleted: {
        const types = { bool: "bool", int: "int", real: "real", enum: "string", string: "string", color: "string", json: "var" };
        const lines = Schema.items.map(i => "property " + types[i.t] + " " + Schema.prop(i.k));
        const o = Qt.createQmlObject("import QtQuick\nQtObject {\n" + lines.join("\n") + "\n}", root, "SettingsValues");
        Schema.items.forEach(i => o[Schema.prop(i.k)] = i.d);
        v = o;
        _start();
        ready = true;
    }
    function _start() {
        const t = file.text(), p = _parse(t);
        if (p.o) {
            const old = p.o.version ?? Schema.VERSION, bare = !("version" in p.o);
            _load(p.o);
            if (old < Schema.VERSION) { _keep("before-v" + Schema.VERSION, t); write(); }      // дальше версия в файле новая
            else if (bare) write();
            return;
        }
        if (_missing) { fresh = true; _load({ version: Schema.VERSION }); return; }       // первый запуск: файл появится, когда закончит служба Care
        const copy = _broken(t, p.why), g = _parse(last.text());
        _load(g.o ?? { version: Number((t.match(/"version"\s*:\s*(\d+)/) ?? [0, Schema.VERSION])[1]) });
        rescue = { copy: copy, from: g.o ? "good" : "defaults" };
        if (g.o) { write(); return; }
        good.stop();        // умолчания удачной копией не считаем
        problems = [{ k: "settings.json", why: "файл не читается, копии нет, работают значения по умолчанию" }];
    }
    FileView { id: last; path: root.ready ? "" : Env.configDir + "/backups/last-good.json"; blockLoading: true; printErrors: false }
}
