import QtQuick
import qs.core
import qs.ui
import qs.services
import "../../../core/schema.js" as Schema
import ".."

Column {
    id: root
    property var mine: []             // фоны стиля, на странице которого стоим: они первыми
    property bool live_: true         // этот стиль включён: тогда плитка «Как в стиле» про него
    property string query: ""
    property string type: "all"
    property int limit: 18
    readonly property string kind: Settings.v.wall_kind
    property bool asked: false        // пришли из поиска к настройке фона, а он сейчас не выбран: всё равно показать
    readonly property string wantKey: Ctl.settingsKey
    onWantKeyChanged: if (wantKey.startsWith("scene.")) asked = true
    readonly property bool live: kind === "engine"
    readonly property var types: ({ scene: L.t("Сцена"), video: L.t("Видео"), web: L.t("Веб"), application: L.t("Программа"), preset: L.t("Набор настроек"), other: L.t("Неизвестно") })
    readonly property var all: live ? Engine.items.map(i => ({ id: "engine:" + i.dir, name: i.title, sub: types[i.type], type: i.type, pic: i.preview, ok: Engine.usable(i) })) : Wall.images.map(p => ({ id: "image:" + p, name: Wall.name(p), sub: "", type: "image", pic: p, ok: true }))
    readonly property var hits: all.filter(i => (!live || type === "all" || i.type === type) && (!query || i.name.toLowerCase().includes(query.toLowerCase())))
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: { if (wantKey.startsWith("scene.")) asked = true; Wall.scan(); Engine.scan(); Engine.readProps(Engine.dir); }
    onKindChanged: { limit = 18; query = ""; }
    Connections { target: Engine; function onDirChanged() { Engine.readProps(Engine.dir); } }

    AutoPage { page: "walls"; only: ["Фон"] }

    property string sort: Wall.stills.includes(Settings.v.scene_kind) ? "still" : "live"      // какая полка открыта
    readonly property bool calm: Wall.stills.includes(Settings.v.scene_kind)
    Column { // свои фоны tacto: от стиля они не зависят
        visible: root.kind === "theme"; width: parent.width; spacing: Theme.m
        Choice { objectName: "wallSort"; options: [["live", L.t("Анимированные")], ["still", L.t("Статичные")]]; value: root.sort; onPicked: v => root.sort = v }
        SceneShelf { visible: root.sort === "still"; width: parent.width; cell: 160; list: root.sort === "still" ? Wall.stills : [] }
        Txt { visible: root.sort === "live" && root.mine.length > 0; text: L.t("Фоны этого стиля"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
        SceneShelf { id: shelf; visible: root.sort === "live"; width: parent.width; cell: 160; list: root.sort !== "live" ? [] : root.mine.length ? (root.live_ ? ["auto"] : []).concat(root.mine) : ["auto"].concat(Wall.scenes) }
        Txt { visible: root.sort === "live" && root.mine.length > 0; text: L.t("Другие фоны"); dim: true; leftPadding: Theme.s; font.pixelSize: Theme.tS }
        SceneShelf { visible: root.sort === "live" && root.mine.length > 0; width: parent.width; cell: 160; list: root.sort === "live" && root.mine.length ? Wall.scenes.filter(n => !root.mine.includes(n)) : [] }
        Txt { width: parent.width; wrapMode: Text.Wrap; dim: true; font.pixelSize: Theme.tS; leftPadding: Theme.s; text: (root.calm === (root.sort === "still") ? shelf.names[Settings.v.scene_kind][1] + ". " : "") + (root.sort === "still" ? L.t("Стоит на месте, а краски берёт у стиля") : L.t("Любой фон работает с любым стилем")) }
    }
    Fold {
        id: life
        readonly property var list: root.calm && !root.asked ? ["scene.side"] : ["scene.paint", "scene.move", "scene.side", "scene.react", "scene.music"]      // статичному остаётся только место
        visible: root.kind === "theme" || root.asked; title: L.t("Как он живёт"); keys: list; note: list.map(k => L.t(Schema.get(k).n)).join(" · ")
        Group {
            Repeater {
                model: life.list
                SetRow { required property string modelData; key: modelData; objectName: "row:" + key; off: root.kind !== "theme" || root.calm && key !== "scene.side" || key === "scene.paint" && Settings.v.scene_kind === "auto" }
            }
        }
    }

    Group { // чего не хватает или что сломалось
        visible: root.live && (Engine.looked && !Engine.found || Engine.state !== "" || Engine.found && !Engine.plugin); order: 1; pad: Theme.m
        Item {
            width: parent.width; height: Math.max(44, msg.implicitHeight)
            Icon { id: ic; name: Engine.failed || !Engine.found ? "info" : "wait"; size: 24; anchors.verticalCenter: parent.verticalCenter }
            Txt { id: msg; x: 40; width: parent.width - 40 - (rt.visible ? rt.width + Theme.m : 0); anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap; text: !Engine.found ? L.t("Движок waywallen не найден. Поставить его можно командой ~/.config/quickshell/tacto/tools/install-engine.sh, она скачает 217 МБ с GitHub.") : Engine.state || L.t("Нет плагина open-wallpaper-engine: пойдут только видео.") }
            Btn { id: rt; visible: Engine.failed || !Engine.found; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: L.t("Ещё раз"); icon: "refresh"; onClicked: Engine.retry() }
        }
    }

    Column {
        visible: root.kind === "image" || root.live; width: parent.width; spacing: Theme.m
        Row {
            spacing: Theme.s; width: parent.width
            Field { width: Math.min(300, parent.width * 0.4); icon: "search"; hint: root.live ? L.t("Найти обои") : L.t("Найти картинку"); text: root.query; onEdited: t => { root.query = t; root.limit = 18; } }
            Choice { visible: root.live; thick: 40; options: [["all", L.t("Все")], ["scene", L.t("Сцены")], ["video", L.t("Видео")], ["web", L.t("Веб")]]; value: root.type; onPicked: v => { root.type = v; root.limit = 18; } }
            Txt { anchors.verticalCenter: parent.verticalCenter; dim: true; kind: "mono"; text: String(root.hits.length) }
        }
        Grid {
            id: grid
            readonly property int n: Math.max(2, Math.floor(width / 210))
            width: parent.width; columns: n; spacing: Theme.m
            Repeater {
                model: root.hits.slice(0, root.limit)
                TactileSurface {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool on: Wall.now === modelData.id
                    width: (grid.width - (grid.n - 1) * grid.spacing) / grid.n; height: width * 0.6; radius: Theme.radiusM; color: Theme.card; depth: 0.8
                    enabled: modelData.ok; opacity: modelData.ok ? 1 : 0.45
                    onClicked: { const p = tile.mapToGlobal(width / 2, height / 2); Wall.set(modelData.id, p.x, p.y); }
                    onSecondary: Wall.mark(modelData.id)
                    Appear { anchors.fill: parent; order: tile.index % 18 * 0.4
                        Photo { anchors.fill: parent; radius: tile.radius; source: Wall.url(tile.modelData.pic); play: tile.hovered && tile.modelData.pic.endsWith(".gif") }
                    }
                    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 46; radius: tile.radius; gradient: Gradient { GradientStop { position: 0; color: Theme.alpha(Theme.scrim, 0) } GradientStop { position: 1; color: Theme.alpha(Theme.scrim, 1.5) } } }
                    Txt { x: Theme.m; width: parent.width - Theme.m * 2 - 30; y: parent.height - height - 9; text: tile.modelData.name; color: Theme.dark ? Theme.text : Theme.card; font.pixelSize: Theme.tS; strong: true }
                    Txt { visible: !tile.modelData.ok; anchors.centerIn: parent; text: L.t("Не поддерживается"); font.pixelSize: Theme.tS }
                    Rectangle { anchors.fill: parent; radius: tile.radius; color: Theme.clear; border.color: Theme.accent; border.width: tile.on ? 3 : 0; Behavior on border.width { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } }
                    Btn { parent: tile; z: 2; readonly property bool in_: Wall.listed(tile.modelData.id); anchors.right: parent.right; anchors.rightMargin: 7; y: 7; size: 28; icon: in_ ? "check" : "plus"; look: in_ ? "accent" : "solid"; visible: tile.modelData.ok && scale > 0.01; scale: in_ || tile.hovered || hovered ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } onClicked: Wall.mark(tile.modelData.id) }
                }
            }
        }
        Btn { visible: root.hits.length > root.limit; anchors.horizontalCenter: parent.horizontalCenter; text: L.t("Показать ещё"); icon: "down"; onClicked: root.limit += 18 }
        Txt { visible: root.hits.length === 0; text: Engine.loading ? L.t("Читаю папку") : root.query ? L.t("Ничего не нашлось") : root.live ? L.t("Обоев нет. Проверь папку Steam ниже.") : L.t("В этой папке нет картинок"); dim: true; leftPadding: Theme.s }
        Txt { visible: root.hits.length > 0; text: L.t("Плюс на картинке кладёт её в плейлист"); faint: true; font.pixelSize: Theme.tS; leftPadding: Theme.s }
    }

    Group { // свойства выбранных обоев
        visible: root.live && Engine.props.length > 0; title: L.t("Настройки обоев: ") + (Engine.info(Engine.dir)?.title ?? ""); order: 2; pad: Theme.m
        Column {
            width: parent.width; spacing: Theme.xs
            Repeater {
                model: Engine.props
                Item {
                    id: pr
                    required property var modelData
                    visible: Engine.visible(modelData["if"]); width: parent.width; height: (row.item as Item)?.implicitHeight ?? 0
                    Loader { id: row; width: parent.width; sourceComponent: pr.modelData.t === "head" ? head : line }
                    Component { id: head; Txt { text: pr.modelData.n; strong: true; topPadding: Theme.m; wrapMode: Text.Wrap } }
                    Component { id: line; OptRow { it: pr.modelData; val: Engine.value(pr.modelData.k); onPut: v => Engine.setProp(pr.modelData.k, v) } }
                }
            }
            Btn { visible: Object.keys(Engine.mine).length > 0; text: L.t("Вернуть как у автора"); icon: "undo"; onClicked: Engine.resetProps() }
        }
    }
    Group {
        visible: Wall.playlist.length > 0; title: L.t("Плейлист"); order: 3; pad: Theme.s
        Column {
            width: parent.width; spacing: 4
            Repeater {
                model: Wall.playlist
                ListRow { id: pl; required property string modelData; readonly property string p: modelData.slice(modelData.indexOf(":") + 1); width: parent.width; thick: 44; icon: modelData.startsWith("engine") ? "play" : "image"; title: modelData.startsWith("engine") ? Engine.info(p)?.title ?? p.split("/").pop() : Wall.name(p); active: Wall.now === modelData; onClicked: Wall.set(modelData)
                    trailing: Item { width: 32; height: 1 }        // место под крестик: сам он лежит поверх строки, иначе щелчок достаётся ей
                    Btn { parent: pl; z: 2; anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; icon: "close"; look: "ghost"; size: 32; ink: pl.ink; onClicked: Wall.mark(pl.modelData) } }
            }
        }
    }
    AutoPage { page: "walls"; skip: root.live ? ["Фон", "Фоны tacto"] : ["Фон", "Фоны tacto", "Живые обои"]; base: 4 }
}
