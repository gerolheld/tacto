.pragma library
.import "fuzzy.js" as Fuzzy
// Единая схема настроек. Из неё строятся страницы, поиск, проверка значений и сброс.
// k ключ, t тип, d значение по умолчанию, min/max/step границы, o варианты,
// p раздел, g группа, n подпись, h пояснение, c цена (1 низкая, 2 средняя, 3 высокая),
// keep личное: «Сбросить» на странице не трогает; old только для прежних обликов панели, у ящиков строки нет; adv лежит внизу страницы под «Дополнительно»; s ключ стиля, из которого берётся значение по умолчанию, u единица, kw слова для поиска, hid не показывать строкой.

// Версия файла настроек. Поднимается вместе с записью в was (внизу файла).
var VERSION = 5;

// Окно настроек: слева разделы, внутри раздела части, у части бывают свои вкладки. Настройка живёт в части (p),
// вкладку внутри части выбирает её группа (g). Глубже не бывает: раздел, часть, вкладка.
var sections = [
    { id: "home", n: "Главное", i: "home" },
    { id: "style", n: "Внешний вид", i: "brush" },
    { id: "wm", n: "Окна и столы", i: "window" },
    { id: "desk", n: "Рабочий стол", i: "sidebar" },
    { id: "menus", n: "Меню и уведомления", i: "bell" },
    { id: "play", n: "Игры и скорость", i: "game" },
    { id: "dev", n: "Устройства", i: "display" },
    { id: "work", n: "Клавиши и программы", i: "keyboard" },
    { id: "sys", n: "Система", i: "info" }
];
var pages = [
    { id: "home", sec: "home", n: "Главное", i: "home", h: "То, что меняют чаще всего", kw: "часто основное" },
    { id: "look", sec: "style", n: "Внешний вид", i: "brush", h: "Стили: обои, цвета, форма, анимации, звуки", kw: "стиль тема" },
    { id: "windows", sec: "wm", n: "Окна", i: "window", h: "Отступы, рамки, прозрачность" },
    { id: "layout", sec: "wm", n: "Раскладка", i: "tiles", h: "Как стоят окна, лента", kw: "тайлинг tiling" },
    { id: "desks", sec: "wm", n: "Столы", i: "windows", h: "Сколько столов и как они переключаются", kw: "рабочие столы" },
    { id: "over", sec: "wm", n: "Обзор", i: "widgets", h: "Все окна разом", kw: "обзор окон" },
    { id: "bar", sec: "desk", n: "Панель", i: "sidebar", h: "Место, облик, модули", tabs: [
        { id: "look", n: "Вид и место", g: ["Облик", "Место", "Автоскрытие", "Активное окно", "Часы", "Наборы"] },
        { id: "mods", n: "Модули", g: ["Модули", "Трей", "Рабочие столы", "Колесо мыши", "Карточки"] } ] },
    { id: "island", sec: "desk", n: "Островок", i: "pin", h: "Музыка и события сверху", tabs: [
        { id: "capsule", n: "Капсула", g: ["Островок"] },
        { id: "tabs", n: "Вкладки", g: ["Вкладки"] },
        { id: "music", n: "Музыка", g: ["Музыка"] },
        { id: "load", n: "Нагрузка ПК", g: ["Нагрузка ПК"] },
        { id: "events", n: "События", g: ["События"] } ] },
    { id: "dock", sec: "desk", n: "Док", i: "apps", h: "Программы снизу" },
    { id: "widgets", sec: "desk", n: "Виджеты", i: "widgets", h: "Рабочий стол и точечный экран", tabs: [
        { id: "all", n: "Все виджеты", g: [], k: ["widgets.layout"] },
        { id: "desk", n: "Стол и раскладки", g: ["Рабочий стол", "Сетка"] },
        { id: "misc", n: "Погода и прочее", g: ["Погода", "Музыка", "Фокус", "Обновления", "Дела"] } ] },
    { id: "launcher", sec: "menus", n: "Лаунчер", i: "search", h: "Поиск, калькулятор, команды" },
    { id: "quick", sec: "menus", n: "Быстрые настройки", i: "tiles", h: "Плитки и ползунки" },
    { id: "notif", sec: "menus", n: "Уведомления", i: "bell", h: "Место, время, не беспокоить" },
    { id: "perf", sec: "play", n: "Профили", i: "gauge", h: "Что убавить ради скорости", kw: "производительность" },
    { id: "pause", sec: "play", n: "Пауза в игре", i: "pause", h: "Что засыпает, пока идёт игра", kw: "производительность игры" },
    { id: "game", sec: "play", n: "Оверлей", i: "game", h: "Микшер и окно поверх игры", kw: "игровой оверлей игра картинка в картинке pip" },
    { id: "cross", sec: "play", n: "Прицел", i: "plus", h: "Точка или крестик по центру экрана", kw: "игра crosshair" },
    { id: "display", sec: "dev", n: "Экран", i: "display", h: "Режим и яркость" },
    { id: "audio", sec: "dev", n: "Звук", i: "volume", h: "Выходы, входы, громкость программ" },
    { id: "net", sec: "dev", n: "Сеть и Bluetooth", i: "ethernet", h: "Подключения и устройства", kw: "wi-fi wifi вайфай блютуз интернет" },
    { id: "input", sec: "dev", n: "Мышь и клавиатура", i: "mouse", h: "Скорость, раскладки, повтор" },
    { id: "keys", sec: "work", n: "Горячие клавиши", i: "keyboard", h: "Посмотреть и поменять сочетания" },
    { id: "apps", sec: "work", n: "Программы", i: "rocket", h: "Чем открывать и что запускать", kw: "приложения", tabs: [
        { id: "defaults", n: "Чем открывать", g: [] },
        { id: "autostart", n: "Автозапуск", g: [] } ] },
    { id: "rec", sec: "work", n: "Снимки и запись", i: "record", h: "Скриншоты, видео и скопированное", kw: "звук микрофон качество буфер", tabs: [
        { id: "shots", n: "Снимки и буфер", g: ["Скриншоты", "Буфер обмена"] },
        { id: "screen", n: "Запись экрана", g: ["Запись экрана", "Звук записи"] } ] },
    { id: "integr", sec: "work", n: "Spotify и Discord", i: "link", h: "Музыка и разговоры на панели", kw: "интеграции" },
    { id: "general", sec: "sys", n: "Общее", i: "settings", h: "Язык и цвета программ" },
    { id: "idle", sec: "sys", n: "Сон и блокировка", i: "lock", h: "Когда гасить экран и блокировать" },
    { id: "about", sec: "sys", n: "О системе", i: "info", h: "Версии, резервная копия, сброс", kw: "обновления" }
];
// Вкладки «Внешнего вида» после «Стиля». Какие из них есть у стиля, написано в его style.json (tabs)
var styleTabs = [
    { id: "walls", sec: "style", n: "Обои", i: "image", h: "Фоны tacto, картинки и Wallpaper Engine", kw: "фон галерея wallpaper" },
    { id: "colors", sec: "style", n: "Цвета", i: "brush", h: "Вид стиля, тема и акцент" },
    { id: "shape", sec: "style", n: "Форма и текст", i: "text", h: "Размер текста и скругление", kw: "шрифты" },
    { id: "motion", sec: "style", n: "Анимации", i: "motion", h: "Скорость, нажатие", kw: "тактильность пружина" },
    { id: "sounds", sec: "style", n: "Звуки", i: "volume", h: "Щелчки и громкость", kw: "звуки интерфейса" }
];
// Части со своим именем: по нему приходят из поиска, кнопок и команд. До 0.10 часть из них была разделами
var parts = [
    { id: "presets", p: "look", n: "Свои пресеты", h: "Сохранить облик, поделиться, добавить из файла", kw: "пресет пресеты preset тема облик" },
    { id: "sound", p: "sounds", n: "Звуки интерфейса", h: "Щелчки и громкость" },
    { id: "bt", p: "net", n: "Bluetooth", h: "Устройства" },
    { id: "defaults", p: "apps", tab: "defaults", n: "Приложения по умолчанию", h: "Чем открывать файлы и ссылки" },
    { id: "autostart", p: "apps", tab: "autostart", n: "Автозапуск", h: "Что стартует вместе с сеансом" }
];
var alias = { wall: "walls" };      // прежние имена разделов
function find(list, id) { for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]; return null; }
function page(id) { return find(pages, id) || find(styleTabs, id) || pages[0]; }
function section(id) { return find(sections, id) || sections[0]; }
// Вкладка части, в которой стоит настройка. У частей без вкладок пусто
function tabOf(it) {
    var t = page(it.p).tabs || [], i;
    for (i = 0; i < t.length; i++) if (t[i].k && t[i].k.indexOf(it.k) >= 0) return t[i].id;
    for (i = 0; i < t.length; i++) if (t[i].g.indexOf(it.g) >= 0) return t[i].id;
    return t.length ? t[0].id : "";
}
// Куда ведёт имя раздела и настройка: часть окна и её вкладка
function locate(name, key) {
    var r = { page: alias[name] || name, tab: "", key: key || "" };
    var part = find(parts, r.page);
    if (part) { r.page = part.p; r.tab = part.tab || ""; if (!r.key) r.key = "@" + part.id; }
    else if (r.key.charAt(0) === "@") { part = find(parts, r.key.slice(1)); if (part) { r.page = part.p; r.tab = part.tab || ""; } }
    var it = get(r.key);                                    // строка знает своё место точнее имени раздела
    if (it) { r.page = it.p; r.tab = tabOf(it); }
    for (var i = 0; i < pages.length && !find(pages, r.page); i++) if (pages[i].sec === r.page) r.page = pages[i].id;
    if (find(styleTabs, r.page)) { r.tab = r.page; r.page = "look"; }
    else if (!find(pages, r.page)) r.page = "home";
    return r;
}

