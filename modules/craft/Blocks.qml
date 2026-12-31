import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../widgets"

// Левая сторона: слои виджета и чем их пополнить, заготовки и сохранённые.
Item {
    id: root
    property var page
    property string tab: "blocks"
    property var gone: null         // последний убранный из «Моих»: можно вернуть
    Choice { id: tabs; width: parent.width; fill: true; options: [["blocks", L.t("Блоки")], ["ready", L.t("Готовые")], ["mine", L.t("Мои")]]; value: root.tab; onPicked: v => root.tab = v }
    component Sheet: Scroller {
        id: sh
        property string id_
        y: tabs.height + Theme.m; width: root.width; height: root.height - y; aside: 10
        Spring { id: s; to: root.tab === sh.id_ ? 1 : 0; eps: 0.004; Component.onCompleted: jump(to) }
        opacity: Math.max(0, Math.min(1, s.value)); visible: s.value > 0.01; transform: Translate { y: (1 - s.value) * 16 }
    }
    Sheet {
        id_: "blocks"; contentHeight: list.height + col.height + Theme.m
        Item {
            id: list
            width: parent.width; height: hh.value
            Spring { id: hh; to: root.page.d.l.length ? root.page.d.l.length * 46 : 40; eps: 0.1 }
            Txt { visible: root.page.d.l.length === 0; width: parent.width; height: 40; dim: true; text: L.t("Пусто. Добавь первый блок") }
            ScriptModel { id: ids; values: root.page.d.l.map(l => l.id) }
            Repeater {
                model: ids
                TactileSurface {
                    id: row
                    required property string modelData
                    readonly property int at: root.page.d.l.findIndex(l => l.id === modelData)
                    property var l: null
                    readonly property var found: root.page.d.l[at] ?? null
                    onFoundChanged: if (found) l = found
                    readonly property bool on: root.page.sel === modelData
                    Component.onCompleted: { l = found; yy.jump(yy.to); born.start(0); }
                    Spring { id: yy; to: (root.page.d.l.length - 1 - Math.max(0, row.at)) * 46; eps: 0.1 }
                    Spring { id: born; to: 1; eps: 0.004 }
                    y: yy.value; width: list.width; height: 42; opacity: Math.min(1, born.value); scale: 0.9 + 0.1 * born.value
                    radius: Theme.radiusM; color: on ? Theme.solid : Theme.raised; Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
                    readonly property color ink: on ? Theme.inkSolid : Theme.text
                    onClicked: root.page.sel = on ? "" : modelData
                    Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: Craft.kinds[row.l?.k]?.[1] ?? ""; size: 18; color: row.ink; accent: !row.on; opacity: row.l?.hide ? 0.4 : 1 }
                    Column {
                        x: 40; anchors.verticalCenter: parent.verticalCenter; width: tools.x - x - 4; opacity: row.l?.hide ? 0.4 : 1
                        Txt { width: parent.width; text: Craft.kinds[row.l?.k]?.[0] ?? ""; color: row.ink; font.pixelSize: Theme.tS; strong: true }
                        Txt { width: parent.width; visible: text !== ""; font.pixelSize: Theme.tXs; color: Theme.alpha(row.ink, 0.6); text: row.l?.src === "own" ? row.l.text : row.l?.src ? Craft.named(row.l.src) : row.l?.by ? Craft.named(row.l.by) : "" }
                    }
                    Row {
                        id: tools
                        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                        component Mini: Btn { size: 26; look: "ghost"; ink: row.ink; iconSize: 15 }
                        Mini { visible: row.on; icon: "up"; onClicked: root.page.shift(row.modelData, 1) }
                        Mini { visible: row.on; icon: "down"; onClicked: root.page.shift(row.modelData, -1) }
                        Mini { icon: row.l?.keep ? "lock" : "unlock"; opacity: row.l?.keep ? 1 : row.hovered || row.on ? 0.6 : 0; onClicked: { root.page.put(row.modelData, { keep: !row.l.keep }); root.page.said = row.l.keep ? L.t("«Перемешать» этот блок не тронет") : ""; } }
                        Mini { icon: row.l?.hide ? "eyeOff" : "eye"; onClicked: root.page.put(row.modelData, { hide: !row.l.hide }) }
                        Mini { visible: row.on; icon: "trash"; onClicked: root.page.drop(row.modelData) }
                    }
                }
            }
        }
        Column {
            id: col
            y: list.height + Theme.m; width: parent.width; spacing: Theme.s
            Txt { text: L.t("Добавить"); dim: true; font.pixelSize: Theme.tS }
            Grid {
                columns: 3; spacing: Theme.s
                Repeater {
                    model: Craft.kindIds
                    TactileSurface {
                        id: add
                        required property string modelData
                        width: (col.width - Theme.s * 2) / 3; height: 74; radius: Theme.radiusM; color: Theme.raised; onClicked: root.page.add(modelData)
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 13; name: Craft.kinds[add.modelData][1]; size: 22 }
                        Txt { y: 40; x: 4; width: parent.width - 8; height: 28; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 0.9; font.pixelSize: Theme.tXs; dim: true; text: Craft.kinds[add.modelData][0] }
                    }
                }
            }
        }
    }
    component Sample: TactileSurface {
        id: sm
        property var r
        width: (root.width - Theme.s) / 2; height: 116; radius: Theme.radiusM; color: Theme.raised; onClicked: root.page.use(r)
        Look { x: 8; y: 8; width: parent.width - 16; height: 78; type: "own"; size: sm.r.s ?? [2, 2]; o: ({ d: sm.r.d, mat: sm.r.mat, shape: sm.r.shape ?? "auto" }); lively: sm.hovered }
        Txt { x: 6; y: 90; width: parent.width - 12; height: 20; horizontalAlignment: Text.AlignHCenter; text: sm.r.n; font.pixelSize: Theme.tXs; dim: true }
    }
    Sheet { id_: "ready"; contentHeight: g1.height; Grid { id: g1; columns: 2; spacing: Theme.s; Repeater { model: Craft.ready; Sample { required property var modelData; r: modelData } } } }
    Sheet {
        id_: "mine"; contentHeight: g2.height
        Column {
            id: g2
            width: parent.width; spacing: Theme.s
            Txt { visible: Settings.v.widgets_mine.length === 0; width: parent.width; wrapMode: Text.WordWrap; dim: true; font.pixelSize: Theme.tS; text: L.t("Здесь появятся виджеты, которые сохранишь кнопкой «В мои». Их можно ставить на стол и брать за основу") }
            Grid {
                columns: 2; spacing: Theme.s
                Repeater {
                    model: Settings.v.widgets_mine
                    Sample { id: my; required property var modelData; r: modelData; Btn { anchors.right: parent.right; anchors.margins: 4; anchors.top: parent.top; size: 26; icon: "close"; look: "solid"; opacity: my.hovered || hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.fastMs) } } onClicked: { root.gone = my.modelData; Settings.set("widgets.mine", Settings.v.widgets_mine.filter(m => m.n !== my.modelData.n)); Sfx.play("release"); } } }
                }
            }
            Btn { visible: !!root.gone; icon: "undo"; text: L.t("Вернуть: ") + (root.gone?.n ?? ""); onClicked: { Settings.set("widgets.mine", Settings.v.widgets_mine.filter(m => m.n !== root.gone.n).concat([root.gone])); root.gone = null; Sfx.play("drop"); } }
        }
    }
}
