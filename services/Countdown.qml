pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Таймер: один на всю оболочку, виден и в виджете, и на точечном экране.
Singleton {
    id: root
    property int total: 300          // секунд
    property real until: 0           // когда закончится, мс
    property int left: total
    property bool running: false
    property bool done: false
    property bool held: false        // стоит на паузе: «+1 мин» может сравнять остаток с целым, и по числам этого уже не видно
    readonly property real progress: total > 0 ? left / total : 0
    readonly property string text: { const h = Math.floor(left / 3600), m = Math.floor(left % 3600 / 60), s = left % 60, z = n => String(n).padStart(2, "0"); return h ? h + ":" + z(m) + ":" + z(s) : z(m) + ":" + z(s); }
    function setTotal(s) { if (running) return; total = Math.max(60, Math.min(5400, s)); left = total; done = held = false; }
    function toggle() { if (done) { reset(); return; } if (running) running = false; else { until = Date.now() + left * 1000; running = true; } held = !running; Sfx.play(running ? "on" : "off"); }
    // Сначала пуск, потом снимаем «вышло»: иначе островок на миг решил бы, что таймера нет, и закрыл карточку
    function again() { left = total; until = Date.now() + left * 1000; running = true; done = held = false; Sfx.play("on"); }
    function more(s) { if (running) until += s * 1000; total = Math.max(total, left + s); left += s; }
    function reset() { running = done = held = false; left = total; }
    Timer {
        interval: 250; repeat: true; running: root.running
        onTriggered: {
            const l = Math.max(0, Math.ceil((root.until - Date.now()) / 1000)); if (l !== root.left) root.left = l;
            if (l === 0) { root.running = root.held = false; root.done = true; Sfx.play("notify"); if (!Isle.takes("timer")) Env.run(["notify-send", "-a", L.t("Таймер"), "-u", "critical", L.t("Время вышло"), L.t("Прошло ") + L.count(Math.round(root.total / 60), L.t("минута"), L.t("минуты"), L.t("минут"))]); }
        }
    }
}