var items = [
    // Внешний вид
    { k: "look.style", t: "string", d: "nothing", keep: true, p: "colors", g: "Стиль", n: "Стиль", hid: true, kw: "тема оформление" },
    { k: "look.presetPrev", t: "json", d: {}, keep: true, p: "look", g: "Пресеты", n: "Облик до последнего пресета", hid: true },
    { k: "look.presetLayout", t: "json", d: {}, keep: true, p: "look", g: "Пресеты", n: "Что переставил пресет", hid: true },
    { k: "look.presetMine", t: "json", d: {}, keep: true, p: "look", g: "Пресеты", n: "Облик до первого пресета", hid: true },
    { k: "look.lang", t: "enum", d: "auto", o: [["auto", "Как в системе"], ["ru", "Русский"], ["uk", "Українська"], ["en", "English"], ["pl", "Polski"], ["zh", "中文"]], p: "general", g: "Язык", n: "Язык", hid: true, kw: "язык перевод language мова język 语言" },
    { k: "look.mode", t: "enum", d: "dark", o: [["dark", "Тёмная"], ["light", "Светлая"]], p: "colors", g: "Тема", n: "Тема", kw: "ночь день светлая тёмная" },
    { k: "look.accent", t: "color", d: "", p: "colors", g: "Тема", n: "Акцент", h: "Пусто: цвет из стиля", kw: "цвет красный" },
    { k: "look.fontScale", t: "real", d: 1, min: 0.85, max: 1.3, step: 0.05, p: "shape", g: "Текст", n: "Размер текста", u: "×", kw: "масштаб шрифт" },
    { k: "look.dotHeads", t: "bool", d: true, adv: 1, p: "shape", g: "Текст", n: "Точечные заголовки", h: "Крупные заголовки набраны точечным шрифтом" },
    { k: "look.radius", t: "real", d: 1, min: 0, max: 1.5, step: 0.1, adv: 1, p: "shape", g: "Форма", n: "Скругление элементов", u: "×", kw: "углы" },
    { k: "look.hardware", t: "bool", d: true, adv: 1, p: "shape", g: "Форма", n: "Детали корпуса", h: "Тонкие линии, винты и вырезы", kw: "винты линии" },
    { k: "look.syncApps", t: "bool", d: true, p: "general", g: "Программы", n: "Красить терминал и GTK", h: "Стиль пишет цвета для kitty и GTK в ~/.config/tacto/generated", kw: "kitty gtk" },

    // Обои
    { k: "wall.kind", t: "enum", d: "theme", o: [["theme", "Фоны tacto"], ["image", "Картинка"], ["engine", "Живые"], ["dots", "Точки"]], p: "walls", g: "Фон", n: "Что показывать" },
    { k: "scene.kind", t: "enum", d: "auto", o: [["auto", "Как в стиле"], ["eclipse", "Затмение"], ["balls", "Шары"], ["pins", "Иглы"], ["slice", "Срез"], ["clay", "Комки"], ["folds", "Складки"], ["heights", "Высоты"], ["raster", "Растр"], ["arcs", "Дуги"]], p: "walls", g: "Фоны tacto", n: "Какой фон", hid: true, kw: "обои сцена живой фон" },
    { k: "scene.paint", t: "enum", d: "own", o: [["own", "Родные"], ["style", "Как у стиля"]], p: "walls", g: "Фоны tacto", n: "Краски фона", h: "Родные не меняются вместе со стилем, только светлеют и темнеют с темой", kw: "обои цвет фон" },
    { k: "scene.move", t: "enum", d: "always", o: [["always", "Всегда"], ["near", "Рядом с мышью"], ["still", "Стоит"]], p: "walls", g: "Фоны tacto", n: "Движение", h: "Под окнами и в игре фон спит всегда" },
    { k: "scene.side", t: "enum", d: "auto", o: [["auto", "Где свободнее"], ["left", "Слева"], ["right", "Справа"]], p: "walls", g: "Фоны tacto", n: "Место", h: "Сцена сама уходит от виджетов" },
    { k: "scene.react", t: "bool", d: true, p: "walls", g: "Фоны tacto", n: "Отвечает на мышь и столы", kw: "курсор фон" },
    { k: "scene.music", t: "bool", d: true, p: "walls", g: "Фоны tacto", n: "Слышит музыку", kw: "звук фон" },
    { k: "scene.off", t: "bool", d: false, p: "walls", g: "Фоны tacto", n: "Живой фон выключен", hid: true },
    { k: "wall.path", t: "string", d: "", p: "walls", g: "Фон", n: "Файл картинки", hid: true },
    { k: "wall.dir", t: "string", d: "/usr/share/wallpapers", p: "walls", g: "Фон", n: "Папка с картинками" },
    { k: "wall.fill", t: "enum", d: "crop", o: [["crop", "Заполнить"], ["fit", "Вместить"], ["stretch", "Растянуть"]], p: "walls", g: "Фон", n: "Масштаб" },
    { k: "wall.dim", t: "real", d: 0, min: 0, max: 0.7, step: 0.05, p: "walls", g: "Фон", n: "Затемнение", h: "Чтобы виджеты читались на пёстром фоне" },
    { k: "wall.shuffleMin", t: "int", d: 0, min: 0, max: 180, step: 5, p: "walls", g: "Плейлист", n: "Менять по времени", u: "мин", h: "0: не менять" },
    { k: "wall.playlist", t: "json", d: [], p: "walls", g: "Плейлист", n: "Плейлист", hid: true },
    { k: "wall.engineId", t: "string", d: "", p: "walls", g: "Живые обои", n: "Живые обои", hid: true },
    { k: "wall.engineLibrary", t: "string", d: "~/.local/share/Steam", adv: 1, p: "walls", g: "Живые обои", n: "Папка Steam", kw: "wallpaper engine" },
    { k: "wall.engineVolume", t: "int", d: 0, min: 0, max: 100, step: 5, p: "walls", g: "Живые обои", n: "Громкость обоев", u: "%", kw: "звук" },
    { k: "wall.engineMouse", t: "bool", d: true, p: "walls", g: "Живые обои", n: "Реагировать на мышь" },
    { k: "wall.engineProps", t: "json", d: {}, p: "walls", g: "Живые обои", n: "Свойства обоев", hid: true },

    // Панель
    { k: "bar.look", t: "enum", d: "drawers", o: [["drawers", "Ящики"], ["wire", "Струна"], ["mercury", "Ртуть"], ["dial", "Дуга"], ["edge", "Кромка"], ["caps", "Капсулы"], ["parts", "Детали"], ["board", "Плата"], ["thread", "Нить"]], p: "bar", g: "Облик", n: "Облик", h: "Первые четыре показывают одно дело за раз, остальные это полоса с модулями", s: "bar.look", kw: "стиль панели вид" },
    { k: "bar.side", t: "enum", d: "left", o: [["left", "Слева"], ["top", "Сверху"], ["right", "Справа"], ["bottom", "Снизу"], ["free", "Свободно"]], p: "bar", g: "Место", n: "Где стоит", h: "Свободная панель места у окон не отнимает", kw: "сторона положение край" },
    { k: "bar.length", old: 1, t: "enum", d: "full", o: [["full", "Во весь край"], ["content", "По содержимому"]], p: "bar", g: "Место", n: "Длина" },
    { k: "bar.align", old: 1, t: "enum", d: "center", o: [["start", "Начало"], ["center", "Центр"], ["end", "Конец"]], p: "bar", g: "Место", n: "Сдвиг вдоль края", h: "Для длины по содержимому" },
    { k: "bar.freeVert", old: 1, t: "bool", d: false, p: "bar", g: "Место", n: "Свободная панель столбцом" },
    { k: "bar.freeX", t: "real", d: 0.5, min: 0, max: 1, step: 0.001, keep: true, p: "bar", g: "Место", n: "Место по ширине", hid: true },
    { k: "bar.freeY", t: "real", d: 0.94, min: 0, max: 1, step: 0.001, keep: true, p: "bar", g: "Место", n: "Место по высоте", hid: true },
    { k: "bar.hide", t: "enum", d: "never", o: [["never", "Не прятать"], ["windows", "Под окнами"], ["always", "Всегда"]], p: "bar", g: "Автоскрытие", n: "Прятать за край", h: "Выезжает, когда курсор касается края" },
    { k: "bar.hideMs", t: "int", d: 500, min: 0, max: 2000, step: 100, adv: 1, p: "bar", g: "Автоскрытие", n: "Задержка ухода", u: "мс" },
    { k: "bar.width", t: "int", d: 26, min: 24, max: 80, step: 2, p: "bar", g: "Облик", n: "Толщина", u: "px", s: "bar.width" },
    { k: "bar.gap", old: 1, t: "int", d: 0, min: 0, max: 24, step: 1, p: "bar", g: "Облик", n: "Отступ от края", u: "px", s: "bar.gap", kw: "парение" },
    { k: "bar.space", old: 1, t: "int", d: 4, min: 0, max: 24, step: 1, p: "bar", g: "Облик", n: "Промежуток между модулями", u: "px" },
    { k: "bar.round", old: 1, t: "int", d: 100, min: 0, max: 100, step: 5, p: "bar", g: "Облик", n: "Скругление", u: "%", s: "bar.round" },
    { k: "bar.opacity", old: 1, t: "real", d: 1, min: 0, max: 1, step: 0.05, p: "bar", g: "Облик", n: "Плотность подложки" },
    { k: "bar.titleMax", old: 1, t: "int", d: 260, min: 0, max: 600, step: 20, p: "bar", g: "Активное окно", n: "Длина названия", h: "0 оставит только значок", u: "px" },
    { k: "bar.clock", old: 1, t: "enum", d: "dots", o: [["dots", "Точки"], ["text", "Текст"]], p: "bar", g: "Часы", n: "Вид часов", s: "bar.clock" },
    { k: "bar.date", old: 1, t: "bool", d: true, p: "bar", g: "Часы", n: "Показывать дату", h: "Выезжает под часами, когда курсор на панели" },
    { k: "bar.lines", old: 1, t: "bool", d: false, p: "bar", g: "Облик", n: "Рамки у деталей" },
    { k: "bar.dots", old: 1, t: "bool", d: false, p: "bar", g: "Облик", n: "Точки фона под панелью", h: "Только для обоев из точек" },
    { k: "bar.wsLook", old: 1, t: "enum", d: "dots", o: [["dots", "Точки"], ["lens", "Линза"]], p: "bar", g: "Рабочие столы", n: "Вид столов", h: "Мелкие точки или круг с номером" },
    { k: "bar.lead", t: "enum", d: "layout", o: [["layout", "Раскладка"], ["volume", "Громкость"], ["net", "Сеть"], ["perf", "Профиль"]], p: "bar", g: "Модули", n: "Значок состояния в покое", h: "Уведомления, Caps Lock, выключенный звук и обрыв сети важнее и заменяют его сами" },
    { k: "bar.calm", old: 1, t: "bool", d: true, p: "bar", g: "Модули", n: "Прятать лишнее в покое", h: "Выключи, чтобы все модули были видны всегда", kw: "наведение тихая" },
    { k: "bar.wsCount", t: "int", d: 8, min: 1, max: 99, step: 1, p: "desks", g: "Рабочие столы", n: "Сколько столов", h: "Открыты всегда, даже пустые: их видно на панели и можно листать. Добавить стол можно и плюсом в обзоре окон", kw: "рабочий стол количество листать" },
    { k: "bar.wsWindows", old: 1, t: "bool", d: false, p: "bar", g: "Рабочие столы", n: "Точки окон", h: "Для линзы: по краю видно, сколько на столе окон" },
    { k: "bar.wsScroll", t: "bool", d: true, adv: 1, p: "bar", g: "Колесо мыши", n: "Листать рабочие столы" },
    { k: "bar.volScroll", old: 1, t: "bool", d: true, adv: 1, p: "bar", g: "Колесо мыши", n: "Громкость на первой половине" },
    { k: "bar.briScroll", old: 1, t: "bool", d: true, adv: 1, p: "bar", g: "Колесо мыши", n: "Яркость на второй половине" },
    { k: "bar.popouts", old: 1, t: "bool", d: true, p: "bar", g: "Карточки", n: "Открывать при наведении" },
    { k: "bar.trayMono", t: "bool", d: true, adv: 1, p: "bar", g: "Трей", n: "Чёрно-белые значки", h: "Цвет возвращается под курсором" },
    { k: "bar.trayHidden", t: "json", d: [], p: "bar", g: "Трей", n: "Скрытые значки", hid: true },
    { k: "bar.parts", t: "json", d: [{ id: "clock", on: true, zone: "start" }, { id: "title", on: true, zone: "start" }, { id: "desks", on: true, zone: "center" }, { id: "spotify", on: true, zone: "end" }, { id: "discord", on: true, zone: "end" }, { id: "tray", on: true, zone: "end" }, { id: "logo", on: true, zone: "end" }, { id: "power", on: true, zone: "end" }, { id: "status", on: true, zone: "end" }], p: "bar", g: "Модули", n: "Порядок модулей", hid: true, kw: "переставить выключить модули блоки" },
    { k: "bar.drawers", t: "json", d: [{ id: "logo", on: false, zone: "start" }, { id: "clock", on: true, zone: "start" }, { id: "desks", on: true, zone: "center" }, { id: "spotify", on: false, zone: "end" }, { id: "discord", on: false, zone: "end" }, { id: "volume", on: false, zone: "end" }, { id: "net", on: false, zone: "end" }, { id: "power", on: false, zone: "end" }, { id: "status", on: true, zone: "end" }], p: "bar", g: "Модули", n: "Состав ящиков", hid: true, kw: "ящики spotify discord громкость сеть" },
    { k: "bar.sets", t: "json", d: [], keep: true, p: "bar", g: "Наборы", n: "Готовые наборы", hid: true, kw: "сохранить панель" },
    { k: "bar.status", t: "json", d: [["lock", true], ["volume", true], ["mic", false], ["layout", true], ["net", true], ["bt", false], ["perf", true]], p: "bar", g: "Модули", n: "Значки статуса", hid: true, kw: "статус сеть звук раскладка" },

    // Быстрые настройки
    { k: "island.on", t: "bool", d: true, p: "island", g: "Островок", n: "Живой островок", h: "Капсула сверху: музыка, таймер, запись, уведомления", kw: "динамический остров dynamic island" },
    { k: "island.over", t: "enum", d: "strip", o: [["strip", "Сжимать в полоску"], ["hide", "Прятать"], ["keep", "Оставлять"]], p: "island", g: "Островок", n: "Над окнами", h: "Полоска раскрывается от наведения или события" },
    { k: "island.size", t: "int", d: 38, min: 30, max: 52, step: 2, p: "island", g: "Островок", n: "Высота капсулы", u: "px" },
    { k: "island.bars", t: "bool", d: true, p: "island", g: "Музыка", n: "Живые полоски под звук", h: "В профиле «Экономный» выключены", c: 2 },
    { k: "island.spotify", t: "bool", d: true, p: "island", g: "Музыка", n: "Spotify на месте, пока открыт", h: "Играет или нет. Уведомления и громкость по-прежнему важнее", kw: "спотифай пауза" },
    { k: "island.mixer", t: "bool", d: true, p: "island", g: "Музыка", n: "Громкость программ в карточке", h: "Ползунок у каждой программы, которая сейчас звучит", kw: "микшер звук" },
    { k: "island.paused", t: "int", d: 20, min: 0, max: 600, step: 10, p: "island", g: "Музыка", n: "Сколько висит на паузе", u: "с" },
    { k: "load.show", t: "enum", d: "auto", o: [["auto", "Когда свободно"], ["busy", "Под нагрузкой"], ["always", "Всегда"]], p: "island", g: "Нагрузка ПК", n: "Показывать числа", h: "«Когда свободно»: если в островке больше ничего нет или ПК сильно занят", kw: "процессор видеокарта датчики cpu gpu" },
    { k: "load.items", t: "json", d: ["cpu", "gpu"], p: "island", g: "Нагрузка ПК", n: "Что в капсуле", hid: true, kw: "процессор видеокарта память температура сеть" },
    { k: "load.warn", t: "bool", d: true, p: "island", g: "Нагрузка ПК", n: "Предупреждать", h: "Перегрев, кончается память или место, программа долго грузит процессор", kw: "температура" },
    { k: "load.hotCpu", t: "int", d: 95, min: 70, max: 105, step: 1, adv: 1, p: "island", g: "Нагрузка ПК", n: "Процессор горячий от", u: "°" },
    { k: "load.hotGpu", t: "int", d: 90, min: 60, max: 105, step: 1, adv: 1, p: "island", g: "Нагрузка ПК", n: "Видеокарта горячая от", u: "°" },
    { k: "load.mem", t: "int", d: 92, min: 50, max: 99, step: 1, adv: 1, p: "island", g: "Нагрузка ПК", n: "Мало памяти, когда занято", u: "%" },
    { k: "load.disk", t: "int", d: 5, min: 1, max: 100, step: 1, adv: 1, p: "island", g: "Нагрузка ПК", n: "Мало места, когда свободно", u: "ГБ" },
    { k: "island.tabs", t: "json", d: [["music", true], ["load", true], ["timer", true], ["notif", true], ["discord", true], ["mic", true], ["record", true]], p: "island", g: "Вкладки", n: "Вкладки в карточке", hid: true, kw: "кнопки переключение мониторинг нагрузка музыка" },
    { k: "island.tabsAt", t: "enum", d: "top", o: [["top", "Ряд"], ["side", "Столбик"], ["loose", "Капли"]], p: "island", g: "Вкладки", n: "Вид кнопок", h: "Ряд сверху с названием, столбик слева или капли справа от карточки", kw: "островок ряд столбик капли переключение" },
    { k: "island.order", t: "json", d: [["notif", true], ["osd", true], ["record", true], ["timer", true], ["music", true], ["discord", true], ["mic", true], ["layout", true], ["desk", true], ["perf", true]], p: "island", g: "События", n: "Порядок важности", hid: true, kw: "события таймер запись громкость" },
    { k: "spotify.on", t: "bool", d: true, p: "integr", g: "Spotify", n: "Показывать Spotify", h: "Модуль панели, виджет, свой вид в островке", kw: "музыка спотифай" },
    { k: "spotify.clientId", t: "string", d: "", p: "integr", g: "Spotify", n: "Client ID", hid: true, kw: "вход spotify" },
    { k: "discord.on", t: "bool", d: true, p: "integr", g: "Discord", n: "Показывать Discord", h: "Разговор, микрофон, уведомления отдельной группой", kw: "дискорд голос" },
    { k: "dock.on", t: "bool", d: true, p: "dock", g: "Док", n: "Выдвижной док", h: "Программы у нижнего края", kw: "панель задач" },
    { k: "dock.hide", t: "enum", d: "always", o: [["always", "Прятать всегда"], ["windows", "Под окнами"], ["never", "Не прятать"]], p: "dock", g: "Док", n: "Когда прятать" },
    { k: "dock.delay", t: "int", d: 450, min: 0, max: 2000, step: 50, adv: 1, p: "dock", g: "Док", n: "Задержка ухода", u: "мс" },
    { k: "dock.size", t: "int", d: 34, min: 24, max: 72, step: 2, adv: 1, p: "dock", g: "Размер", n: "Размер значков", u: "px" },
    { k: "dock.zoom", t: "real", d: 1.2, min: 1, max: 2, step: 0.05, adv: 1, p: "dock", g: "Размер", n: "Увеличение под курсором", u: "×" },
    { k: "dock.mono", t: "bool", d: false, p: "dock", g: "Вид", n: "Чёрно-белые значки" },
    { k: "dock.launcher", t: "bool", d: true, p: "dock", g: "Состав", n: "Кнопка лаунчера" },
    { k: "dock.running", t: "bool", d: true, p: "dock", g: "Состав", n: "Запущенные программы", h: "После черты, если они не закреплены" },
    { k: "dock.games", t: "bool", d: true, p: "dock", g: "Состав", n: "Игры", h: "Своя группа за чертой: запущенные и закреплённые", kw: "steam" },
    { k: "dock.gamePins", t: "json", d: [], keep: true, p: "dock", g: "Состав", n: "Закреплённые игры", hid: true },
    { k: "dock.previews", t: "bool", d: true, p: "dock", g: "Состав", n: "Превью окон при наведении", h: "В профиле «Экономный» выключены", c: 2 },
    { k: "dock.pins", t: "json", d: [], keep: true, p: "dock", g: "Состав", n: "Закреплённые программы", hid: true, kw: "закрепить" },
    { k: "quick.width", t: "int", d: 420, min: 360, max: 560, step: 20, p: "quick", g: "Вид", n: "Ширина", u: "px" },
    { k: "quick.side", t: "enum", d: "left", o: [["left", "Слева"], ["right", "Справа"]], p: "quick", g: "Вид", n: "Откуда выезжает" },
    { k: "quick.tiles", t: "json", d: [["net", 2], ["sound", 2], ["dnd", 1], ["mode", 1], ["perf", 1], ["awake", 1], ["record", 1], ["shot", 1], ["wall", 1], ["settings", 1]], p: "quick", g: "Плитки", n: "Плитки", hid: true, kw: "плитки переставить" },
    { k: "quick.media", t: "bool", d: true, p: "quick", g: "Состав", n: "Мини-плеер" },
    { k: "quick.sliders", t: "bool", d: true, p: "quick", g: "Состав", n: "Ползунки громкости и яркости" },

    // Лаунчер
    { k: "launcher.width", t: "int", d: 640, min: 480, max: 900, step: 20, p: "launcher", g: "Вид", n: "Ширина", u: "px" },
    { k: "launcher.rows", t: "int", d: 7, min: 4, max: 12, step: 1, p: "launcher", g: "Вид", n: "Строк в списке" },
    { k: "launcher.sort", t: "enum", d: "often", o: [["often", "Частые"], ["recent", "Недавние"], ["abc", "По алфавиту"]], p: "launcher", g: "Список", n: "Порядок", h: "Закреплённые всегда сверху. Частые и недавние поднимаются и в поиске", kw: "сортировка частые выше" },
    { k: "launcher.pins", t: "json", d: [], keep: true, p: "launcher", g: "Список", n: "Закреплённое", hid: true, kw: "закрепить" },
    { k: "launcher.calc", t: "bool", d: true, p: "launcher", g: "Поиск", n: "Калькулятор", h: "Считает прямо в строке: 12*7, 5 км в милях" },
    { k: "launcher.prefix", t: "string", d: ">", p: "launcher", g: "Поиск", n: "Знак команд" },

    // Виджеты
    { k: "widgets.on", t: "bool", d: true, p: "widgets", g: "Рабочий стол", n: "Показывать виджеты", c: 1 },
    { k: "widgets.look", t: "enum", d: "swarm", o: [["swarm", "Рой"], ["gear", "Приборы"], ["poster", "Плакат"], ["plain", "Карточки"]], p: "widgets", g: "Рабочий стол", n: "Вид", h: "Материал и форма. У каждого виджета можно выбрать свои" },
    { k: "widgets.life", t: "enum", d: "full", o: [["full", "Живые"], ["hover", "Под курсором"], ["off", "Неподвижные"]], p: "widgets", g: "Рабочий стол", n: "Движение", h: "Под окнами виджеты спят всегда" },
    { k: "widgets.shade", t: "real", d: 0.5, min: 0, max: 0.9, step: 0.05, p: "widgets", g: "Рабочий стол", n: "Тень под точками", h: "Для вида «Рой»: чем пестрее обои, тем больше" },
    { k: "widgets.cell", t: "int", d: 132, min: 96, max: 180, step: 4, adv: 1, p: "widgets", g: "Сетка", n: "Размер ячейки", u: "px" },
    { k: "widgets.gap", t: "int", d: 14, min: 4, max: 32, step: 2, adv: 1, p: "widgets", g: "Сетка", n: "Промежуток", u: "px" },
    { k: "widgets.density", t: "enum", d: "4", o: [["1", "Крупная"], ["2", "Средняя"], ["4", "Мелкая"]], adv: 1, p: "widgets", g: "Сетка", n: "Плотность сетки", h: "Расстановка при смене не сбивается" },
    { k: "widgets.whole", t: "bool", d: false, p: "widgets", g: "Сетка", n: "Сетка на весь экран", hid: true },
    { k: "widgets.mine", t: "json", d: [], keep: true, p: "widgets", g: "Сетка", n: "Свои виджеты", hid: true },
    { k: "widgets.sets", t: "json", d: [], keep: true, p: "widgets", g: "Сетка", n: "Раскладки", hid: true },
    { k: "widgets.opacity", t: "real", d: 0.94, min: 0.3, max: 1, step: 0.02, p: "widgets", g: "Рабочий стол", n: "Плотность подложки" },
    // Места записаны для экрана 1920×1080 (13 на 7,25 ячейки). На другом Widgets.home ставит их так же относительно краёв
    { k: "widgets.layout", t: "json", d: [
        { id: "w1", type: "clock", x: 3.5, y: 1.5, w: 6, h: 2, o: { grain: "2" } },
        { id: "w2", type: "volume", x: 12, y: 6.25, w: 1, h: 1, o: {} }
    ], keep: true, p: "widgets", g: "Рабочий стол", n: "Расположение", hid: true },
    { k: "lyrics.on", t: "bool", d: false, p: "widgets", g: "Музыка", n: "Искать тексты песен", h: "Название песни и исполнитель уходят на сайт lrclib.net", kw: "слова песни lyrics караоке" },
    { k: "focus.work", t: "int", d: 25, min: 5, max: 90, step: 5, adv: 1, p: "widgets", g: "Фокус", n: "Заход", u: "мин", kw: "помодоро помидор" },
    { k: "focus.rest", t: "int", d: 5, min: 1, max: 30, step: 1, adv: 1, p: "widgets", g: "Фокус", n: "Отдых", u: "мин", kw: "помодоро перерыв" },
    { k: "focus.long", t: "int", d: 15, min: 5, max: 60, step: 5, adv: 1, p: "widgets", g: "Фокус", n: "Длинный отдых", h: "После четырёх заходов", u: "мин", kw: "помодоро перерыв" },
    { k: "focus.quiet", t: "bool", d: true, adv: 1, p: "widgets", g: "Фокус", n: "Тишина во время захода", h: "Обычные уведомления ждут отдыха", kw: "помодоро не беспокоить" },
    { k: "updates.every", t: "enum", d: "day", o: [["six", "Раз в 6 часов"], ["day", "Раз в день"], ["hand", "Только щелчком"]], adv: 1, p: "widgets", g: "Обновления", n: "Проверять обновления", h: "Проверяет, только пока виджет стоит на столе", kw: "пакеты pacman aur" },
    { k: "todo.list", t: "json", d: [], keep: true, p: "widgets", g: "Дела", n: "Список дел", hid: true },
    { k: "todo.done", t: "json", d: {}, keep: true, p: "widgets", g: "Дела", n: "Сделанное за день", hid: true },
    { k: "weather.on", t: "bool", d: false, p: "widgets", g: "Погода", n: "Погода", h: "Название города уходит в сервис Open-Meteo" },
    { k: "weather.city", t: "string", d: "", p: "widgets", g: "Погода", n: "Город" },
    { k: "weather.place", t: "json", d: {}, p: "widgets", g: "Погода", n: "Найденное место", hid: true },
    { k: "weather.unit", t: "enum", d: "c", o: [["c", "°C"], ["f", "°F"]], p: "widgets", g: "Погода", n: "Градусы" },

    // Окна
    { k: "win.own", t: "bool", d: false, p: "windows", g: "Чей облик", n: "Оставить окна как в моём конфиге", h: "Отступы, рамки, скругления, размытие, тени и анимации берутся из ~/.config/hypr, а строки ниже не действуют", kw: "hyprland свои не трогать" },
    { k: "win.leave", t: "json", d: [], keep: true, p: "windows", g: "Чей облик", n: "Не трогать, пока не поменяют здесь", hid: true },
    { k: "win.layout", t: "enum", d: "dwindle", o: [["dwindle", "Спираль"], ["master", "Главное окно"], ["scrolling", "Лента"]], p: "layout", g: "Раскладка", n: "Как стоят окна", h: "Лента: окна в ряд, листаются вбок. Включает и выключает Super+Y", kw: "раскладка layout scrolling niri вбок листать", hy: 1 },
    { k: "tape.width", t: "enum", d: "0.5", o: [["0.333", "Треть"], ["0.5", "Половина"], ["0.667", "Две трети"], ["1.0", "Весь экран"]], p: "layout", g: "Раскладка", n: "Ширина окна в ленте", h: "Одного окна: Super+Alt+вверх и вниз", kw: "столбец колонка", hy: 1 },
    { k: "tape.center", t: "bool", d: false, p: "layout", g: "Раскладка", n: "Выбранное окно посередине", h: "Иначе лента сдвигается, только когда окно не видно целиком", kw: "лента центр", hy: 1 },
    { k: "tape.loop", t: "bool", d: false, p: "layout", g: "Раскладка", n: "Лента по кругу", h: "С последнего окна на первое. Иначе на краю отдача", hy: 1 },
    { k: "tape.back", t: "string", d: "dwindle", keep: true, p: "layout", g: "Раскладка", n: "Раскладка до ленты", hid: true },
    { k: "win.gapsIn", t: "int", d: 4, min: 0, max: 24, step: 1, p: "windows", g: "Отступы", n: "Между окнами", u: "px", s: "hypr.gapsIn", hy: 1 },
    { k: "win.gapsOut", t: "int", d: 10, min: 0, max: 48, step: 1, p: "windows", g: "Отступы", n: "От краёв экрана", u: "px", s: "hypr.gapsOut", hy: 1 },
    { k: "win.rounding", t: "int", d: 16, min: 0, max: 36, step: 1, p: "windows", g: "Форма", n: "Скругление", u: "px", s: "hypr.rounding", hy: 1 },
    { k: "win.border", t: "int", d: 1, min: 0, max: 6, step: 1, p: "windows", g: "Форма", n: "Толщина рамки", u: "px", s: "hypr.border", hy: 1 },
    { k: "win.activeOpacity", t: "real", d: 1, min: 0.5, max: 1, step: 0.01, adv: 1, p: "windows", g: "Прозрачность", n: "Активное окно", c: 1, s: "hypr.activeOpacity", hy: 1 },
    { k: "win.inactiveOpacity", t: "real", d: 0.94, min: 0.4, max: 1, step: 0.01, adv: 1, p: "windows", g: "Прозрачность", n: "Остальные окна", c: 1, s: "hypr.inactiveOpacity", hy: 1 },
    { k: "win.blur", t: "bool", d: true, p: "windows", g: "Размытие", n: "Размытие под окнами", c: 3, s: "hypr.blur", hy: 1 },
    { k: "win.blurSize", t: "int", d: 6, min: 1, max: 16, step: 1, p: "windows", g: "Размытие", n: "Сила", c: 2, hy: 1 },
    { k: "win.blurPasses", t: "int", d: 2, min: 1, max: 5, step: 1, adv: 1, p: "windows", g: "Размытие", n: "Проходы", c: 3, h: "Каждый проход заметно грузит видеокарту", hy: 1 },
    { k: "win.shadow", t: "bool", d: false, p: "windows", g: "Форма", n: "Тени", c: 2, s: "hypr.shadow", hy: 1 },
    { k: "win.anim", t: "bool", d: true, p: "windows", g: "Движение", n: "Анимации окон", c: 1, hy: 1 },
    { k: "desks.way", t: "enum", d: "auto", o: [["auto", "Как на панели"], ["side", "Вбок"], ["vert", "Вверх и вниз"]], p: "desks", g: "Переключение столов", n: "Куда едет экран", h: "Панель сбоку: вверх и вниз. Панель сверху или снизу: вбок", kw: "направление рабочий стол листать", hy: 1 },
    { k: "desks.look", t: "enum", d: "slide", o: [["slide", "Сдвиг"], ["mix", "Сдвиг и растворение"], ["fade", "Растворение"], ["none", "Без анимации"]], p: "desks", g: "Переключение столов", n: "Вид", s: "hypr.desks", kw: "анимация рабочий стол переход", hy: 1 },
    { k: "desks.speed", t: "real", d: 1, min: 0.5, max: 2, step: 0.1, p: "desks", g: "Переключение столов", n: "Скорость", u: "×", hy: 1 },
    { k: "desks.spring", t: "bool", d: true, p: "desks", g: "Переключение столов", n: "Пружина", h: "Экран чуть проскакивает и возвращается", hy: 1 },
    { k: "desks.wheel", t: "enum", d: "down", o: [["down", "Следующий"], ["up", "Предыдущий"]], p: "desks", g: "Переключение столов", n: "Колесо вниз", h: "Действует везде: с Super, на панели, на островке и в обзоре", kw: "прокрутка мышь направление" },
    { k: "desks.back", t: "bool", d: true, p: "desks", g: "Переключение столов", n: "Повторное нажатие возвращает", h: "Нажал номер стола, на котором уже стоишь: вернёт на прежний", kw: "назад предыдущий" },
    { k: "desks.loop", t: "bool", d: false, p: "desks", g: "Переключение столов", n: "По кругу", h: "С последнего стола на первый. Иначе на краю отдача" },
    { k: "desks.skip", t: "bool", d: false, p: "desks", g: "Переключение столов", n: "Пропускать пустые", h: "Листать только столы, на которых есть окна" },
    { k: "desks.drift", t: "bool", d: true, p: "desks", g: "Переключение столов", n: "Живой фон сдвигается следом", h: "Только фон темы, виджеты стоят на месте", c: 1, kw: "параллакс" },
    { k: "over.back", t: "enum", d: "gray", o: [["gray", "Серый"], ["black", "Чёрный"], ["theme", "Цвет темы"]], p: "over", g: "Обзор окон", n: "Фон за столом", h: "Стол отъезжает назад, а вокруг него этот цвет", kw: "обзор задний фон" },
    { k: "over.live", t: "enum", d: "desk", o: [["desk", "Этот стол"], ["all", "Все столы"], ["hover", "Под курсором"]], p: "over", g: "Обзор окон", n: "Живые копии", h: "Остальные окна обновляются раз в секунду", c: 2, kw: "expose миниатюры" },
    { k: "over.corner", t: "enum", d: "tl", o: [["off", "Выключен"], ["tl", "Слева сверху"], ["tr", "Справа сверху"], ["bl", "Слева снизу"], ["br", "Справа снизу"]], p: "over", g: "Обзор окон", n: "Угол экрана", h: "Довёл мышь до угла: открылся обзор. Ещё раз: закрылся", kw: "горячий угол kde plasma" },
    { k: "over.delay", t: "int", d: 150, min: 0, max: 1000, step: 50, adv: 1, p: "over", g: "Обзор окон", n: "Задержка угла", u: "мс" },
    { k: "over.dock", t: "bool", d: true, p: "over", g: "Обзор окон", n: "Кнопка в доке" },

    // Анимации и тактильность
    { k: "motion.on", t: "bool", d: true, p: "motion", g: "Анимации", n: "Анимации", h: "Выключить совсем: всё меняется мгновенно" },
    { k: "motion.reduced", t: "bool", d: false, p: "motion", g: "Анимации", n: "Меньше движения", h: "Остаются короткие переходы без пружин и наклонов" },
    { k: "motion.speed", t: "real", d: 1, min: 0.4, max: 2, step: 0.1, p: "motion", g: "Анимации", n: "Скорость", u: "×" },
    { k: "motion.bounce", t: "real", d: 1, min: 0, max: 2, step: 0.1, adv: 1, p: "motion", g: "Анимации", n: "Сила пружины", u: "×", h: "0: без отскока" },
    { k: "look.drops", t: "bool", d: true, p: "motion", g: "Анимации", n: "Капли", h: "Островок и док стекаются и разделяются, как вода. Есть в «Точке»", kw: "слияние вода" },
    { k: "motion.feel", t: "enum", d: "click", o: [["soft", "Мягко"], ["click", "Чётко"], ["rubber", "Резина"]], p: "motion", g: "Нажатие", n: "Характер нажатия", kw: "тактильность кнопка" },
    { k: "motion.tilt", t: "bool", d: true, p: "motion", g: "Нажатие", n: "Проминаться к пальцу", h: "Элемент наклоняется к точке касания" },
    { k: "motion.magnet", t: "bool", d: true, adv: 1, p: "motion", g: "Нажатие", n: "Тянуться за курсором" },
    { k: "motion.ripple", t: "bool", d: true, adv: 1, p: "motion", g: "Нажатие", n: "Точечная волна", c: 1 },

    // Звуки
    { k: "sfx.on", t: "bool", d: true, p: "sounds", g: "Звуки", n: "Звуки интерфейса", kw: "щелчки тишина" },
    { k: "sfx.set", t: "enum", d: "auto", o: [["auto", "Как в теме"], ["dot", "Точка"], ["glass", "Стекло"], ["water", "Вода"], ["ceramic", "Керамика"], ["mech", "Механика"], ["clay", "Пластилин"]], p: "sounds", g: "Звуки", n: "Набор звуков", hid: true, kw: "щелчки капля клавиша" },
    { k: "sfx.taps", t: "bool", d: true, p: "sounds", g: "Звуки", n: "Нажатия и тумблеры", kw: "щелчки" },
    { k: "sfx.panels", t: "bool", d: true, p: "sounds", g: "Звуки", n: "Открытие и закрытие", h: "Панели, меню и карточки", kw: "щелчки" },
    { k: "sfx.volume", t: "real", d: 0.35, min: 0, max: 1, step: 0.05, p: "sounds", g: "Звуки", n: "Громкость щелчков", kw: "щелчки" },
    { k: "sfx.ticks", t: "bool", d: true, p: "sounds", g: "Звуки", n: "Щёлкать на делениях", h: "Ползунки и крутилки: чем больше, тем выше звук", kw: "щелчки" },
    { k: "sfx.hover", t: "bool", d: false, adv: 1, p: "sounds", g: "Звуки", n: "Звук при наведении", kw: "щелчки" },
    { k: "sfx.notify", t: "bool", d: true, p: "sounds", g: "Звуки", n: "Звук уведомления", kw: "события" },

    // Производительность
    { k: "perf.profile", t: "enum", d: "full", o: [["full", "Полный"], ["balance", "Баланс"], ["game", "Производительность"], ["eco", "Экономный"]], p: "perf", g: "Профиль", n: "Профиль", hid: true, kw: "игра экономия баланс" },
    { k: "perf.pause", t: "bool", d: true, p: "pause", g: "Игры", n: "Пауза в игре", h: "Игра на весь экран: живые обои, виджеты и анимации стоят, обычные уведомления ждут. Профиль не меняется", kw: "полный экран остановить" },
    { k: "perf.enterMs", t: "int", d: 1000, min: 0, max: 10000, step: 250, adv: 1, p: "pause", g: "Игры", n: "Через сколько вставать на паузу", u: "мс" },
    { k: "perf.exitMs", t: "int", d: 800, min: 0, max: 20000, step: 500, adv: 1, p: "pause", g: "Игры", n: "Через сколько продолжать", u: "мс" },
    { k: "perf.wallMs", t: "int", d: 5000, min: 0, max: 60000, step: 500, adv: 1, p: "pause", g: "Игры", n: "Через сколько оживлять обои", h: "Когда игра запущена, но ты на другом столе. До этого на экране последний кадр", u: "мс" },
    { k: "keys.map", t: "json", d: {}, p: "keys", g: "Сочетания", n: "Поменять сочетание клавиш", hid: true, kw: "бинды клавиша хоткей назначить" },
    // Игровой оверлей. Прицел это обычное окно оболочки, в игру ничего не встраивается
    { k: "game.shade", t: "real", d: 0.4, min: 0, max: 0.8, step: 0.05, p: "game", g: "Оверлей", n: "Затемнять игру", h: "Пока оверлей открыт" },
    { k: "cross.on", t: "bool", d: false, p: "cross", g: "Прицел", n: "Прицел по центру экрана", h: "Остаётся после закрытия оверлея, щелчки проходят насквозь", kw: "crosshair мушка точка" },
    { k: "cross.shape", t: "enum", d: "cross", o: [["cross", "Крест"], ["gap", "С просветом"], ["dot", "Точка"], ["ring", "Круг"], ["tee", "Без верха"]], p: "cross", g: "Прицел", n: "Форма" },
    { k: "cross.color", t: "color", d: "#3BE37A", p: "cross", g: "Прицел", n: "Цвет прицела" },
    { k: "cross.size", t: "int", d: 22, min: 4, max: 80, step: 2, p: "cross", g: "Прицел", n: "Размер", u: "px" },
    { k: "cross.thick", t: "int", d: 2, min: 1, max: 10, step: 1, p: "cross", g: "Прицел", n: "Толщина", u: "px" },
    { k: "cross.rim", t: "bool", d: true, p: "cross", g: "Прицел", n: "Тёмный край", h: "Чтобы прицел не терялся на светлом" },
    { k: "cross.where", t: "enum", d: "always", o: [["always", "Всегда"], ["full", "Поверх полного экрана"]], p: "cross", g: "Прицел", n: "Когда виден" },
    { k: "mini.size", t: "int", d: 26, min: 12, max: 50, step: 2, p: "game", g: "Окно поверх", n: "Размер маленького окна", u: "%", h: "Доля ширины экрана. Потом можно растянуть мышью", kw: "поверх закрепить картинка в картинке pip" },
    { k: "mini.corner", t: "enum", d: "br", o: [["tl", "Слева сверху"], ["tr", "Справа сверху"], ["bl", "Слева снизу"], ["br", "Справа снизу"]], p: "game", g: "Окно поверх", n: "Угол", h: "Если угол занят другим таким окном, берётся соседний" },
    { k: "mini.hush", t: "bool", d: false, p: "game", g: "Окно поверх", n: "Сразу скрывать от показа экрана", h: "В Discord и на записи вместо окна будет чёрный прямоугольник. По одному прячет глаз в оверлее", kw: "демонстрация демка стрим скрыть трансляция" },
    { k: "keys.layout", t: "enum", d: "new", o: [["new", "Привычная"], ["old", "Прежняя"]], p: "keys", g: "Раскладка", n: "Раскладка сочетаний", hid: true, kw: "прежняя раскладка клавиш вернуть" },
    { k: "keys.tap", t: "bool", d: true, p: "keys", g: "Раскладка", n: "Лаунчер одним нажатием Super", h: "После сочетаний, перетаскивания и поверх полного экрана не срабатывает", kw: "пуск меню" },
    { k: "game.desk", t: "bool", d: true, p: "pause", g: "Игровой стол", n: "Отдельный стол для игры", h: "Последний в ряду. Игра сама открывается на нём, а когда её закроешь, экран вернётся на прежний стол", kw: "игра рабочий стол gaming" },
    { k: "game.deskShow", t: "bool", d: false, p: "pause", g: "Игровой стол", n: "Показывать и без игры", h: "Иначе стол появляется вместе с игрой", kw: "пустой" },
    { k: "game.deskFull", t: "bool", d: true, p: "pause", g: "Игровой стол", n: "Растягивать игру на весь экран", h: "Для игр, которые открылись обычным окном. Лаунчеры и маленькие окна не трогаем", kw: "полный экран" },
    { k: "game.tear", t: "bool", d: false, p: "pause", g: "Игровой стол", n: "Меньше задержка", h: "Кадр выходит, не дожидаясь экрана. Возможны разрывы картинки", kw: "tearing immediate vrr" },
    { k: "perf.notGames", t: "json", d: [], p: "pause", g: "Игры", n: "Не считать игрой", hid: true },
    { k: "perf.apps", t: "json", d: [], p: "pause", g: "Игры", n: "Свои игры", hid: true },
    { k: "perf.matrix", t: "json", d: {}, p: "perf", g: "Профиль", n: "Правки профилей", hid: true },

    // Экран
    { k: "display.mode", t: "string", d: "", p: "display", g: "Монитор", n: "Режим", hid: true, kw: "разрешение частота герцы" },
    { k: "display.modes", t: "json", d: {}, p: "display", g: "Монитор", n: "Выбранные режимы", hid: true },
    { k: "display.briStep", t: "int", d: 5, min: 1, max: 20, step: 1, p: "display", g: "Яркость", n: "Шаг яркости", u: "%" },

    // Мышь и клавиатура
    { k: "input.sensitivity", t: "real", d: 0, min: -1, max: 1, step: 0.05, p: "input", g: "Мышь", n: "Скорость курсора", hy: 1 },
    { k: "input.accel", t: "enum", d: "flat", o: [["flat", "Нет"], ["adaptive", "Есть"]], p: "input", g: "Мышь", n: "Ускорение", hy: 1 },
    { k: "input.natural", t: "bool", d: false, p: "input", g: "Мышь", n: "Обратная прокрутка", hy: 1 },
    { k: "input.follow", t: "bool", d: true, p: "input", g: "Мышь", n: "Фокус за курсором", hy: 1 },
    { k: "input.repeatRate", t: "int", d: 25, min: 5, max: 80, step: 1, p: "input", g: "Клавиатура", n: "Скорость повтора", u: "/с", hy: 1 },
    { k: "input.repeatDelay", t: "int", d: 600, min: 150, max: 1200, step: 25, p: "input", g: "Клавиатура", n: "Задержка повтора", u: "мс", hy: 1 },
    { k: "input.numlock", t: "bool", d: false, p: "input", g: "Клавиатура", n: "NumLock при входе", hy: 1 },

    // Уведомления
    { k: "notif.dnd", t: "bool", d: false, p: "notif", g: "Режим", n: "Не беспокоить", h: "Всплывают только важные" },
    { k: "notif.place", t: "enum", d: "tr", o: [["tl", "Слева сверху"], ["tr", "Справа сверху"], ["bl", "Слева снизу"], ["br", "Справа снизу"]], p: "notif", g: "Вид", n: "Где всплывают" },
    { k: "notif.time", t: "int", d: 6, min: 2, max: 30, step: 1, p: "notif", g: "Вид", n: "Сколько висят", u: "с" },
    { k: "notif.max", t: "int", d: 4, min: 1, max: 8, step: 1, p: "notif", g: "Вид", n: "Не больше на экране" },
    { k: "notif.keep", t: "int", d: 100, min: 10, max: 500, step: 10, p: "notif", g: "История", n: "Хранить последних" },
    { k: "notif.game", t: "enum", d: "urgent", o: [["none", "Никакие"], ["urgent", "Важные"], ["apps", "Выбранные"], ["all", "Все"]], p: "notif", g: "В игре", n: "Уведомления в игре", h: "Капсула выезжает поверх игры и уходит сама, мышь и клавиатуру не забирает. Остальные ждут в списке", kw: "игра полный экран островок оверлей" },
    { k: "notif.gameApps", t: "json", d: [], p: "notif", g: "В игре", n: "Кому можно писать в игре", hid: true, keep: true },
    { k: "notif.gameText", t: "bool", d: true, p: "notif", g: "В игре", n: "Показывать текст", h: "Иначе видно только, от какой программы пришло", kw: "скрыть стрим" },
    { k: "notif.gameHush", t: "bool", d: false, p: "notif", g: "В игре", n: "Скрывать от показа экрана", h: "Зрители увидят вместо капсулы чёрную плашку", kw: "демонстрация демка стрим discord" },
    { k: "notif.gamePlace", t: "enum", d: "mid", o: [["left", "Слева"], ["mid", "По центру"], ["right", "Справа"]], p: "notif", g: "В игре", n: "Где появляется" },
    { k: "osd.on", t: "bool", d: true, p: "notif", g: "Индикатор", n: "Индикатор громкости и яркости", kw: "osd" },
    { k: "osd.look", t: "enum", d: "glyph", o: [["glyph", "Круглый экран"], ["bar", "Полоса"]], p: "notif", g: "Индикатор", n: "Вид индикатора", kw: "osd" },

    // Сон и блокировка
    { k: "idle.screen", t: "int", d: 0, min: 0, max: 120, step: 5, p: "idle", g: "Бездействие", n: "Гасить экран через", u: "мин", h: "0: никогда" },
    { k: "idle.lock", t: "int", d: 0, min: 0, max: 120, step: 5, p: "idle", g: "Бездействие", n: "Блокировать через", u: "мин", h: "0: никогда" },
    { k: "idle.sleep", t: "int", d: 0, min: 0, max: 240, step: 10, p: "idle", g: "Бездействие", n: "Усыплять через", u: "мин", h: "0: никогда" },
    { k: "idle.media", t: "bool", d: true, p: "idle", g: "Бездействие", n: "Не гасить, пока играет музыка или видео" },
    { k: "lock.media", t: "bool", d: true, p: "idle", g: "Экран блокировки", n: "Показывать плеер" },
    { k: "lock.notifs", t: "bool", d: true, p: "idle", g: "Экран блокировки", n: "Показывать число уведомлений" },

    // Снимки
    { k: "shot.dir", t: "string", d: "~/Pictures/Screenshots", p: "rec", g: "Скриншоты", n: "Папка для снимков" },
    { k: "shot.copy", t: "bool", d: true, p: "rec", g: "Скриншоты", n: "Сразу в буфер обмена" },

    // Запись экрана
    { k: "rec.area", t: "enum", d: "screen", o: [["screen", "Весь экран"], ["region", "Область или окно"]], p: "rec", g: "Запись экрана", n: "Что писать", h: "Область: протяни рамку или щёлкни по окну", kw: "видео картинка" },
    { k: "rec.fps", t: "enum", d: "60", o: [["30", "30"], ["60", "60"], ["120", "120"]], p: "rec", g: "Запись экрана", n: "Кадров в секунду", kw: "fps картинка" },
    { k: "rec.quality", t: "enum", d: "very_high", o: [["medium", "Среднее"], ["high", "Высокое"], ["very_high", "Очень высокое"], ["ultra", "Предельное"]], p: "rec", g: "Запись экрана", n: "Качество", h: "Чем выше, тем больше файл", kw: "картинка" },
    { k: "rec.codec", t: "enum", d: "auto", o: [["auto", "Сам"], ["h264", "H.264"], ["hevc", "HEVC"], ["av1", "AV1"]], adv: 1, p: "rec", g: "Запись экрана", n: "Сжатие", h: "H.264 открывается везде, HEVC и AV1 занимают меньше места", kw: "кодек картинка" },
    { k: "rec.cursor", t: "bool", d: true, p: "rec", g: "Запись экрана", n: "Показывать курсор", kw: "картинка" },
    { k: "rec.sound", t: "bool", d: true, p: "rec", g: "Звук записи", n: "Звук компьютера", h: "Музыка, игры, видео", kw: "запись экрана" },
    { k: "rec.mic", t: "bool", d: false, p: "rec", g: "Звук записи", n: "Микрофон", h: "Берётся тот, что выбран в разделе «Звук»", kw: "голос запись экрана" },
    { k: "rec.tracks", t: "bool", d: false, adv: 1, p: "rec", g: "Звук записи", n: "Отдельные дорожки", h: "Звук и микрофон порознь, удобно для монтажа. Обычный плеер играет только первую", kw: "запись экрана" },
    { k: "rec.dir", t: "string", d: "~/Videos", p: "rec", g: "Запись экрана", n: "Папка для записи экрана", kw: "файл" },

    // Буфер обмена
    { k: "clip.watch", t: "bool", d: true, p: "rec", g: "Буфер обмена", n: "Запоминать скопированное", h: "Если историю уже пишет твой автозапуск, второй раз она не включается" },
    { k: "clip.max", t: "int", d: 200, min: 20, max: 750, step: 10, p: "rec", g: "Буфер обмена", n: "Показывать записей" }
];

