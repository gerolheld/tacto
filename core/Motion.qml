pragma Singleton
import QtQuick
import Quickshell

// Характеры движения. Пружина задаётся парой: k жёсткость, z затухание (1 без отскока).
Singleton {
    id: root
    readonly property bool on: Settings.v.motion_on && Perf.shellAnim !== "none"
    readonly property bool brief: Settings.v.motion_reduced || Perf.shellAnim === "short"
    readonly property real speed: Settings.v.motion_speed
    readonly property real bounce: brief ? 0 : Settings.v.motion_bounce
    readonly property var src: Style.data.motion

    readonly property int fastMs: src.fast
    readonly property int normalMs: src.normal
    readonly property int slowMs: src.slow
    readonly property int staggerMs: brief ? 0 : src.stagger
    function ms(n) { return on ? n / speed * (brief ? 0.5 : 1) : 0; }

    function spring(k, z) {
        const zz = z >= 1 ? z : Math.min(1, 1 - (1 - z) * bounce);
        return { k: k * speed * speed * (brief ? 2 : 1), z: Math.max(0.18, zz) };
    }
    readonly property var space: spring(src.space[0], src.space[1])   // движение и размер
    readonly property var snap: spring(src.snap[0], src.snap[1])      // быстрый щелчок на место
    readonly property var gentle: spring(src.gentle[0], src.gentle[1])

    // Нажатие
    readonly property var feels: ({
        soft: { k: 420, z: 0.62, scale: 0.962, tilt: 5, pull: 3 },
        click: { k: 1150, z: 0.5, scale: 0.945, tilt: 8, pull: 4 },
        rubber: { k: 330, z: 0.3, scale: 0.905, tilt: 11, pull: 10 }
    })
    readonly property var feel: feels[Settings.v.motion_feel]
    readonly property var press: spring(feel.k * Style.data.press.slow, feel.z)
    readonly property real squash: brief ? 0 : Style.data.press.squash
    readonly property real shove: brief || !on ? 0 : Style.data.press.shove      // нажали, и соседи расступились
    readonly property real pressDepth: (1 - feel.scale) * Style.data.press.depth * (brief ? 0.5 : 1)
    readonly property real tilt: Settings.v.motion_tilt && !brief ? feel.tilt * Style.data.press.tilt : 0
    readonly property real magnet: Settings.v.motion_magnet && !brief ? 2.2 * Style.data.press.lift : 0
    readonly property real pull: brief ? 0 : feel.pull
    readonly property real lift: brief ? 0 : 0.012 * Style.data.press.lift
    readonly property bool ripple: Settings.v.motion_ripple && on && !brief && Style.data.press.ripple > 0
}
