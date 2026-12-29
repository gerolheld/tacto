import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.ui
import qs.services

// Выбор варианта в окне просмотра: только в песочнице и только если рядом с настройками лежит pick.json:
// { "title": "…", "hint": "…", "items": [{ "n": "имя", "about": "…", "bar": "набор панели", "set": { "ключ": значение } }] }
Scope {
    id: root
    property var data_: null
    property int now: 0
    property int wall: 0             // 0: точки, дальше картинки из списка walls
    readonly property bool away: Survey.open || Gamebar.open      // под обзором и оверлеем переключатель уходит
    function use(i) { const it = data_?.items?.[i]; if (!it) return; now = i; if (it.bar) Bars.use(it.bar); if (it.weather) Weather.pretend(it.weather); if (it.layout) Settings.set("widgets.layout", it.layout.map((w, n) => ({ id: "w" + (n + 1), type: w[0], x: w[1], y: w[2], w: w[3], h: w[4], o: w[5] ?? {} }))); for (const k in it.set ?? {}) if (!wall || !k.startsWith("wall.")) Settings.set(k, it.set[k]); }
    FileView { path: Env.configDir + "/pick.json"; blockLoading: true; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { root.data_ = JSON.parse(text()); } catch (e) { root.data_ = null; } if (root.data_) root.use(0); } }
    IpcHandler { target: "pick"; function use(n: int): void { root.use(n); } }
    LazyLoader {
        active: !!root.data_
        PanelWindow {
            WlrLayershell.namespace: "tacto-pick"; WlrLayershell.layer: WlrLayer.Overlay; exclusionMode: ExclusionMode.Ignore
            anchors { bottom: true; right: root.data_?.side === "right" } margins { bottom: 26; right: 20 }
            implicitWidth: 620; implicitHeight: 200; color: Theme.clear; mask: Region { item: root.away ? null : hit }      // под обзором окон переключатель уходит и мышь не берёт
            Item { id: hit; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; width: box.width; height: box.height }     // без сдвига: маска не следит за transform
            Card {
                id: box
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; width: 600; height: col.implicitHeight + Theme.m * 2; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line
                Spring { id: up; to: root.away ? 0 : 1; eps: 0.004; Component.onCompleted: start(0) }
                opacity: Math.min(1, up.value); transform: Translate { y: (1 - up.value) * 60 }
                Column {
                    id: col
                    x: Theme.m; y: Theme.m; width: parent.width - Theme.m * 2; spacing: Theme.s
                    Choice { width: parent.width; fill: true; options: (root.data_?.items ?? []).map((it, i) => [i, (i + 1) + ". " + it.n]); value: root.now; onPicked: v => root.use(v) }
                    SwapTxt { width: parent.width; height: 22; align: Text.AlignHCenter; text: root.data_?.items?.[root.now]?.about ?? "" }
                    Btn { visible: (root.data_?.walls ?? []).length > 0; anchors.horizontalCenter: parent.horizontalCenter; icon: "image"; text: "Другие обои"; size: 34; onClicked: { const l = root.data_.walls; root.wall = (root.wall + 1) % (l.length + 1); if (root.wall) Settings.set("wall.path", l[root.wall - 1]); Settings.set("wall.kind", root.wall ? "image" : root.data_.items[root.now].set?.["wall.kind"] ?? "dots"); } }
                    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; faint: true; font.pixelSize: Theme.tS; text: root.data_?.hint ?? "" }
                }
            }
        }
    }
}
