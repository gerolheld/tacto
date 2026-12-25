pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Сдвиг часовых поясов в минутах от UTC. В QML поясов нет, их знает date. Раз в час спрашиваем снова: переводят часы.
Singleton {
    id: root
    property var asked: []           // какие пояса нужны
    property var offs: ({})          // "Asia/Tokyo" -> 540
    property int watchers: 0
    function need(list) { const l = list.filter(z => !asked.includes(z)); if (l.length) { asked = asked.concat(l); _ask(); } }
    function _ask() { if (asked.length) get.exec(["sh", "-c", "for z in \"$@\"; do echo \"$z $(TZ=$z date +%z)\"; done", "sh"].concat(asked)); }
    Process { id: get; stdout: StdioCollector { onStreamFinished: { const o = {}; text.split("\n").forEach(l => { const m = l.match(/^(\S+) ([+-])(\d\d)(\d\d)$/); if (m) o[m[1]] = (m[2] === "-" ? -1 : 1) * (Number(m[3]) * 60 + Number(m[4])); }); root.offs = o; } } }
    Timer { interval: 3600000; repeat: true; running: root.watchers > 0; onTriggered: root._ask() }
    onWatchersChanged: if (watchers === 1) _ask()
    // Время там: минуты от полуночи, и на сколько дней оно впереди
    function at(zone, ms) { const t = ms / 60000 + (offs[zone] ?? 0), here = ms / 60000 - new Date(ms).getTimezoneOffset(); return { m: ((Math.floor(t) % 1440) + 1440) % 1440, day: Math.floor(t / 1440) - Math.floor(here / 1440) }; }
}
