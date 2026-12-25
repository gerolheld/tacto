import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Source {
    id: root
    sid: "layout"; icon: "keyboard"; wideMs: 900
    property bool armed: false
    Timer { running: true; interval: 2500; onTriggered: root.armed = true }
    readonly property string code: Hypr.layout
    onCodeChanged: if (armed) poke()
    function pressed() { Hypr.nextLayout(); return true; }
    function turned(n) { Hypr.nextLayout(); }
    wide: Component { Row { spacing: Theme.m; leftPadding: Theme.s; rightPadding: Theme.s; Repeater { model: Hypr.layouts; Txt { required property string modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData === "us" ? "EN" : modelData.toUpperCase(); strong: true; font.pixelSize: Theme.tL; opacity: Hypr.layout === modelData ? 1 : 0.3; scale: Hypr.layout === modelData ? 1.12 : 0.9; Behavior on opacity { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } } } } }
}
