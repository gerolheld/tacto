# Что изменилось / Changelog

## 0.14.0

Свои виджеты, стол для игры, вкладки островка и статичные обои. Настройки, виджеты и сочетания остаются. / Your own widgets, a game desk, island tabs and still wallpapers. Your settings, widgets and shortcuts stay.

### ru

- Свой виджет: в правке стола кнопка «Собрать свой». Девять блоков, их двигают мышью, оживляют от музыки или датчиков и вешают на них действия.
- Сторонние виджеты: вкладка с готовым заданием для нейросети и кнопкой «Добавить». Перед установкой видно, если код запускает программы, выходит в сеть или читает файлы.
- Островок: вкладки. Музыка больше не закрывает мониторинг и остальное.
- Уведомления поверх игры: никакие, важные, выбранные или все.
- Закреплённые окна: кнопка-глаз прячет их от показа экрана.
- Четыре статичных фона: «Складки», «Высоты», «Растр», «Дуги».
- Столов до 99: плюс в обзоре окон добавляет стол, крестик убирает любой, его окна переезжают на соседний. На нескольких экранах убирается только последний пустой.
- Игровой стол: игра открывается на отдельном последнем столе без панели, виджетов и эффектов. После обновления выключен, включается в «Игры и скорость» → «Пауза в игре».
- Исправлено при дробном масштабе экрана (1,25, 1,5): в точечном тексте пропадали точки, а после смены масштаба окна в обзоре были мелкими.

### en

- Your own widget: “Build your own” in desktop editing. Nine blocks to drag around, bring to life with music or sensors, and give actions to.
- Third-party widgets: a tab with a ready task for an AI and an “Add” button. Before installing you see whether the code runs programs, goes online or reads files.
- Island: tabs. Music no longer hides monitoring and the rest.
- Notifications over a game: none, urgent, chosen or all.
- Pinned windows: the eye button hides them from screen sharing.
- Four still wallpapers: Folds, Heights, Halftone, Arcs.
- Up to 99 desks: the plus in the overview adds one, the cross removes any, its windows move to the next desk. With several monitors only the last empty one can be removed.
- Game desk: a game opens on its own last desk with no bar, widgets or effects. Off after an update, turn it on in Games and speed → Pause in games.
- Fixed with a fractional display scale (1.25, 1.5): dots went missing in dot text, and windows in the overview were too small after changing the scale.

## 0.13.2

Настройки разложены по разделам и вкладкам. Сами настройки, виджеты и сочетания не меняются. / Settings are sorted into sections and tabs. Your settings, widgets and shortcuts are unchanged.

### ru

- Слева девять разделов вместо двадцати четырёх. Внутри раздела части кнопками сверху, у больших частей свои вкладки: длинных простыней больше нет.
- «Внешний вид» сразу с вкладками сверху: «Стиль», «Обои», «Цвета», «Форма и текст», «Анимации», «Звуки».
- Поиск, «Сменить обои» и команды открывают сразу нужную вкладку. Прежние имена разделов в `ipc tacto settings` работают.
- Кнопка сброса называет, что она сбросит, и трогает только то, что на экране. Закреплённые программы, список дел и свои наборы она больше не стирает.
- Язык и «Красить терминал и GTK» переехали в «Система» → «Общее».
- В узком окне и на других языках длинные названия не обрезаются и не налезают друг на друга.

### en

- Nine sections on the left instead of twenty four. Parts of a section are buttons at the top, large parts have their own tabs: no more long scrolls.
- Appearance has tabs at the top: Style, Wallpaper, Colors, Shape and text, Animations, Sounds.
- Search, Change wallpaper and commands open the right tab directly. Old section names still work in `ipc tacto settings`.
- The reset button says what it resets and touches only what is on screen. It no longer wipes pinned apps, the to-do list or your saved sets.
- Language and terminal and GTK colors moved to System, General.
- In a narrow window and in other languages long names are no longer cut off or overlapping.

## 0.13.1

Меньше нагрузки, вид прежний. Настройки, виджеты и сочетания не меняются. / Less load, same look. Settings, widgets and shortcuts are unchanged.

### ru

