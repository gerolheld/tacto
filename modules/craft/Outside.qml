import QtQuick
import qs.core
import qs.ui
import qs.services
import "../widgets"

// Вкладка «Сторонний»: слева что делать человеку, в середине инструкция для нейросети, справа разбор вставленного и всё, что уже добавлено.
Item {
    id: root
    property var page
    property real k: 1
    Component.onCompleted: Widgets.rescan()      // папку могли положить руками
    readonly property real gap: Theme.l
    readonly property real lw: Math.max(330, width * 0.27)
    readonly property real rw: Math.max(380, width * 0.36)
    component Part: Card { property int order: 0; color: Theme.card; border.width: Theme.lineW; border.color: Theme.line; radius: Theme.radiusXl; height: root.height; opacity: Math.max(0, Math.min(1, root.k * 1.6 - order * 0.2)); transform: Translate { y: (1 - root.k) * (30 + order * 24) } MouseArea { anchors.fill: parent; onPressed: root.page.forceActiveFocus() } }
    component Step: Item {
        id: st
        property int n: 1
        property string text: ""
        width: parent.width; height: Math.max(26, tx.implicitHeight + 4)
        Rectangle { width: 22; height: 22; radius: Theme.pill(22); y: 2; color: Theme.accent; Txt { anchors.centerIn: parent; text: st.n; color: Theme.inkAccent; font.pixelSize: Theme.tXs; strong: true } }
        Txt { id: tx; x: 32; y: 2; width: parent.width - x; text: st.text; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignTop }
    }
    Part {
        width: root.lw
        Scroller {
            x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; height: parent.height - Theme.l * 2; contentHeight: man.implicitHeight; aside: 10
            Column {
                id: man
                width: parent.width; spacing: Theme.m
                Head { title: L.t("Тебе"); font.pixelSize: Theme.tL }
                Step { n: 1; text: L.t("Напиши, какой виджет хочешь, и скопируй задание") }
                Field { id: wish; width: parent.width; hint: L.t("Например: дождь, который усиливается от басов"); ownEscape: true; onCanceled: root.page.forceActiveFocus(); onAccepted: t => Guest.ask(t) }
                Btn { width: parent.width; icon: "copy"; text: L.t("Скопировать для ИИ"); look: "solid"; onClicked: Guest.ask(wish.text) }
                Step { n: 2; text: L.t("Вставь в ChatGPT, Claude, Gemini или другую нейросеть. Когда ответит, скопируй ответ целиком") }
                Step { n: 3; text: L.t("Вернись сюда и нажми «Добавить»") }
                Btn { width: parent.width; size: 46; icon: "plus"; text: L.t("Добавить"); look: "accent"; enabled: !Guest.busy; onClicked: Guest.paste() }
                Rectangle { width: parent.width; height: Theme.lineW; color: Theme.line }
                Txt { width: parent.width; wrapMode: Text.WordWrap; dim: true; font.pixelSize: Theme.tS; text: L.t("Виджет от другого человека добавляется так же: скопируй его текст целиком и нажми «Добавить». Папку с готовым виджетом можно положить руками") }
                Btn { icon: "folder"; text: L.t("Открыть папку"); onClicked: { Guest.folder(); Ctl.close("craft"); } }
                Txt { width: parent.width; wrapMode: Text.WordWrap; dim: true; font.pixelSize: Theme.tS; text: L.t("Сторонний виджет это программа, и у неё те же права, что у tacto. Добавляй то, что сделала для тебя нейросеть, или то, чему доверяешь") }
            }
        }
    }
    Part {
        order: 1; x: root.lw + root.gap; width: root.width - x - root.rw - root.gap
        Head { id: cap; x: Theme.l; y: Theme.l; height: 34; title: L.t("Нейросети"); font.pixelSize: Theme.tL }
        Btn { anchors.right: parent.right; anchors.rightMargin: Theme.l; y: Theme.l - 2; icon: "copy"; text: L.t("Скопировать"); onClicked: Guest.ask(wish.text) }
        Scroller {
            x: Theme.l; y: cap.y + cap.height + Theme.m; width: parent.width - Theme.l * 2; height: parent.height - y - Theme.l; contentHeight: gt.implicitHeight; aside: 10
            Txt { id: gt; width: parent.width - 8; text: Guest.guide; kind: "mono"; dim: true; wrapMode: Text.Wrap; font.pixelSize: Theme.tXs; lineHeight: 1.2; verticalAlignment: Text.AlignTop }
        }
    }
    Part {
        order: 2; x: root.width - width; width: root.rw
        Scroller {
            x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; height: parent.height - Theme.l * 2; contentHeight: res.implicitHeight; aside: 10
            Column {
                id: res
                width: parent.width; spacing: Theme.m
                Head { title: L.t("Добавленные"); font.pixelSize: Theme.tL }
                SwapTxt { visible: Guest.said !== ""; width: parent.width; height: 24; text: Guest.said; pixelSize: Theme.tS; color: Guest.error ? Theme.warn : Theme.text2 }
                Card { // вставленное ждёт согласия
                    id: ask
                    property var f: null
                    readonly property var now: Guest.found
                    onNowChanged: if (now) f = now
                    readonly property bool sharp: (f?.risks.length ?? 0) > 0
                    Spring { id: g1; to: ask.now ? 1 : 0; eps: 0.003 }
                    width: parent.width; height: Math.max(0, g1.value) * (inn.implicitHeight + Theme.l * 2); visible: g1.value > 0.004; clip: true; opacity: Math.min(1, Math.max(0, g1.value)); color: Theme.raised
                    Column {
                        id: inn
                        x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.s
                        Head { width: parent.width; title: ask.f?.meta.name ?? ""; font.pixelSize: Theme.tL }
                        Txt { visible: text !== ""; width: parent.width; wrapMode: Text.WordWrap; dim: true; font.pixelSize: Theme.tS; text: ask.f?.meta.about ?? "" }
                        Txt { width: parent.width; wrapMode: Text.WordWrap; strong: ask.sharp; color: ask.sharp ? Theme.warn : Theme.text; text: ask.sharp ? L.t("Осторожно, этот виджет умеет больше, чем нужно:") : L.t("Опасных команд в коде не нашлось. Проверка простая и всего не видит") }
                        Repeater {
                            model: ask.f?.risks ?? []
                            Column { id: rk; required property var modelData; width: inn.width; Txt { text: "• " + (Guest.can[rk.modelData[0]] ?? ""); strong: true } Txt { x: 12; width: parent.width - 12; text: rk.modelData[1]; kind: "mono"; dim: true; font.pixelSize: Theme.tXs } }
                        }
                        Txt { visible: !!ask.f && Guest.ids.includes(ask.f.id); width: parent.width; wrapMode: Text.WordWrap; dim: true; font.pixelSize: Theme.tS; text: L.t("Такой уже есть: заменю его, место и настройки останутся") }
                        Row {
                            spacing: Theme.s
                            Btn { visible: !ask.sharp; icon: "check"; look: "accent"; text: L.t("Да, добавить"); onClicked: Guest.install() }
                            Hold { visible: ask.sharp; icon: "check"; text: L.t("Держи, чтобы добавить"); onDone: Guest.install() }
                            Btn { icon: "close"; text: L.t("Не надо"); onClicked: { Guest.clear(); Sfx.play("release"); } }
                        }
                    }
                }
                Card { // не собрался
                    visible: Guest.error !== ""; width: parent.width; height: er.implicitHeight + Theme.l * 2; color: Theme.raised
                    Column {
                        id: er
                        x: Theme.l; y: Theme.l; width: parent.width - Theme.l * 2; spacing: Theme.s
                        Txt { width: parent.width; wrapMode: Text.WrapAnywhere; maximumLineCount: 8; elide: Text.ElideRight; kind: "mono"; font.pixelSize: Theme.tXs; text: Guest.error }
                        Btn { icon: "copy"; look: "solid"; text: L.t("Скопировать ошибку для ИИ"); onClicked: Guest.report() }
                    }
                }
                Btn { visible: !!Guest.gone; icon: "undo"; text: L.t("Вернуть: ") + (Guest.gone?.name ?? ""); onClicked: Guest.restore() }
                Txt { visible: Guest.ids.length === 0; width: parent.width; wrapMode: Text.WordWrap; dim: true; text: L.t("Пока пусто") }
                Repeater {
                    model: Guest.ids
                    Card {
                        id: one
                        required property string modelData
                        readonly property var t: Widgets.types[modelData] ?? null
                        readonly property int n: Widgets.saved.filter(w => w.type === modelData).length
                        width: res.width; height: 176; color: Theme.raised; border.width: Guest.fresh === modelData ? Theme.focusW : 0; border.color: Theme.accent
                        HoverHandler { id: hv }
                        Look { x: Theme.m; y: Theme.m; width: parent.width * 0.5 - Theme.m; height: parent.height - Theme.m * 2; type: one.modelData; lively: hv.hovered || Guest.fresh === one.modelData }
                        Column {
                            x: parent.width * 0.5 + Theme.m; y: Theme.m; width: parent.width - x - Theme.m; spacing: Theme.s
                            Txt { width: parent.width; text: one.t?.name ?? ""; strong: true }
                            Txt { width: parent.width; text: one.t?.about ?? ""; dim: true; font.pixelSize: Theme.tXs; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; height: Math.min(implicitHeight, 46) }
                            Btn { size: 34; icon: "plus"; look: "accent"; text: one.n ? L.t("Ещё один на стол") : L.t("Поставить на стол"); onClicked: if (Widgets.add(one.modelData)) { Sfx.play("drop"); Guest.said = L.t("Стоит на столе: ") + (one.t?.name ?? ""); } else { Sfx.play("error"); Guest.said = L.t("На столе нет места такого размера"); } }
                            Btn { size: 34; icon: "trash"; text: L.t("Убрать"); onClicked: Guest.remove(one.modelData) }
                        }
                    }
                }
            }
        }
    }
}
