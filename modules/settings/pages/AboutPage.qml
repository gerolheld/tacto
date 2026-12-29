import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    property var facts: []
    property string said: ""
    property string version: ""
    property string news: ""         // что ответила проверка обновлений
    property bool newer: false
    FileView { path: Env.shellDir + "/VERSION"; onLoaded: root.version = text().trim() }
    // В сеть tacto за обновлением сама не ходит, только по этой кнопке
    Process {
        id: ask; property string said: ""
        command: ["env", "TACTO_LANG=" + L.lang, Env.shellDir + "/update.sh", "--check"]
        onStarted: said = ""
        stdout: SplitParser { onRead: d => ask.said += d + " " }
        stderr: SplitParser { onRead: d => ask.said += d.replace(/^✗ /, "") + " " }
        onExited: code => { root.newer = code === 10; root.news = said.replace(/^curl: [^.]*?\S+ (?=\S)/, "").trim(); }
    }
    Process {
        running: true
        command: ["sh", "-c", ". /etc/os-release; echo \"Система|$PRETTY_NAME\"; echo \"Ядро|$(uname -r)\"; echo \"Процессор|$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')\"; echo \"Видеокарта|$(lspci 2>/dev/null | grep -iE 'vga|display' | head -1 | sed 's/.*: //; s/(rev.*//')\"; echo \"Память|$(awk '/MemTotal/{printf \"%.0f ГБ\", $2/1048576}' /proc/meminfo)\"; echo \"Hyprland|$(hyprctl version -j | grep -oE '\"version\": *\"[^\"]*' | cut -d'\"' -f4)\"; echo \"Quickshell|$(qs --version 2>/dev/null | grep -oE '[0-9]+\\.[0-9]+\\.[0-9]+' | head -1)\"; echo \"Работает|$(uptime -p | sed 's/^up //; s/ hours\\?/ ч/; s/ minutes\\?/ мин/; s/ days\\?/ д/; s/,//g')\""]
        stdout: StdioCollector { onStreamFinished: root.facts = text.split("\n").filter(l => l.includes("|")).map(l => l.split("|")) }
    }
    Process { id: io_; property string ok: ""; onExited: code => root.said = code === 0 ? ok : L.t("Не получилось") }
    Card {
        width: parent.width; height: 132; screws: true
        Icon { x: 40; anchors.verticalCenter: parent.verticalCenter; name: "logo"; size: 64 }
        Head { x: 136; y: 38; title: "tacto"; font.pixelSize: Theme.tXl }
        Txt { x: 136; y: 72; text: root.version + " · " + L.t("Стиль «") + L.t(Theme.style.name) + L.t("»") + (Env.sandbox ? L.t(" · песочница") : Env.main ? "" : L.t(" · пробный запуск рядом с прежней оболочкой")); dim: true }
    }
    Group {
        title: L.t("Компьютер"); order: 1; pad: Theme.m
        Repeater { model: root.facts; Item { required property var modelData; width: parent ? parent.width : 0; height: 30; Txt { text: L.t(parent.modelData[0]); dim: true } Txt { x: 140; width: parent.width - 140; text: parent.modelData[1].replace(/ (ГБ|ч|мин|д)(?![а-яё])/g, (m, u) => " " + L.t(u)) } } }
    }
    Group {
        title: L.t("Обновления"); order: 2; pad: Theme.m
        note: ask.running ? L.t("Проверяю…") : root.news || L.t("Настройки и виджеты при обновлении остаются. Не запустится новая версия, вернётся прежняя.")
        Flow {
            width: parent.width; spacing: Theme.s
            Btn { text: L.t("Проверить обновления"); icon: "download"; onClicked: if (!ask.running) ask.running = true }
            Btn { text: L.t("Что нового"); icon: "star"; onClicked: News.show() }
            Btn { visible: root.newer; text: L.t("Обновить"); look: "accent"; icon: "download"; onClicked: Quickshell.execDetached(["env", "TACTO_LANG=" + L.lang, "kitty", "--hold", "-T", "tacto", Env.shellDir + "/update.sh"]) }
        }
    }
    Group {
        title: L.t("Резервная копия настроек"); order: 3; pad: Theme.m
        note: root.said || L.t("Копии лежат в ~/.config/tacto/backups")
        Flow {
            width: parent.width; spacing: Theme.s
            Btn { text: L.t("Сохранить копию"); icon: "download"; onClicked: { io_.ok = L.t("Копия сохранена"); io_.exec(["sh", "-c", "mkdir -p \"$0/backups\" && cp \"$0/settings.json\" \"$0/backups/settings-$(date +%Y%m%d-%H%M%S).json\"", Env.configDir]); } }
            Btn { text: L.t("Вернуть последнюю"); icon: "undo"; onClicked: { io_.ok = L.t("Вернул последнюю копию"); io_.exec(["sh", "-c", "f=$(ls -t \"$0\"/backups/settings-*.json 2>/dev/null | head -1); [ -n \"$f\" ] && cp \"$f\" \"$0/settings.json\"", Env.configDir]); } }
            Btn { id: wipe; property bool sure: false; text: sure ? L.t("Точно сбросить всё?") : L.t("Сбросить всё"); look: sure ? "accent" : "plain"; icon: "trash"; onClicked: { if (sure) { Settings.resetAll(); root.said = L.t("Все настройки по умолчанию"); } sure = !sure; } Timer { running: wipe.sure; interval: 4000; onTriggered: wipe.sure = false } }
        }
    }
    Btn { text: L.t("Витрина элементов"); icon: "widgets"; look: "ghost"; onClicked: Ctl.showcase = true }
}
