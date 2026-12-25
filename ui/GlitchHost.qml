import QtQuick
import qs.core

// Поверхность, на которой бывают сбои. Кладётся внутрь неё, сама ничего не рисует.
QtObject {
    id: root
    required property Item host
    property string tag: ""
    Component.onCompleted: Glitch.join(host, tag)
    Component.onDestruction: Glitch.leave(host)
}
