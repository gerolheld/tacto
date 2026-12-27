pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core

// Звук: выход, вход, программы.
Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: !!sink?.ready && !!sink?.audio
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property real micVolume: _aside ? _far.v : source?.audio?.volume ?? 0
    readonly property bool micMuted: _aside ? _far.off : source?.audio?.muted ?? false
    // Виртуальный микрофон (Easy Effects и похожие) Quickshell не понимает, громкости у него нет. Спрашиваем и меняем через wpctl
    readonly property bool _aside: !!source && !source.audio
    property var _far: ({ v: 0, off: false })
    on_AsideChanged: fresh()
    onSourceChanged: fresh()
    onRecordersChanged: fresh()
    Connections { target: Ctl; function onPanelChanged() { if (Ctl.panel) root.fresh(); } }
    function fresh() { if (_aside && !ask.running && !_tell.length) ask.running = true; }
    property var _tell: []
    function _put(v, off) { _far = { v: v, off: off }; _tell = ["sh", "-c", "wpctl set-volume @DEFAULT_AUDIO_SOURCE@ \"$0\"; wpctl set-mute @DEFAULT_AUDIO_SOURCE@ \"$1\"", v.toFixed(2), off ? "1" : "0"]; _say(); }
    function _say() { if (tell.running || !_tell.length) return; tell.command = _tell; _tell = []; tell.running = true; }
    Process { id: tell; onExited: Qt.callLater(root._say) }
    Process { id: ask; command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]; stdout: StdioCollector { onStreamFinished: { const m = text.match(/Volume: ([\d.]+)(.*MUTED)?/); if (m && !root._tell.length && !tell.running) root._far = { v: Number(m[1]), off: !!m[2] }; } } }
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && !(n.name || "").endsWith(".monitor"))
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    readonly property var programs: streams.filter(n => !_own(n))      // без щелчков самой оболочки
    // Оболочка слушает громкость для «Стрелок» и «Микшера», это не запись с микрофона
    readonly property var recorders: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink && n.audio && !_own(n))
    function _own(n) { return /^(quickshell|qs)$/i.test(n.name || ""); }
    readonly property string icon: muted || volume <= 0.001 ? "volumeMute" : volume < 0.45 ? "volumeLow" : "volume"

    function title(n) { return n ? (n.nickname || n.description || n.name || L.t("Без имени")) : L.t("Нет устройства"); }
    function appName(n) { const p = n.properties || {}; return p["application.name"] || p["media.name"] || n.description || n.name; }
    function appIcon(n) { const p = n.properties || {}; return Hypr.iconFor(p["application.icon-name"] || p["application.process.binary"] || p["application.name"] || ""); }
    function setVolume(v) { if (!ready) return; sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); }
    function add(d) { setVolume(Math.round((volume + d) * 100) / 100); }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function setMic(v) { if (_aside) _put(Math.max(0, Math.min(1, v)), false); else if (source?.audio) { source.audio.muted = false; source.audio.volume = Math.max(0, Math.min(1, v)); } }
    function toggleMic() { if (_aside) _put(_far.v, !_far.off); else if (source?.audio) source.audio.muted = !source.audio.muted; }
    function useSink(n) { Pipewire.preferredDefaultAudioSink = n; }
    function useSource(n) { Pipewire.preferredDefaultAudioSource = n; }

    // Сообщить индикатору, но не при запуске и не при смене устройства
    property bool _armed: false
    onSinkChanged: { _armed = false; arm.restart(); }
    onReadyChanged: { _armed = false; arm.restart(); }
    Timer { id: arm; interval: 500; running: true; onTriggered: root._armed = true }
    onVolumeChanged: if (_armed) Ctl.osd("volume")
    onMutedChanged: if (_armed) Ctl.osd("volume")
    onMicMutedChanged: if (_armed) Ctl.osd("mic")
    PwObjectTracker { objects: [...root.sinks, ...root.sources, ...root.streams, ...root.recorders] }
}
