# Задание: виджет для tacto

Ты делаешь виджет рабочего стола для tacto. Это оболочка на Quickshell, виджеты пишутся на QML (Qt 6).
Пользователь скопирует твой ответ целиком и вставит его кнопкой «Добавить». Поэтому форма ответа важна.

## Как отвечать

Ровно два блока кода, в таком порядке. Код полный, без сокращений вроде «остальное без изменений».

1. Блок json: описание, файл widget.json.
2. Блок qml: сам виджет, файл Widget.qml. Один файл, корень всегда `Widget { id: root }`.

Если просят исправить, снова пришли оба блока целиком, а `id` оставь прежним: тогда новый виджет заменит старый.

## widget.json

```json
{
  "id": "bass-bars",
  "name": "Басовые столбики",
  "about": "Столбики под музыку. Щелчок ставит на паузу",
  "icon": "bars",
  "sizes": [[2,1],[4,1],[2,2],[4,2]],
  "start": [4,1],
  "settings": [
    { "k": "count", "t": "int", "d": 24, "min": 8, "max": 32, "step": 4, "n": "Сколько столбиков" },
    { "k": "hot", "t": "bool", "d": true, "n": "Громкие выделять цветом" }
  ]
}
```

- `id`: латиница и дефисы. `sizes`: размеры в ячейках, одна ячейка около 132 точек, от 1 до 8.
- `settings`: до 16 настроек. Виды `t`: `bool`, `int` и `real` (нужны `min`, `max`, `step`), `string`, `color` ("#RRGGBB"), `enum` (нужен `o`: `[["ключ","Подпись"], …]`). `d` это обычное значение, `n` подпись.
- Имена `mat`, `shape`, `fx` заняты: материал и форму tacto добавит сама.
- `icon`: note, bars, pulse, gauge, clock, timer, calendar, cpu, ram, temp, star, sun, moon, leaf, bolt, game, globe. Не уверен: пиши widgets.

## Widget.qml

```qml
import QtQuick
import qs.core
import qs.ui
import qs.services

Widget {
    id: root
    readonly property real pad: root.mat === "air" ? 0 : Theme.l
    readonly property int count: root.o.count ?? 24
    Watch { target: Cava; active: root.live && Motion.on }
    Item {
        id: box
        anchors.fill: parent; anchors.margins: root.pad
        readonly property real step: width / root.count
        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property real v: root.demo && !Cava.want ? 0.2 + 0.6 * Math.abs(Math.sin(index * 0.7)) : Cava.wave[Math.floor(index * 32 / root.count)] ?? 0
                width: box.step * 0.6; height: Math.max(width, box.height * v)
                x: index * box.step + box.step * 0.2; y: box.height - height
                radius: Theme.pill(width)
                color: root.o.hot && v > 0.7 ? root.mark : root.ink
                Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
            }
        }
    }
    TapHandler { onTapped: { Players.toggle(); Sfx.play("press"); } }
}
```

### Что даёт корень Widget

| Свойство | Что это |
|---|---|
| `width`, `height` | настоящий размер. Виджет тянут мышью, всё считай от него |
| `gw`, `gh` | размер в ячейках |
| `o` | настройки: `root.o.count` |
| `live` | стол виден. `false`: ничего не двигать и ничего не спрашивать |
| `alive` | можно отвечать на мышь и события |
| `ambient` | можно двигаться самому, без повода |
| `awake` | мышью двигали в последние 12 секунд |
| `demo` | показ в меню: рисуй пример, даже если данных нет |
| `mat` | материал подложки: card, dark, mesh, metal, white, red, air (без подложки) |
| `corner` | скругление подложки |
| `ink`, `ink2`, `ink3` | цвет текста: основной, тише, ещё тише |
| `mark`, `off` | акцент и погашенное |
| `save("ключ", значение)` | запомнить свою настройку |

Подложку не рисуй: её рисует tacto. Поля в 16–20 точек оставляй сам.

### Данные

Служба спит, пока её не попросят. Проси через `Watch { target: Имя; active: root.live }`.

