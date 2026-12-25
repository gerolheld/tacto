import QtQuick
import qs.core

// Ручка на краю виджета в правке.
Rectangle {
    property bool lit: false
    radius: Theme.pill(Math.min(width, height)); color: lit ? Theme.accent : Theme.solid
    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
}
