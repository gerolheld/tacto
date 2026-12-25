import QtQuick
import Quickshell.Io
import qs.core
import qs.ui

Widget {
    id: root
    property var files: []
    property int at: 0
    readonly property string path: Env.expand(o.path || "")
    onPathChanged: look()
    function look() { if (path) scan.exec(["sh", "-c", "if [ -d \"$0\" ]; then find \"$0\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort | head -500; elif [ -f \"$0\" ]; then echo \"$0\"; fi", path]); else files = []; }
    // От Dolphin обычный список файлов приходит пустым (почему, не выяснено), зато его же список KDE читается
    function dropped(d) { const u = d.urls.length ? String(d.urls[0]) : d.getDataAsString("application/x-kde4-urilist").split(/[\r\n]/)[0]; return u.startsWith("file://") ? decodeURIComponent(u.slice(7)) : ""; }
    function next(d) { if (files.length < 2) return; at = (at + d + files.length) % files.length; }
    Process { id: scan; stdout: StdioCollector { onStreamFinished: { root.files = text.split("\n").filter(x => x); root.at = 0; } } }
    Timer { running: (root.o.every || 0) > 0 && root.files.length > 1; repeat: true; interval: (root.o.every || 1) * 60000; onTriggered: root.next(1) }
    TactileSurface {
        id: face
        anchors.fill: parent; radius: root.round ? Theme.pill(height) : Theme.radiusL; color: Theme.clear; wheelable: true; depth: 0.7
        onClicked: if (root.files.length) root.next(1); else Ctl.editWidgets = true
        onScrolled: d => root.next(d > 0 ? -1 : 1)
        Column { visible: !root.files.length; anchors.centerIn: parent; spacing: Theme.s; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "image"; size: 32 } Txt { visible: root.gw > 1; anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Перетащи сюда картинку"); dim: true; font.pixelSize: Theme.tS } }
        Photo { anchors.fill: parent; radius: Math.min(face.radius, height / 2); mono: !!root.o.mono; source: root.files.length ? "file://" + encodeURI(root.files[root.at]).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
    }
    DropArea { anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { const u = root.dropped(d); if (u) root.save("path", u); } }
}
