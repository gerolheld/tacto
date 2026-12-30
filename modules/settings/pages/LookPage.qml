import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

// «Внешний вид». Полоску вкладок сверху рисует окно. «Стиль» это выбор стиля и свои пресеты, остальные вкладки про включённый стиль
Column {
    id: root
    property string sub: "styles"
    readonly property var family: Presets.families.find(f => f.id === Presets.style) ?? Presets.families[0] ?? null
    width: parent ? parent.width : 600; spacing: Theme.l
    Component.onCompleted: Style.rescan()
    Txt { visible: root.sub !== "styles"; width: parent.width; wrapMode: Text.Wrap; dim: true; font.pixelSize: Theme.tS; leftPadding: Theme.s; text: root.sub === "walls" ? L.t("Обои общие для всех стилей: любой фон можно поставить к любому") : root.sub === "colors" ? L.t("Виды принадлежат стилю, тема и акцент общие для всех стилей") : L.t("Общее для всех стилей") }
    Loader { width: parent.width; sourceComponent: ({ styles: styles, walls: walls, colors: colors, shape: shape, motion: motion, sounds: sounds })[root.sub] ?? null }
    Component {
        id: styles
        Column {
            spacing: Theme.l
            StyleShelf { id: shelf; width: parent.width; mini: true; titled: false }
            Txt { width: parent.width; wrapMode: Text.Wrap; text: shelf.tip; dim: true; font.pixelSize: Theme.tS; leftPadding: Theme.s }
            LookFoot {}
        }
    }
    Component { id: walls; TabWalls { family: root.family } }
    Component { id: colors; TabColors { family: root.family } }
    Component { id: shape; TabShape { family: root.family } }
    Component { id: motion; TabMotion { family: root.family } }
    Component { id: sounds; TabSounds { family: root.family } }
}
