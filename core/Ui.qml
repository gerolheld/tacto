pragma Singleton
import QtQuick
import Quickshell

// Мелкие общие состояния интерфейса.
Singleton {
    property bool keyboard: false  // последнее действие было с клавиатуры: показывать рамку фокуса
    // Элемент нарисован для показа (modules/widgets/Look.qml): мышь ему выключена, но бледнеть он не должен
    function posing(it) { for (let p = it.parent; p; p = p.parent) if (p.posing === true) return true; return false; }
}
