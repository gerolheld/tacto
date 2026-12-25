# tacto

> **English:** tacto is a desktop shell for Hyprland built with Quickshell: panel, island, dock, widgets, launcher, quick settings, notifications, lock screen, and a settings window for all of it. It needs Hyprland 0.57+ and Quickshell 0.3+; on Arch and derivatives the installer adds the packages. The interface speaks English, Russian, Ukrainian, Polish and Chinese.
>
> **[Read the full README in English →](README.en.md)**

Оболочка рабочего стола для Hyprland на Quickshell: панель, островок, док, виджеты, лаунчер, быстрые настройки, уведомления, блокировка и настройки всего этого мышью, без правки файлов.

![Рабочий стол](docs/img/ru-desktop.webp)

| | |
|---|---|
| ![Стекло и быстрые настройки](docs/img/ru-glass.webp) | ![Меню виджетов в настройках](docs/img/ru-settings.webp) |
| ![Дашборд](docs/img/ru-dash.webp) | ![Правка виджетов](docs/img/ru-widgets.webp) |

## Установка

Нужна система на основе Arch (Arch, CachyOS, EndeavourOS и другие) или любая другая, где уже стоят **Hyprland 0.57+** и **Quickshell 0.3+**.

Одной командой:

```bash
curl -fsSL https://raw.githubusercontent.com/gerolheld/tacto/main/install.sh | bash
```

Или спокойно: скачай, прочитай, посмотри план и только потом ставь.

```bash
curl -fsSL https://github.com/gerolheld/tacto/archive/refs/heads/main.tar.gz | tar xz
cd tacto-main
less install.sh
./install.sh --dry-run
./install.sh
```

Установщик сначала показывает, что сделает, и ждёт «да». Дальше он:

- ставит недостающие пакеты через `sudo pacman -S --needed` (только на Arch и производных, на остальных скажет, чего не хватает);
- кладёт tacto в `~/.local/share/tacto` и ссылку на неё в `~/.config/quickshell/tacto`;
- добавляет **одну строку** в конец твоего `~/.config/hypr/hyprland.lua`. Если настроек Hyprland ещё нет, предлагает готовый базовый конфиг;
- показывает, какие сочетания клавиш у тебя уже заняты, и спрашивает, чьи оставить;
- спрашивает, брать ли вид окон от tacto или оставить твой;
- делает копию всего, что меняет, в `~/.config/tacto/backups`. Если что-то не получилось, возвращает как было.

Запускать от своего имени, не через sudo. Повторный запуск ничего не портит, а испорченные файлы программы чинит.

Вслед за темой tacto переключает светлое и тёмное и у программ (GTK), терминал kitty она красит, только если ты сам подключишь её файл. Выключается в настройках: «Внешний вид» → «Красить терминал и GTK». При удалении возвращается то, что стояло раньше. Профиль питания при первом запуске остаётся таким, какой стоит в системе, дальше его меняют режимы производительности.

## Обновление

```bash
~/.config/quickshell/tacto/update.sh
```

Или кнопкой: `Super+Z` → «О системе» → «Проверить обновления». Сама tacto за обновлениями в сеть не ходит.

- Настройки, виджеты, пресеты и обои остаются как были. Если в новой версии меняется что-то по умолчанию, у тебя остаётся прежнее.
- Новое сочетание клавиш не отберёт клавишу, которая у тебя уже занята: оно подождёт в настройках.
- Новая версия ложится в отдельную папку. Если она не запустилась, сразу возвращается прежняя вместе с настройками.
- Вернуться самому: `~/.config/quickshell/tacto/update.sh --back`

## Удаление

```bash
~/.config/quickshell/tacto/uninstall.sh
```

Убирает строку из `hyprland.lua`, ссылку и программу. Настройки по умолчанию остаются, `--purge` удалит и их. Пакеты не трогает.

## Главные клавиши

| Клавиши | Что делают |
|---|---|
| `Super+Z` | настройки |
| `Super+R` | лаунчер: программы, окна, настройки, счёт, команды |
| `Super+A` | быстрые настройки и уведомления |
| `Super+X` | дашборд |
| `Super+V`, `Super+.` | буфер обмена, эмодзи |
| `Super+B`, `Super+I` | док, островок |
| `Super+L`, `Super+Alt+C` | блокировка, меню питания |
| `Print`, `Super+Print` | снимок области, всего экрана |
| `Super+1…0`, с `Shift` | перейти на стол, перенести окно |

Сочетания tacto меняются в настройках: «Горячие клавиши». Там же меняются и твои, если они лежат в `~/.config/hypr/config/binds.lua`. Остальные там видны, но правятся в своих файлах.

## Виджеты

Правая кнопка по пустому столу или долгое нажатие открывают правку.

- Ставь куда угодно: сетка идёт от края до края экрана. Панель и док всегда лежат поверх виджетов.
- Размер меняется за правый край, за нижний и за уголок. Со `Shift` размер меняют стрелки.
- `Super+Z` → «Виджеты»: меню, где каждый виджет показан таким, каким он будет на столе. Там же размер, материал и настройки.
- Для музыки есть «Спектр», «Пульс» и «Рельеф». Когда звука нет, волны опускаются до ровной линии и замирают.

## Запись экрана

`Super+A` → плитка записи. Перед началом выбираешь звук, микрофон, курсор, весь экран или область и число кадров. Чтобы записать одно окно, выбери «Область» и щёлкни по нему. Микрофон по умолчанию выключен. Если запись идёт с микрофоном, его можно заглушить кнопкой в островке. Качество, сжатие, отдельные дорожки и папка: `Super+Z` → «Запись экрана».

