import QtQuick
import Quickshell
import qs.core
import qs.ui

// Меню программы из трея. Вложенные меню открываются здесь же, с кнопкой назад.
Column {
    id: root
    property var bar
    property var pop
    property var payload: null
    property var path: []     // открытые вложенные пункты
    onPayloadChanged: path = []
    width: 270; spacing: 2
    // Верхние уровни должны оставаться открытыми, иначе вложенный пункт исчезнет вместе с ними
    QsMenuOpener { id: m0; menu: root.payload?.menu ?? null }
    QsMenuOpener { id: m1; menu: root.path[0] ?? null }
    QsMenuOpener { id: m2; menu: root.path[1] ?? null }
    QsMenuOpener { id: m3; menu: root.path[2] ?? null }
    readonly property QsMenuOpener level: [m0, m1, m2, m3][Math.min(3, path.length)]
    CardHead {
        width: parent.width
        title: root.path.length ? root.path[root.path.length - 1].text : root.payload?.tooltipTitle || root.payload?.title || root.payload?.id || L.t("Меню")
        trailing: Btn { visible: root.path.length > 0; icon: "left"; look: "ghost"; size: 34; onClicked: root.path = root.path.slice(0, -1) }
    }
    Txt { visible: root.level.children.values.length === 0; text: L.t("Меню нет, щёлкни по значку"); dim: true; height: 34; leftPadding: Theme.xs }
    Repeater {
        model: root.level.children
        Item {
            id: it
            required property var modelData
            required property int index
            width: root.width; height: modelData.isSeparator ? 9 : 38
            Rectangle { visible: it.modelData.isSeparator; anchors.centerIn: parent; width: parent.width - Theme.m * 2; height: Theme.lineW; color: Theme.line }
            Appear {
                anchors.fill: parent; order: it.index; visible: !it.modelData.isSeparator
                TactileSurface {
                    width: it.width; height: 38; radius: Theme.radiusS; color: Theme.clear; enabled: it.modelData.enabled
                    onClicked: { if (it.modelData.hasChildren) root.path = root.path.concat([it.modelData]); else { it.modelData.triggered(); root.pop.close(); } }
                    Image { id: mi; x: Theme.s; anchors.verticalCenter: parent.verticalCenter; width: source.toString() ? 18 : 0; height: 18; source: it.modelData.icon; sourceSize: Qt.size(36, 36) }
                    Txt { anchors { left: mi.right; leftMargin: mi.width ? Theme.s : 2; right: mark.left; verticalCenter: parent.verticalCenter } text: it.modelData.text }
                    Icon { id: mark; anchors { right: parent.right; rightMargin: Theme.s; verticalCenter: parent.verticalCenter } size: 16; accent: false; name: it.modelData.hasChildren ? "right" : it.modelData.checkState === Qt.Checked ? "check" : ""; color: it.modelData.checkState === Qt.Checked ? Theme.accent : Theme.text2 }
                }
            }
        }
    }
}
