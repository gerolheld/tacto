pragma Singleton
import QtQuick
import Quickshell
import qs.core
import "craft.js" as C

// Свои виджеты: откуда берутся значения, какие бывают блоки и что у них настраивается.
// Служба появляется вместе с первым своим виджетом. Сама ничего не опрашивает: источник включает тот, кто его показывает (needs).
Singleton {
    id: root
    // Звук одним числом
    property real bass: 0
    property real mid: 0
    property real high: 0
    property real loud: 0
    property real beat: 0
    function _hear(w, dt) { const a = (i, j) => { let s = 0; for (let k = i; k < j; k++) s += w[k]; return s / (j - i); }; bass = a(0, 6); mid = a(6, 18); high = a(18, 32); loud = (bass + mid + high) / 3; beat = beat < 0.01 ? 0 : beat * Math.exp(-dt * 6); pulse(dt); }
    signal pulse(real dt)            // пришёл кадр звука. Всё, что ведёт звук, движется в этом ритме и своих кадров не просит
    Connections { target: Cava; function onTick(dt) { if (root.rehearse && Cava.wave.some(v => v > 0.05)) real_.restart(); if (!root.faking) root._hear(Cava.wave, dt); } function onBeatsChanged() { root.beat = Math.max(0.5, Cava.force); } }
    // Пока музыки нет, а виджет собирают, звук понарошку. Включает окно сборки и выключает, когда закрылось
    property bool rehearse: false
    readonly property bool faking: rehearse && !(Cava.want && real_.running) && Motion.on
    Timer { id: real_; interval: 1500 }      // настоящий звук слышен прямо сейчас
    property real _p: 0
    Timer { running: root.faking; interval: 33; repeat: true; onTriggered: { root._p += 0.033; const p = root._p, hit = Math.pow(Math.max(0, Math.sin(p * 6.5)), 3); root.bass = 0.25 + 0.7 * hit; root.mid = 0.45 + 0.3 * Math.sin(p * 2.1); root.high = 0.35 + 0.25 * Math.sin(p * 3.7 + 1); root.loud = (root.bass + root.mid + root.high) / 3; root.beat = hit; root.pulse(0.033); } }
    onFakingChanged: if (!faking && !Cava.want) bass = mid = high = loud = beat = 0
    property var page: null          // открытое окно сборки, для проверок
    property var draft: null         // правка, которую закрыли без «Готово»
    property string hand: ""         // этот слой сейчас тянут мышью: он идёт за рукой без пружины

    readonly property QtObject mins: QtObject { property int watchers: 0 }
    readonly property QtObject secs: QtObject { property int watchers: 0 }
    SystemClock { id: clock; enabled: root.mins.watchers + root.secs.watchers > 0; precision: root.secs.watchers > 0 ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property date now: clock.date
    function _pct(v) { return Math.round(v * 100) + "%"; }
    function _deg(v) { return Math.round(v * 100) + "°"; }
    // num: 0..1, text: строкой, fmt: как написать само число, need: кого разбудить, s: пример для показа
    readonly property var sources: ({
        bass: { n: L.t("Басы"), g: "sound", need: "cava", num: () => root.bass, s: 0.75 }, mid: { n: L.t("Середина"), g: "sound", need: "cava", num: () => root.mid, s: 0.6 }, high: { n: L.t("Высокие"), g: "sound", need: "cava", num: () => root.high, s: 0.5 },
        loud: { n: L.t("Вся музыка"), g: "sound", need: "cava", num: () => root.loud, s: 0.6 }, beat: { n: L.t("Удар"), g: "sound", need: "cava", num: () => root.beat, s: 0.7 },
        left: { n: L.t("Левый канал"), g: "sound", need: "levels", num: () => Levels.left, s: 0.6 }, right: { n: L.t("Правый канал"), g: "sound", need: "levels", num: () => Levels.right, s: 0.7 },
        title: { n: L.t("Название"), g: "track", text: () => Players.title, s: L.t("Название песни") }, artist: { n: L.t("Исполнитель"), g: "track", text: () => Players.artist, s: L.t("Исполнитель") },
        progress: { n: L.t("Ход песни"), g: "track", need: "players", num: () => Players.progress, s: 0.4 }, pos: { n: L.t("Прошло"), g: "track", need: "players", text: () => Players.time(Players.position), s: "1:24" }, len: { n: L.t("Длина"), g: "track", text: () => Players.time(Players.length), s: "3:40" }, vol: { n: L.t("Громкость"), g: "track", num: () => Math.min(1, Audio.volume), s: 0.6 },
        cpu: { n: L.t("Процессор"), g: "pc", need: "sys", num: () => Sys.cpu, s: 0.35 }, gpu: { n: L.t("Видеокарта"), g: "pc", need: "gpu", num: () => Sys.gpu, s: 0.6 }, mem: { n: L.t("Память"), g: "pc", need: "sys", num: () => Sys.mem, s: 0.5 }, disk: { n: L.t("Диск"), g: "pc", need: "sys", num: () => Sys.disk, s: 0.7 },
        temp: { n: L.t("Температура процессора"), g: "pc", need: "sys", num: () => Math.min(1, Sys.temp / 100), fmt: root._deg, s: 0.52 }, gtemp: { n: L.t("Температура видеокарты"), g: "pc", need: "sys", num: () => Math.min(1, Sys.gpuTemp / 100), fmt: root._deg, s: 0.58 },
        down: { n: L.t("Загрузка из сети"), g: "pc", need: "net", num: () => root._net(Net.down), text: () => Net.speed(Net.down), s: 0.5, st: "4,2 " + L.t("МБ/с") }, upl: { n: L.t("Отдача в сеть"), g: "pc", need: "net", num: () => root._net(Net.up), text: () => Net.speed(Net.up), s: 0.3, st: "0,8 " + L.t("МБ/с") }, bat: { n: L.t("Заряд"), g: "pc", num: () => Battery.level / 100, s: 0.8 },
        time: { n: L.t("Время"), g: "time", need: "min", text: () => Qt.formatTime(root.now, "HH:mm"), live: true }, times: { n: L.t("Время с секундами"), g: "time", need: "sec", text: () => Qt.formatTime(root.now, "HH:mm:ss"), live: true }, date: { n: L.t("Дата"), g: "time", need: "min", text: () => L.date(root.now), live: true }, week: { n: L.t("День недели"), g: "time", need: "min", text: () => L.cap(L.daysLong[root.now.getDay()]), live: true },
        sec: { n: L.t("Ход минуты"), g: "time", need: "sec", num: () => root.now.getSeconds() / 60, text: () => Qt.formatTime(root.now, "ss"), live: true }, min: { n: L.t("Ход часа"), g: "time", need: "min", num: () => root.now.getMinutes() / 60, text: () => Qt.formatTime(root.now, "mm"), live: true }, hour: { n: L.t("Ход часовой стрелки"), g: "time", need: "min", num: () => (root.now.getHours() % 12 + root.now.getMinutes() / 60) / 12, text: () => Qt.formatTime(root.now, "HH"), live: true }, day: { n: L.t("Ход дня"), g: "time", need: "min", num: () => (root.now.getHours() * 60 + root.now.getMinutes()) / 1440, live: true },
        timer: { n: L.t("Таймер"), g: "more", num: () => Countdown.progress, text: () => Countdown.text, live: true }, wtemp: { n: L.t("Погода, градусы"), g: "more", need: "weather", text: () => Weather.now ? Weather.deg(Weather.now.t) : "–", s: "17°" }, wname: { n: L.t("Погода словами"), g: "more", need: "weather", text: () => Weather.now ? Weather.names[Weather.now.code] : L.t("Назови город в настройках погоды"), s: L.t("Ясно") },
        own: { n: L.t("Свой текст"), g: "more", text: () => "" }
    })
    readonly property var groups: [["sound", L.t("Звук")], ["track", L.t("Песня")], ["pc", L.t("Компьютер")], ["time", L.t("Время")], ["more", L.t("Остальное")]]
    function _net(b) { return b < 1500 ? 0 : Math.min(1, 0.12 + 0.88 * Math.log(b / 1500) / Math.log(60e6 / 1500)); }
    // Список для выбора: type num или text
    function choices(type) { return Object.keys(sources).filter(k => (type === "num" ? sources[k].num : true) && (k !== "bat" || Battery.has) && (k !== "gpu" || Sys.hasGpu)); }
    function named(k) { return sources[k]?.n ?? L.t("Ничего"); }
    // show: виджет показывают в меню, а настоящих данных может и не быть
    function num(k, show) { const s = sources[k]; if (!s?.num) return 0; if (show && !s.live) { if (s.g !== "sound") return s.s; if (faking) return s.need === "levels" ? loud : s.num(); if (!Cava.want) return s.s; } return Math.max(0, Math.min(1, s.num())); }
    // v: само число, уже сглаженное, чтобы проценты досчитывали, а не прыгали
    function text(l, v, show) { const s = sources[l.src]; if (l.src === "own") return l.text || L.t("Текст"); if (!s) return ""; if (show && !s.live) { if (s.st) return s.st; if (typeof s.s === "string") return l.src === "title" && Players.has ? Players.title : l.src === "artist" && Players.has ? Players.artist : s.s; } return s.text ? s.text() : (s.fmt ?? _pct)(v); }
    // Кого разбудить ради этого рисунка
    function needs(d) { const o = {}; d.l.forEach(l => { if (l.hide) return; if (l.k === "wave" || l.k === "ring") o.cava = 1; for (const k of [l.src, l.by]) { const n = sources[k]?.need; if (n) o[n] = 1; } }); return o; }
    function asks() { return JSON.stringify({ cava: Cava.watchers, levels: Levels.watchers, sys: Sys.watchers, net: Net.watchers, min: mins.watchers, sec: secs.watchers, on: Cava.want }); }      // кто кого просит, для проверок
    function tidy(d) { return C.tidy(d); }
    // Насколько тяжёл: чаще всего рисует звук, датчики меняются раз в две секунды
    function weight(d) { let s = 0; const live = k => sources[k]?.g === "sound"; d.l.forEach(l => { if (l.hide) return; if (l.k === "wave" || l.k === "ring") s += 3; else if (live(l.src) || live(l.by)) s += 1.5; else if (l.roll) s += 1.5; else s += 0.2; }); return s; }

    readonly property var kinds: ({ wave: [L.t("Звук полосой"), "bars"], ring: [L.t("Звук кольцом"), "pulse"], dial: [L.t("Дуга"), "gauge"], bar: [L.t("Шкала"), "minus"], text: [L.t("Текст"), "text"], cover: [L.t("Обложка"), "note"], pic: [L.t("Картинка"), "image"], shape: [L.t("Фигура"), "tiles"], icon: [L.t("Значок"), "star"] })
    readonly property var kindIds: C.order
    readonly property var icons: ["star", "note", "headphones", "play", "pause", "next", "prev", "shuffle", "volume", "mic", "bell", "sun", "moon", "leaf", "bolt", "cpu", "ram", "disk", "temp", "gauge", "game", "rocket", "terminal", "folder", "globe", "camera", "clock", "timer", "calendar", "home", "user", "settings", "apps", "search", "lock"]
    readonly property var ready: C.ready.map((r, i) => Object.assign({}, r, { n: [L.t("Кольцо с обложкой"), L.t("Волна"), L.t("Зеркало"), L.t("Пульс басов"), L.t("Приборы ПК"), L.t("Часы-дуга"), L.t("Титры"), L.t("Минимум")][i] }))
    readonly property var taps: [["", L.t("Ничего")], ["play", L.t("Пауза и пуск")], ["next", L.t("Следующая")], ["prev", L.t("Предыдущая")], ["mute", L.t("Без звука")], ["timer", L.t("Таймер")], ["launcher", L.t("Лаунчер")], ["quick", L.t("Быстрые настройки")], ["dash", L.t("Дашборд")], ["overview", L.t("Обзор окон")], ["settings", L.t("Настройки")], ["shot", L.t("Снимок области")], ["wall", L.t("Сменить обои")], ["theme", L.t("Светлая и тёмная")], ["app", L.t("Программа")]]
    readonly property var wheels: [["", L.t("Ничего")], ["volume", L.t("Громкость")], ["track", L.t("Треки")], ["bright", L.t("Яркость")], ["desks", L.t("Рабочие столы")]]
    function act(l) {
        if (l.tap === "next") Players.next(); else if (l.tap === "prev") Players.prev(); else if (l.tap === "timer") Countdown.toggle();
        else if (l.tap === "app") { const e = DesktopEntries.heuristicLookup(l.app); if (e) e.execute(); else { Sfx.play("error"); return; } } else Acts.run(l.tap);
        Sfx.play("release");
    }

    // Что настраивается у слоя: три шага и «Ещё». t: src источник, tone цвет, остальное как в OptRow
    function knobs(l) {
        const k = l.k, wave = k === "wave" || k === "ring", scale = k === "dial" || k === "bar", dots = wave ? l.skin < 3 : l.skin > 0, out = [];
        const a = [], b = [], c = [], m = [], t = [], p = [];
        if (scale) a.push({ k: "src", t: "src", d: "", type: "num" });
        if (k === "text") { a.push({ k: "src", t: "src", d: "", type: "text" }); if (l.src === "own") a.push({ k: "text", t: "string", d: "", n: L.t("Надпись"), h: L.t("Любые слова") }); }
        if (k === "pic") a.push({ k: "path", t: "string", d: "", n: L.t("Файл"), h: "~/Pictures/" + L.t("картинка") + ".png" });
        if (k === "icon") a.push({ k: "icon", t: "icon", d: "star" });
        if (wave) {
            b.push({ k: "skin", t: "enum", d: 1, n: L.t("Рисунок"), o: [[0, L.t("Точки")], [1, L.t("Палочки")], [2, L.t("Кирпичики")], [3, L.t("Линия")], [4, L.t("Заливка")]] });
            if (k === "wave") b.push({ k: "form", t: "enum", d: 0, n: L.t("Откуда растёт"), o: [[0, L.t("Снизу")], [1, L.t("Сверху")], [2, L.t("От середины")]] }); else b.push({ k: "hole", t: "real", d: 0.5, min: 0, max: 0.9, step: 0.05, n: L.t("Пустая середина") });
            if (dots) b.push({ k: "count", t: "int", d: 32, min: 8, max: 120, step: 4, n: L.t("Сколько") }, { k: "gap", t: "real", d: 0.35, min: 0, max: 0.85, step: 0.05, n: L.t("Промежутки") }, { k: "bend", t: "real", d: 1, min: 0, max: 1, step: 0.1, n: L.t("Скругление") }, { k: "peak", t: "bool", d: false, n: L.t("Вершины") }, { k: "rest", t: "bool", d: true, n: L.t("Видно и в тишине") });
            else b.push({ k: "bold", t: "int", d: 3, min: 1, max: 14, step: 1, n: L.t("Толщина линии"), u: "px" });
            b.push({ k: "twin", t: "bool", d: false, n: L.t("Зеркально") });
        }
        if (scale) {
            b.push({ k: "skin", t: "enum", d: 0, n: L.t("Рисунок"), o: [[0, L.t("Сплошная")], [1, L.t("Точки")], [2, L.t("Деления")]] });
            if (k === "dial") b.push({ k: "sweep", t: "int", d: 270, min: 60, max: 360, step: 10, n: L.t("Размах"), u: "°" }, { k: "thick", t: "real", d: 0.14, min: 0.02, max: 0.6, step: 0.02, n: L.t("Толщина") }); else b.push({ k: "up", t: "bool", d: false, n: L.t("Снизу вверх") });
            if (dots) b.push({ k: "count", t: "int", d: 40, min: 4, max: 120, step: 2, n: L.t("Сколько") }, { k: "gap", t: "real", d: 0.35, min: 0, max: 0.85, step: 0.05, n: L.t("Промежутки") });
            b.push({ k: "bend", t: "real", d: 1, min: 0, max: 1, step: 0.1, n: L.t("Скругление") }, { k: "rest", t: "bool", d: true, n: L.t("Видна дорожка") });
        }
        if (k === "text") b.push({ k: "font", t: "enum", d: "num", n: L.t("Шрифт"), o: [["num", L.t("Цифры")], ["head", L.t("Заголовок")], ["dot", L.t("Точки")], ["ui", L.t("Обычный")], ["mono", L.t("Ровный")]] }, { k: "align", t: "enum", d: 0, n: L.t("Прижать"), o: [[0, L.t("Влево")], [1, L.t("К середине")], [2, L.t("Вправо")]] }, { k: "heavy", t: "bool", d: true, n: L.t("Жирный") });
        if (k === "cover" || k === "pic" || k === "shape") b.push({ k: "r", t: "real", d: 0.2, min: 0, max: 1, step: 0.05, n: L.t("Скругление") }, { k: "square", t: "bool", d: true, n: L.t("Ровные стороны") });
        if (k === "shape") b.push({ k: "line", t: "int", d: 0, min: 0, max: 20, step: 1, n: L.t("Только обводка, 0: заливка"), u: "px" });
        if (k !== "cover" && k !== "pic") { c.push({ k: "c", t: "tone", d: "ink" }); if (k !== "text" && k !== "icon" || l.how.includes("color") && l.by) c.push({ k: "c2", t: "tone", d: "", n: L.t("Второй цвет"), none: true }); if (wave && l.c2) c.push({ k: "way", t: "enum", d: 0, n: L.t("Как перетекает"), o: [[0, L.t("По высоте")], [1, L.t("Вдоль")]] }); }
        c.push({ k: "op", t: "real", d: 1, min: 0.05, max: 1, step: 0.05, n: L.t("Плотность") });
        m.push({ k: "by", t: "src", d: "", type: "num", none: true });
        if (l.by) m.push({ k: "how", t: "many", d: ["size"], n: L.t("Что меняется"), o: [["size", L.t("Размер")], ["op", L.t("Яркость")], ["spin", L.t("Поворот")], ["up", L.t("Подскок")]].concat(k === "cover" || k === "pic" ? [] : [["color", L.t("Цвет")]]) }, { k: "amt", t: "real", d: 0.4, min: 0.05, max: 1, step: 0.05, n: L.t("Насколько") }, { k: "soft", t: "enum", d: 1, n: L.t("Как движется"), o: [[0, L.t("Резко")], [1, L.t("Мягко")], [2, L.t("Лениво")]] });
        m.push({ k: "roll", t: "bool", d: false, n: L.t("Крутится, пока играет музыка") });
        t.push({ k: "tap", t: "enum", d: "", n: L.t("Щелчок"), o: taps }); if (l.tap === "app") t.push({ k: "app", t: "string", d: "", n: L.t("Какая программа"), h: "firefox" });
        p.push({ k: "rot", t: "int", d: 0, min: -180, max: 180, step: 5, n: L.t("Поворот"), u: "°" });
        if (a.length) out.push({ id: "a", n: k === "icon" ? L.t("Какой значок") : k === "pic" ? L.t("Какая картинка") : L.t("Что показывает"), l: a });
        if (b.length) out.push({ id: "b", n: L.t("Как выглядит"), l: b });
        out.push({ id: "c", n: c.length > 1 ? L.t("Какого цвета") : L.t("Плотность"), l: c }, { id: "m", n: L.t("Оживить"), l: m, more: true }, { id: "t", n: L.t("Нажатие"), l: t, more: true }, { id: "p", n: L.t("Поворот"), l: p, more: true });
        return out;
    }
}
