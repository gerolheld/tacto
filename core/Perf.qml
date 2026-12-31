pragma Singleton
import QtQuick
import Quickshell
import "schema.js" as Schema

// Профили производительности. Меняет их только пользователь. Пауза (игра на весь экран) накладывается сверху
// и в самом профиле ничего не трогает, поэтому после выхода из игры всё идёт дальше как было.
Singleton {
    id: root
    property bool paused: false      // включает служба Games
    // После паузы всё просыпается по очереди: 1 виджеты, 2 визуализатор, 3 живые обои. Ступени переключает тоже Games
    property int woken: 3
    property string gameName: ""
    // Игровой оверлей открыт поверх игры: он сам оживает на это время, обои и виджеты продолжают стоять. Включает Ctl, снимает оверлей
    property bool guest: false
    property bool visit: false       // поверх игры выехало уведомление: на это время анимации тоже нужны. Включает GameNote
    readonly property string chosen: Settings.v.perf_profile
    readonly property string active: chosen
    readonly property var icons: ({ full: "bolt", balance: "balance", game: "rocket", eco: "leaf" })
    readonly property string icon: icons[active] ?? "gauge"
    // Режим производительности одной кнопкой: второе нажатие возвращает прежний профиль
    property string _back: "full"
    function toggle() { if (chosen === "game") Settings.set("perf.profile", _back); else { _back = chosen; Settings.set("perf.profile", "game"); } }
    readonly property var matrix: Settings.v.perf_matrix
    readonly property string title: Schema.profiles.find(p => p[0] === active)[1]

    function rowDefault(profile, row) { return Schema.perfRows.find(r => r.k === row).d[Schema.profiles.findIndex(p => p[0] === profile)]; }
    function get(profile, row) {
        const o = matrix[profile], val = o ? o[row] : undefined, r = Schema.perfRows.find(x => x.k === row);
        return r.o.some(x => x[0] === val) ? val : rowDefault(profile, row);
    }
    function set(profile, row, val) {
        const m = JSON.parse(JSON.stringify(matrix));
        if (!m[profile]) m[profile] = {};
        if (val === rowDefault(profile, row)) delete m[profile][row]; else m[profile][row] = val;
        if (!Object.keys(m[profile]).length) delete m[profile];
        Settings.set("perf.matrix", m);
    }
    readonly property string shellAnim: paused && !guest && !visit ? "none" : get(active, "shellAnim")
    readonly property string winFx: get(active, "winFx")
    readonly property string gaps: get(active, "gaps")
    readonly property string widgets: get(active, "widgets")
    readonly property string visualizer: paused || woken < 2 ? "no" : get(active, "visualizer")
    readonly property string wall: get(active, "wall")
    readonly property string sounds: paused && !guest ? "no" : get(active, "sounds")
    readonly property string notifs: paused && get(active, "notifs") === "all" ? "urgent" : get(active, "notifs")
    readonly property string power: get(active, "power")
}
