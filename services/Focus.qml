pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Фокус: четыре захода с отдыхом между ними. Заход начинает человек, отдых идёт сам. Переживает перезапуск оболочки.
Singleton {
    id: root
    property string phase: "work"    // work, rest, long
    property int round: 0            // 0..3
    property bool running: false
    property real until: 0           // когда закончится, мс
    property int left: total
    property int today: 0            // заходов за сегодня
    property string _day: ""
    readonly property int total: 60 * (phase === "work" ? Settings.v.focus_work : phase === "rest" ? Settings.v.focus_rest : Settings.v.focus_long)
    readonly property real progress: total > 0 ? Math.max(0, Math.min(1, 1 - left / total)) : 0
    readonly property bool fresh: left === total && !running
    readonly property bool quiet: running && phase === "work" && Settings.v.focus_quiet     // служба уведомлений придерживает обычные
    readonly property string text: { const z = n => String(n).padStart(2, "0"); return z(Math.floor(left / 60)) + ":" + z(left % 60); }
    readonly property string title: phase === "work" ? L.t("Заход ") + (round + 1) + L.t(" из 4") : phase === "rest" ? L.t("Отдых") : L.t("Длинный отдых")
    signal finished()
    onTotalChanged: if (!running) left = total
    function _date() { const d = new Date(); return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate(); }
    function toggle() { if (running) running = false; else { until = Date.now() + left * 1000; running = true; } Sfx.play(running ? "on" : "off"); _keep(); }
    function reset() { running = false; if (left === total) { phase = "work"; round = 0; } left = total; _keep(); }     // второй раз: весь круг сначала
    function skip() { _next(false); Sfx.play("tick"); }
    function _next(done) {
        const was = phase; running = false;
        if (was === "work") { if (done) { const d = _date(); today = _day === d ? today + 1 : 1; _day = d; } phase = round === 3 ? "long" : "rest"; }
        else { round = was === "long" ? 0 : round + 1; phase = "work"; }
        left = total;
        if (done) {
            if (was === "work") { until = Date.now() + left * 1000; running = true; }
            finished(); Sfx.play("notify");
            Env.run(["notify-send", "-a", L.t("Фокус"), "-t", "12000", was === "work" ? L.t("Пора отдохнуть") : L.t("Пора продолжать"), was === "work" ? L.t("Отдых уже идёт: ") + L.count(Math.round(total / 60), L.t("минута"), L.t("минуты"), L.t("минут")) : L.t("Нажми на виджет, чтобы начать заход")]);
        }
        _keep();
    }
    Timer { interval: 250; repeat: true; running: root.running; onTriggered: { const l = Math.max(0, Math.ceil((root.until - Date.now()) / 1000)); if (l !== root.left) root.left = l; if (l === 0) root._next(true); } }

    property bool _read: false
    function _keep() { if (_read) file.setText(JSON.stringify({ phase: phase, round: round, running: running, until: until, left: left, today: today, day: _day })); }
    FileView {
        id: file
        path: Env.stateDir + "/focus.json"; printErrors: false
        onLoadFailed: root._read = true
        onLoaded: {
            if (root._read) return; root._read = true;
            let j; try { j = JSON.parse(text()); } catch (e) { return; }
            if (!["work", "rest", "long"].includes(j.phase)) return;
            root.phase = j.phase; root.round = Math.max(0, Math.min(3, j.round | 0)); root._day = String(j.day ?? ""); root.today = root._day === root._date() ? j.today | 0 : 0;
            root.left = Math.max(1, Math.min(root.total, j.left | 0)); root.until = +j.until || 0;
            // Пока оболочки не было, заход мог закончиться: тогда просто ждём следующего, без запоздалого звонка
            if (j.running) { if (root.until > Date.now()) root.running = true; else root._next(false); }
        }
    }
}
