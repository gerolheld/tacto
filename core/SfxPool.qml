import QtQuick
import QtMultimedia
import Quickshell

// Один набор звуков в памяти. Имена файлов даёт tools/gen/sounds.py
Scope {
    id: root
    property string set: "dot"
    readonly property var files: {
        const o = ["stop", "on", "off", "lift", "drop", "open", "close", "hover", "notify", "error", "shutter"];
        for (let i = 0; i < 9; i++) o.push("tick" + i);
        for (const n of ["press", "release"]) for (const s of "lcr") for (let i = 0; i < 3; i++) o.push(n + "_" + s + i);
        return o;
    }
    readonly property bool ready: { const l = all.instances; return l.length === files.length && l[0].status === SoundEffect.Ready && l[l.length - 1].status === SoundEffect.Ready; }
    // Тот же звук ещё звучит: не начинать заново, обрыв на полуслове слышен как треск
    function play(file, f) { const i = files.indexOf(file); if (i < 0) return; const s = all.instances[i]; if (s.playing) return; s.volume = Settings.v.sfx_volume * f; s.play(); }
    Variants {
        id: all
        model: root.files
        SoundEffect { required property var modelData; source: root.set ? Env.asset("sounds/" + root.set + "/" + modelData + ".wav") : "" }
    }
}
