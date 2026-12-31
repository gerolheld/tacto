pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "guest.js" as G
import "../ui/icons.js" as Icons

// Сторонние виджеты: вставить текстом, проверить, положить в ~/.config/tacto/widgets, убрать и вернуть.
// Новый сначала собирается в стороне. Не собрался: на столе ничего не меняется, ошибку можно отдать обратно нейросети.
Singleton {
    id: root
    readonly property string home: Env.configDir + "/widgets"
    readonly property var ids: Object.keys(Widgets.types).filter(k => Widgets.types[k].dir.startsWith(home + "/"))
    property var found: null         // разобранный текст, ждёт согласия
    property string said: ""
    property string error: ""        // что сказал QML, для нейросети
    property string fresh: ""        // только что добавленный
    property bool busy: false
    property var gone: null          // последний убранный: { id, name, at, l }
    signal design(var d)             // вставили не код, а рисунок конструктора
    readonly property var why: ({ empty: L.t("В буфере пусто. Сначала скопируй ответ целиком"), long: L.t("Слишком длинный текст: это не виджет"), none: L.t("В тексте нет виджета. Скопируй ответ ИИ целиком, вместе с кодом"), noqml: L.t("Нет кода виджета. Скопируй ответ целиком или попроси ИИ прислать обе части"), nojson: L.t("Нет описания виджета. Попроси ИИ прислать обе части: widget.json и Widget.qml"), noname: L.t("В описании нет названия виджета"), nobase: L.t("Код не похож на виджет tacto: ИИ не последовал инструкции. Скопируй ему инструкцию ещё раз") })
    readonly property var can: ({ run: L.t("запускать программы"), net: L.t("выходить в интернет"), file: L.t("читать файлы"), code: L.t("подгружать другой код"), set: L.t("менять настройки и другие виджеты"), import: L.t("подключать лишние модули") })

    readonly property string guide: L.lang === "ru" || L.lang === "uk" ? ru.text() : en.text()
    FileView { id: ru; path: Env.shellDir + "/assets/guide/widget.ru.md"; blockLoading: true }
    FileView { id: en; path: Env.shellDir + "/assets/guide/widget.en.md"; blockLoading: true }
    function copy(t) { Env.run(["sh", "-c", "printf %s \"$0\" | wl-copy", t]); }
    function ask(wish) { copy(guide.trim() + "\n\n" + L.t("## Что сделать") + "\n\n" + (wish.trim() || L.t("Сначала спроси меня, какой виджет я хочу.")) + "\n"); said = L.t("Скопировано. Вставь в чат с нейросетью"); Sfx.play("on"); }
    function report() { copy(L.t("Виджет не собрался. Исправь и пришли обе части целиком: widget.json и Widget.qml.") + "\n\n" + error); said = L.t("Ошибка скопирована. Отдай её нейросети и вставь новый ответ"); Sfx.play("on"); }

    // Буфер читаем сами: окну оболочки его отдают не всегда
    function paste() { if (busy || clip.running) return; clear(); clip.running = true; }
    Process { id: clip; command: ["sh", "-c", "timeout 3 wl-paste -n -t text 2>/dev/null | head -c 120000"]; stdout: StdioCollector { onStreamFinished: root.read(text) } }
    function clear() { found = null; said = error = fresh = ""; }
    function read(text) {
        clear(); const r = G.take(text, Object.keys(Icons.set));
        if (r.err) { said = why[r.err]; Sfx.play("error"); return; }
        if (r.design) { said = L.t("Это рисунок конструктора: открыл его"); design(r.design); return; }
        found = r; Sfx.play("lift");
    }

    property string _stamp: ""
    property Component _try: null
    function install() {
        if (!found || busy) return; busy = true; error = ""; _stamp = String(Date.now());
        put.exec(["sh", "-c", "mkdir -p \"$0/.new-$1\" && printf %s \"$2\" > \"$0/.new-$1/Widget.qml\"", home, _stamp, found.qml]);
    }
    Process { id: put; onExited: code => { if (code) { root._fail(L.t("Не получилось записать файл")); return; } root._try = Qt.createComponent("file://" + root.home + "/.new-" + root._stamp + "/Widget.qml"); root._look(); } }
    Connections { target: root._try; function onStatusChanged() { root._look(); } }
    function _look() {
        const c = _try; if (!busy || !c || c.status === Component.Loading) return;
        if (c.status === Component.Error) { const e = c.errorString().replace(/file:\/\/\S*\/Widget\.qml/g, "Widget.qml").trim(); drop.exec(["rm", "-rf", home + "/.new-" + _stamp]); _fail(L.t("Виджет не собрался: в коде ошибка"), e); return; }
        const m = Object.assign({}, found.meta, { main: "v" + _stamp + "/Widget.qml" });
        // Каждая версия в новой папке: содержимое прежней движок QML помнит и второй раз не читает
        move.exec(["sh", "-c", "d=\"$0/$1\"; n=\"$0/.new-$2\"; mkdir -p \"$d\" && for o in \"$d\"/v[0-9]*; do [ -d \"$o\" ] && rm -f \"$o/Widget.qml\" && rmdir \"$o\"; done; mv \"$n\" \"$d/v$2\" && printf %s \"$3\" > \"$d/widget.json\"", home, found.id, _stamp, JSON.stringify(m, null, 1)]);
    }
    Process { id: move; onExited: code => { if (code) { root._fail(L.t("Не получилось записать файл")); return; } const f = root.found; root.busy = false; root.found = null; root._try = null; root.fresh = f.id; root.said = L.t("Добавлен: ") + f.meta.name; Widgets.rescan(); Sfx.play("drop"); } }
    Process { id: drop }
    function _fail(t, e) { busy = false; _try = null; said = t; error = e ?? ""; Sfx.play("error"); }

    // Убранный лежит в widgets/.removed: можно вернуть кнопкой, а позже руками
    function remove(id) {
        const t = Widgets.types[id]; if (!t || !ids.includes(id) || back.running) return; const at = ".removed/" + id + "-" + Date.now(), l = Widgets.saved.filter(w => w.type === id);
        gone = { id: id, name: t.name, at: at, l: l, main: t.main ?? "" }; if (l.length) Widgets.remove(l.map(w => w.id)); if (fresh === id) fresh = "";
        back.exec(["sh", "-c", "mkdir -p \"$0/.removed\" && mv \"$0/$1\" \"$0/$2\"", home, id, at]); said = L.t("Убран: ") + t.name; Sfx.play("release");
    }
    function restore() { const g = gone; if (!g || back.running) return; gone = null; if (g.l.length) Widgets.save(Widgets.saved.concat(g.l.filter(w => !Widgets.saved.some(x => x.id === w.id || Widgets.hit(x, w))))); const v = "v" + Date.now(), was = /^v\d+\/Widget\.qml$/.test(g.main) ? g.main.split("/")[0] : ""; back.exec(["sh", "-c", "d=\"$0/$1\"; [ -e \"$d\" ] && exit; mv \"$0/$2\" \"$d\" && [ -n \"$3\" ] && mv \"$d/$3\" \"$d/$4\" && sed -i \"s|$3/|$4/|\" \"$d/widget.json\"", home, g.id, g.at, was, v]); said = L.t("Вернулся: ") + g.name; Sfx.play("drop"); }
    Process { id: back; onExited: Widgets.rescan() }
    function folder() { Env.run(["sh", "-c", "mkdir -p \"$0\" && xdg-open \"$0\"", home]); }
}
