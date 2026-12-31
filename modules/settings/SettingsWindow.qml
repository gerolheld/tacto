import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "pages"
import "../../core/schema.js" as Schema

// Окно настроек: слева поиск и разделы, справа части раздела, их вкладки и страница.
FloatingWindow {
    id: win
    title: L.t("Настройки tacto")
    color: Theme.panel
    surfaceFormat.opaque: false      // решается при создании, а свой стиль может быть полупрозрачным
    implicitWidth: 1120; implicitHeight: 780
    minimumSize: Qt.size(760, 520)
    onClosed: Ctl.settings = false
    readonly property string page: Ctl.settingsPage
    readonly property var info: Schema.page(page)
    readonly property var sec: Schema.section(info.sec)
    readonly property var kin: Schema.pages.filter(p => p.sec === info.sec)      // части открытого раздела
    // У «Внешнего вида» вкладки берутся из включённого стиля (style.json, tabs), первой идёт сам выбор стиля. Строкой, чтобы кнопки не пересоздавались при смене стиля
    readonly property string looks: (Presets.families.find(f => f.id === Presets.style) ?? Presets.families[0])?.raw.tabs.join() ?? ""
    readonly property var tabs: page === "look" ? [{ id: "styles", n: "Стиль" }].concat(looks.split(",").map(id => Schema.find(Schema.styleTabs, id)).filter(t => t)) : info.tabs ?? []
    readonly property string sub: _tab(tabs, Ctl.settingsSub)
    function _tab(list, want) { return list.some(t => t.id === want) ? want : list[0]?.id ?? ""; }
    readonly property var own: ["home", "look", "general", "bar", "island", "dock", "integr", "widgets", "quick", "notif", "perf", "pause", "game", "cross", "display", "keys", "audio", "net", "apps", "about"]
    readonly property var cur: pane.item               // открытая страница
    // Что сейчас видно на экране: это и сбрасывает кнопка сверху. У «Внешнего вида» настройки записаны за самими вкладками
    readonly property var seen: tabs.find(t => t.id === sub) ?? info
    readonly property var scope: { const look = page === "look", p = look ? sub : page, t = look ? "" : sub; return Schema.items.filter(i => i.p === p && !i.keep && (!t || Schema.tabOf(i) === t)).map(i => i.k); }
    readonly property bool dirty: { const _ = Settings.revision; return scope.some(k => Settings.isUser(k)); }
    property string query: ""
    readonly property var hits: Launch.settingsFor(query)
    property int sel: 0
    readonly property bool tight: width < 640       // плитку Hyprland сжимает меньше нашего предела: меню сворачивается в значки
    property bool wideMenu: false
    onTightChanged: wideMenu = false

    function openHit(h) { Ctl.seek(h.page, h.k); search.text = ""; query = ""; }
    // Открыты на другом столе, а позвали с этого: окно приходит сюда со всем, что в нём набрано
    readonly property var top_: Hypr.windows.find(t => t.title === title && t.lastIpcObject?.pid === Quickshell.processId) ?? null
    Binding { target: Ctl; property: "settingsHere"; value: !win.top_ || win.top_.workspace === Hyprland.focusedWorkspace }
    Connections { target: Ctl; function onSummon() { Hypr.bring(win.top_); goKey.restart(); } function onSettingsKeyChanged() { if (Ctl.settingsKey) goKey.restart(); } }

    // Страница сменилась: новая въезжает с той стороны, где стоит её кнопка. Несколько перемен разом это одна
    readonly property string view: Ctl.settingsPage + "/" + Ctl.settingsSub
    property string _view: ""
    property int _at: 0
    onViewChanged: Qt.callLater(_open)
    function _open() {
        const v = page + "/" + sub; if (v === _view) return;
        const at = Schema.pages.findIndex(p => p.id === page) * 10 + Math.max(0, tabs.findIndex(t => t.id === sub)), was = _view;
        _view = v;
        if (own.includes(page)) pane.setSource("pages/" + L.cap(page) + "Page.qml", tabs.length ? { sub: sub } : {});
        else pane.setSource("AutoPage.qml", { page: page, sub: sub });
        fold.open = false; fold.look(); scroll.scrollTo(0, true); goKey.restart();      // ключ из поиска уже стоит, а строка может лежать под «Дополнительно»
        if (was) slide.start(at < _at ? -48 : 48);
        _at = at;
    }
    Component.onCompleted: _open()
    Timer { id: goKey; interval: 260; onTriggered: win._reveal() }
    // С клавиатуры: страница, меню и найденное едут за выбранным
    readonly property Item focused: desk_.Window.activeFocusItem
    onFocusedChanged: if (Ui.keyboard && focused) Qt.callLater(_follow)
    function _follow() { for (let i = focused; i; i = i.parent) { if (i === scroll.holder) { scroll.reveal(focused, 60); return; } if (i === navs.holder) { navs.reveal(focused, 40); return; } } }
    onSelChanged: { const y = sel * 52; if (y < found.target) found.scrollTo(y); else if (y + 52 > found.target + found.height) found.scrollTo(y + 52 - found.height); }
    function _find(it, name) { if (it.objectName === name) return it; for (const c of it.children) { const r = _find(c, name); if (r) return r; } return null; }
    function _reveal() {
        if (!Ctl.settingsKey) return;
        const key = Ctl.settingsKey; Ctl.settingsKey = "";
        // Строка есть только у другого вида обоев: показываем, где он выбирается
        const r = _find(scroll.holder, "row:" + key) ?? (key.startsWith("wall.") ? _find(scroll.holder, "row:wall.kind") : null);
        if (!r) return;
        if (r.height > scroll.height - 100) scroll.scrollTo(r.mapToItem(scroll.holder, 0, 0).y - 24); else scroll.reveal(r, 80);
        (r as SetRow)?.flash();
    }

    Item {
        id: desk_
        anchors.fill: parent; Component.onCompleted: Probe.add("settings", desk_)
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) Ui.keyboard = true;
            if (e.key === Qt.Key_F && e.modifiers & Qt.ControlModifier) { search.focusInput(); e.accepted = true; }
            if (e.key === Qt.Key_Escape) { const f = desk_.Window.activeFocusItem; if (win.query) { search.text = ""; win.query = ""; } else if (f instanceof TextInput && f !== search.input) desk_.forceActiveFocus(); else Ctl.settings = false; }      // из поля Esc сначала выходит, окно закрывает второй
        }
        // Разделы
        Rectangle {
            id: menu
            readonly property real base: Math.max(210, Math.min(270, win.width * 0.25))
            width: win.tight && !win.wideMenu ? 56 : Math.max(base, Math.min(nav.need + 70, win.width * 0.38)); height: parent.height; color: Theme.bar; z: 5; clip: win.tight
            Behavior on width { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } }
            Rectangle { anchors.right: parent.right; width: Theme.lineW; height: parent.height; color: Theme.line }
            Field {
                id: search
                x: win.tight ? Theme.s : Theme.m; y: Theme.m; width: parent.width - x * 2; icon: "search"; hint: L.t("Найти настройку"); input.onActiveFocusChanged: if (win.tight) win.wideMenu = input.activeFocus
                onEdited: t => { win.query = t; win.sel = 0; }
                onAccepted: if (win.hits.length) win.openHit(win.hits[Math.min(win.sel, win.hits.length - 1)])
                input.Keys.onDownPressed: win.sel = Math.min(win.hits.length - 1, win.sel + 1)
                input.Keys.onUpPressed: win.sel = Math.max(0, win.sel - 1)
            }
            Scroller {
                id: navs
                anchors { top: search.bottom; topMargin: Theme.m; left: parent.left; right: parent.right; bottom: parent.bottom }
                opacity: win.query ? 0 : 1; visible: opacity > 0; bar: false
                Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } }
                Item {
                    id: nav
                    readonly property int step: 40
                    readonly property int cur: Schema.sections.findIndex(p => p.id === win.info.sec)
                    readonly property real need: sizer.implicitWidth      // самое длинное название
                    width: navs.width; height: Schema.sections.length * step + Theme.m
                    function show() { const y = cur * step; if (y < navs.target + 40) navs.scrollTo(y - 40); else if (y + step > navs.target + navs.height - 40) navs.scrollTo(y + step + 40 - navs.height); }
                    onCurChanged: show()
                    Column { id: sizer; opacity: 0; Repeater { model: Schema.sections; Txt { required property var modelData; text: L.t(modelData.n); strong: true } } Txt { text: L.t("Найти настройку"); leftPadding: 18 } }      // мерка: столбец шириной с самую длинную подпись, поиску нужно чуть больше из-за значка
                    Rectangle {
                        x: Theme.s; width: parent.width - Theme.s * 2; radius: Theme.pill(36); color: Theme.solid
                        y: mark.value - stretch * 0.3; height: 36 + stretch * 0.6
                        readonly property real stretch: Math.min(30, Math.abs(mark.velocity) * 0.02)
                        Spring { id: mark; to: nav.cur * nav.step; eps: 0.05 }
                    }
                    Repeater {
                        model: Schema.sections
                        TactileSurface {
                            id: ni
                            required property var modelData
                            required property int index
                            readonly property bool on: nav.cur === index
                            x: Theme.s; y: index * nav.step; width: nav.width - Theme.s * 2; height: 36; radius: Theme.pill(36)
                            color: Theme.clear; hoverColor: on ? Theme.clear : Theme.card; downColor: hoverColor; ripple: !on
                            onClicked: { Ctl.seek(modelData.id, ""); win.wideMenu = false; }
                            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; name: ni.modelData.i; size: 20; color: ni.on ? Theme.inkSolid : Theme.text }
                            Txt { x: 44; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; text: L.t(ni.modelData.n); strong: ni.on; color: ni.on ? Theme.inkSolid : Theme.text; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } } }
                        }
                    }
                }
            }
            // Найденное
            Scroller {
                id: found
                anchors.fill: navs; visible: win.query !== ""; bar: false
                Column {
                    width: found.width; spacing: 2
                    Txt { visible: win.hits.length === 0; text: L.t("Ничего не нашлось"); dim: true; leftPadding: Theme.l; height: 40 }
                    Repeater {
                        model: win.hits.slice(0, 40)
                        Appear {
                            id: hit
                            required property var modelData
                            required property int index
                            order: index; x: Theme.s; width: found.width - Theme.s * 2; height: 50
                            ListRow { width: parent.width; thick: 48; title: hit.modelData.n; sub: hit.modelData.sub; color: hit.index === win.sel ? Theme.control : Theme.clear; onClicked: win.openHit(hit.modelData) }
                        }
                    }
                }
            }
        }
        // Страница
        Scroller {
            id: scroll
            anchors { left: parent.left; leftMargin: win.tight ? 56 : menu.width; right: parent.right; top: parent.top; bottom: parent.bottom }
            contentHeight: page_.height + Theme.xl * 2
            Column {
                id: page_
                readonly property real edge: win.tight ? Theme.m : Theme.xl
                x: Math.max(edge, (scroll.width - width) / 2); y: 28
                width: Math.min(820, scroll.width - edge * 2); spacing: 18      // верх страницы не зависит от темы: стиль меняют прямо здесь, и карточки не должны уезжать из-под мыши
                Item {
                    width: parent.width; height: 58
                    SwapTxt { width: parent.width - resetBtn.room; text: L.t(win.sec.n); kind: "head"; pixelSize: Theme.tXl; height: 32 }
                    SwapTxt { y: 34; width: parent.width - resetBtn.room; text: L.t(win.info.h); dim: true; height: 20 }
                    Btn {
                        id: resetBtn
                        readonly property real room: visible ? width + Theme.m : 0
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icon: "undo"; text: parent.width < 560 * Settings.v.look_fontScale ? L.t("Сбросить") : L.t("Сбросить «") + L.t(win.seen.n) + L.t("»")      // в узком окне заголовку нужнее место, а что сбросится, видно по вкладке под ним
                        visible: win.dirty
                        onClicked: Settings.resetKeys(win.scope)
                    }
                }
                Choice { // части раздела
                    visible: win.kin.length > 1; width: parent.width; fill: true
                    options: win.kin.map(p => [p.id, p.n]); value: win.page
                    onPicked: v => Ctl.seek(v, "")
                }
                Choice { // вкладки части. У раздела из одной части это и есть верхняя полоска
                    readonly property bool lone: win.kin.length <= 1
                    visible: win.tabs.length > 1; thick: lone ? 38 : 32; fill: lone; room: parent.width; width: lone ? parent.width : implicitWidth
                    options: win.tabs.map(t => [t.id, t.n]); value: win.sub
                    onPicked: v => Ctl.settingsSub = v
                }
                Repeater {
                    model: Settings.problems
                    ListRow { required property var modelData; width: parent.width; icon: "info"; title: L.t("Ошибка в settings.json: ") + modelData.k; sub: L.why(modelData.why); interactive: false }
                }
                Item {
                    width: parent.width; height: pane.height
                    Loader { id: pane; x: slide.value; width: parent.width; opacity: 1 - Math.min(1, Math.abs(slide.value) / 48) }
                    Spring { id: slide; to: 0; eps: 0.05 }
                }
                // Редкое: строки с adv и то, что страница сама отдала в more
                Fold {
                    id: fold
                    readonly property var rows_: Schema.items.filter(i => i.p === win.page && (!win.sub || Schema.tabOf(i) === win.sub) && i.adv && !(i.old && Bars.drawers))
                    readonly property Component extra: win.cur?.more ?? null
                    visible: !win.cur?.solo && (rows_.length > 0 || !!extra)
                    keys: rows_.map(i => i.k)
                    note: [win.cur?.moreNote ?? "", ...rows_.map(i => L.t(i.n))].filter(x => x).join(" · ")
                    Loader { width: parent.width; sourceComponent: fold.extra; visible: !!fold.extra }
                    AutoPage { page: win.page; sub: win.sub; rare: true }
                }
            }
        }
        // Щелчок мимо поля ввода заканчивает правку: поле теряет фокус и сохраняет набранное. Сам щелчок идёт дальше
        Item {
            anchors.fill: parent; z: 10
            PointHandler {
                acceptedButtons: Qt.LeftButton
                onActiveChanged: {
                    const f = active ? win.contentItem.Window.activeFocusItem : null; if (!(f instanceof TextInput)) return;
                    const p = f.mapFromItem(null, point.scenePosition.x, point.scenePosition.y); if (p.x < -40 || p.y < -12 || p.x > f.width + 20 || p.y > f.height + 12) top.forceActiveFocus();
                }
            }
        }
    }
}
