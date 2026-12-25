pragma Singleton
import QtQuick
import Quickshell

// Тихие щелчки. Файлы загружаются заранее, в играх и при «не беспокоить» молчат.
Singleton {
    id: root
    readonly property bool allowed: Settings.v.sfx_on && Perf.sounds === "yes" && !Settings.v.notif_dnd
    property int played: 0
    property string last: ""
    property real _tickAt: 0
    function play(name) {
        if (!allowed || !name) return;
        if (name === "tick") {
            const now = Date.now();
            if (!Settings.v.sfx_ticks || now - _tickAt < 22) return;
            _tickAt = now;
        }
        if (name === "notify" && !Settings.v.sfx_notify) return;
        played++; last = name;
        if (pool.item) pool.item.play(name);
    }
    LazyLoader { id: pool; activeAsync: Settings.v.sfx_on; source: Qt.resolvedUrl("SfxPool.qml") }
}