- Мышь, лежащая на часах или пустом столе, больше не заставляет tacto рисовать без остановки. Фон «Стоит» в покое не тратит ничего.
- Живые обои легче для видеокарты во всех стилях: «Шары» и «Срез» в несколько раз, «Иглы» и «Комки» заметно.
- Быстрая смена стола и фона подряд больше не оставляет лишнюю работу в фоне.
- Музыка: виджеты «Плеер», «Афиша», «Стрелки звука», «Пульс» и «Точечный экран» больше не гонятся за частотой экрана. На мониторах от 100 Гц разница самая большая.
- Показатель загрузки видеокарты Intel сам грузит процессор меньше.
- Памяти нужно немного меньше.

### en

- A pointer resting on the clock or on an empty desktop no longer keeps tacto drawing nonstop. A still background costs nothing at rest.
- Live wallpapers are lighter on the GPU in every style: Balls and Slice several times over, Pins and Blobs noticeably.
- Switching the desktop and the background in quick succession no longer leaves extra work running.
- Music: the Player, Poster, VU meters, Pulse and Dot screen widgets no longer chase the screen refresh rate. The gain is largest on monitors from 100 Hz up.
- The Intel GPU load readout uses less CPU itself.
- Slightly lower memory use.

## 0.13.0

Сочетания клавиш переехали, прежние возвращает одна кнопка. Настройки, виджеты и обои остаются как были. / Shortcuts have moved, one button brings the old ones back. Your settings, widgets and wallpaper stay as they were.

### ru

- Клавиши стоят так, как принято в других конфигах Hyprland. Переехали: настройки на `Super+I` (были `Super+Z`), обзор окон на `Super+Tab` (был `Super+G`), островок на `Super+N` (был `Super+I`), меню питания на `Ctrl+Alt+Delete` (было `Super+Alt+C`), перенос окна на особый стол на `Super+Alt+S` (был `Super+Shift+S`), следующее окно на `Alt+Tab` (было и `Super+Tab`). Новые: `Super` сам по себе открывает лаунчер, `Super+G` игровой оверлей, `Super+O` окно поверх всего, `Super+Shift+S` снимок области, `Super+Alt+R` запись. Сочетания, которые ты назначил сам, остались на месте.
- Кнопка «Прежняя раскладка» в настройках, «Горячие клавиши», возвращает всё как было.
- Игровой оверлей, `Super+G`: открывается поверх игры на весь экран, `Esc` или `Super+G` возвращают мышь и клавиатуру игре. Внутри прицел, громкость программ и микрофона, буфер обмена и закреплённые окна.
- Прицел: форма, цвет, размер и толщина. Остаётся на экране после закрытия оверлея, щелчки проходят насквозь. По умолчанию выключен.
- Маленькое окно поверх всего, `Super+O`: видно на каждом столе и поверх игры. Ещё раз, и окно на прежнем месте прежнего размера.
- Островок: в карточке громкости и музыки есть ползунки всех программ. Spotify виден, пока открыт, даже на паузе. Обе вещи выключаются.
- `Super+Esc` и щелчок закрывают зависшее окно, но больше не могут убить саму tacto: раньше щелчок по её настройкам или панели уносил всю оболочку.
- «Что нового»: это окно показывается один раз после обновления. Открыть снова: настройки, «О системе».
- Стилей «Стекло» и «Глитч» больше нет. Если стоял один из них, станет «Точка»; обои, виджеты, сочетания и остальные настройки прежние. Обои «Срез» остались. Перед переносом сохраняется копия: `~/.config/tacto/backups/before-v4.json`.
- Новые живые обои «Иглы» для «Точки»: поле стержней, по нему идёт волна, под мышью остаётся вмятина, под музыку от красной иглы расходятся мягкие волны. Светлые и тёмные, подходят к любому стилю.
- Музыка: визуализатор больше не меняет размер звукового буфера, когда просыпается на пустом столе.
- Виджеты: смена раскладки не теряет текст заметки. Esc посреди переноса возвращает виджет на место. Delete не удаляет запертый виджет. Погода в одну ячейку спрашивает город, у скорости сети есть единицы. У часов со стрелками нет лишнего переключателя «Дата».
- Свой набор панели и своя раскладка виджетов удаляются только после вопроса.
- Панель: меню программы из трея, открытое нажатием, не подменяется соседним, пока ведёшь к нему мышь. Угол обзора больше не раскрывает ещё и ящик панели.
- Настройки: Esc в поле сначала выходит из поля. «Свои игры» не предлагают само окно настроек.
- Лаунчер: подсветка первого результата появляется вместе с буквами.

