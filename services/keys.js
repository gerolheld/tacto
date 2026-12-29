.pragma library
// Горячие клавиши: имена и коды клавиш, подписи к действиям. Подписи переводятся при выводе.

// Код клавиши (как в xkb, раскладка не важна), её имена в Hyprland и надпись. Первое имя главное
var codes = [[9, "escape", "Esc"], [20, "minus", "-"], [21, "equal", "="], [22, "backspace", "Backspace"], [23, "tab", "Tab"], [34, "bracketleft", "["], [35, "bracketright", "]"], [36, "return", "Enter"], [47, "semicolon", ";"], [48, "apostrophe", "'"],
    [49, "grave", "`"], [51, "backslash", "\\"], [59, "comma", ","], [60, "period", "."], [61, "slash", "/"], [63, "kp_multiply", "Num *"], [65, "space", "Пробел"], [78, "scroll_lock", "Scroll Lock"], [79, "kp_home", "Num 7"], [80, "kp_up", "Num 8"], [81, "kp_prior", "Num 9"],
    [82, "kp_subtract", "Num -"], [83, "kp_left", "Num 4"], [84, "kp_begin", "Num 5"], [85, "kp_right", "Num 6"], [86, "kp_add", "Num +"], [87, "kp_end", "Num 1"], [88, "kp_down", "Num 2"], [89, "kp_next", "Num 3"], [90, "kp_insert", "Num 0"], [91, "kp_delete", "Num ."], [94, "less", "<"],
    [104, "kp_enter", "Num Enter"], [106, "kp_divide", "Num /"], [107, "print", "Print"], [110, "home", "Home"], [111, "up", "↑"], [112, "prior", "PgUp"], [113, "left", "←"], [114, "right", "→"], [115, "end", "End"], [116, "down", "↓"], [117, "next", "PgDn"], [118, "insert", "Insert"], [119, "delete", "Delete"],
    [121, "xf86audiomute", "Без звука"], [122, "xf86audiolowervolume", "Тише"], [123, "xf86audioraisevolume", "Громче"], [127, "pause", "Pause"], [135, "menu", "Menu"], [148, "xf86calculator", "Калькулятор"], [171, "xf86audionext", "Следующий"], [172, "xf86audioplay", "Пуск"], [173, "xf86audioprev", "Предыдущий"],
    [198, "xf86audiomicmute", "Микрофон"], [209, "xf86audiopause", "Пауза"], [232, "xf86monbrightnessdown", "Темнее"], [233, "xf86monbrightnessup", "Ярче"]];
var label = {}, byName = {};
codes.forEach(function (c) { label[c[0]] = c[2]; byName[c[1]] = c[0]; });
[["1234567890", 10], ["qwertyuiop", 24], ["asdfghjkl", 38], ["zxcvbnm", 52]].forEach(function (r) { for (var i = 0; i < r[0].length; i++) { label[r[1] + i] = r[0][i].toUpperCase(); byName[r[0][i]] = r[1] + i; } });
for (var f = 1; f <= 12; f++) { var fc = f <= 10 ? 66 + f : 84 + f; label[fc] = "F" + f; byName["f" + f] = fc; }
var other = { plus: "+", "mouse:272": "Мышь левая", "mouse:273": "Мышь правая", "mouse:274": "Мышь средняя", mouse_up: "Колесо вверх", mouse_down: "Колесо вниз", mouse_left: "Колесо влево", mouse_right: "Колесо вправо" };

// Super, Ctrl, Alt, Shift: бит в Hyprland, надпись, имя в файле, коды клавиш, бит в Qt
var mods = [[64, "Super", "SUPER", [133, 134], 0x10000000], [4, "Ctrl", "CONTROL", [37, 105], 0x04000000], [8, "Alt", "ALT", [64, 108], 0x08000000], [1, "Shift", "SHIFT", [50, 62], 0x02000000]];
var modWords = { super: 64, win: 64, logo: 64, mod4: 64, ctrl: 4, control: 4, alt: 8, mod1: 8, shift: 1 };
function modOf(code) { var m = mods.filter(function (x) { return x[3].indexOf(code) >= 0; })[0]; return m ? m[0] : 0; }
function fromQt(bits) { return mods.reduce(function (s, x) { return bits & x[4] ? s | x[0] : s; }, 0); }

// "SUPER + code:24" и "SUPER + Q" дают одно и то же
function make(mask, name) {
    name = String(name).toLowerCase(); var m = name.match(/^code:(\d+)$/), code = m ? +m[1] : byName[name] || 0;
    return { mask: mask, code: code, name: name, token: mask + ":" + (code || name) };
}
function parse(s) {
    if (!s) return null;
    var mask = 0, key = "";
    s.split("+").forEach(function (p) { p = p.trim().toLowerCase(); if (modWords[p]) mask |= modWords[p]; else key = p; });
    return make(mask, key);
}
function text(mask, code) { return mods.filter(function (x) { return mask & x[0]; }).map(function (x) { return x[2]; }).concat(["code:" + code]).join(" + "); }
function modCaps(mask) { return mods.filter(function (x) { return mask & x[0]; }).map(function (x) { return x[1]; }); }
function caps(p, series) { return p ? modCaps(p.mask).concat([series ? "1…0" : label[p.code] || other[p.name] || p.name]) : []; }
// Клавиши, которые можно назначить и без Super, Ctrl или Alt: ими ничего не печатают
function solo(code) { return code >= 67 && code <= 76 || code === 95 || code === 96 || [107, 78, 127, 135].indexOf(code) >= 0 || code > 119 && !modOf(code); }
function bare(code) { return code === 66 || code === 77 || !label[code] && code < 120; }

