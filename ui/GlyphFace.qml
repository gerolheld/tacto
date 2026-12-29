import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "dots.js" as Dots
import "pet.js" as Pet

// Точечный экран. auto сам решает, что важнее: громкость, уведомление, таймер. В остальное время там живёт Точка.
DotGrid {
    id: root
    property string face: "auto"
    property string flash: ""
    property bool live: true
    readonly property string now: face !== "auto" ? face : flash ? flash : Countdown.running || Countdown.done ? "timer" : "pet"
    paced: dance; circle: true; cols: 25; rows: 25; cell: Math.min(width, height) / 25
    duration: now === "pet" ? Motion.fastMs : now === "music" ? 0 : Motion.normalMs   // полосы и так идут кадр за кадром
    // Точка: смотрит за курсором, моргает, танцует под музыку, устаёт к ночи и спит, когда за компьютером никого
    property bool alive: true
    property point look: Qt.point(0, 0)      // куда смотреть, -1..1
    property string mood_: ""                // ненадолго: happy, wow, dizzy
    property bool blink: false
    property int beat: 0
    readonly property int hour: clock.date.getHours()
    readonly property bool dance: now === "pet" && Players.playing && Perf.visualizer !== "no"
    readonly property string mood: mood_ ? mood_ : away.isIdle ? "sleep" : dance ? "music" : Sys.cpu > 0.85 && live ? "hot" : hour < 6 || hour > 22 ? "tired" : "calm"
    function feel(m, ms) { mood_ = m; back.interval = ms; back.restart(); }
    function poke() { if (away.isIdle) return; feel(mood_ === "wow" || mood_ === "happy" ? "dizzy" : Math.random() < 0.5 ? "wow" : "happy", 1500); Sfx.play("press"); }
    Timer { id: back; onTriggered: root.mood_ = "" }
    IdleMonitor { id: away; timeout: 240; enabled: root.live && root.now === "pet" }
    Timer { running: root.live && root.alive && root.now === "pet" && ["calm", "tired", "hot"].includes(root.mood); repeat: true; interval: 3800; onTriggered: { interval = 2600 + Math.random() * 5200; root.blink = true; open.restart(); } }
    Timer { id: open; interval: 130; onTriggered: root.blink = false }
    Timer { running: root.live && root.alive && root.now === "pet" && ["sleep", "hot", "music"].includes(root.mood); repeat: true; interval: root.mood === "sleep" ? 1400 : root.mood === "hot" ? 260 : 420; onTriggered: root.beat++ }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Timer { id: off; interval: 2200; onTriggered: root.flash = "" }
    Connections { target: Ctl; enabled: root.face === "auto"; function onOsd(k) { root.flash = k === "mic" ? "" : k; off.restart(); } }
    Connections { target: Notifs; enabled: root.face === "auto"; function onArrived() { root.flash = "bell"; off.interval = 3000; off.restart(); } }
    Item {
        Watch { target: Cava; active: (root.now === "music" || root.dance) && root.live }
        Watch { target: Sys; active: (root.now === "system" || root.now === "pet") && root.live }
    }
    frame: {
        const g = Dots.grid(25, 25), num = (v, k, red) => { Dots.ring(g, 25, 11, 2, k, 1, 0.13); Dots.centered(g, 25, 25, v, 9, red ? 3 : 1); };
        if (now === "pet") return Pet.draw({ mood: mood, lx: Math.round(look.x * 3), ly: Math.round(look.y * 2), blink: blink, beat: beat, hop: mood === "music" ? beat % 2 : 0, bars: mood === "music" ? Cava.bars : null });
        if (now === "volume") num(Audio.muted ? "--" : String(Math.round(Audio.volume * 100)), Audio.muted ? 0 : Audio.volume, Audio.muted);
        else if (now === "brightness") num(String(Math.round(Bright.value * 100)), Bright.value);
        else if (now === "system") num(String(Math.round(Sys.cpu * 100)), Sys.cpu, Sys.cpu > 0.9);
        else if (now === "timer") {
            const s = Countdown.left, m = Math.floor(s / 60);
            Dots.dial(g, Countdown.done ? 600 : s, Countdown.done ? 1 : Countdown.progress, Countdown.done ? 3 : 1);
            if (Countdown.done) Dots.art(g, 25, 25, ["r", "r", "r", "r", "r", " ", "r"].map(x => x + x), 12, 9); else if (m >= 10) Dots.centered(g, 25, 25, String(m), 9, 1); else { Dots.centered(g, 25, 25, m + ":" + String(s % 60).padStart(2, "0"), 9, 1); }
        } else if (now === "bell") Dots.art(g, 25, 25, ["     #     ", "    ###    ", "   #####   ", "  #######  ", "  #######  ", "  #######  ", " ######### ", "###########", "           ", "    rrr    "], 7, 7);
        else if (now === "music") { Cava.bars.forEach((b, i) => { const h = Math.max(1, Math.round(b * 17)), x = i * 2; if (x > 24) return; for (let y = 0; y < h; y++) { const yy = 12 + (y % 2 ? 1 : -1) * Math.ceil(y / 2); Dots.put(g, 25, 25, x, yy, y >= 13 ? 3 : 1); } }); }
        else if (now === "date") { Dots.centered(g, 25, 25, String(clock.date.getDate()), 7, 1); Dots.centered(g, 25, 25, L.dotDay(clock.date.getDay()).toUpperCase(), 16, 0.45); }
        else { const h = Qt.formatTime(clock.date, "HH"), m = Qt.formatTime(clock.date, "mm"); Dots.centered(g, 25, 25, h, 4, 1); Dots.centered(g, 25, 25, m, 14, 1); }
        return g;
    }
}