### en

- Shortcuts now follow what other Hyprland setups use. Moved: settings to `Super+I` (was `Super+Z`), window overview to `Super+Tab` (was `Super+G`), island to `Super+N` (was `Super+I`), power menu to `Ctrl+Alt+Delete` (was `Super+Alt+C`), sending a window to the special workspace to `Super+Alt+S` (was `Super+Shift+S`), next window to `Alt+Tab` (was `Super+Tab` too). New: `Super` on its own opens the launcher, `Super+G` the game overlay, `Super+O` keeps a window on top, `Super+Shift+S` takes a screenshot of an area, `Super+Alt+R` records. Shortcuts you assigned yourself stay where they are.
- The Previous shortcuts button in settings, Shortcuts, puts everything back.
- Game overlay, `Super+G`: opens over a fullscreen game, `Esc` or `Super+G` gives the mouse and keyboard back to the game. Inside: crosshair, volume of every app and the microphone, clipboard and pinned windows.
- Crosshair: shape, colour, size and thickness. It stays on the screen after the overlay closes and clicks go through it. Off by default.
- A small window on top of everything, `Super+O`: visible on every workspace and over a game. Press again and the window is back in its place at its size.
- Island: the volume and music cards have sliders for every app. Spotify is shown while it is open, even paused. Both can be turned off.
- `Super+Esc` and a click still close a stuck window, but can no longer kill tacto itself: a click on its settings or panel used to take down the whole shell.
- What's new: this window appears once after an update. To open it again: settings, About.
- The Glass and Glitch styles are gone. If you used one, you get Dot; wallpaper, widgets, shortcuts and all other settings stay. The Slice background is still there. A copy is saved first: `~/.config/tacto/backups/before-v4.json`.
- New live background for Dot, Pins: a field of pins with a slow wave, a dent under the mouse, and soft waves spreading from the red pin to the music. Light and dark, works with any style.
- Music: the visualizer no longer changes the audio buffer size when it wakes up on an empty workspace.
- Widgets: switching layouts keeps the text of your notes. Esc in the middle of a drag puts the widget back. Delete leaves a locked widget alone. One-cell weather asks for a city, network speed has units. The clock with hands has no useless Date switch.
- Your own panel set or widget layout is deleted only after a question.
- Panel: a tray menu opened with a click is not replaced by its neighbour while you move to it. The overview corner no longer opens a panel drawer as well.
- Settings: Esc in a field leaves the field first. "Your games" no longer offers the settings window itself.
- Launcher: the highlight of the first result appears together with its text.

## 0.12.3

Настройки, виджеты, сочетания и обои остаются как были. / Your settings, widgets, shortcuts and wallpaper stay as they were.

### ru

Большая проверка всей оболочки: 55 исправлений, новых функций нет.