var cats = [["shell", "Оболочка"], ["win", "Окна"], ["desk", "Рабочие столы"], ["app", "Программы"], ["sound", "Звук и яркость"], ["input", "Лупа и раскладка"], ["other", "Другое"]];
// Исходное сочетание: вид действия, подпись, раздел. Если действие уже другое, подпись не показываем
var known = {
    "super+q": ["close", "Закрыть окно", "win"], "super+escape": ["exec_cmd", "Закрыть зависшее окно щелчком", "win"], "super+f": ["fullscreen", "Во весь экран", "win"], "super+d": ["fullscreen", "Развернуть окно", "win"], "super+alt+space": ["float", "Окно поверх остальных", "win"], "super+j": ["layout", "Сменить направление деления", "win"],
    "super+tab": ["cycle_next", "Следующее окно", "win"], "alt+tab": ["cycle_next", "Следующее окно", "win"], "super+left": ["focus", "Фокус влево", "win"], "super+right": ["focus", "Фокус вправо", "win"], "super+up": ["focus", "Фокус вверх", "win"], "super+down": ["focus", "Фокус вниз", "win"],
    "super+shift+left": ["move", "Окно влево", "win"], "super+shift+right": ["move", "Окно вправо", "win"], "super+shift+up": ["move", "Окно вверх", "win"], "super+shift+down": ["move", "Окно вниз", "win"], "super+mouse:272": ["drag", "Двигать окно", "win"], "super+mouse:273": ["resize", "Менять размер окна", "win"],
    "super+shift+mouse_up": ["move", "Окно на соседний экран", "win"], "super+shift+mouse_down": ["move", "Окно на соседний экран", "win"],
    "super+ctrl+right": ["focus", "Следующий стол", "desk"], "super+ctrl+left": ["focus", "Предыдущий стол", "desk"], "super+ctrl+down": ["focus", "Первый пустой стол", "desk"], "super+ctrl+shift+right": ["move", "Окно на следующий стол", "desk"], "super+ctrl+shift+left": ["move", "Окно на предыдущий стол", "desk"],
    "tacto:mini": ["", "", "win"], "tacto:desktop": ["", "", "desk"],
    "super+s": ["toggle_special", "Особый стол", "desk"], "super+shift+s": ["move", "Убрать окно на особый стол", "desk"], "super+mouse_up": ["focus", "Следующий стол", "desk"], "super+mouse_down": ["focus", "Предыдущий стол", "desk"], "super+ctrl+mouse_up": ["focus", "Предыдущий стол", "desk"], "super+ctrl+mouse_down": ["focus", "Следующий стол", "desk"],
    "super+ctrl+shift+mouse_up": ["move", "Окно на предыдущий стол", "desk"], "super+ctrl+shift+mouse_down": ["move", "Окно на следующий стол", "desk"],
    "super+return": ["exec_cmd", "Терминал", "app"], "super+e": ["exec_cmd", "Файлы", "app"], "super+w": ["exec_cmd", "Браузер", "app"], "super+t": ["exec_cmd", "Редактор", "app"], "super+c": ["exec_cmd", "Калькулятор", "app"], "xf86calculator": ["exec_cmd", "Калькулятор", "app"], "ctrl+shift+escape": ["exec_cmd", "Монитор ресурсов", "app"], "super+p": ["exec_cmd", "Пипетка", "app"],
    "xf86audioraisevolume": ["exec_cmd", "Громче", "sound"], "xf86audiolowervolume": ["exec_cmd", "Тише", "sound"], "xf86audiomute": ["exec_cmd", "Без звука", "sound"], "xf86audiomicmute": ["exec_cmd", "Выключить микрофон", "sound"],
    "super+space": ["exec_cmd", "Сменить раскладку", "input"], "super+plus": ["function", "Лупа ближе", "input"], "super+minus": ["function", "Лупа дальше", "input"], "super+code:86": ["function", "Лупа ближе", "input"], "super+code:82": ["function", "Лупа дальше", "input"], "super+code:21": ["function", "Лупа ближе", "input"]
};
// Цифры 1…0 идут одной строкой: ключ это Super, Ctrl, Alt, Shift исходного сочетания
var series = { 64: "Перейти на стол 1…10", 72: "Перейти на стол 1…10", 68: "Перейти на стол 1…10 этого экрана", 65: "Окно на стол 1…10", 69: "Окно на стол 1…10 этого экрана", 73: "Тихо отправить окно на стол 1…10" };
var kinds = { exec_cmd: "Своя команда", global: "Действие оболочки", close: "Закрыть окно", float: "Окно поверх остальных", fullscreen: "Во весь экран", focus: "Сменить фокус или стол", move: "Двигать окно" };
function catOf(id, kind) {
    if (known[id]) return known[id][2];
    if (id.indexOf("xf86") >= 0) return "sound";
    return kind === "global" ? "shell" : kind === "exec_cmd" ? "app" : "other";
}
