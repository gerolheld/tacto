import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Правая сторона: настройки выбранного блока по шагам, а когда не выбран никто, самого виджета.
Item {
    id: root
    property var page
    readonly property var l: page.now
    property var last: null             // что показываем, пока меняется
    onLChanged: if (l) last = l
    readonly property var parts: l ? Craft.knobs(l) : []
    property var spread: []             // раскрытые из «Ещё»
    readonly property var self: [
        { k: "mat", t: "enum", d: "auto", n: L.t("Материал"), o: Widgets.mats },
        { k: "shape", t: "enum", d: "auto", n: L.t("Форма"), o: [["auto", L.t("Как в наборе")], ["card", L.t("Карточка")], ["round", L.t("Круглая")], ["soft", L.t("Мягкая")], ["sharp", L.t("Острая")], ["leaf", L.t("Лист")], ["drop", L.t("Капля")], ["arch", L.t("Арка")]] },
        { k: "wheel", t: "enum", d: "", n: L.t("Колесо мыши"), o: Craft.wheels }]
    function find(part, k) { return parts.find(p => p.id === part)?.l.find(x => x.k === k) ?? null; }
    Head { id: cap; width: parent.width; height: 34; title: root.l ? Craft.kinds[root.l.k][0] : L.t("Весь виджет"); font.pixelSize: Theme.tL }
    Scroller {
        y: cap.height + Theme.s; width: parent.width; height: parent.height - y; contentHeight: root.l ? col.implicitHeight : all.implicitHeight; aside: 10
        Column {
            id: all
            visible: !root.l; width: parent.width; spacing: Theme.s
            Txt { width: parent.width; wrapMode: Text.WordWrap; dim: true; font.pixelSize: Theme.tS; text: L.t("Щёлкни блок на виджете или слева, и здесь появятся его настройки") }
            Repeater { model: root.self; OptRow { required property var modelData; it: modelData; val: modelData.k === "wheel" ? root.page.d.wheel : root.page[modelData.k]; onPut: v => { root.page.keep(); if (modelData.k === "wheel") root.page.d = Object.assign({}, root.page.d, { wheel: v }); else root.page[modelData.k] = v; } } }
        }
        Column {
            id: col
            visible: !!root.l; width: parent.width; spacing: Theme.m
            ScriptModel { id: ids; values: root.parts.map(p => p.id) }
            Repeater {
                model: ids
                Column {
                    id: part
                    required property string modelData
                    required property int index
                    readonly property var p: root.parts.find(x => x.id === modelData) ?? null
                    readonly property bool more: !!p?.more
                    readonly property bool open: !more || root.spread.includes(modelData)
                    width: col.width; spacing: 0
                    TactileSurface {
                        width: parent.width; height: 34; color: Theme.clear; interactive: part.more; radius: Theme.radiusS
                        onClicked: { root.spread = part.open ? root.spread.filter(x => x !== part.modelData) : root.spread.concat([part.modelData]); Sfx.play(part.open ? "open" : "close"); }
                        Rectangle { id: num; visible: !part.more; width: 22; height: 22; radius: Theme.pill(22); anchors.verticalCenter: parent.verticalCenter; color: Theme.accent; Txt { anchors.centerIn: parent; text: part.index + 1; color: Theme.inkAccent; font.pixelSize: Theme.tXs; strong: true } }
                        Icon { visible: part.more; anchors.verticalCenter: parent.verticalCenter; x: 2; size: 18; name: "right"; accent: false; rotation: part.open ? 90 : 0; Behavior on rotation { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
                        Txt { x: 32; height: parent.height; text: part.p?.n ?? ""; strong: true }
                    }
                    Item {
                        width: parent.width; height: Math.max(0, grow.value) * rows.implicitHeight; clip: grow.running || !part.open; visible: grow.value > 0.004; opacity: Math.max(0, Math.min(1, grow.value))
                        Spring { id: grow; to: part.open ? 1 : 0; eps: 0.003; Component.onCompleted: jump(to) }
                        Column {
                            id: rows
                            width: parent.width
                            ScriptModel { id: keys; values: (part.p?.l ?? []).map(x => x.k) }
                            Repeater {
                                model: keys
                                Loader {
                                    id: one
                                    required property string modelData
                                    // Описание меняется, только когда изменилось на деле: иначе кнопки собирались бы заново на каждом шаге ползунка
                                    readonly property string sig: JSON.stringify(root.find(part.modelData, modelData) ?? {})
                                    readonly property var it: JSON.parse(sig)
                                    readonly property var val: root.last?.[modelData]
                                    function put(v) { if (root.l) root.page.put(root.l.id, { [modelData]: v }, ["int", "real", "string"].includes(it.t) ? modelData + root.l.id : ""); }
                                    width: rows.width; sourceComponent: it.t === "src" ? src : it.t === "tone" ? tone : it.t === "icon" ? pics : opt
                                    Component { id: opt; OptRow { width: one.width; it: one.it; val: one.val; onPut: v => one.put(v) } }
                                    Component { id: src; Source { width: one.width; type: one.it.type; none: !!one.it.none; value: one.val ?? ""; onPicked: v => one.put(v) } }
                                    Component { id: tone; Tone { width: one.width; name: one.it.n ?? ""; none: !!one.it.none; value: one.val ?? ""; onPicked: v => one.put(v) } }
                                    Component { id: pics; Flow { width: one.width; spacing: 5; topPadding: 4; bottomPadding: 6; Repeater { model: Craft.icons; Btn { required property string modelData; icon: modelData; size: 36; look: one.val === modelData ? "solid" : "plain"; onClicked: one.put(modelData) } } } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
