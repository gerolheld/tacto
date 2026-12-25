pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Яркость. У ноутбука это подсветка экрана (меняет logind, права не нужны), у монитора команда по DDC (ddcutil).
// Команды не копятся: уходит только последнее значение.
Singleton {
    id: root
    property bool available: Env.sandbox
    property int bus: -1
    property string panel: ""       // подсветка ноутбука: имя в /sys/class/backlight
    property int panelMax: 0
    property real value: 0.8        // 0..1
    property string why: ""         // почему недоступна
    property int _want: -1
    property bool _armed: false
    readonly property int step: Settings.v.display_briStep
    function set(v) {
        v = Math.max(0, Math.min(1, v));
        if (Math.abs(v - value) < 0.004) return;
        value = v; if (_armed) Ctl.osd("brightness");
        if (Env.sandbox || !available) return;
        _want = Math.round(v * 100); _push();
    }
    function add(d) { set(Math.round(value * 100 + d) / 100); }
    function _push() {
        if (put.running || _want < 0) return;
        put.command = panel ? ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", panel, String(Math.max(1, Math.round(_want / 100 * panelMax)))]       // ноль у многих экранов гасит подсветку совсем
            : ["ddcutil", "--bus", String(bus), "--noverify", "setvcp", "10", String(_want)];
        _want = -1; put.running = true;
    }
    Process { id: put; onExited: root._push() }
    Process {
        running: !Env.sandbox
        command: ["sh", "-c", "for t in firmware platform raw; do for d in /sys/class/backlight/*; do [ \"$(cat \"$d/type\" 2>/dev/null)\" = $t ] || continue; echo \"экран $(basename \"$d\") $(cat \"$d/brightness\") $(cat \"$d/max_brightness\")\"; exit; done; done; command -v ddcutil >/dev/null || { echo нет; exit; }; c=\"$0/ddc-bus\"; b=$(cat \"$c\" 2>/dev/null); if [ -z \"$b\" ]; then b=$(ddcutil detect --brief 2>/dev/null | sed -n 's|.*I2C bus: */dev/i2c-||p' | head -1); [ -n \"$b\" ] && echo \"$b\" > \"$c\"; fi; echo \"$b $(ddcutil --bus \"$b\" --brief getvcp 10 2>/dev/null)\"", Env.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().match(/^экран (\S+) (\d+) (\d+)$/);
                if (p && +p[3] > 0) { root.panel = p[1]; root.panelMax = +p[3]; root.value = +p[2] / +p[3]; root.available = true; return; }
                const m = text.trim().match(/^(\d+) VCP 10 C (\d+) (\d+)/);
                if (m) { root.bus = +m[1]; root.value = +m[2] / +m[3]; root.available = true; }
                else root.why = text.startsWith("нет") ? L.t("Не установлен ddcutil") : L.t("Монитор не отвечает по DDC");
            }
        }
    }
    Timer { interval: 1500; running: true; onTriggered: root._armed = true }
}