- Обзор и столы: Super+Q после обзора больше не закрывает невидимое окно на прежнем столе. Окно, отправленное на пустой стол, не оставляет дыру в ленте. После закрытия окна выбирается соседнее. На двух экранах разного размера копии окон лежат внутри своих столов.
- Лента окон: новая ширина действует на всех столах, выбранное окно остаётся на экране. Док и угол экрана работают, когда окно на весь экран уехало за край.
- Эмодзи: после вставки печатается на том же языке.
- Настройки: в маленьком окне и с крупным текстом ничего не разваливается, с клавиатуры список едет за выбранным. Поиск не показывает служебное и находит «Свои пресеты». Системный автозапуск не становится «Добавлено тобой».
- Пресеты и цвета: свой пресет сохраняется всегда, файлы с похожими именами не затирают друг друга, «Вернуть базовый» возвращает цвет пресета. Очень тёмный акцент подсвечивается, чтобы не пропадали двоеточие и сегодняшний день.
- Уведомления: обновляются на месте, показывают картинку из файла и весь текст, длинные кнопки не вылезают за край, в группе видно всё. «Фокус» молчит и сразу после перезапуска.
- Быстрые настройки: «Снимок» и «Пипетка» ждут, пока панель уедет. Верх панели листается на невысоком экране. Без мини-плеера ползунки прежней толщины. Микрофон выключается, даже если он виртуальный.
- Запись области начинается и на пустом столе.
- Панель: модуль под мышью стоит на месте, когда панель раскрывается. Островок сверху не закрывает столы.
- Островок: у закончившегося таймера кнопка «Ещё раз» и правда пускает его снова. Карточка разговора Discord говорит про микрофон правду. Низкий островок не обрезает уведомление.
- Док с большим числом значков помещается на экран.
- Лаунчер: закреплённая программа не пропадает, если её отпустить на том же месте. Калькулятор не путается в огромных числах.
- «Пластилин» с упругими анимациями: закрытая панель не открывалась на миг второй раз. Светлое «Стекло»: фон за лаунчером и быстрыми настройками размыт.
- Виджеты: колесо листает календарь и лист и меняет громкость Spotify. Заметка едет за курсором. Цифры таймера не лежат на кольце. Дата под часами читается, даже если картинка обоев не под тему. «Мировое время» можно растянуть в ширину. Ctrl+Z отменяет настройку виджета, не трогая перенос.
- Два монитора: смена частоты одного не переставляет другой, виджетам доступен весь большой экран.

### en

A full check of the whole shell: 55 fixes, no new features.

- Overview and workspaces: Super+Q after the overview no longer closes an invisible window on the previous workspace. A window sent to an empty workspace leaves no hole in the strip. After closing a window its neighbour gets selected. With two screens of different size window copies stay inside their workspaces.
- Window tape: a new width applies to every workspace and the selected window stays on the screen. The dock and the screen corner work when a fullscreen window has scrolled away.
- Emoji: after inserting one you keep typing in the same language.
- Settings: nothing falls apart in a small window or with large text, the list follows the keyboard. Search hides internal entries and finds “My presets”. System autostart entries no longer turn into “Added by you”.
- Presets and colors: your preset is always saved, files with similar names do not overwrite each other, “Back to base” restores the color of the preset. A very dark accent is lightened so that the colon and today's date stay visible.
- Notifications: they update in place, show a picture sent as a file and the whole text, long buttons stay on the screen, a group shows everything. Focus is quiet right after a restart too.
- Quick settings: Screenshot and Color picker wait until the panel is gone. The top of the panel scrolls on a low screen. Without the mini player the sliders keep their thickness. The microphone can be muted even if it is a virtual one.
- Recording an area starts on an empty workspace too.
- Bar: the module under the mouse stays put when the bar opens up. The island at the top no longer covers the workspaces.
- Island: “Again” on a finished timer really starts it again. The Discord call card tells the truth about the microphone. A low island does not cut a notification.
- A dock with many icons fits the screen.
- Launcher: a pinned app no longer disappears when dropped where it was. The calculator handles huge numbers.
- Clay with rubber animations: a closed panel no longer opens for a moment again. Light Glass: the background behind the launcher and quick settings is blurred.
- Widgets: the wheel turns the calendar and changes Spotify volume. A note follows the cursor. Timer digits no longer sit on the ring. The date under the clock is readable even if the wallpaper picture does not match the theme. World time can be stretched wide. Ctrl+Z undoes a widget setting without touching the move.
- Two monitors: changing the refresh rate of one does not move the other, widgets can use the whole large screen.

## 0.12.2

Настройки, виджеты, сочетания и обои остаются как были. / Your settings, widgets, shortcuts and wallpaper stay as they were.

### ru

