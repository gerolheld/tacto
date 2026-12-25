pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.core

// Профиль питания системы идёт за профилем производительности. В песочнице не меняется.
Singleton {
    id: root
    readonly property string current: PowerProfiles.profile === PowerProfile.Performance ? "performance" : PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver" : "balanced"
    readonly property string want: Perf.power
    property string applied: ""
    // При запуске не сбиваем профиль, который человек поставил мимо tacto: в обычной работе ставим его заново, только если
    // поменялась сама таблица. Режимы игры и экономии ставят своё всегда
    FileView { id: last; path: Env.stateDir + "/power"; blockLoading: true; printErrors: false }
    property bool begun: false
    function apply() {
        // На первом запуске сначала Care прочитает, что стоит в системе
        if (want === "keep" || !known || !Env.sandbox && !Env.linked) return;
        const kept = !begun && last.text().trim() === want && (Perf.chosen === "full" || Perf.chosen === "balance");
        begun = true; applied = want;
        if (kept) return;
        if (Env.sandbox) { console.info("профиль питания был бы:", want); return; }
        PowerProfiles.profile = want === "performance" ? PowerProfile.Performance : want === "power-saver" ? PowerProfile.PowerSaver : PowerProfile.Balanced;
        last.setText(want + "\n");
    }
    onWantChanged: apply()
    Connections { target: Env; function onLinkedChanged() { root.apply(); } }
    readonly property bool known: Care.done
    onKnownChanged: apply()
    Component.onCompleted: apply()
}
