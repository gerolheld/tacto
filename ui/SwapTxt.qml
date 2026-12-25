import QtQuick
import qs.core

// Текст, который при смене проезжает: старый уходит вверх, новый приходит снизу.
Item {
    id: root
    property string text: ""
    property string kind: "ui"
    property bool strong: false
    property bool dim: false
    property color color: dim ? Theme.text2 : Theme.text
    property real pixelSize: Theme.tM
    property int align: Text.AlignLeft
    property string _old: ""
    property string _new: text
    implicitWidth: b.implicitWidth
    implicitHeight: b.implicitHeight
    clip: s.running
    onTextChanged: { _old = _new; _new = text; if (visible && Motion.on) s.start(0); else s.jump(1); }
    Spring { id: s; to: 1; kind: Motion.space; eps: 0.004 }
    component Part: Head { width: root.width; height: root.height; kind: root.kind; strong: root.strong; color: root.color; font.pixelSize: root.pixelSize; horizontalAlignment: root.align }
    Part { title: root._old; visible: s.running; opacity: Math.max(0, 1 - s.value * 1.6); y: -s.value * root.height * 0.8 }
    Part { id: b; title: root._new; opacity: Math.min(1, Math.max(0, s.value * 1.4 - 0.2)); y: (1 - s.value) * root.height * 0.8 }
}
