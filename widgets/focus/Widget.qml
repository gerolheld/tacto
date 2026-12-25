import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../ui/dots.js" as Dots

// Фокус. Кольцо из четырёх четвертей: каждая это заход. На отдыхе красная четверть остывает.
Widget {
    id: root
    readonly property bool small: gh === 1
    readonly property bool wide: gw > gh
    round: gw === gh
    TactileSurface {
        id: face
        width: root.wide ? parent.height : parent.width; height: parent.height; radius: root.round ? Theme.pill(height) : root.corner; color: Theme.clear; wheelable: true; depth: 0.6; rippleColor: root.ink
        onClicked: Focus.toggle(); onSecondary: Focus.reset()
        onScrolled: d => { if (!Focus.fresh || Focus.phase !== "work") { Sfx.play("stop"); return; } const v = Math.max(5, Math.min(90, Settings.v.focus_work + (d > 0 ? 5 : -5))); Sfx.play(v === Settings.v.focus_work ? "stop" : "tick"); Settings.set("focus.work", v); }
        DotGrid {
            id: ring
            readonly property int n: root.small ? 25 : 39
            anchors.centerIn: parent; circle: true; cols: n; rows: n; cell: (Math.min(face.width, face.height) - (root.small ? 14 : 20)) / n; duration: Motion.normalMs; touch: root.alive; onColor: root.ink; offColor: root.off; accentColor: root.mark
            readonly property int steps: root.small ? 14 : 26       // точек по дуге: чаще перерисовывать незачем
            readonly property int filled: Math.round((root.demo && Focus.fresh ? 0.6 : Focus.progress) * steps)
            readonly property int round_: root.demo && Focus.fresh ? 2 : Focus.round
            frame: {
                const g = Dots.grid(n, n), c = (n - 1) / 2, R = c - 0.4, th = root.small ? 2 : 3, k = filled / steps, rest = Focus.phase !== "work", cur = round_;
                for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
                    const dx = x - c, dy = y - c, d = Math.sqrt(dx * dx + dy * dy); if (d > R || d <= R - th) continue;
                    let a = Math.atan2(dx, -dy) / (2 * Math.PI) * 4; if (a < 0) a += 4; const q = Math.floor(a) % 4, f = a - Math.floor(a); if (f < 0.07 || f > 0.93) continue;
                    const u = (f - 0.07) / 0.86, i = y * n + x;
                    if (rest) g[i] = q < cur ? 1 : q === cur ? (u < k ? 1 : root.mat === "red" ? 0.5 : 3) : 0.2;
                    else g[i] = q < cur ? 1 : q === cur ? (u < k ? (u > k - 1.6 / steps ? 3 : 1) : 0.34) : 0.2;
                }
                if (root.small) Dots.centered(g, n, n, String(Math.ceil(Focus.left / 60)), 9, 1);
                return g;
            }
        }
        DotText { id: time; visible: !root.small; anchors.centerIn: parent; anchors.verticalCenterOffset: -6; cell: ring.cell * 0.92; text: Focus.left >= 6000 ? String(Math.ceil(Focus.left / 60)) : Focus.text; onColor: root.ink; accentColor: root.mark; redChars: Focus.running ? ":" : ""; duration: Motion.normalMs }
        Txt { visible: !root.small; anchors.horizontalCenter: parent.horizontalCenter; y: time.y + time.height + 8; text: Focus.title; color: root.ink2; font.pixelSize: Theme.tS }
        Icon { visible: !root.small; anchors.horizontalCenter: parent.horizontalCenter; y: time.y - height - 12; size: 20; accent: false; color: Focus.running ? root.mark : root.ink2; name: Focus.phase !== "work" ? "cup" : Focus.quiet ? "bellOff" : Focus.running ? "pause" : "play" }
    }
    Column {
        visible: root.wide; x: parent.height; width: parent.width - x - Theme.m; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s
        SwapTxt { width: parent.width; height: 22; color: root.ink; strong: true; text: Focus.title }
        SwapTxt { width: parent.width; height: 18; color: root.ink2; pixelSize: Theme.tS; text: Focus.quiet ? L.t("Уведомления ждут") : Focus.running ? L.t("Идёт") : Focus.today ? L.t("Сегодня: ") + L.count(Focus.today, L.t("заход"), L.t("захода"), L.t("заходов")) : L.t("Нажми и начни") }
        Row { spacing: 2; x: -6; Btn { icon: Focus.running ? "pause" : "play"; size: 32; look: "ghost"; ink: root.ink; onClicked: Focus.toggle() } Btn { icon: "next"; size: 32; look: "ghost"; ink: root.ink; onClicked: Focus.skip() } Btn { icon: "refresh"; size: 32; look: "ghost"; ink: root.ink; onClicked: Focus.reset() } }
    }
}
