import QtQuick
import qs.core

// Место под свой вид элемента из стиля: "components": { "Slider": "Slider.qml" }. Файл получает host: сам элемент с его значениями.
// Логика, мышь и клавиши остаются общими, стиль меняет только то, что нарисовано. Не загрузился: элемент остаётся обычным (ok).
Loader {
    id: root
    required property string part
    required property var host
    readonly property string own: Theme.component(part)
    readonly property bool ok: own !== "" && status === Loader.Ready
    function load() { if (own !== "") setSource(own, { host: root.host }); else source = ""; }
    onOwnChanged: load()
    Component.onCompleted: load()
    onStatusChanged: if (status === Loader.Error) console.warn("стиль", Style.current, "не загрузился свой", part)
}
