import QtQuick
import QtMultimedia
import Quickshell

Scope {
    id: root
    readonly property var names: ["press", "release", "tick", "stop", "on", "off", "lift", "drop", "open", "notify", "error"]
    function play(name) { const i = names.indexOf(name); if (i >= 0) set.instances[i].play(); }
    Variants {
        id: set
        model: root.names
        SoundEffect {
            required property var modelData
            source: Env.asset("sounds/" + modelData + ".wav")
            volume: Settings.v.sfx_volume
        }
    }
}
