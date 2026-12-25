.pragma library
// Единая схема настроек. Из неё строятся страницы, поиск, проверка значений и сброс.
// k ключ, t тип, d значение по умолчанию, min/max/step границы, o варианты,
// p раздел, g группа, n подпись, h пояснение, c цена (1 низкая, 2 средняя, 3 высокая),
// old только для прежних обликов панели, у ящиков строки нет; s ключ стиля, из которого берётся значение по умолчанию, u единица, kw слова для поиска, hid не показывать строкой.

// Версия файла настроек. Поднимается вместе с записью в was (внизу файла).
var VERSION = 1;

var pages = [
    { id: "look", n: "Внешний вид", i: "brush", h: "Стиль, тема, акцент, шрифты" },
    { id: "wall", n: "Обои", i: "image", h: "Картинки и Wallpaper Engine" },
    { id: "bar", n: "Панель", i: "sidebar", h: "Место, облик, модули" },
    { id: "island", n: "Островок", i: "pin", h: "Музыка и события сверху" },
    { id: "dock", n: "Док", i: "apps", h: "Программы снизу" },
    { id: "quick", n: "Быстрые настройки", i: "tiles", h: "Плитки и ползунки" },
    { id: "launcher", n: "Лаунчер", i: "search", h: "Поиск, калькулятор, команды" },
    { id: "widgets", n: "Виджеты", i: "widgets", h: "Рабочий стол и точечный экран" },
    { id: "windows", n: "Окна", i: "window", h: "Отступы, рамки, раскладка" },
    { id: "motion", n: "Анимации и тактильность", i: "motion", h: "Скорость, пружина, нажатие" },
    { id: "sound", n: "Звуки интерфейса", i: "note", h: "Щелчки и громкость" },
    { id: "perf", n: "Производительность", i: "gauge", h: "Профили и пауза в игре" },
    { id: "display", n: "Экран", i: "display", h: "Режим и яркость" },
    { id: "rec", n: "Запись экрана", i: "record", h: "Звук, микрофон, качество" },
    { id: "input", n: "Мышь и клавиатура", i: "mouse", h: "Скорость, раскладки, повтор" },
    { id: "keys", n: "Горячие клавиши", i: "keyboard", h: "Посмотреть и поменять сочетания" },
    { id: "audio", n: "Звук", i: "volume", h: "Выходы, входы, громкость программ" },
    { id: "net", n: "Сеть", i: "ethernet", h: "Подключения" },
    { id: "bt", n: "Bluetooth", i: "bluetooth", h: "Устройства" },
    { id: "notif", n: "Уведомления", i: "bell", h: "Место, время, не беспокоить" },
    { id: "integr", n: "Интеграции", i: "link", h: "Spotify и Discord" },
    { id: "apps", n: "Приложения по умолчанию", i: "apps", h: "Чем открывать файлы и ссылки" },
    { id: "autostart", n: "Автозапуск", i: "rocket", h: "Что стартует вместе с сеансом" },
    { id: "idle", n: "Сон и блокировка", i: "lock", h: "Когда гасить экран и блокировать" },
    { id: "about", n: "О системе", i: "info", h: "Версии, резервная копия, сброс" }
];