## Если что-то сломалось

Скорая помощь лежит в `~/.config/quickshell/tacto/tools/tacto-switch`, ниже просто `tacto-switch`. Она работает и из консоли: `Ctrl+Alt+F3`.

- **Оболочка пропала.** `tacto-switch restart`. Что пошло не так, покажет `qs log -p ~/.config/quickshell/tacto`.
- **Сломалось после обновления.** `~/.config/quickshell/tacto/update.sh --back`, тоже работает из консоли.
- **Hyprland ругается на настройки.** `tacto-switch safe` уберёт строку tacto из `hyprland.lua`, останется Hyprland с твоими сочетаниями. Вернуть: `tacto-switch tacto`.
- **Сбились настройки.** Копии лежат в `~/.config/tacto/backups`. Последняя рабочая: `last-good.json`, её можно положить на место `~/.config/tacto/settings.json`. Испорченный файл tacto не затирает, а откладывает туда же.
- **Не видно уведомлений или две панели.** Убери из автозапуска waybar, dunst, mako, swaync или другую оболочку: показывать уведомления может только одна программа.
- **Экран закрыт и не открывается.** Войди в консоль и выполни `tacto-switch unlock`, а потом напиши об этом в Issues.

В Issues приложи вывод `qs log -p ~/.config/quickshell/tacto` и версии со страницы «О системе».

## Что проверено, а что нет

Честно: tacto делалась на одном компьютере, это версия 0.9.

**Проверено:** Hyprland 0.57.2, Quickshell 0.3.2 (пакет `quickshell` из Arch и `quickshell-git`), видеокарта Intel, настольный компьютер, CachyOS. Установка, повторная установка, обновление, откат сломанного обновления и удаление проверены с пустой домашней папкой.

**Не проверено на настоящем железе:** NVIDIA и AMD, ноутбук (заряд, яркость экрана, закрытие крышки), Wi-Fi и Bluetooth, несколько настоящих мониторов, установка на только что поставленную систему, дистрибутивы не на основе Arch, вход в Spotify и связь с Discord на настоящих сервисах (только на поддельных), вход по паролю на экране блокировки у пользователей systemd-homed и сетевых учётных записей. Код для этого есть, поэтому сообщения об ошибках особенно полезны.

**Ограничения:**

- Настройки лежат только в `~/.config`, другой `XDG_CONFIG_HOME` не поддерживается.
- `hyprland.conf` не подойдёт: Hyprland 0.57 читает только `hyprland.lua`. Старый файл установщик не трогает, но и не переносит.
- Языки: русский, украинский, английский, польский, китайский. Названия эмодзи только на русском, искать можно и по-английски.
- Клавиши с буквами Hyprland ищет в первой раскладке: первой в `kb_layout` должна стоять латинская, например `us,ru`.
- Громкость работает через PipeWire, список Wi-Fi через NetworkManager.

## По желанию

- **Живые обои из Wallpaper Engine**: сторонний движок [waywallen](https://github.com/waywallen/waywallen), 217 МБ. `~/.config/quickshell/tacto/tools/install-engine.sh`. Нужен сам Wallpaper Engine в Steam.
- **Spotify и Discord**: `Super+Z` → «Интеграции». Для входа в Spotify нужны Premium, своё приложение на developer.spotify.com и хранилище паролей, например `gnome-keyring`: без него вход не сохранится.
- **Погода**: назови город в виджете. Прогноз даёт [Open-Meteo](https://open-meteo.com), пока город не назван, запросов нет.

## Что нужно для работы

<details><summary>Пакеты Arch, их поставит установщик</summary>

Обязательные: `hyprland` `quickshell` `qt6-multimedia` `qt6-svg` `qt6-imageformats` `grim` `imagemagick` `wl-clipboard` `cliphist` `wtype` `hyprpicker` `libnotify` `cava` `curl` `python` `xdg-utils` `xdg-user-dirs` `glib2` `gtk3` `pipewire` `pipewire-pulse` `wireplumber` `upower` `hyprpolkitagent` `iproute2` `pciutils` `libsecret` `kitty` `procps-ng` `xdg-desktop-portal-hyprland`

Если нет замены: `power-profiles-daemon`. Если есть адаптер: `bluez`. `networkmanager` установщик сам не ставит, чтобы не сломать твою сеть: без него пуст только список Wi-Fi.

По желанию: `swappy` (правка снимков), `gpu-screen-recorder` (запись экрана), `slurp` (запись области), `ddcutil` (яркость монитора), `gnome-keyring` (хранит вход в Spotify, если другого хранилища паролей нет), `libarchive` (движок живых обоев), `noto-fonts-cjk` (китайский язык).

</details>

## Лицензии

tacto: © 2026 gerolheld, [GPL-3.0](LICENSE). Пользуйся, меняй и раздавай, но переделки, которые раздаёшь, тоже должны быть открыты под этой лицензией.

Чужое внутри: шрифты [Doto](https://github.com/oliverlalan/Doto), [Geist](https://github.com/vercel/geist-font) и [Matrix Sans](https://github.com/FriedOrange/MatrixSans) (SIL OFL 1.1, тексты в `assets/fonts`), названия эмодзи из Unicode CLDR (`assets/LICENSE-UNICODE.txt`). Иконки и звуки свои.

tacto не связана с Hyprland, Quickshell, Spotify, Discord, Valve и Wallpaper Engine. Их названия принадлежат их владельцам.

Автор: [gerolheld](https://github.com/gerolheld)