// Строки профилей производительности и значения по умолчанию из задания.
var profiles = [["full", "Полный"], ["balance", "Баланс"], ["game", "Производительность"], ["eco", "Экономный"]];
var perfRows = [
    { k: "shellAnim", n: "Анимации оболочки", c: 1, o: [["all", "Все"], ["short", "Короткие"], ["none", "Нет"]], d: ["all", "all", "short", "short"] },
    { k: "winFx", n: "Анимации, размытие и тени окон", c: 3, o: [["all", "Да"], ["light", "Легче"], ["none", "Нет"]], d: ["all", "light", "none", "none"] },
    { k: "gaps", n: "Отступы и скругления окон", c: 1, o: [["yes", "Да"], ["no", "Нет"]], d: ["yes", "yes", "no", "yes"] },
    { k: "widgets", n: "Виджеты рабочего стола", c: 2, o: [["yes", "Да"], ["rare", "Редко"], ["no", "Выгружены"]], d: ["yes", "yes", "no", "rare"] },
    { k: "visualizer", n: "Визуализатор звука", c: 2, o: [["yes", "Да"], ["visible", "На виду"], ["no", "Нет"]], d: ["yes", "visible", "no", "no"] },
    { k: "wall", n: "Живые обои", c: 3, o: [["60", "60 к/с"], ["30", "30 к/с"], ["stop", "Стоп"], ["still", "Картинка"]], d: ["60", "30", "stop", "still"] },
    { k: "sounds", n: "Звуки интерфейса", c: 1, o: [["yes", "Да"], ["no", "Нет"]], d: ["yes", "yes", "yes", "yes"] },
    { k: "notifs", n: "Уведомления", c: 1, o: [["all", "Все"], ["urgent", "Важные"], ["none", "Нет"]], d: ["all", "all", "all", "all"] },
    { k: "power", n: "Профиль питания системы", c: 2, o: [["performance", "Мощный"], ["balanced", "Обычный"], ["power-saver", "Экономный"], ["keep", "Не менять"]], d: ["balanced", "balanced", "performance", "power-saver"] }
];