- Обои больше не привязаны к стилю. На странице «Обои» есть «Фоны tacto»: «Затмение», «Шары», «Срез» и «Комки» ставятся к любому стилю, в родных красках или в красках стиля. Смена стиля обои не трогает.
- Стили собраны в четыре карточки: «Стекло», «Глитч», «Точка», «Пластилин». Цвета и виды стиля это кружки на карточке. Свои пресеты лежат под строкой «Свои пресеты».
- Вид стиля меняет только своё: отступы, скорость анимаций и остальное, что ты настроил сам, остаётся.
- Стиль «Чертёж» убран из списков. У тех, кто его уже поставил, он работает.
- Исправлено: после вставки эмодзи сбивались язык ввода и его значок.
- Поиск эмодзи прощает забытую раскладку: «rjn» находит кота.
- Исправлено: при смене стола в обзоре окон прежний стол оставался позади нового.
- Исправлено: плюс на картинке обоев ставил обои вместо того, чтобы добавить их в плейлист.
- Полка виджетов выдвигается снизу за язычок: видны все сразу. Виджет ставится щелчком или вытаскивается мышью прямо на место.
- Фоны tacto двигаются под музыку плавно и в такт: оболочка сама считает темп песни.
- У каждого фона есть светлый и тёмный вид, краски подобраны под все стили. Подложка часов и виджетов берёт цвет фона и больше не видна пятном.
- Исправлено: при быстрой смене стиля или фона картинка на столе застывала на прежней.
- Исправлено: угол экрана переставал открывать обзор после правки виджетов.
- У последнего стола стук один и мягкий, а не очередь с треском, когда держишь клавишу или крутишь колесо.
- Исправлено: в «Стекле» и «Глитче» с другим цветом стол под окнами оболочки становился сплошь чёрным.
- Лаунчер: щелчок по закреплённой программе её открывает, стрелка у строки раскрывает действия, «Перейти к окну» ведёт к нужному окну.
- Тумблеры переключаются, даже если рука при щелчке чуть сползла. Щелчок мимо поля ввода сохраняет набранное.
- Исправлено, щелчки попадали не туда: крестик на превью окна в доке, крестик в плейлисте обоев, надписи выехавших ящиков, второе дело подряд, кружок в островке, строки текста песни, самый край экрана под доком.
- Исправлено: на паузе «+1 мин» убирала таймер, меню трея закрывалось под курсором, двойной щелчок по столу на панели возвращал назад.
- Исправлено: переход на «Стекло» прямо в окне настроек оставлял его без размытия.
- Исправлено: двойной щелчок по крестику в буфере обмена копировал удалённое; прицел снимка оставался на экране; текст на своём ярком цвете и на экране блокировки плохо читался.

### en

- Wallpaper is no longer tied to the style. The Wallpaper page has tacto scenes: Eclipse, Balls, Slice and Blobs work with any style, in their own colors or in the colors of the style. Changing the style leaves the wallpaper alone.
- Styles are four cards now: Glass, Glitch, Dot and Clay. Colors and variants of a style are dots on its card. Your own presets are under “My presets”.
- A variant changes only its own settings: gaps, animation speed and everything else you set yourself stay.
- The Blueprint style is gone from the lists. It keeps working if you already use it.
- Fixed: inserting an emoji broke the keyboard layout and its indicator.
- Emoji search forgives a forgotten keyboard layout.
- Fixed: when switching workspaces in the overview, the previous one stayed behind the new one.
- Fixed: the plus on a wallpaper picture set the wallpaper instead of adding it to the playlist.
- The widget shelf slides up from the bottom by its tab and shows every widget at once. Click a widget to place it, or drag it straight to its place.
- tacto scenes move with the music smoothly and on the beat: the shell works out the tempo of the song.
- Every scene has a light and a dark look, with colors tuned for all styles. The backing of the clock and widgets takes the color of the background and no longer shows as a patch.
- Fixed: after quick style or scene changes the picture on the desktop froze on the old one.
- Fixed: the screen corner stopped opening the overview after editing widgets.
- At the last workspace there is one soft knock instead of a crackling burst while you hold the key or turn the wheel.
- Fixed: in Glass and Glitch with another color the desktop behind the shell's windows turned solid black.
- Launcher: clicking a pinned app opens it, the arrow on a row shows its actions, “Go to window” goes to the right window.
- Switches flip even if your hand slips a little while clicking. Clicking away from a text field saves what you typed.
- Fixed clicks that went to the wrong place: the cross on a window preview in the dock, the cross in the wallpaper playlist, labels of opened drawers, the second to-do in a row, the island bubble, lyrics lines, the very edge of the screen below the dock.
- Fixed: “+1 min” on pause removed the timer, the tray menu closed under the cursor, a double click on a workspace in the bar went back.
- Fixed: switching to Glass from the settings window left the window without blur.
- Fixed: a double click on the cross in the clipboard copied the deleted item; the screenshot crosshair stayed on the screen; text on your own bright color and on the lock screen was hard to read.

