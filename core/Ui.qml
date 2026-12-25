pragma Singleton
import QtQuick
import Quickshell

// Мелкие общие состояния интерфейса.
Singleton {
    property bool keyboard: false  // последнее действие было с клавиатуры: показывать рамку фокуса
    // Где крутили страницу. Ползунок, приехавший под неподвижный курсор, колесо не берёт: иначе прокрутка меняла бы настройки
    property point rolled: Qt.point(-1, -1)
    function roll(it, x, y) { rolled = it.mapToItem(null, x, y); }
    function rolling(it, x, y) { const p = it.mapToItem(null, x, y); return Math.abs(p.x - rolled.x) + Math.abs(p.y - rolled.y) < 5; }
    // Элемент нарисован для показа (modules/widgets/Look.qml): мышь ему выключена, но бледнеть он не должен
    function posing(it) { for (let p = it.parent; p; p = p.parent) if (p.posing === true) return true; return false; }
}
