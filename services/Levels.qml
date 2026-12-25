pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

// Громкость левого и правого канала прямо с выхода, 0..1. Слушает, только пока кто-то смотрит и звук есть:
// после двадцати секунд тишины отпускает устройство, чтобы оно могло уснуть.
Singleton {
    id: root
    property int watchers: 0
    property real left: 0
    property real right: 0
    property bool _awake: true
    readonly property bool on: watchers > 0 && stereo(Audio.sink) && Audio.programs.length > 0 && _awake && Perf.visualizer !== "no"
    onOnChanged: if (!on) { left = 0; right = 0; }
    function wake() { _awake = true; hush.restart(); }
    // На одноканальном потоке PwNodePeakMonitor пишет ошибку в журнал сто раз в секунду, поэтому такие не слушаем
    function stereo(n) { const c = n?.ready && n.audio ? n.audio.channels : []; return c.includes(PwAudioChannel.FrontLeft) && c.includes(PwAudioChannel.FrontRight); }
    // Ухо слышит громкость не по прямой: шкала в децибелах, от -40 до 0
    function scale(p) { return p <= 0.0001 ? 0 : Math.max(0, Math.min(1, 1 + 20 * Math.log10(p) / 40)); }
    // Стрелка ходит по самой громкости: музыка почти всегда у верхнего края, в децибелах стрелка бы там и стояла
    function vu(p) { return Math.min(1, Math.pow(Math.max(0, p), 1.6) * 0.9); }
    PwNodePeakMonitor {
        id: mon
        node: Audio.sink; enabled: root.on
        onPeaksChanged: { const p = peaks; if (!root.on || !p.length) return; const l = root.vu(p[0]), r = root.vu(p.length > 1 ? p[1] : p[0]); root.left = l; root.right = r; if (l + r > 0.02) hush.restart(); }
    }
    Timer { id: hush; interval: 20000; running: root.on; onTriggered: root._awake = false }
    readonly property string _stir: Players.playing + " " + Audio.programs.length + " " + Widgets.awake
    on_StirChanged: if (Players.playing || Widgets.awake) wake()
    onWatchersChanged: if (watchers > 0) wake()
}