## 0.12.1

Настройки, виджеты, сочетания и обои остаются как были. / Your settings, widgets, shortcuts and wallpaper stay as they were.

### ru

- Обзор окон: стол целиком отъезжает назад карточкой, вокруг него ровный серый фон. Цвет меняется в настройках: «Окна» → «Обзор окон» → «Фон за столом», есть чёрный и цвет темы.
- Выбор в обзоре теперь без рамок: выбранное окно крупнее и светится, остальные чуть темнее, значок программы раскрывается в название. Текущий стол отмечен полоской.
- Исправлено: если сменить стол внутри обзора и закрыть его, на миг вспыхивал прежний стол.
- Окно, которое закрывают прямо из обзора, больше не снимается: оболочка один раз от этого упала.

### en

- Window overview: the whole desktop moves back as a card, with a plain gray backdrop around it. Change the color in settings: Windows → Window overview → Backdrop, black and theme color are there too.
- Selection in the overview no longer uses outlines: the selected window is larger and glows, the others are slightly darker, and the app icon opens into the title. The current workspace has a bar next to it.
- Fixed: switching the workspace inside the overview and closing it flashed the previous workspace for a moment.
- A window being closed from the overview is no longer captured: the shell crashed from this once.

## 0.12.0

Настройки, виджеты, сочетания и обои остаются как были. / Your settings, widgets, shortcuts and wallpaper stay as they were.

### ru

- Лента окон: окна стола стоят в ряд и листаются вбок. Включает и выключает `Super+Y`, плитка в быстрых настройках или команда в лаунчере. Листать: `Super+Alt+колесо`, `Super+стрелки` или наклон колеса с `Super`. Переставить окно: `Super+Alt+влево` и `вправо`, поменять ширину: `Super+Alt+вверх` и `вниз`. Ширина, выбранное окно посередине и «по кругу» лежат в настройках: «Окна» → «Раскладка».
- Угол экрана, как в KDE Plasma: довёл мышь до угла, открылся обзор окон, довёл ещё раз, закрылся. Угол выбирается в настройках: «Окна» → «Обзор окон» → «Угол экрана». При первой установке включён левый верхний, у тех, кто обновился, остаётся как было.
- Обзор показывает ленту целиком, даже если она длиннее экрана.
- Ленту окон можно повесить на щелчок или колесо панели.
- Исправлено: если закрыть обзор, не убирая мышь из угла, он открывался снова.

### en

- Window ribbon: the windows of a workspace stand in a row and scroll sideways. Turn it on and off with `Super+Y`, the quick settings tile or a launcher command. Scroll with `Super+Alt+wheel`, `Super+arrows`, or by tilting the wheel with `Super`. Move a window with `Super+Alt+Left` and `Right`, change its width with `Super+Alt+Up` and `Down`. Width, centering and wrapping are in settings: Windows → Layout.
- Screen corner, like in KDE Plasma: move the mouse to the corner to open the window overview, once more to close it. Pick the corner in settings: Windows → Window overview → Screen corner. New installs start with the top left one, updated ones stay as they were.
- The overview shows the whole ribbon, even when it is longer than the screen.
- The window ribbon can be put on a panel click or wheel.
- Fixed: closing the overview with the mouse still in the corner opened it again.

## 0.11.0

Настройки, виджеты, сочетания и обои остаются как были. / Your settings, widgets, shortcuts and wallpaper stay as they were.

### ru

- Обзор окон, `Super+G`: все окна стола сразу, живые, внизу лента столов. Ещё раз `Super+G`: все столы. Окно можно перетащить на другой стол, закрыть или найти, просто начав печатать. Открывается ещё кнопкой в доке, четырьмя пальцами вверх по тачпаду и углом экрана, если его включить.
- Рабочие столы листаются одинаково отовсюду: клавишами, колесом, с панели и островка. На последнем столе экран мягко отдаёт назад. Направление, вид, скорость, пружина, «по кругу» и «пропускать пустые» лежат в настройках: «Окна» → «Переключение столов».
- Новая тема «Пластилин»: светлая «Глина» и тёмная «Слива». Кнопки проминаются под пальцем, а соседние расступаются. Со своим живым фоном «Комки» и своими звуками.
- Живой фон темы чуть сдвигается вслед за столом.

