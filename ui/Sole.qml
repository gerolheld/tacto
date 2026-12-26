import QtQuick
import qs.core

// Край и тень под карточкой, которая обрезает содержимое (clip): внутри неё отделке выйти за край некуда. Ставится рядом, перед карточкой.
Item {
    id: root
    required property var under
    anchors.fill: under; opacity: under.opacity; scale: under.scale; transformOrigin: under.transformOrigin; visible: Theme.coat > 0.01 && under.visible
    Coat { host: root.under }
}
