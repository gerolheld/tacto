import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services
import "../settings"
import "../../core/news.js" as N

// Окно «Что нового». Закрывают кнопка и Esc, щелчок мимо его не прячет: иначе легко потерять, не прочитав.
Overlay {
    id: root
    name: "news"; shade: 0.6; firm: true
    onOpenChanged: if (!open) News.read()
    content: Component {
        Item {
            id: page
            Card {
                id: card
                width: Math.min(720, parent.width - Theme.l * 2); height: Math.min(parent.height - 80, 760, cap.height + col.implicitHeight + foot.height + Theme.l * 2 + Theme.m * 2)
                anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - height) / 2 + (1 - root.k) * 90
                opacity: Math.max(0, Math.min(1, root.k * 1.6)); scale: 0.9 + 0.1 * root.k; transformOrigin: Item.Bottom
                radius: Theme.radiusXl; color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; screws: true
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Item {
                    id: cap
                    x: Theme.xl; y: Theme.l; width: parent.width - Theme.xl * 2; height: 58
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "logo"; size: 40 }
                    Column { x: 56; anchors.verticalCenter: parent.verticalCenter; Head { title: L.t("Что нового"); font.pixelSize: Theme.tXl } Txt { text: "tacto " + (News.from ? News.from + " → " : "") + News.version; dim: true } }
                }
                Scroller {
                    id: list
                    x: Theme.xl; y: cap.y + cap.height + Theme.m; width: parent.width - Theme.xl * 2; height: foot.y - y - Theme.m; contentHeight: col.implicitHeight; aside: 16; bar: maxY > 1
                    Column {
                        id: col
                        width: parent.width; spacing: Theme.l
                        Loader { width: parent.width; active: News.keys; visible: active; sourceComponent: HabitCard { width: col.width } }
                        Repeater {
                            model: News.parts
                            Appear {
                                id: part_
                                required property var modelData
                                required property int index
                                order: index + 1; width: col.width; height: one.implicitHeight
                                Column {
                                    id: one
                                    width: col.width; spacing: Theme.s
                                    Head { visible: News.parts.length > 1; title: part_.modelData.v; font.pixelSize: Theme.tL }
                                    Repeater {
                                        model: part_.modelData.lines
                                        Item {
                                            required property var modelData
                                            width: one.width; height: tx.implicitHeight + 2
                                            Rectangle { visible: parent.modelData.li; x: 3; y: Theme.tM * 0.55; width: 6; height: 6; radius: Theme.pill(6); color: Theme.accent }
                                            Txt { id: tx; x: parent.modelData.li ? 22 : 0; width: parent.width - x; text: N.rich(parent.modelData.t, Theme.fontMono); textFormat: Text.StyledText; wrapMode: Text.Wrap; lineHeight: 1.15 }
                                        }
                                    }
                                }
                            }
                        }
                        Txt { visible: News.parts.length === 0; text: L.t("Список изменений не нашёлся"); dim: true }
                    }
                }
                Item {
                    id: foot
                    x: Theme.xl; width: parent.width - Theme.xl * 2; height: 46; y: parent.height - height - Theme.l
                    Txt { anchors.verticalCenter: parent.verticalCenter; width: parent.width - ok.width - Theme.m; text: L.t("Открыть снова: настройки, «О системе»"); faint: true; font.pixelSize: Theme.tS }
                    Btn { id: ok; anchors.right: parent.right; size: 44; look: "accent"; icon: "check"; text: L.t("Понятно"); onClicked: Ctl.close("news") }
                }
            }
            Keys.onPressed: e => { const d = e.key === Qt.Key_Down ? 90 : e.key === Qt.Key_Up ? -90 : e.key === Qt.Key_PageDown || e.key === Qt.Key_Space ? list.height * 0.8 : e.key === Qt.Key_PageUp ? -list.height * 0.8 : 0; if (d) { list.scrollTo(list.target + d); e.accepted = true; } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { Ctl.close("news"); e.accepted = true; } }
        }
    }
}