var costNames = ["", "низкая", "средняя", "высокая"];

function prop(k) { return k.replace(/\./g, "_"); }
var index = {};
for (var i = 0; i < items.length; i++) index[items[i].k] = items[i];
function get(k) { return index[k]; }

// Приводит значение к типу. Возвращает { ok, v, why }.
function coerce(it, v) {
    switch (it.t) {
    case "bool":
        if (typeof v === "boolean") return { ok: true, v: v };
        return { ok: false, v: it.d, why: "нужно true или false" };
    case "int": case "real":
        if (typeof v !== "number" || !isFinite(v)) return { ok: false, v: it.d, why: "нужно число" };
        var n = it.t === "int" ? Math.round(v) : v;
        var c = Math.max(it.min, Math.min(it.max, n));
        return { ok: Math.abs(c - n) < 1e-9, near: true, v: c, why: "допустимо от " + it.min + " до " + it.max };
    case "enum":
        for (var i = 0; i < it.o.length; i++) if (it.o[i][0] === v) return { ok: true, v: v };
        return { ok: false, v: it.d, why: "нет такого варианта" };
    case "color":
        if (v === "" || (typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v))) return { ok: true, v: v };
        return { ok: false, v: it.d, why: "нужен цвет вида #RRGGBB" };
    case "string":
        if (typeof v === "string") return { ok: true, v: v };
        return { ok: false, v: it.d, why: "нужна строка" };
    case "json":
        if (v !== null && typeof v === "object" && Array.isArray(v) === Array.isArray(it.d)) return { ok: true, v: v };
        return { ok: false, v: it.d, why: "не та структура" };
    }
    return { ok: false, v: it.d, why: "неизвестный тип" };
}