var items = [
    // Внешний вид
    { k: "look.style", t: "string", d: "nothing", p: "look", g: "Стиль", n: "Стиль", hid: true, kw: "тема оформление" },
    { k: "look.glass", t: "string", d: "red", p: "look", g: "Стекло", n: "Цвет стекла", hid: true, kw: "цвет красный голубой" },
    { k: "look.glassSaved", t: "json", d: [], p: "look", g: "Стекло", n: "Свои цвета", hid: true },
    { k: "look.glassDensity", t: "real", d: 1, min: 0.9, max: 1.25, step: 0.05, p: "look", g: "Стекло", n: "Плотность стекла", h: "Меньше: сквозь стекло видно больше", u: "×", kw: "прозрачность" },
    { k: "look.presetPrev", t: "json", d: {}, p: "look", g: "Пресеты", n: "Облик до последнего пресета", hid: true },
    { k: "look.presetLayout", t: "json", d: {}, p: "look", g: "Пресеты", n: "Что переставил пресет", hid: true },
    { k: "look.presetMine", t: "json", d: {}, p: "look", g: "Пресеты", n: "Облик до первого пресета", hid: true },
    { k: "look.lang", t: "enum", d: "auto", o: [["auto", "Как в системе"], ["ru", "Русский"], ["uk", "Українська"], ["en", "English"], ["pl", "Polski"], ["zh", "中文"]], p: "look", g: "Язык", n: "Язык", hid: true, kw: "язык перевод language мова język 语言" },
    { k: "look.mode", t: "enum", d: "dark", o: [["dark", "Тёмная"], ["light", "Светлая"]], p: "look", g: "Тема", n: "Тема", kw: "ночь день светлая тёмная" },
    { k: "look.accent", t: "color", d: "", p: "look", g: "Тема", n: "Акцент", h: "Пусто: цвет из стиля", kw: "цвет красный" },
    { k: "look.fontScale", t: "real", d: 1, min: 0.85, max: 1.3, step: 0.05, p: "look", g: "Текст", n: "Размер текста", u: "×", kw: "масштаб шрифт" },
    { k: "look.dotHeads", t: "bool", d: true, p: "look", g: "Текст", n: "Точечные заголовки", h: "Крупные заголовки набраны точечным шрифтом" },
    { k: "look.radius", t: "real", d: 1, min: 0, max: 1.5, step: 0.1, p: "look", g: "Форма", n: "Скругление элементов", u: "×", kw: "углы" },
    { k: "look.hardware", t: "bool", d: true, p: "look", g: "Форма", n: "Детали корпуса", h: "Тонкие линии, винты и вырезы", kw: "винты линии" },
    { k: "look.syncApps", t: "bool", d: true, p: "look", g: "Программы", n: "Красить терминал и GTK", h: "Стиль пишет цвета для kitty и GTK в ~/.config/tacto/generated", kw: "kitty gtk" },

    // Обои
    { k: "wall.kind", t: "enum", d: "image", o: [["image", "Картинка"], ["engine", "Живые"], ["dots", "Точки"]], p: "wall", g: "Фон", n: "Что показывать" },
    { k: "wall.path", t: "string", d: "", p: "wall", g: "Фон", n: "Файл картинки", hid: true },
    { k: "wall.dir", t: "string", d: "/usr/share/wallpapers", p: "wall", g: "Фон", n: "Папка с картинками" },
    { k: "wall.fill", t: "enum", d: "crop", o: [["crop", "Заполнить"], ["fit", "Вместить"], ["stretch", "Растянуть"]], p: "wall", g: "Фон", n: "Масштаб" },
    { k: "wall.dim", t: "real", d: 0, min: 0, max: 0.7, step: 0.05, p: "wall", g: "Фон", n: "Затемнение", h: "Чтобы виджеты читались на пёстром фоне" },
    { k: "wall.shuffleMin", t: "int", d: 0, min: 0, max: 180, step: 5, p: "wall", g: "Плейлист", n: "Менять по времени", u: "мин", h: "0: не менять" },
    { k: "wall.playlist", t: "json", d: [], p: "wall", g: "Плейлист", n: "Плейлист", hid: true },
    { k: "wall.engineId", t: "string", d: "", p: "wall", g: "Живые обои", n: "Живые обои", hid: true },
    { k: "wall.engineLibrary", t: "string", d: "~/.local/share/Steam", p: "wall", g: "Живые обои", n: "Папка Steam", kw: "wallpaper engine" },
    { k: "wall.engineVolume", t: "int", d: 0, min: 0, max: 100, step: 5, p: "wall", g: "Живые обои", n: "Громкость обоев", u: "%", kw: "звук" },
    { k: "wall.engineMouse", t: "bool", d: true, p: "wall", g: "Живые обои", n: "Реагировать на мышь" },
    { k: "wall.engineProps", t: "json", d: {}, p: "wall", g: "Живые обои", n: "Свойства обоев", hid: true },

    // Панель
    { k: "bar.look", t: "enum", d: "drawers", o: [["drawers", "Ящики"], ["edge", "Кромка"], ["caps", "Капсулы"], ["parts", "Детали"], ["board", "Плата"], ["thread", "Нить"]], p: "bar", g: "Облик", n: "Облик", h: "Тихая кромка, мягкие капсулы, отдельные детали, плата со швами или тонкая нить", s: "bar.look", kw: "стиль панели вид" },
    { k: "bar.side", t: "enum", d: "left", o: [["left", "Слева"], ["top", "Сверху"], ["right", "Справа"], ["bottom", "Снизу"], ["free", "Свободно"]], p: "bar", g: "Место", n: "Где стоит", h: "Свободная панель места у окон не отнимает", kw: "сторона положение край" },
    { k: "bar.length", old: 1, t: "enum", d: "full", o: [["full", "Во весь край"], ["content", "По содержимому"]], p: "bar", g: "Место", n: "Длина" },
    { k: "bar.align", old: 1, t: "enum", d: "center", o: [["start", "Начало"], ["center", "Центр"], ["end", "Конец"]], p: "bar", g: "Место", n: "Сдвиг вдоль края", h: "Для длины по содержимому" },
    { k: "bar.freeVert", old: 1, t: "bool", d: false, p: "bar", g: "Место", n: "Свободная панель столбцом" },
    { k: "bar.freeX", t: "real", d: 0.5, min: 0, max: 1, step: 0.001, p: "bar", g: "Место", n: "Место по ширине", hid: true },
    { k: "bar.freeY", t: "real", d: 0.94, min: 0, max: 1, step: 0.001, p: "bar", g: "Место", n: "Место по высоте", hid: true },
    { k: "bar.hide", t: "enum", d: "never", o: [["never", "Не прятать"], ["windows", "Под окнами"], ["always", "Всегда"]], p: "bar", g: "Автоскрытие", n: "Прятать за край", h: "Выезжает, когда курсор касается края" },
    { k: "bar.hideMs", t: "int", d: 500, min: 0, max: 2000, step: 100, p: "bar", g: "Автоскрытие", n: "Задержка ухода", u: "мс" },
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
    { k: "bar.wsCount", t: "int", d: 8, min: 1, max: 10, step: 1, p: "bar", g: "Рабочие столы", n: "Сколько столов", h: "Открыты всегда, даже пустые: их видно на панели и можно листать", kw: "рабочий стол количество листать" },
    { k: "bar.wsWindows", old: 1, t: "bool", d: false, p: "bar", g: "Рабочие столы", n: "Точки окон", h: "Для линзы: по краю видно, сколько на столе окон" },
    { k: "bar.wsScroll", t: "bool", d: true, p: "bar", g: "Колесо мыши", n: "Листать рабочие столы" },
    { k: "bar.volScroll", old: 1, t: "bool", d: true, p: "bar", g: "Колесо мыши", n: "Громкость на первой половине" },
    { k: "bar.briScroll", old: 1, t: "bool", d: true, p: "bar", g: "Колесо мыши", n: "Яркость на второй половине" },
    { k: "bar.popouts", old: 1, t: "bool", d: true, p: "bar", g: "Карточки", n: "Открывать при наведении" },
    { k: "bar.trayMono", t: "bool", d: true, p: "bar", g: "Трей", n: "Чёрно-белые значки", h: "Цвет возвращается под курсором" },
    { k: "bar.trayHidden", t: "json", d: [], p: "bar", g: "Трей", n: "Скрытые значки", hid: true },
    { k: "bar.parts", t: "json", d: [{ id: "clock", on: true, zone: "start" }, { id: "title", on: true, zone: "start" }, { id: "desks", on: true, zone: "center" }, { id: "spotify", on: true, zone: "end" }, { id: "discord", on: true, zone: "end" }, { id: "tray", on: true, zone: "end" }, { id: "logo", on: true, zone: "end" }, { id: "power", on: true, zone: "end" }, { id: "status", on: true, zone: "end" }], p: "bar", g: "Модули", n: "Порядок модулей", hid: true, kw: "переставить выключить модули блоки" },
    { k: "bar.drawers", t: "json", d: [{ id: "logo", on: false, zone: "start" }, { id: "clock", on: true, zone: "start" }, { id: "desks", on: true, zone: "center" }, { id: "spotify", on: false, zone: "end" }, { id: "discord", on: false, zone: "end" }, { id: "volume", on: false, zone: "end" }, { id: "net", on: false, zone: "end" }, { id: "power", on: false, zone: "end" }, { id: "status", on: true, zone: "end" }], p: "bar", g: "Модули", n: "Состав ящиков", hid: true, kw: "ящики spotify discord громкость сеть" },
    { k: "bar.sets", t: "json", d: [], p: "bar", g: "Наборы", n: "Готовые наборы", hid: true, kw: "сохранить панель" },
    { k: "bar.status", t: "json", d: [["lock", true], ["volume", true], ["mic", false], ["layout", true], ["net", true], ["bt", false], ["perf", true]], p: "bar", g: "Модули", n: "Значки статуса", hid: true, kw: "статус сеть звук раскладка" },

    // Быстрые настройки
    { k: "island.on", t: "bool", d: true, p: "island", g: "Островок", n: "Живой островок", h: "Капсула сверху: музыка, таймер, запись, уведомления", kw: "динамический остров dynamic island" },
    { k: "island.over", t: "enum", d: "strip", o: [["strip", "Сжимать в полоску"], ["hide", "Прятать"], ["keep", "Оставлять"]], p: "island", g: "Островок", n: "Над окнами", h: "Полоска раскрывается от наведения или события" },
    { k: "island.size", t: "int", d: 38, min: 30, max: 52, step: 2, p: "island", g: "Островок", n: "Высота капсулы", u: "px" },
    { k: "island.bars", t: "bool", d: true, p: "island", g: "Музыка", n: "Живые полоски под звук", h: "В профиле «Экономный» выключены", c: 2 },
    { k: "island.paused", t: "int", d: 20, min: 0, max: 600, step: 10, p: "island", g: "Музыка", n: "Сколько висит на паузе", u: "с" },
    { k: "island.order", t: "json", d: [["notif", true], ["osd", true], ["record", true], ["timer", true], ["music", true], ["discord", true], ["mic", true], ["layout", true], ["desk", true], ["perf", true]], p: "island", g: "События", n: "Порядок важности", hid: true, kw: "события таймер запись громкость" },
    { k: "spotify.on", t: "bool", d: true, p: "integr", g: "Spotify", n: "Показывать Spotify", h: "Модуль панели, виджет, свой вид в островке", kw: "музыка спотифай" },
    { k: "spotify.clientId", t: "string", d: "", p: "integr", g: "Spotify", n: "Client ID", hid: true, kw: "вход spotify" },
    { k: "discord.on", t: "bool", d: true, p: "integr", g: "Discord", n: "Показывать Discord", h: "Разговор, микрофон, уведомления отдельной группой", kw: "дискорд голос" },
    { k: "dock.on", t: "bool", d: true, p: "dock", g: "Док", n: "Выдвижной док", h: "Программы у нижнего края", kw: "панель задач" },
    { k: "dock.hide", t: "enum", d: "always", o: [["always", "Прятать всегда"], ["windows", "Под окнами"], ["never", "Не прятать"]], p: "dock", g: "Док", n: "Когда прятать" },
    { k: "dock.delay", t: "int", d: 450, min: 0, max: 2000, step: 50, p: "dock", g: "Дополнительно", n: "Задержка ухода", u: "мс" },
    { k: "dock.size", t: "int", d: 34, min: 24, max: 72, step: 2, p: "dock", g: "Дополнительно", n: "Размер значков", u: "px" },
    { k: "dock.zoom", t: "real", d: 1.2, min: 1, max: 2, step: 0.05, p: "dock", g: "Дополнительно", n: "Увеличение под курсором", u: "×" },
    { k: "dock.mono", t: "bool", d: false, p: "dock", g: "Вид", n: "Чёрно-белые значки" },
    { k: "dock.launcher", t: "bool", d: true, p: "dock", g: "Состав", n: "Кнопка лаунчера" },
    { k: "dock.running", t: "bool", d: true, p: "dock", g: "Состав", n: "Запущенные программы", h: "После черты, если они не закреплены" },
    { k: "dock.games", t: "bool", d: true, p: "dock", g: "Состав", n: "Игры", h: "Своя группа за чертой: запущенные и закреплённые", kw: "steam" },
    { k: "dock.gamePins", t: "json", d: [], p: "dock", g: "Состав", n: "Закреплённые игры", hid: true },
    { k: "dock.previews", t: "bool", d: true, p: "dock", g: "Состав", n: "Превью окон при наведении", h: "В профиле «Экономный» выключены", c: 2 },
    { k: "dock.pins", t: "json", d: [], p: "dock", g: "Состав", n: "Закреплённые программы", hid: true, kw: "закрепить" },
    { k: "quick.width", t: "int", d: 420, min: 360, max: 560, step: 20, p: "quick", g: "Вид", n: "Ширина", u: "px" },
    { k: "quick.side", t: "enum", d: "left", o: [["left", "Слева"], ["right", "Справа"]], p: "quick", g: "Вид", n: "Откуда выезжает" },
    { k: "quick.tiles", t: "json", d: [["net", 2], ["sound", 2], ["dnd", 1], ["mode", 1], ["perf", 1], ["awake", 1], ["record", 1], ["shot", 1], ["wall", 1], ["settings", 1]], p: "quick", g: "Плитки", n: "Плитки", hid: true, kw: "плитки переставить" },
    { k: "quick.media", t: "bool", d: true, p: "quick", g: "Состав", n: "Мини-плеер" },
    { k: "quick.sliders", t: "bool", d: true, p: "quick", g: "Состав", n: "Ползунки громкости и яркости" },

    // Лаунчер
    { k: "launcher.width", t: "int", d: 640, min: 480, max: 900, step: 20, p: "launcher", g: "Вид", n: "Ширина", u: "px" },
    { k: "launcher.rows", t: "int", d: 7, min: 4, max: 12, step: 1, p: "launcher", g: "Вид", n: "Строк в списке" },
    { k: "launcher.recent", t: "bool", d: true, p: "launcher", g: "Поиск", n: "Частые выше", h: "Программы, которые открываешь чаще, поднимаются в списке" },
    { k: "launcher.calc", t: "bool", d: true, p: "launcher", g: "Поиск", n: "Калькулятор", h: "Считает прямо в строке: 12*7, 5 км в милях" },
    { k: "launcher.prefix", t: "string", d: ">", p: "launcher", g: "Поиск", n: "Знак команд" },

    // Виджеты
    { k: "widgets.on", t: "bool", d: true, p: "widgets", g: "Рабочий стол", n: "Показывать виджеты", c: 1 },
    { k: "widgets.look", t: "enum", d: "swarm", o: [["swarm", "Рой"], ["gear", "Приборы"], ["poster", "Плакат"], ["plain", "Карточки"]], p: "widgets", g: "Рабочий стол", n: "Вид", h: "Материал и форма. У каждого виджета можно выбрать свои" },
    { k: "widgets.life", t: "enum", d: "full", o: [["full", "Живые"], ["hover", "Под курсором"], ["off", "Неподвижные"]], p: "widgets", g: "Рабочий стол", n: "Движение", h: "Под окнами виджеты спят всегда" },
    { k: "widgets.shade", t: "real", d: 0.5, min: 0, max: 0.9, step: 0.05, p: "widgets", g: "Рабочий стол", n: "Тень под точками", h: "Для вида «Рой»: чем пестрее обои, тем больше" },
    { k: "widgets.cell", t: "int", d: 132, min: 96, max: 180, step: 4, p: "widgets", g: "Сетка", n: "Размер ячейки", u: "px" },
    { k: "widgets.gap", t: "int", d: 14, min: 4, max: 32, step: 2, p: "widgets", g: "Сетка", n: "Промежуток", u: "px" },
    { k: "widgets.density", t: "enum", d: "4", o: [["1", "Крупная"], ["2", "Средняя"], ["4", "Мелкая"]], p: "widgets", g: "Сетка", n: "Плотность сетки", h: "Расстановка при смене не сбивается" },
    { k: "widgets.whole", t: "bool", d: false, p: "widgets", g: "Сетка", n: "Сетка на весь экран", hid: true },
    { k: "widgets.sets", t: "json", d: [], p: "widgets", g: "Сетка", n: "Раскладки", hid: true },
    { k: "widgets.opacity", t: "real", d: 0.94, min: 0.3, max: 1, step: 0.02, p: "widgets", g: "Рабочий стол", n: "Плотность подложки" },
    // Места записаны для экрана 1920×1080 (13 на 7,25 ячейки). На другом Widgets.home ставит их так же относительно краёв
    { k: "widgets.layout", t: "json", d: [
        { id: "w1", type: "clock", x: 3.5, y: 1.5, w: 6, h: 2, o: { grain: "2" } },
        { id: "w2", type: "volume", x: 12, y: 6.25, w: 1, h: 1, o: {} }
    ], p: "widgets", g: "Рабочий стол", n: "Расположение", hid: true },
    { k: "weather.on", t: "bool", d: false, p: "widgets", g: "Погода", n: "Погода", h: "Название города уходит в сервис Open-Meteo" },
    { k: "weather.city", t: "string", d: "", p: "widgets", g: "Погода", n: "Город" },
    { k: "weather.place", t: "json", d: {}, p: "widgets", g: "Погода", n: "Найденное место", hid: true },
    { k: "weather.unit", t: "enum", d: "c", o: [["c", "°C"], ["f", "°F"]], p: "widgets", g: "Погода", n: "Градусы" },

    // Окна
    { k: "win.own", t: "bool", d: false, p: "windows", g: "Чей облик", n: "Оставить окна как в моём конфиге", h: "Отступы, рамки, скругления, размытие, тени и анимации берутся из ~/.config/hypr, а строки ниже не действуют", kw: "hyprland свои не трогать" },
    { k: "win.leave", t: "json", d: [], p: "windows", g: "Чей облик", n: "Не трогать, пока не поменяют здесь", hid: true },
    { k: "win.gapsIn", t: "int", d: 4, min: 0, max: 24, step: 1, p: "windows", g: "Отступы", n: "Между окнами", u: "px", s: "hypr.gapsIn", hy: 1 },
    { k: "win.gapsOut", t: "int", d: 10, min: 0, max: 48, step: 1, p: "windows", g: "Отступы", n: "От краёв экрана", u: "px", s: "hypr.gapsOut", hy: 1 },
    { k: "win.rounding", t: "int", d: 16, min: 0, max: 36, step: 1, p: "windows", g: "Форма", n: "Скругление", u: "px", s: "hypr.rounding", hy: 1 },
    { k: "win.border", t: "int", d: 1, min: 0, max: 6, step: 1, p: "windows", g: "Форма", n: "Толщина рамки", u: "px", s: "hypr.border", hy: 1 },
    { k: "win.activeOpacity", t: "real", d: 1, min: 0.5, max: 1, step: 0.01, p: "windows", g: "Прозрачность", n: "Активное окно", c: 1, s: "hypr.activeOpacity", hy: 1 },
    { k: "win.inactiveOpacity", t: "real", d: 0.94, min: 0.4, max: 1, step: 0.01, p: "windows", g: "Прозрачность", n: "Остальные окна", c: 1, s: "hypr.inactiveOpacity", hy: 1 },
    { k: "win.blur", t: "bool", d: true, p: "windows", g: "Размытие", n: "Размытие под окнами", c: 3, s: "hypr.blur", hy: 1 },
    { k: "win.blurSize", t: "int", d: 6, min: 1, max: 16, step: 1, p: "windows", g: "Размытие", n: "Сила", c: 2, hy: 1 },
    { k: "win.blurPasses", t: "int", d: 2, min: 1, max: 5, step: 1, p: "windows", g: "Размытие", n: "Проходы", c: 3, h: "Каждый проход заметно грузит видеокарту", hy: 1 },
    { k: "win.shadow", t: "bool", d: false, p: "windows", g: "Форма", n: "Тени", c: 2, s: "hypr.shadow", hy: 1 },
    { k: "win.anim", t: "bool", d: true, p: "windows", g: "Движение", n: "Анимации окон", c: 1, hy: 1 },
    { k: "win.layout", t: "enum", d: "dwindle", o: [["dwindle", "Спираль"], ["master", "Главное окно"], ["scrolling", "Лента"]], p: "windows", g: "Раскладка", n: "Раскладка", hy: 1 },

    // Анимации и тактильность
    { k: "motion.on", t: "bool", d: true, p: "motion", g: "Анимации", n: "Анимации", h: "Выключить совсем: всё меняется мгновенно" },
    { k: "motion.reduced", t: "bool", d: false, p: "motion", g: "Анимации", n: "Меньше движения", h: "Остаются короткие переходы без пружин и наклонов" },
    { k: "motion.speed", t: "real", d: 1, min: 0.4, max: 2, step: 0.1, p: "motion", g: "Анимации", n: "Скорость", u: "×" },
    { k: "motion.bounce", t: "real", d: 1, min: 0, max: 2, step: 0.1, p: "motion", g: "Анимации", n: "Сила пружины", u: "×", h: "0: без отскока" },
    { k: "motion.feel", t: "enum", d: "click", o: [["soft", "Мягко"], ["click", "Чётко"], ["rubber", "Резина"]], p: "motion", g: "Нажатие", n: "Характер нажатия", kw: "тактильность кнопка" },
    { k: "motion.tilt", t: "bool", d: true, p: "motion", g: "Нажатие", n: "Проминаться к пальцу", h: "Элемент наклоняется к точке касания" },
    { k: "motion.magnet", t: "bool", d: true, p: "motion", g: "Нажатие", n: "Тянуться за курсором" },
    { k: "motion.ripple", t: "bool", d: true, p: "motion", g: "Нажатие", n: "Точечная волна", c: 1 },

    // Звуки
    { k: "sfx.on", t: "bool", d: true, p: "sound", g: "Щелчки", n: "Звуки нажатий" },
    { k: "sfx.volume", t: "real", d: 0.35, min: 0, max: 1, step: 0.05, p: "sound", g: "Щелчки", n: "Громкость щелчков" },
    { k: "sfx.ticks", t: "bool", d: true, p: "sound", g: "Щелчки", n: "Щёлкать на делениях", h: "Ползунки и крутилки" },
    { k: "sfx.hover", t: "bool", d: false, p: "sound", g: "Щелчки", n: "Звук при наведении" },
    { k: "sfx.notify", t: "bool", d: true, p: "sound", g: "События", n: "Звук уведомления" },

    // Производительность
    { k: "perf.profile", t: "enum", d: "full", o: [["full", "Полный"], ["balance", "Баланс"], ["game", "Производительность"], ["eco", "Экономный"]], p: "perf", g: "Профиль", n: "Профиль", hid: true, kw: "игра экономия баланс" },
    { k: "perf.pause", t: "bool", d: true, p: "perf", g: "Игры", n: "Пауза в игре", h: "Игра на весь экран: живые обои, виджеты и анимации стоят, обычные уведомления ждут. Профиль не меняется", kw: "полный экран остановить" },
    { k: "perf.enterMs", t: "int", d: 1000, min: 0, max: 10000, step: 250, p: "perf", g: "Игры", n: "Через сколько вставать на паузу", u: "мс" },
    { k: "perf.exitMs", t: "int", d: 800, min: 0, max: 20000, step: 500, p: "perf", g: "Игры", n: "Через сколько продолжать", u: "мс" },
    { k: "perf.wallMs", t: "int", d: 5000, min: 0, max: 60000, step: 500, p: "perf", g: "Игры", n: "Через сколько оживлять обои", h: "Когда игра запущена, но ты на другом столе. До этого на экране последний кадр", u: "мс" },
    { k: "keys.map", t: "json", d: {}, p: "keys", g: "Сочетания", n: "Поменять сочетание клавиш", hid: true, kw: "бинды клавиша хоткей назначить" },
    { k: "perf.apps", t: "json", d: [], p: "perf", g: "Игры", n: "Свои игры", hid: true },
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
    { k: "osd.on", t: "bool", d: true, p: "notif", g: "Индикатор", n: "Индикатор громкости и яркости", kw: "osd" },
    { k: "osd.look", t: "enum", d: "glyph", o: [["glyph", "Круглый экран"], ["bar", "Полоса"]], p: "notif", g: "Индикатор", n: "Вид индикатора", kw: "osd" },

    // Сон и блокировка
    { k: "idle.screen", t: "int", d: 0, min: 0, max: 120, step: 5, p: "idle", g: "Бездействие", n: "Гасить экран через", u: "мин", h: "0: никогда" },
    { k: "idle.lock", t: "int", d: 0, min: 0, max: 120, step: 5, p: "idle", g: "Бездействие", n: "Блокировать через", u: "мин", h: "0: никогда" },
    { k: "idle.sleep", t: "int", d: 0, min: 0, max: 240, step: 10, p: "idle", g: "Бездействие", n: "Усыплять через", u: "мин", h: "0: никогда" },
    { k: "idle.media", t: "bool", d: true, p: "idle", g: "Бездействие", n: "Не гасить, пока играет музыка или видео" },
    { k: "lock.media", t: "bool", d: true, p: "idle", g: "Экран блокировки", n: "Показывать плеер" },
    { k: "lock.notifs", t: "bool", d: true, p: "idle", g: "Экран блокировки", n: "Показывать число уведомлений" },

    // Буфер и снимки
    { k: "clip.watch", t: "bool", d: true, p: "about", g: "Буфер обмена", n: "Запоминать скопированное", h: "Если историю уже пишет твой автозапуск, второй раз она не включается" },
    { k: "clip.max", t: "int", d: 200, min: 20, max: 750, step: 10, p: "about", g: "Буфер обмена", n: "Показывать записей" },
    { k: "shot.dir", t: "string", d: "~/Pictures/Screenshots", p: "about", g: "Скриншоты", n: "Папка для снимков" },
    { k: "shot.copy", t: "bool", d: true, p: "about", g: "Скриншоты", n: "Сразу в буфер обмена" },

    // Запись экрана
    { k: "rec.area", t: "enum", d: "screen", o: [["screen", "Весь экран"], ["region", "Область или окно"]], p: "rec", g: "Картинка", n: "Что писать", h: "Область: протяни рамку или щёлкни по окну", kw: "видео" },
    { k: "rec.fps", t: "enum", d: "60", o: [["30", "30"], ["60", "60"], ["120", "120"]], p: "rec", g: "Картинка", n: "Кадров в секунду", kw: "fps" },
    { k: "rec.quality", t: "enum", d: "very_high", o: [["medium", "Среднее"], ["high", "Высокое"], ["very_high", "Очень высокое"], ["ultra", "Предельное"]], p: "rec", g: "Картинка", n: "Качество", h: "Чем выше, тем больше файл" },
    { k: "rec.codec", t: "enum", d: "auto", o: [["auto", "Сам"], ["h264", "H.264"], ["hevc", "HEVC"], ["av1", "AV1"]], p: "rec", g: "Картинка", n: "Сжатие", h: "H.264 открывается везде, HEVC и AV1 занимают меньше места", kw: "кодек" },
    { k: "rec.cursor", t: "bool", d: true, p: "rec", g: "Картинка", n: "Показывать курсор" },
    { k: "rec.sound", t: "bool", d: true, p: "rec", g: "Звук", n: "Звук компьютера", h: "Музыка, игры, видео" },
    { k: "rec.mic", t: "bool", d: false, p: "rec", g: "Звук", n: "Микрофон", h: "Берётся тот, что выбран в разделе «Звук»", kw: "голос" },
    { k: "rec.tracks", t: "bool", d: false, p: "rec", g: "Звук", n: "Отдельные дорожки", h: "Звук и микрофон порознь, удобно для монтажа. Обычный плеер играет только первую" },
    { k: "rec.dir", t: "string", d: "~/Videos", p: "rec", g: "Файл", n: "Папка для записи экрана" }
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
var was = {};
// Если настройку переименовали или она стала другого вида: migrations[2](obj) переводит файл с версии 1 на 2.
var migrations = {};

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

// Поиск по разделам и строкам. Все слова запроса должны встретиться.
function search(q, tr) {
    tr = tr || function (s) { return s; };
    var w = q.toLowerCase().replace(/ё/g, "е").split(/\s+/).filter(function (x) { return x; });
    if (!w.length) return [];
    var out = [];
    function hit(text) { text = text.toLowerCase().replace(/ё/g, "е"); return w.every(function (x) { return text.indexOf(x) >= 0; }); }
    pages.forEach(function (p) { if (hit([p.n, p.h, tr(p.n), tr(p.h)].join(" "))) out.push({ page: p.id, n: tr(p.n), sub: tr(p.h), k: "" }); });
    items.forEach(function (it) {
        var pg = pages.filter(function (p) { return p.id === it.p; })[0];
        if (hit([it.n, it.h || "", it.kw || "", it.g, pg.n, tr(it.n), tr(it.h || ""), tr(pg.n)].join(" "))) out.push({ page: it.p, n: tr(it.n), sub: tr(pg.n) + " · " + tr(it.g), k: it.k });
    });
    perfRows.forEach(function (r) { if (hit(r.n + " " + tr(r.n) + " производительность профиль " + tr("производительность профиль"))) out.push({ page: "perf", n: tr(r.n), sub: tr("Производительность · Профиль"), k: "" }); });
    return out;
}