### en

- Window overview, `Super+G`: every window of the workspace at once, live, with a strip of workspaces below. Press `Super+G` again to see all workspaces. Drag a window to another workspace, close it, or just start typing to find it. It also opens from a dock button, a four-finger swipe up on the touchpad, and a screen corner if you turn that on.
- Workspaces switch the same way everywhere: keys, wheel, panel and island. At the last one the screen gently springs back. Direction, look, speed, spring, looping and skipping empty workspaces are in settings: Windows → Switching desktops.
- New Clay theme, light and dark (plum). Buttons squash under your finger and their neighbors make room. It has its own Blobs live background and its own sounds.
- The live theme background shifts slightly along with the workspace.

## 0.10.1

### ru

- Живой фон больше не теряет курсор над доком, островком и панелью и пока крутишь виджет с зажатой кнопкой.
- «Затмение»: луч не перескакивает с края на край, когда курсор проходит с другой стороны шара.

### en

- The live background no longer loses the cursor over the dock, the island and the panel, or while you drag inside a widget.
- Eclipse: the beam no longer jumps from edge to edge when the cursor passes on the far side of the ball.

## 0.10.0

Настройки, виджеты и обои остаются как были. / Your settings, widgets and wallpaper stay as they were.

### ru

- Новая тема «Глитч»: разрезанные кромки, короткие сбои, своя палитра из трёх цветов.
- Живой фон темы: «Затмение», «Шары» и «Срез». Выбирается в настройках темы, под окнами спит.
- Три новых облика панели: «Струна», «Ртуть» и «Дуга». Модули встают ровно туда, куда ты их несёшь, правку можно отменить.
- Одиннадцать виджетов: «Афиша», «Кассета», «Стрелки звука», «Микшер», «Текст песни», «Дела», «Фокус», «Сеть», «Температуры», «Мировое время», «Обновления». Тексты песен берутся с lrclib.net, только если ты их включишь.
- Островок показывает нагрузку ПК: графики, температуры, тяжёлые программы с кнопкой «Завершить». Предупреждает о перегреве, нехватке памяти и места. Когда показывать, решаешь в настройках: «Островок» → «Нагрузка ПК».
- Капли: островок и док стекаются и разделяются, как вода.
- Пять наборов звуков. Чем больше значение ползунка, тем выше звук.
- Настройки разложены по группам, редкое убрано в «Дополнительно», поиск прощает опечатки и чужую раскладку. В лаунчере есть закрепление и действия программ.
- Установщик ставит ещё шрифт эмодзи и окна выбора файла, обновление само доставляет недостающие пакеты.
- Исправлено: значок, вынесенный из дока, больше не запускает программу; после смены облика панели док снова выезжает от мыши; температура видеокарты берётся с верного датчика; повторная установка не отбирает сочетания у tacto.

### en

- New Glitch theme: cut edges, short glitches and its own three-color palette.
- Live theme backgrounds: Eclipse, Balls and Slice. Pick one in the theme settings; it sleeps while windows cover it.
- Three new panel looks: String, Mercury and Arc. Modules land exactly where you drop them, and edits can be undone.
- Eleven widgets: Poster, Cassette, VU meters, Mixer, Lyrics, To-do, Focus, Network, Temperatures, World clock, Updates. Lyrics come from lrclib.net, and only if you turn them on.
- The island shows PC load: graphs, temperatures and the heaviest programs with an End button. It warns about overheating, low memory and low disk space. Choose when it appears in settings: Island → PC load.
- Drops: the island and the dock merge and split like water.
- Five sound sets. The higher the slider, the higher the pitch.
- Settings are grouped, rarely used ones moved to Advanced, and search forgives typos and the wrong keyboard layout. The launcher can pin items and run app actions.
- The installer now also adds an emoji font and file dialogs, and updating brings in missing packages by itself.
- Fixed: dragging an icon out of the dock no longer starts the app; the dock opens from the mouse again after changing the panel look; the graphics temperature comes from the right sensor; reinstalling no longer takes shortcuts away from tacto.

## 0.9.0

### ru

- Первая открытая версия.

### en

- First public release.
