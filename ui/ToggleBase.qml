import QtQuick
import qs.core
import "../core/phys.js" as Phys

// Тумблер-капсула. Ручку можно щёлкнуть или перетащить, на ходу она вытягивается.
TactileSurface {
    id: root
    property bool checked: false
    signal toggled(bool on)
    implicitWidth: 54
    implicitHeight: 30
    radius: Theme.pill(height)
    color: checked ? Theme.solid : Theme.control
    rippleColor: checked ? Theme.inkSolid : Theme.text
    pressSound: "press"
    releaseSound: ""
    ripple: false
    readonly property real _pad: 4
    readonly property real _d: height - _pad * 2
    readonly property real _run: width - _pad * 2 - _d
    property real _grab: -1
    property bool _moved: false
    property real _far: 0            // докуда увели мышь. Рука при щелчке сползает на несколько точек, это ещё щелчок
    function flip() { const on = !checked; Sfx.play(on ? "on" : "off"); toggled(on); }
    Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
    onPressedAt: (x, y) => { _grab = x; _moved = false; _far = 0; }
    mouse.onPositionChanged: e => { if (!down) return; _far = Math.max(_far, Math.abs(e.x - _grab)); if (_far > 4) _moved = true; }
    onReleased: {
        if (_moved) { const on = _far < _run / 2 ? checked !== hovered : (mouse.mouseX - _pad - _d / 2) / Math.max(1, _run) > 0.5; if (on !== checked) { Sfx.play(on ? "on" : "off"); toggled(on); } Qt.callLater(() => _moved = false); }
    }
    onClicked: if (!_moved) flip()
    Keys.onLeftPressed: if (checked) flip()
    Keys.onRightPressed: if (!checked) flip()
    Spring {
        id: pos
        kind: Motion.snap
        to: root._moved && root.down ? Phys.clamp((root.mouse.mouseX - root._pad - root._d / 2) / Math.max(1, root._run), 0, 1) : root.checked ? 1 : 0
    }
    Rectangle {
        readonly property real stretch: Math.min(root._d * 0.7, Math.abs(pos.velocity) * 0.9 + root.pressAmount * 5)
        height: root._d - Math.min(4, Math.abs(pos.velocity) * 0.18)
        width: root._d + stretch
        radius: Theme.pill(height)
        y: (root.height - height) / 2
        x: root._pad + pos.value * (root._run - stretch)
        color: root.checked ? Theme.inkSolid : Theme.text
        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }
        Trail { by: pos.velocity * 1.3 }
        // красная искра во включённом состоянии
        Rectangle {
            anchors.centerIn: parent
            width: 6; height: 6; radius: Theme.pill(6); color: Theme.accent
            scale: root.checked ? 1 : 0
            Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
        }
    }
}
