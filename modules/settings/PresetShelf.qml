import QtQuick
import qs.core
import qs.ui
import qs.services

// «Пресеты» в начале страницы «Внешний вид».
Column {
    id: root
    property var picked: null        // свой пресет под кнопками «переименовать, поделиться, удалить»
    property bool withWall: false
    spacing: Theme.m
    Component.onDestruction: Presets.leave()
    Flow {
        width: parent.width; spacing: Theme.m
        Repeater {
            model: Presets.list
            Appear {
                id: ap
                required property var modelData
                required property int index
                order: index; width: 252; height: 178
                PresetCard { preset: ap.modelData; onSecondary: root.picked = ap.modelData }
            }
        }
    }
    Flow {
        width: parent.width; spacing: Theme.s
        Btn { size: 34; icon: "undo"; text: L.t("Вернуть предыдущий"); enabled: Presets.canBack; onClicked: Presets.back() }
        Field { id: name; width: 220; thick: 34; hint: root.picked?.path ? L.t("Новое имя") : L.t("Имя своего пресета"); onAccepted: t => { root.picked?.path ? Presets.rename(root.picked, t) : Presets.save(t, root.withWall); text = ""; root.picked = null; } }
        Btn { size: 34; icon: "check"; text: root.picked?.path ? L.t("Переименовать «") + root.picked.name + L.t("»") : L.t("Сохранить как свой"); onClicked: name.accepted(name.input.text) }
        Btn { size: 34; visible: !root.picked?.path; icon: "image"; text: L.t("С обоями"); look: root.withWall ? "accent" : "soft"; onClicked: root.withWall = !root.withWall }
        Btn { size: 34; visible: !!root.picked; icon: "download"; text: L.t("Поделиться"); onClicked: Presets.share(root.picked) }
        Btn { size: 34; visible: !!root.picked?.path; icon: "trash"; text: L.t("Удалить"); onClicked: { Presets.remove(root.picked); root.picked = null; } }
    }
    Field { width: Math.min(460, parent.width); thick: 34; hint: L.t("Добавить из файла: ") + Presets.downloads.replace(Env.home, "~") + L.t("/имя.tacto.json"); onAccepted: t => { Presets.load(t); text = ""; } }
    Txt { width: parent.width; wrapMode: Text.Wrap; dim: true; font.pixelSize: Theme.tS; text: Presets.note || L.t("Наведи, чтобы посмотреть, нажми, чтобы применить. Правой кнопкой выбери пресет: переименовать, поделиться, удалить.") }
}
