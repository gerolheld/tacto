pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.core

// Spotify. Без входа всё берётся из плеера (MPRIS). Вход добавляет «нравится», плейлисты, очередь, поиск и устройства.
Singleton {
    id: root
    readonly property bool on: Settings.v.spotify_on
    readonly property MprisPlayer player: on ? Mpris.players.values.find(p => /spotify/i.test(p.identity + " " + p.desktopEntry + " " + p.dbusName)) ?? null : null
    readonly property var entry: DesktopEntries.applications.values.length ? DesktopEntries.byId("spotify-launcher") ?? DesktopEntries.byId("spotify") ?? DesktopEntries.byId("com.spotify.Client") : null
    readonly property bool installed: !!entry || !!player
    readonly property bool running: !!player
    readonly property bool here: !!player && Players.active === player     // сейчас он главный плеер
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle || (running ? L.t("Ничего не играет") : installed ? L.t("Spotify закрыт") : L.t("Spotify не установлен"))
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property real length: player?.lengthSupported ? player.length : 0
    property real position: 0
    readonly property real progress: length > 0 ? Math.min(1, position / length) : 0
    readonly property bool hasVolume: (player?.volumeSupported ?? false) && (player?.canControl ?? false)
    readonly property real volume: hasVolume ? player.volume : 0
    property int watchers: 0

    function toggle() { if (!running) open(); else if (player.canTogglePlaying) player.togglePlaying(); }
    function next() { if (player?.canGoNext) player.next(); }
    function prev() { if (player?.canGoPrevious) player.previous(); }
    function seek(k) { if (player?.canSeek && length > 0) { player.position = k * length; position = k * length; } }
    function setVolume(v) { if (hasVolume) player.volume = Math.max(0, Math.min(1, v)); }
    function shuffle() { if (player?.shuffleSupported) player.shuffle = !player.shuffle; }
    function loop() { if (player?.loopSupported) player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None; }
    // Перейти к окну, а закрытую программу запустить
    function open() { if (Hypr.focusApp("spotify")) return; if (Env.sandbox) console.info("запуск Spotify"); else if (entry) Launch.start(entry); }
    function _sync() { position = player?.positionSupported ? player.position : 0; }
    onTitleChanged: { _sync(); liked = false; if (linked && uri) saved_.restart(); }
    onPlayingChanged: _sync()
    onWatchersChanged: _sync()
    Timer { interval: 1000; repeat: true; running: root.playing && root.watchers > 0; triggeredOnStart: true; onTriggered: root._sync() }

    // ---- Вход. Ключи лежат в системном хранилище, здесь только пометка, что вход был
    readonly property string clientId: Settings.v.spotify_clientId.trim()
    readonly property bool idOk: /^[0-9a-f]{32}$/i.test(clientId)
    property bool linked: false
    property bool busy: false
    property string said: ""
    property bool liked: false
    property var queue: []
    property var playlists: []
    property var devices: []
    property var found: []
    property string asked: ""
    readonly property string uri: { const m = player?.metadata ?? {}, s = String(m["mpris:trackid"] ?? "") + " " + String(m["xesam:url"] ?? ""), r = s.match(/track[\/:]([A-Za-z0-9]{22})/); return r ? "spotify:track:" + r[1] : ""; }
    FileView { id: mark; path: Env.stateDir + "/spotify.json"; printErrors: false; blockLoading: true; onLoaded: { try { root.linked = JSON.parse(text()).linked === true; } catch (e) {} } }
    function _mark(v) { linked = v; mark.setText(JSON.stringify({ linked: v })); if (!v) { queue = []; playlists = []; devices = []; found = []; liked = false; } }
    component Ask: Process {
        id: ask
        property var then: null
        stdout: StdioCollector { onStreamFinished: { let r = {}; try { r = JSON.parse(text); } catch (e) { r = { error: L.t("Нет ответа") }; } if (r.relogin) root._mark(false); if (r.error) root.said = L.t(r.error); const t = ask.then; ask.then = null; if (t) t(r); ask.destroy(); } }
    }
    Component { id: asker; Ask {} }
    function _ask(args, then) { const a = asker.createObject(root, { then: then ?? null }); a.command = ["python3", "-I", Env.shellDir + "/scripts/spotify.py"].concat(args.slice(0, 1), [clientId], args.slice(1)); a.environment = { TACTO_LANG: L.lang }; a.running = true; }
    function login() { if (busy || !idOk) return; busy = true; said = L.t("Жду подтверждения в браузере"); _ask(["login"], r => { busy = false; if (r.ok) { _mark(true); said = L.t("Вход выполнен"); refresh(); } }); }
    function logout() { _ask(["logout"], () => { _mark(false); said = L.t("Вышел, ключ удалён"); }); }
    function call(args, then) { if (linked) _ask(args, then); }
    function refresh() { call(["queue"], r => queue = r.items ?? []); call(["playlists"], r => playlists = r.items ?? []); call(["devices"], r => devices = r.items ?? []); }
    function like() { if (!linked || !uri) return; const u = uri, v = !liked; liked = v; call([v ? "like" : "unlike", u], r => { if (!r.ok && u === uri) liked = !v; }); }
    function play(u) { call([u.includes(":track:") ? "track" : "context", u], () => later.restart()); }
    function enqueue(u) { call(["add", u], () => later.restart()); }
    function device(id) { call(["device", id], () => later.restart()); }
    function search(q) { asked = q; if (!linked || q.length < 2) { found = []; return; } typing.restart(); }
    Timer { id: later; interval: 900; onTriggered: root.refresh() }
    Timer { id: saved_; interval: 400; onTriggered: { const u = root.uri; root.call(["saved", u], r => { if (u === root.uri) root.liked = r.saved === true; }); } }
    Timer { id: typing; interval: 350; onTriggered: { const q = root.asked; root.call(["search", q], r => { if (q === root.asked) root.found = r.items ?? []; }); } }
}
