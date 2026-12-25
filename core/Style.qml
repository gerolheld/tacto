pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "defaults.js" as Defaults

// Загрузка style.json. Отдельно от темы, чтобы движение и тема не ссылались друг на друга по кругу.
Singleton {
    id: root
    property var data: Defaults.style
    property var problems: []
    property var styles: []      // [{ id, name, about, dir, raw }]
    readonly property string current: Settings.v.look_style
    property string dir: Env.shellDir + "/styles/nothing"

    function _load(text) {
        const bad = []; let got = {};
        try { got = JSON.parse(text); }
        catch (e) { bad.push({ k: "style.json", why: "файл не читается: " + e.message }); }
        // Папка едет вместе с данными: иначе на миг берётся файл прежнего стиля из новой папки
        data = Object.assign(Defaults.merge(Defaults.style, got, "", bad), { dir: dir });
        problems = bad;
        bad.forEach(b => console.warn("стиль", root.current, b.k, b.why));
        Settings.setStyleDefaults(data);
    }
    function _locate() {
        const st = styles.find(x => x.id === current);
        dir = st ? st.dir : Env.shellDir + "/styles/" + current;
    }
    onCurrentChanged: _locate()
    onStylesChanged: _locate()

    FileView {
        path: root.dir + "/style.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root._load(text())
        onLoadFailed: { root.data = Defaults.style; root.problems = [{ k: root.current, why: "стиль не найден, работают значения по умолчанию" }]; }
    }
    // Список стилей: папки рядом с оболочкой и в настройках пользователя
    Process {
        id: scan
        running: true
        command: ["sh", "-c", "for d in \"$0\"/styles/*/ \"$1\"/styles/*/; do [ -f \"$d/style.json\" ] && printf '%s\\t%s\\n' \"${d%/}\" \"$(tr -d '\\n' < \"$d/style.json\")\"; done; true", Env.shellDir, Env.configDir]
        stdout: StdioCollector {
            onStreamFinished: root.styles = text.split("\n").filter(l => l).map(l => {
                const i = l.indexOf("\t"), dir = l.slice(0, i); let o = {};
                try { o = JSON.parse(l.slice(i + 1)); } catch (e) {}
                return { id: dir.split("/").pop(), dir: dir, name: o.name || dir.split("/").pop(), about: o.about || "", raw: Defaults.merge(Defaults.style, o, "", []) };
            })
        }
    }
    function rescan() { scan.running = true; }
}