// Обновление не должно менять чужой стол. В файле пользователя лежит только то, что он трогал, остальное берётся
// из умолчаний. Поэтому, когда умолчание меняется, VERSION растёт, а прежнее записывается сюда: was[2] это значения,
// которые действовали до версии 2. При обновлении они дописываются в файл тех, кто этого не менял, и у них всё остаётся как было,
// а новое умолчание получают только новые установки. За этим следит tools/lint.sh (снимок tools/defaults.json).
//   set     { ключ: прежнее умолчание }
//   style   { стиль: { ключ: прежнее значение из style.json } }
//   widget  { тип виджета: { настройка: прежнее умолчание из widget.json } }
//   perf    { профиль: { строка: прежнее значение } }
var was = {
    // 0.10: у новых установок фон из темы. У остальных всё как было
    2: { set: { "wall.kind": "image" } },
    // 0.12: у новых установок обзор открывается углом экрана. У остальных угол включают в настройках
    3: { set: { "over.corner": "off" } },
    // 0.14: у новых установок игра открывается на своём столе. У остальных игры никуда не переезжают, пока это не включат
    5: { set: { "game.desk": false } }
};
// Если настройку переименовали или она стала другого вида: migrations[2](obj) переводит файл с версии 1 на 2.
// Убранные стили: чем их заменить у тех, кто ими пользовался
var gone = { glass: "nothing", glitch: "nothing" };
function heir(id) { return gone.hasOwnProperty(id) ? gone[id] : id; }
var migrations = {
    // 0.10: «Частые выше» стало выбором порядка
    2: function (o) { if (o["launcher.recent"] === false && !("launcher.sort" in o)) o["launcher.sort"] = "abc"; delete o["launcher.recent"]; return o; },
    // 0.13: «Стекла» и «Глитча» больше нет, вместо них «Точка». Что стиль поменял от себя, возвращается, как при смене стиля руками. Их обои остаются
    4: function (o) {
        var own = /^look\.(glass|glitch)/, held = o["look.presetLayout"], prev = o["look.presetPrev"], k;
        function clean(m) { if (!isMap(m)) return; for (var n in m) if (own.test(n)) delete m[n]; if (typeof m["look.style"] === "string") m["look.style"] = heir(m["look.style"]); }
        if (heir(o["look.style"]) !== o["look.style"]) {
            if (isMap(held)) for (k in held) if (isMap(held[k]) && k.indexOf("wall.") && k.indexOf("scene.") && JSON.stringify(o[k]) === JSON.stringify(held[k].put)) { if (held[k].was === null || held[k].was === undefined) delete o[k]; else o[k] = held[k].was; }
            if (o["look.style"] === "glitch" && o["wall.kind"] === "theme" && (o["scene.kind"] || "auto") === "auto") { o["scene.kind"] = "slice"; o["scene.paint"] = "own"; }
            o["look.presetLayout"] = {};
        }
        clean(o); clean(o["look.presetMine"]); clean(o["look.presetLayout"]);
        if (isMap(prev)) { clean(prev.set); clean(prev.held); }
        return o;
    }
};

