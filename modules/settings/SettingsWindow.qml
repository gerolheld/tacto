import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.ui
import qs.services
import "../../core/schema.js" as Schema

// Окно настроек: слева поиск и разделы, справа страница.
FloatingWindow {
    id: win
    title: L.t("Настройки tacto")
    color: Theme.panel
    implicitWidth: 1120; implicitHeight: 780
    minimumSize: Qt.size(760, 520)
    onClosed: Ctl.settings = false
    readonly property string page: Ctl.settingsPage
    readonly property var info: Schema.pages.find(p => p.id === page) ?? Schema.pages[0]
    readonly property var own: ["look", "wall", "bar", "island", "dock", "integr", "widgets", "quick", "motion", "perf", "display", "keys", "audio", "net", "bt", "apps", "autostart", "about"]
    property string query: ""
    readonly property var hits: Schema.search(query, L.t).filter(h => !(h.k && Schema.get(h.k).old && Bars.drawers))
    property int sel: 0

    function openHit(h) { Ctl.settingsPage = h.page; Ctl.settingsKey = h.k; search.text = ""; query = ""; if (h.k && page === h.page) goKey.restart(); }
    // Открыты на другом столе, а позвали с этого: окно приходит сюда со всем, что в нём набрано
    readonly property var top_: Hypr.windows.find(t => t.title === title && t.lastIpcObject?.pid === Quickshell.processId) ?? null
    Binding { target: Ctl; property: "settingsHere"; value: !win.top_ || win.top_.workspace === Hyprland.focusedWorkspace }
    Connections { target: Ctl; function onSummon() { Hypr.bring(win.top_); goKey.restart(); } }

    onPageChanged: { scroll.scrollTo(0, true); goKey.restart(); }
    Component.onCompleted: goKey.restart()
    Timer { id: goKey; interval: 260; onTriggered: win._reveal() }
    function _find(it, name) { if (it.objectName === name) return it; for (const c of it.children) { const r = _find(c, name); if (r) return r; } return null; }
    function _reveal() {
        if (!Ctl.settingsKey) return;
        const r = _find(scroll.holder, "row:" + Ctl.settingsKey); Ctl.settingsKey = "";
        if (r) { scroll.reveal(r, 80); (r as SetRow).flash(); }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) Ui.keyboard = true;
            if (e.key === Qt.Key_F && e.modifiers & Qt.ControlModifier) { search.focusInput(); e.accepted = true; }
            if (e.key === Qt.Key_Escape) { if (win.query) { search.text = ""; win.query = ""; } else Ctl.settings = false; }
        }
        // Разделы
        Rectangle {
            id: side
            width: Math.max(210, Math.min(270, win.width * 0.25)); height: parent.height; color: Theme.bar
            Rectangle { anchors.right: parent.right; width: Theme.lineW; height: parent.height; color: Theme.line }
            Field {
                id: search
                x: Theme.m; y: Theme.m; width: parent.width - Theme.m * 2; icon: "search"; hint: L.t("Найти настройку")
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
                    width: navs.width; height: Schema.pages.length * 40 + Theme.m
                    readonly property int cur: Schema.pages.findIndex(p => p.id === win.page)
                    id: nav
                    Rectangle {
                        x: Theme.s; width: parent.width - Theme.s * 2; radius: Theme.pill(38); color: Theme.solid
                        y: mark.value - stretch * 0.3; height: 38 + stretch * 0.6
                        readonly property real stretch: Math.min(30, Math.abs(mark.velocity) * 0.02)
                        Spring { id: mark; to: nav.cur * 40; eps: 0.05 }
                    }
                    Repeater {
                        model: Schema.pages
                        TactileSurface {
                            id: ni
                            required property var modelData
                            required property int index
                            readonly property bool on: nav.cur === index
                            x: Theme.s; y: index * 40; width: nav.width - Theme.s * 2; height: 38; radius: Theme.pill(38)
                            color: Theme.clear; hoverColor: on ? Theme.clear : Theme.card; downColor: hoverColor; ripple: !on
                            onClicked: Ctl.settingsPage = modelData.id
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
            anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }
            contentHeight: page_.height + Theme.xl * 2
            Column {
                id: page_
                x: Math.max(Theme.xl, (scroll.width - width) / 2); y: Theme.xl
                width: Math.min(820, scroll.width - Theme.xl * 2); spacing: Theme.l
                Item {
                    width: parent.width; height: 58
                    SwapTxt { width: parent.width - resetBtn.width; text: L.t(win.info.n); kind: "head"; pixelSize: Theme.tXl; height: 32 }
                    SwapTxt { y: 34; width: parent.width - resetBtn.width; text: L.t(win.info.h); dim: true; height: 20 }
                    Btn {
                        id: resetBtn
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icon: "undo"; text: L.t("Сбросить раздел")
                        visible: { const _ = Settings.revision; return Schema.items.some(i => i.p === win.page && Settings.isUser(i.k)); }
                        onClicked: Settings.resetPage(win.page)
                    }
                }
                Repeater {
                    model: Settings.problems
                    ListRow { required property var modelData; width: parent.width; icon: "info"; title: L.t("Ошибка в settings.json: ") + modelData.k; sub: L.why(modelData.why); interactive: false }
                }
                Loader {
                    id: body
                    width: parent.width
                    readonly property string page: win.page
                    function open() {
                        if (win.own.includes(page)) setSource("pages/" + L.cap(page) + "Page.qml");
                        else setSource("AutoPage.qml", { page: page });
                    }
                    onPageChanged: open()
                    Component.onCompleted: open()
                }
            }
        }
    }
}
