# Что изменилось / Changelog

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