function isMap(o) { return o !== null && typeof o === "object" && !Array.isArray(o); }
function copy(x) { return JSON.parse(JSON.stringify(x)); }
// Каким умолчание было к версии v
function defAt(k, v) { for (var x = v + 1; x <= VERSION; x++) if (was[x] && was[x].set && k in was[x].set) return was[x].set[k]; return get(k).d; }
// Доводит файл до нынешней версии. Файл от более новой tacto (после возврата на прежнюю) не понижает.
function migrate(obj) {
    var from = typeof obj.version === "number" && obj.version >= 1 ? Math.floor(obj.version) : VERSION;
    for (var v = from + 1; v <= VERSION; v++) {
        var w = was[v], k, m;
        if (w) {
            for (k in w.set || {}) if (!(k in obj)) obj[k] = copy(w.set[k]);
            m = (w.style || {})[obj["look.style"] || defAt("look.style", v)];
            for (k in m || {}) if (!(k in obj)) obj[k] = copy(m[k]);
            if (w.perf) {
                if (!isMap(obj["perf.matrix"])) obj["perf.matrix"] = {};
                for (var p in w.perf) for (k in w.perf[p]) { m = obj["perf.matrix"]; if (!isMap(m[p])) m[p] = {}; if (!(k in m[p])) m[p][k] = w.perf[p][k]; }
            }
            if (w.widget) {
                if (!("widgets.layout" in obj)) obj["widgets.layout"] = copy(defAt("widgets.layout", v));
                var lists = [obj["widgets.layout"]];
                if (Array.isArray(obj["widgets.sets"])) obj["widgets.sets"].forEach(function (s) { if (isMap(s)) lists.push(s.l); });
                lists.forEach(function (l) {
                    if (Array.isArray(l)) l.forEach(function (x) {
                        if (!isMap(x) || !w.widget[x.type]) return;
                        if (!isMap(x.o)) x.o = {};
                        for (var q in w.widget[x.type]) if (!(q in x.o)) x.o[q] = copy(w.widget[x.type][q]);
                    });
                });
            }
        }
        if (migrations[v]) obj = migrations[v](obj);
    }
    obj.version = Math.max(from, VERSION);
    return obj;
}

