import QtQuick

// Место в доке: что о нём нужно знать каплям
Item {
    property bool line: false
    property bool mine: false        // его сейчас несут
    property real tone: 0            // 1: окно программы активно
    required property string modelData
}