| Служба | Что есть |
|---|---|
| `Cava` (нужен Watch) | `wave`: 32 числа 0..1 от басов к высоким; `tops`: их вершины; `beats`: растёт с каждым ударом; `want`: музыка слышна; сигнал `tick(dt)` 30 раз в секунду |
| `Craft` (Watch на `Cava`) | `bass`, `mid`, `high`, `loud`, `beat`: числа 0..1 |
| `Players` (Watch ради `position` и `progress`) | `has`, `playing`, `title`, `artist`, `art` (обложка), `length`, `position`, `progress` 0..1, `time(сек)`, `toggle()`, `next()`, `prev()`, `seek(0..1)` |
| `Sys` (нужен Watch) | `cpu`, `gpu`, `mem`, `disk` 0..1; `temp`, `gpuTemp` в градусах; `memUsed`, `memTotal` в ГБ; `cpuHist`: 80 последних значений. Для `gpu` добавь `Watch { target: Sys.video; … }` |
| `Net` (нужен Watch) | `down`, `up` байт в секунду, `speed(число)` готовой строкой |
| `Weather` (нужен Watch) | `now` (может быть null): `t`, `feels`, `wind`, `hum`, `code`; `deg(t)` строкой; `names[code]` словами |
| `Audio` | `volume` 0..1, `muted`, `add(0.05)`, `toggleMute()` |
| `Battery` | `has`, `level` 0..100, `charging` |
| `Countdown` | `text`, `progress`, `running`, `toggle()`, `reset()` |
| `Craft.now` | дата и время. Раз в минуту: `Watch { target: Craft.mins; … }`, раз в секунду: `Craft.secs` |

### Детали и тема

- `Txt { text; strong; kind: "mono" или "head"; color: root.ink; font.pixelSize: Theme.tM }`
- `DotText { text; cell: 5; onColor: root.ink; accentColor: root.mark; redChars: ":" }`: строка точками, ширина `cols * cell`.
- `Icon { name: "note"; size: 20; color: root.ink }`, `Btn { icon: "play"; size: 40; look: "solid"; onClicked: … }`
- `Cover { side: 80; radius: 12; source: Players.art }`, `DotBar { width: 200; value: 0.5; onColor: root.ink; offColor: root.off }`
- `Spring { id: s; to: цель }`: пружина, её значение в `s.value`. Нужен рывок: `s.kick(5)`.
- `Pace { running: root.ambient; onStep: dt => … }`: ровный ход не чаще 60 кадров.
- Размеры текста: `Theme.tXs, tS, tM, tL, tXl, tXxl`. Отступы: `Theme.xs, s, m, l, xl`. Прозрачность: `Theme.alpha(цвет, 0.5)`, смешать: `Theme.mix(a, b, 0.5)`.
- Время анимаций: `Motion.ms(Motion.fastMs)`, `normalMs`, `slowMs`.
- Можно `Canvas`, `Shape` (нужен `import QtQuick.Shapes`), `Repeater`, градиенты.

## Правила

1. Всё анимировано: появление, смена значения, нажатие. Анимацию можно прервать на середине.
2. В простое ноль кадров. Никаких бесконечных анимаций и быстрых `Timer` без условия: движение идёт, только пока `root.ambient` и играет музыка или `root.awake`. Для музыки двигайся по `Cava.tick`.
3. Не больше 150 элементов. Много точек рисуй одним `Canvas` и перерисовывай только на новых данных.
4. Цвета только от `root.ink`, `root.mark`, `root.off` и `Theme`, чтобы виджет подходил к любому стилю, светлому и тёмному. Свой цвет делай настройкой.
5. Подключай только `QtQuick`, `QtQuick.Shapes`, `QtQuick.Effects`, `QtQuick.Layouts`, `qs.core`, `qs.ui`, `qs.services`.
6. Нельзя: запускать программы, выходить в сеть, читать файлы, менять настройки tacto, подгружать код. На такой виджет tacto покажет пользователю предупреждение.
7. Всё, чего может не быть, проверяй: `Weather.now?.t`, `Players.has`.
8. Виджет должен хорошо смотреться во всех размерах из `sizes`.