// Поиск по разделам и строкам: каждое слово запроса должно найтись. Понимает чужую раскладку, а если без неё пусто, то и опечатки.
// Лучшее сверху: сначала совпадение в названии, потом в словах для поиска, потом в разделе и пояснении. s это очки, как в core/fuzzy.js.
var _book = null, _tongue = "";     // список собирается один раз на язык: лаунчер спрашивает на каждую букву
function book(tr) {
    var all = [];
    if (_book && _tongue === tr("Внешний вид")) return _book;
    function add(hit, name, kw, side) { hit.i = all.length; hit.f = [[Fuzzy.norm(tr(name)), 1], [Fuzzy.norm(kw), 0.85], [Fuzzy.norm(side), 0.6]]; if (tr(name) !== name) hit.f.push([Fuzzy.norm(name), 1]); all.push(hit); }
    // Где это: «Рабочий стол · Панель». У страницы, что одна в разделе, только раздел
    function way(pg) { var sec = section(pg.sec); return sec.n === pg.n ? tr(pg.n) : tr(sec.n) + " · " + tr(pg.n); }
    function words(pg) { var sec = section(pg.sec); return [sec.n, tr(sec.n), pg.n, tr(pg.n), pg.kw || ""].join(" "); }
    pages.concat(styleTabs).forEach(function (p) { var sec = section(p.sec); add({ id: "page:" + p.id, page: p.id, n: tr(p.n), sub: sec.n === p.n ? tr(p.h) : tr(sec.n), k: "" }, p.n, p.kw || "", p.h + " " + tr(p.h) + " " + sec.n + " " + tr(sec.n)); });
    parts.forEach(function (p) { var pg = page(p.p); add({ id: "@" + p.id, page: p.p, n: tr(p.n), sub: way(pg), k: "@" + p.id }, p.n, p.kw || "", p.h + " " + tr(p.h) + " " + words(pg)); });
    items.forEach(function (it) {
        if (it.hid && !it.kw) return;      // служебная запись: строки в настройках у неё нет
        var pg = page(it.p), h = it.h || "";
        add({ id: it.k, page: it.p, n: tr(it.n), sub: way(pg) + " · " + tr(it.g), k: it.k }, it.n, it.kw || "", [it.g, tr(it.g), words(pg), h, tr(h), it.adv ? "дополнительно " + tr("Дополнительно") : ""].join(" "));
    });
    perfRows.forEach(function (r) { add({ id: "perf:" + r.k, page: "perf", n: tr(r.n), sub: tr("Игры и скорость · Профили"), k: "" }, r.n, "производительность профиль " + tr("производительность профиль"), ""); });
    _tongue = tr("Внешний вид"); _book = all;
    return all;
}
// strict: без опечаток, их просят отдельно, когда не нашлось вообще ничего
function search(q, tr, strict) {
    var all = book(tr || function (x) { return x; });
    if (!Fuzzy.norm(q).trim()) return [];
    function pick(rate) {
        var out = [];
        for (var i = 0; i < all.length; i++) { var v = rate(q, all[i].f); if (v > 0) out.push({ id: all[i].id, page: all[i].page, n: all[i].n, sub: all[i].sub, k: all[i].k, i: i, s: v }); }
        return out.sort(function (a, b) { return b.s - a.s || a.i - b.i; });
    }
    var out = pick(Fuzzy.plain);
    return out.length || strict || q.trim().length < 4 ? out : pick(Fuzzy.loose);
}
