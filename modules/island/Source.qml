import QtQuick
import qs.core
import qs.services

// Источник событий островка. Новый источник: файл в sources/, строка в Isle.defs и в Island.qml.
Item {
    property string sid: ""
    property string rid: sid             // строка в Isle.defs, если источников на неё несколько
    property string icon: ""
    property bool on: false              // есть что держать в капсуле
    property bool tab: on                // карточку можно открыть вкладкой. У музыки, нагрузки и таймера всегда
    property bool alert: false           // красная точка
    property int wideMs: 1500            // сколько висит широкий вид
    property bool holds: false           // широкий вид не уходит, пока на нём курсор
    property Component small             // капсула
    property Component wide              // на время события
    property Component card              // по нажатию
    property real strip: 1               // доля полоски, 0..1
    property real level: -1              // 0..1: у кружка вокруг значка горит кольцо
    property bool looking: false         // островок сейчас показывает этот источник
    property bool reading: false         // раскрыт карточкой
    signal poke()
    function pressed() { return false; } // своё действие вместо карточки
    function turned(n) { Audio.add(n * 0.05); Sfx.play("tick", Audio.volume); }
    function middle() {}
    function swiped(d) { return false; }
    function closed() {}                 // широкий вид закончился или карточку закрыли
    visible: false
}
